//
//  OpusAudioStream.swift
//  xLib6000
//
//  Created by Douglas Adams on 2/9/16.
//  Copyright © 2016 Douglas Adams. All rights reserved.
//

import Foundation

public typealias OpusStreamId = StreamId

/// Opus Class implementation
///
///      creates an Opus instance to be used by a Client to support the
///      processing of a stream of Audio to/from the Radio. Opus
///      objects are added / removed by the incoming TCP messages. Opus
///      objects periodically receive/send Opus Audio in a UDP stream.
///      They are collected in the opusStreams collection on the Radio object.
///
public final class OpusAudioStream                     : NSObject, DynamicModelWithStream {
  
  // ------------------------------------------------------------------------------
  // MARK: - Static properties
  
  public static let sampleRate              : Double = 24_000
  public static let frameCount              = 240
  public static let channelCount            = 2
  public static let elementSize             = MemoryLayout<Float>.size
  public static let isInterleaved           = true
  public static let application             = 2049
  public static let rxStreamId              : UInt32 = 0x4a000000
  public static let txStreamId              : UInt32 = 0x4b000000
  
  static let kCmd                           = "remote_audio "               // Command prefixes
  static let kStreamCreateCmd               = "stream create "
  static let kStreamRemoveCmd               = "stream remove "

  // ------------------------------------------------------------------------------
  // MARK: - Public properties
  
  public enum RxState {
    case start
    case stop
  }

  public let id : OpusStreamId
  
  public var isStreaming : Bool {
    get { storage[\.isStreaming] }
    set { storage.modify { $0.isStreaming = newValue } }
  }
  public var delegate : StreamHandler? {
    get { storage.withWriter { _delegate } }
    set { storage.withWriter { _delegate = newValue } }
  }
  @objc dynamic public var clientHandle: UInt32 {
    get { _clientHandle }
    set { storage.update(self, \.clientHandle, \.clientHandle, newValue) }
  }
  @objc dynamic public var ip: String {
    get { _ip }
    set { storage.update(self, \.ip, \.ip, newValue) }
  }
  @objc dynamic public var port: Int {
    get { _port }
    set { storage.update(self, \.port, \.port, newValue) }
  }
  @objc dynamic public var rxStopped: Bool {
    get { _rxStopped }
    set { storage.update(self, \.rxStopped, \.rxStopped, newValue) }
  }
  @objc dynamic public var rxEnabled: Bool {
    get { _rxEnabled }
    set { storage.update(self, \.rxEnabled, \.rxEnabled, newValue) { opusCmd( .rxEnabled, newValue.as1or0) } }
  }
  @objc dynamic public var txEnabled: Bool {
    get { _txEnabled }
    set { storage.update(self, \.txEnabled, \.txEnabled, newValue) { opusCmd( .txEnabled, newValue.as1or0) } }
  }

  // ------------------------------------------------------------------------------
  // MARK: - Internal properties

  private var _clientHandle: UInt32 {
    get { storage[\.clientHandle] }
    set { storage.update(self, \.clientHandle, \.clientHandle, newValue) }
  }
  private var _ip: String {
    get { storage[\.ip] }
    set { storage.update(self, \.ip, \.ip, newValue) }
  }
  private var _port: Int {
    get { storage[\.port] }
    set { storage.update(self, \.port, \.port, newValue) }
  }
  var _rxEnabled : Bool {
    get { storage[\.rxEnabled] }
    set { storage.update(self, \.rxEnabled, \.rxEnabled, newValue) }
  }
  var _rxStopped : Bool {
    get { storage[\.rxStopped] }
    set { storage.update(self, \.rxStopped, \.rxStopped, newValue) }
  }
  var _txEnabled : Bool {
    get { storage[\.txEnabled] }
    set { storage.update(self, \.txEnabled, \.txEnabled, newValue) }
  }

  enum Token : String {
    case clientHandle         = "client_handle"
    case ipAddress            = "ip"
    case port
    case rxEnabled            = "rx_on"
    case txEnabled            = "tx_on"
    case rxStopped            = "opus_rx_stream_stopped"
  }

  // ----------------------------------------------------------------------------
  // MARK: - Private properties

  private struct Storage {
    var initialized = false
    var clientHandle: UInt32 = 0
    var ip = ""
    var port = 0
    var isStreaming = false
    var rxEnabled = false
    var rxStopped = false
    var txEnabled = false
  }

