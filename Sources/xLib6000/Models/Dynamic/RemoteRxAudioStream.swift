//
//  RemoteRxAudioStream.swift
//  xLib6000
//
//  Created by Douglas Adams on 2/9/16.
//  Copyright © 2016 Douglas Adams. All rights reserved.
//

import Foundation

public typealias RemoteRxStreamId = StreamId

/// RemoteRxAudioStream Class implementation
///
///      creates an RemoteRxAudioStream instance to be used by a Client to support the
///      processing of a stream of Audio from the Radio. RemoteRxAudioStream objects
///      are added / removed by the incoming TCP messages. RemoteRxAudioStream objects
///      periodically receive Audio in a UDP stream. They are collected in the
///      RemoteRxAudioStreams collection on the Radio object.
///
public final class RemoteRxAudioStream      : NSObject, DynamicModelWithStream {
  
  // ------------------------------------------------------------------------------
  // MARK: - Static properties
  
  public static let sampleRate              : Double = 24_000
  public static let frameCount              = 240
  public static let channelCount            = 2
  public static let elementSize             = MemoryLayout<Float>.size
  public static let isInterleaved           = true
  public static let application             = 2049
  
  public enum Compression : String {
    case opus
    case none
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Public properties
  
  public      let id               : RemoteRxStreamId
  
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
    case clientHandle         = "client_handle"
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
  private let receiveSequence = ReceiveSequence()

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
    switch key {
    case "clientHandle", "compression", "ip": return false
    default: return super.automaticallyNotifiesObservers(forKey: key)
    }
  }
  
  private let _log                          = LogProxy.sharedInstance.libMessage
  private let _radio                        : Radio
  private var _vita                         : Vita?
  private var _txSampleCount                = 0

  // ------------------------------------------------------------------------------
  // MARK: - Class methods
  
  /// Parse an RemoteRxAudioStream status message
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
    // Format:  <streamId, > <"type", "remote_audio_rx"> <"compression", "none"|"opus"> <"client_handle", handle> <"ip", ip>
    
    // get the Id
    if let id =  properties[0].key.streamId {
      // is the object in use?
      if inUse {
        // YES, is it for this client?
        guard isForThisClient(properties, connectionHandle: Api.sharedInstance.connectionHandle) else { return }

        // does it exist?
        if radio.remoteRxAudioStreams[id] == nil {
          // create a new object & add it to the collection
          radio.remoteRxAudioStreams[id] = RemoteRxAudioStream(radio: radio, id: id)
        }
        // pass the remaining key values for parsing (dropping the Id)
        radio.remoteRxAudioStreams[id]!.parseProperties(radio, Array(properties.dropFirst(2)) )
      
      } else {
        // NO, does it exist?
        if radio.remoteRxAudioStreams[id] != nil {
          // YES, remove it
          radio.remoteRxAudioStreams[id] = nil
          
          LogProxy.sharedInstance.libMessage("RemoteRxAudioStream removed: id = \(id.hex)", .debug, #function, #file, #line)
          NC.post(.remoteRxAudioStreamHasBeenRemoved, object: id as Any?)
        }
      }
    }
  }

  // ----------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize RemoteRxAudioStream
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///   - id:           a RemoteRxAudioStream Id
  ///
  init(radio: Radio, id: RemoteRxStreamId) {
    _radio = radio
    self.id = id
    super.init()
    
    isStreaming = false
  }
 
  // ------------------------------------------------------------------------------
  // MARK: - Instance methods
  
  ///  Parse RemoteRxAudioStream key/value pairs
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
        _log("RemoteRxAudioStream, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // known Keys, in alphabetical order
      switch token {
        
      case .clientHandle: _clientHandle = property.value.handle ?? 0
      case .compression:  _compression = property.value.lowercased()
      case .ip:           _ip = property.value
     }
    }
    // the Radio (hardware) has acknowledged this RxRemoteAudioStream
    if storage.markInitialized(\.initialized, when: { $0.clientHandle != 0 }) {

      // notify all observers
      _log("RemoteRxAudioStream, added: id = \(id.hex), handle = \(clientHandle.hex)", .debug, #function, #file, #line)
      NC.post(.remoteRxAudioStreamHasBeenAdded, object: self as Any?)
    }
  }
  /// Remove this RemoteRxAudioStream
  ///
  /// - Parameter callback:   ReplyHandler (optional)
  /// - Returns:              success / failure
  ///
  public func remove(callback: ReplyHandler? = nil) {
    _radio.sendCommand("stream remove \(id.hex)", replyTo: callback)

    // notify all observers
    NC.post(.remoteRxAudioStreamWillBeRemoved, object: self as Any?)
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Stream methods
  
  /// Receive RxRemoteAudioStream audio
  ///
  ///   VitaProcessor protocol method, called by Radio ,executes on the streamQ
  ///       The payload of the incoming Vita struct is converted to an OpusFrame and
  ///       passed to the delegate's Stream Handler
  ///
  /// - Parameters:
  ///   - vita:               an Opus Vita struct
  ///
  func vitaProcessor(_ vita: Vita) {

    // FIXME: This assumes Opus encoded audio

    if compression == "opus" {
      let received = vita.sequence
      switch receiveSequence.record(received) {
      case .delayed(let expected):
        _log("RemoteRxAudioStream, delayed frame(s) ignored: expected \(expected), received \(received)", .warning, #function, #file, #line)
        return
      case .gap(let expected, let percent):
        let lossPercent = String(format: "%04.2f", percent)
        _log("RemoteRxAudioStream, missing frame(s) skipped: expected \(expected), received \(received), loss = \(lossPercent) %", .warning, #function, #file, #line)
        delegate?.streamHandler( RemoteRxAudioFrame(payload: vita.payloadData, sampleCount: 0) )
      case .accepted:
        break
      }

      // Pass the data frame to the Opus delegate
      delegate?.streamHandler( RemoteRxAudioFrame(payload: vita.payloadData, sampleCount: vita.payloadSize) )
      
    } else {
      _log("RemoteRxAudioStream, compression != opus: frame ignored", .warning, #function, #file, #line)
    }
  }

}

/// Struct containing RemoteRxAudio (Opus) Stream data
///
public struct RemoteRxAudioFrame {
  
  // ----------------------------------------------------------------------------
  // MARK: - Public properties
  
  public var samples: [UInt8]                     // array of samples
  public var numberOfSamples: Int                 // number of samples
//  public var duration: Float                     // frame duration (ms)
//  public var channels: Int                       // number of channels (1 or 2)
  
  // ----------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize a RemoteRxAudioFrame
  ///
  /// - Parameters:
  ///   - payload:            pointer to the Vita packet payload
  ///   - numberOfSamples:    number of Samples in the payload
  ///
  public init(payload: [UInt8], sampleCount: Int) {    
    // allocate the samples array
    samples = [UInt8](repeating: 0, count: sampleCount)
    
    // save the count and copy the data
    numberOfSamples = sampleCount
    memcpy(&samples, payload, sampleCount)
    
    // Flex 6000 series always uses:
    //     duration = 10 ms
    //     channels = 2 (stereo)
    
//    // determine the frame duration
//    let durationCode = (samples[0] & 0xF8)
//    switch durationCode {
//    case 0xC0:
//      duration = 2.5
//    case 0xC8:
//      duration = 5.0
//    case 0xD0:
//      duration = 10.0
//    case 0xD8:
//      duration = 20.0
//    default:
//      duration = 0
//    }
//    // determine the number of channels (mono = 1, stereo = 2)
//    channels = (samples[0] & 0x04) == 0x04 ? 2 : 1
  }
}


