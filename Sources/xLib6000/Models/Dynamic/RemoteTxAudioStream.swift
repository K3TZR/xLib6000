//
//  RemoteTxAudioStream.swift
//  xLib6000
//
//  Created by Douglas Adams on 2/9/16.
//  Copyright © 2016 Douglas Adams. All rights reserved.
//

import Foundation

public typealias RemoteTxStreamId = StreamId

/// RemoteTxAudioStream Class implementation
///
///      creates a RemoteTxAudioStream instance to be used by a Client to support the
///      processing of a stream of Audio to the Radio. RemoteTxAudioStream objects
///      are added / removed by the incoming TCP messages. RemoteTxAudioStream objects
///      periodically send Audio in a UDP stream. They are collected in the
///      RemoteTxAudioStreams collection on the Radio object.
///
public final class RemoteTxAudioStream  : NSObject, DynamicModel {

  // ------------------------------------------------------------------------------
  // MARK: - Static properties
  
  public static let application         = 2049
  public static let channelCount        = 2
  public static let elementSize         = MemoryLayout<Float>.size
  public static let frameCount          = 240
  public static let isInterleaved       = true
  public static let sampleRate          : Double = 24_000
  
  // ------------------------------------------------------------------------------
  // MARK: - Public properties
  
  public let id : RemoteTxStreamId

  public var isStreaming : Bool {
    get { storage[\.isStreaming] }
    set { storage.modify { $0.isStreaming = newValue } }
  }
  public var delegate : StreamHandler? {
    get { storage.withWriter { _delegate } }
    set { storage.withWriter { _delegate = newValue } }
  }
  @objc dynamic public var clientHandle: Handle {
    get { _clientHandle  }
    set { storage.update(self, \.clientHandle, \.clientHandle, newValue) }
  }
  @objc dynamic public var compression: String {
    get { _compression  }
    set { storage.update(self, \.compression, \.compression, newValue) }
  }
  @objc dynamic public var ip: String {
    get { _ip  }
    set { storage.update(self, \.ip, \.ip, newValue) }
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Internal properties
  
  var _clientHandle : Handle {
    get { storage[\.clientHandle] }
    set { storage.update(self, \.clientHandle, \.clientHandle, newValue) }
  }
  var _compression : String {
    get { storage[\.compression] }
    set { storage.update(self, \.compression, \.compression, newValue) }
  }
  var _ip : String {
    get { storage[\.ip] }
    set { storage.update(self, \.ip, \.ip, newValue) }
  }
  
  enum Token : String {
    case clientHandle = "client_handle"
    case compression
    case ip
  }

  // ----------------------------------------------------------------------------
  // MARK: - Private properties

  private struct Storage {
    var initialized = false
    var isStreaming = false
    var clientHandle: Handle = 0
    var compression: String = RemoteRxAudioStream.Compression.none.rawValue
    var ip = ""
  }

  private let storage = ModelStorage(Storage())
  // Access non-Sendable references only through storage.withWriter.
  private var _delegate: StreamHandler?
  private let transmitLock = NSRecursiveLock()

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
    switch key {
    case "clientHandle", "compression", "ip": return false
    default: return super.automaticallyNotifiesObservers(forKey: key)
    }
  }
  
  private let _log              = LogProxy.sharedInstance.libMessage
  private let _radio            : Radio
  private var _txSequenceNumber = 0
  private var _vita             : Vita?
  
  // ------------------------------------------------------------------------------
  // MARK: - Class methods
  
  /// Parse an RemoteTxAudioStream status message
  ///
  ///   StatusParser Protocol method, executes on the parseQ
  ///
  /// - Parameters:
  ///   - keyValues:          a KeyValuesArray
  ///   - radio:              the current Radio class
  ///   - queue:              a parse Queue for the object
  ///   - inUse:              false = "to be deleted"
  ///
  class func parseStatus(_ radio: Radio, _ properties: KeyValuesArray, _ inUse: Bool = true) {
    // Format:  <streamId, > <"type", "remote_audio_tx"> <"compression", "1"|"0"> <"client_handle", handle> <"ip", value>
    