  private let storage = ModelStorage(Storage())
  // Access non-Sendable references only through storage.withWriter.
  private var _delegate: StreamHandler?
  private let receiveSequence = ReceiveSequence()
  private let transmitLock = NSRecursiveLock()

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
    switch key {
    case "rxEnabled", "rxStopped", "txEnabled", "clientHandle", "ip": return false
    case "port": return false
    default: return super.automaticallyNotifiesObservers(forKey: key)
    }
  }
  
  private let _log                 = LogProxy.sharedInstance.libMessage
  private var _radio               : Radio

  private var _vita               : Vita?
  private var _txSequenceNumber   = 0
  private var _txSampleCount      = 0


  // ------------------------------------------------------------------------------
  // MARK: - Class methods
  
  /// Parse an Opus status message
  ///   Format:  <streamId, > <"ip", ip> <"port", port> <"opus_rx_stream_stopped", 1|0>  <"rx_on", 1|0> <"tx_on", 1|0>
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
    // get the Id
    if let id =  properties[0].key.streamId {
      // is the object in use?
      if inUse {
        // YES, does the object exist?
        if  radio.opusAudioStreams[id] == nil {
          // NO, create a new Opus & add it to the OpusStreams collection
          radio.opusAudioStreams[id] = OpusAudioStream(radio: radio, id: id)
        }
        // pass the remaining values to Opus for parsing
        radio.opusAudioStreams[id]!.parseProperties(radio, Array(properties.dropFirst(1)) )
      
      } else {
        
        // NOTE: This code will never be called
        //    OpusAudioStream does not send status on removal

        // NO, does it exist?
        if radio.opusAudioStreams[id] != nil {
          // YES, remove it, notify observers
          NC.post(.opusAudioStreamWillBeRemoved, object: radio.opusAudioStreams[id] as Any?)
          
          // remove it immediately
          radio.opusAudioStreams[id] = nil
          
          LogProxy.sharedInstance.libMessage("OpusAudioStream removed: id = \(id.hex)", .debug, #function, #file, #line)
          NC.post(.opusAudioStreamHasBeenRemoved, object: id as Any?)
        }
      }
    }
  }

  // ----------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize Opus
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///   - id:           an Opus Id
  ///
  init(radio: Radio, id: OpusStreamId) {
    _radio = radio
    self.id = id
    super.init()
    
    isStreaming = false
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Public methods
  
  /// Send Opus encoded TX audio to the Radio (hardware)
  ///
  /// - Parameters:
  ///   - buffer:             array of encoded audio samples
  /// - Returns:              success / failure
  ///
  public func sendTxAudio(buffer: [UInt8], samples: Int) {
    transmitLock.lock()
    defer { transmitLock.unlock() }
    if _radio.interlock.state == "TRANSMITTING" {
    
      // get an OpusTx Vita
      if _vita == nil { _vita = Vita(type: .opusTxV2, streamId: OpusAudioStream.txStreamId) }
    
      // create new array for payload (interleaved L/R samples)
      _vita!.payloadData = buffer
      
      // set the length of the packet
      _vita!.payloadSize = samples                                              // 8-Bit encoded samples
      _vita!.packetSize = _vita!.payloadSize + MemoryLayout<VitaHeader>.size    // payload size + header size
      
      // set the sequence number
      _vita!.sequence = _txSequenceNumber

      // encode the Vita class as data and send to radio
      if let data = Vita.encodeAsData(_vita!) {
        // send packet to radio
        _radio.sendVita(data)
      }
      // increment the sequence number (mod 16)
      _txSequenceNumber = (_txSequenceNumber + 1) % 16
    }
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Instance methods
  
  ///  Parse Opus key/value pairs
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
        _log("OpusAudioStream, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // known Keys, in alphabetical order
      switch token {
        
      case .clientHandle: _clientHandle = property.value.handle ?? 0
      case .ipAddress:    _ip = property.value.trimmed
      case .port:         _port = property.value.iValue
      case .rxEnabled:    _rxEnabled = property.value.bValue
      case .rxStopped:    _rxStopped = property.value.bValue
      case .txEnabled:    _txEnabled = property.value.bValue
     }
    }
    // the Radio (hardware) has acknowledged this Opus
    if storage.markInitialized(\.initialized, when: { $0.ip != "" }) {

      // notify all observers
      _log("OpusAudioStream, added: id = \(id.hex), handle = \(_clientHandle.hex)", .debug, #function, #file, #line)
      NC.post(.opusAudioStreamHasBeenAdded, object: self as Any?)
    }
  }
  /// Remove this Opus Audio Stream
  ///
  /// - Parameters:
  ///   - callback:           ReplyHandler (optional)
  ///
  public func remove(callback: ReplyHandler? = nil) {
    _radio.sendCommand("stream remove " + "\(id.hex)", replyTo: callback)
    
    // notify all observers
    NC.post(.opusAudioStreamWillBeRemoved, object: self as Any?)
    
    // remove it immediately (OpusAudioStream does not send status on removal)
    _radio.opusAudioStreams[id] = nil
    
    LogProxy.sharedInstance.libMessage("OpusAudioStream removed: id = \(id.hex)", .debug, #function, #file, #line)
    NC.post(.opusAudioStreamHasBeenRemoved, object: id as Any?)
  }
  /// Receive Opus encoded RX audio
  ///
  ///   VitaProcessor protocol method, executes on the streamQ
  ///       The payload of the incoming Vita struct is converted to an OpusFrame and
  ///       passed to the Opus Stream Handler where it is decoded, called by Radio
  ///
  /// - Parameters:
  ///   - vita:               an Opus Vita struct
  ///
  func vitaProcessor(_ vita: Vita) {
    let received = vita.sequence
    switch receiveSequence.record(received) {
    case .delayed(let expected):
      _log("OpusAudioStream, delayed frame(s) ignored: expected \(expected), received \(received)", .warning, #function, #file, #line)
      return
    case .gap(let expected, let percent):
      let lossPercent = String(format: "%04.2f", percent)
      _log("OpusAudioStream, missing frame(s) skipped: expected \(expected), received \(received), loss = \(lossPercent) %", .warning, #function, #file, #line)
      delegate?.streamHandler( RemoteRxAudioFrame(payload: vita.payloadData, sampleCount: 0) )
    case .accepted:
      break
    }

    // Pass the data frame to the Opus delegate
    delegate?.streamHandler( RemoteRxAudioFrame(payload: vita.payloadData, sampleCount: vita.payloadSize) )
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Private methods
  
  /// Set an Opus property on the Radio
  ///
  /// - Parameters:
  ///   - token:      the parse token
  ///   - value:      the new value
  ///
  private func opusCmd(_ token: Token, _ value: Any) {    
    Api.sharedInstance.send(OpusAudioStream.kCmd + token.rawValue + " \(value)")
  }

}