    // get the Id
    if let id =  properties[0].key.streamId {
      // is the object in use?
      if inUse {
        // YES, is it for this client?
        guard isForThisClient(properties, connectionHandle: Api.sharedInstance.connectionHandle) else { return }

        // does it exist?
        if radio.remoteTxAudioStreams[id] == nil {
          // create a new object & add it to the collection
          radio.remoteTxAudioStreams[id] = RemoteTxAudioStream(radio: radio, id: id)
        }
        // pass the remaining key values for parsing (dropping the Id)
        radio.remoteTxAudioStreams[id]!.parseProperties(radio, Array(properties.dropFirst(2)) )
        
      } else {
        // NO, does it exist?
        if radio.remoteTxAudioStreams[id] != nil {
          // YES, remove it
          radio.remoteTxAudioStreams[id] = nil
          
          LogProxy.sharedInstance.libMessage("RemoteTxAudioStream removed: id = \(id.hex)", .debug, #function, #file, #line)
          NC.post(.remoteTxAudioStreamHasBeenRemoved, object: id as Any?)
        }
      }
    }
  }

  // ----------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize RemoteTxAudioStream
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///   - id:           a RemoteTxAudioStream Id
  ///
  init(radio: Radio, id: RemoteTxStreamId) {
    _radio = radio
    self.id = id
    super.init()
    
    isStreaming = false
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Instance  methods
  
  ///  Parse RemoteTxAudioStream key/value pairs
  ///
  ///   PropertiesParser Protocol method, executes on the parseQ
  ///
  /// - Parameter properties: a KeyValuesArray
  ///
  func parseProperties(_ radio: Radio, _ properties: KeyValuesArray) {
    // process each key/value pair
    for property in properties {
      // check for unknown Keys
      guard let token = Token(rawValue: property.key) else {
        // log it and ignore the Key
        _log("RemoteTxAudioStream, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // known Keys, in alphabetical order
      switch token {
      
      // Note: only supports "opus", not sure why the compression property exists (future?)
        
      case .clientHandle: _clientHandle = property.value.handle ?? 0
      case .compression:  _compression = property.value.lowercased()
      case .ip:           _ip = property.value                       
     }
    }
    // the Radio (hardware) has acknowledged this Stream
    if storage.markInitialized(\.initialized, when: { $0.clientHandle != 0 }) {

      // notify all observers
      _log("RemoteTxAudioStream, added: id = \(id.hex), handle = \(clientHandle.hex)", .debug, #function, #file, #line)
      NC.post(.remoteTxAudioStreamHasBeenAdded, object: self as Any?)
    }
  }
  /// Remove this RemoteTxAudioStream
  ///
  /// - Parameter callback:   ReplyHandler (optional)
  /// - Returns:              success / failure
  ///
  public func remove(callback: ReplyHandler? = nil) {
    _radio.sendCommand("stream remove \(id.hex)", replyTo: callback)

    // notify all observers
    NC.post(.remoteTxAudioStreamWillBeRemoved, object: self as Any?)
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Stream methods
  
  /// Send Tx Audio to the Radio
  ///
  /// - Parameters:
  ///   - buffer:             array of encoded audio samples
  /// - Returns:              success / failure
  ///
  public func sendTxAudio(buffer: [UInt8], samples: Int) {
    transmitLock.lock()
    defer { transmitLock.unlock() }
    
    guard _radio.interlock.state == "TRANSMITTING" else { return }
    
    // FIXME: This assumes Opus encoded audio
    if compression == "opus" {
      // get an OpusTx Vita
      if _vita == nil { _vita = Vita(type: .opusTx, streamId: id) }
      
      // create new array for payload (interleaved L/R samples)
      _vita!.payloadData = buffer
      
      // set the length of the packet
      _vita!.payloadSize = samples                                              // 8-Bit encoded samples
      _vita!.packetSize = _vita!.payloadSize + MemoryLayout<VitaHeader>.size    // payload size + header size
      
      // set the sequence number
      _vita!.sequence = _txSequenceNumber
      
      // encode the Vita class as data and send to radio
      if let data = Vita.encodeAsData(_vita!) { _radio.sendVita(data) }
      
      // increment the sequence number (mod 16)
      _txSequenceNumber = (_txSequenceNumber + 1) % 16
      
    } else {
      _log("RemoteTxAudioStream, compression != opus: frame ignored", .warning, #function, #file, #line)
    }
  }

}

