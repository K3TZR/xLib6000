//
//  MicAudioStream.swift
//  xLib6000
//
//  Created by Mario Illgen on 27.03.17.
//  Copyright © 2017 Douglas Adams & Mario Illgen. All rights reserved.
//

import Foundation

/// MicAudioStream Class implementation
///
///      creates a MicAudioStream instance to be used by a Client to support the
///      processing of a stream of Mic Audio from the Radio to the client. MicAudioStream
///      objects are added / removed by the incoming TCP messages. MicAudioStream
///      objects periodically receive Mic Audio in a UDP stream.
///
public final class MicAudioStream : NSObject, DynamicModelWithStream {
  
  // ------------------------------------------------------------------------------
  // MARK: - Public properties
  
  public let id           : DaxMicStreamId

  public var isStreaming  : Bool {
    get { storage[\.isStreaming] }
    set { storage.modify { $0.isStreaming = newValue } }
  }
  public var delegate : StreamHandler? {
    get { storage.withWriter { _delegate } }
    set { storage.withWriter { _delegate = newValue } }
  }
  @objc dynamic public var clientHandle: Handle {
    return _clientHandle }
  @objc dynamic public var ip: String {
    get { _ip }
    set { storage.update(self, \.ip, \.ip, newValue) }
  }
  @objc dynamic public var port: Int {
    get { _port  }
    set { storage.update(self, \.port, \.port, newValue) }
  }
  @objc dynamic public var micGain: Int {
    get { _micGain }
    set { _micGain = newValue }
  }
  public var rxLostPacketCount: Int {
    get { receiveSequence.lost }
    set { receiveSequence.lost = newValue }
  }


  // ------------------------------------------------------------------------------
  // MARK: - Internal properties
  
  var _clientHandle : Handle {
    get { storage[\.clientHandle] }
    set { storage.update(self, \.clientHandle, \.clientHandle, newValue) }
  }
  var _ip : String {
    get { storage[\.ip] }
    set { storage.update(self, \.ip, \.ip, newValue) }
  }
  var _port : Int {
    get { storage[\.port] }
    set { storage.update(self, \.port, \.port, newValue) }
  }
  var _micGain : Int {
    get { storage[\.micGain] }
    set { storage.update(self, \.micGain, \.micGain, newValue) }
  }
  var _micGainScalar : Float {
    get { storage[\.micGainScalar] }
    set { storage.modify { $0.micGainScalar = newValue } }
  }

  enum Token: String {
    case clientHandle         = "client_handle"
    case inUse                = "in_use"
    case ip
    case port
  }

  // ------------------------------------------------------------------------------
  // MARK: - Private properties

  private struct Storage {
    var initialized = false
    var isStreaming = false
    var clientHandle: Handle = 0
    var ip = ""
    var port = 0
    var micGain = 50 {
      didSet {
        let decibels = -10 + (Float(micGain) / 100) * 20
        micGainScalar = micGain == 0 ? 0 : pow(10, decibels / 20)
      }
    }
    var micGainScalar: Float = 1.0
  }

  private let storage = ModelStorage(Storage())
  // Access non-Sendable references only through storage.withWriter.
  private var _delegate: StreamHandler?
  private let receiveSequence = ReceiveSequence()

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
    switch key {
    case "clientHandle", "ip", "port", "micGain": return false
    default: return super.automaticallyNotifiesObservers(forKey: key)
    }
  }
  
  private var _log                = LogProxy.sharedInstance.libMessage
  private let _radio              : Radio
  private var _txSampleCount      = 0

  // ------------------------------------------------------------------------------
  // MARK: - Class methods
  
  /// Parse a Mic AudioStream status message
  ///   Format:  <streamId, > <"in_use", 1|0> <"ip", ip> <"port", port>
  ///
  ///   StatusParser Protocol method, executes on the parseQ
  ///
  /// - Parameters:
  ///   - keyValues:      a KeyValuesArray
  ///   - radio:          the current Radio class
  ///   - queue:          a parse Queue for the object
  ///   - inUse:          false = "to be deleted"
  ///
  class func parseStatus(_ radio: Radio, _ properties: KeyValuesArray, _ inUse: Bool = true) {
    // get the Id
    if let id =  properties[0].key.streamId {
      // is the object in use?
      if inUse {
        // YES, does it exist?
        if radio.micAudioStreams[id] == nil {
          // NO, is it for this client?
          if !isForThisClient(properties, connectionHandle: Api.sharedInstance.connectionHandle) { return }

          // create a new object & add it to the collection
          radio.micAudioStreams[id] = MicAudioStream(radio: radio, id: id)
        }
        // pass the remaining key values for parsing (dropping the Id)
        radio.micAudioStreams[id]!.parseProperties(radio, Array(properties.dropFirst(1)) )
        
      } else {
        // does it exist?
        if radio.micAudioStreams[id] != nil {
          // YES, remove it
          radio.micAudioStreams[id] = nil
          
          LogProxy.sharedInstance.libMessage("MicAudioStream removed: id = \(id.hex)", .debug, #function, #file, #line)
          NC.post(.micAudioStreamHasBeenRemoved, object: id as Any?)
        }
      }
    }
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize an Mic Audio Stream
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///   - id:           a MicAudioStream Id
  ///
  init(radio: Radio, id: DaxMicStreamId) {
    _radio = radio
    self.id = id
    super.init()
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Instance methods

  /// Parse Mic Audio Stream key/value pairs
  ///
  ///   PropertiesParser Protocol method, executes on the parseQ
  ///
  /// - Parameter properties:       a KeyValuesArray
  ///
  func parseProperties(_ radio: Radio, _ properties: KeyValuesArray) {
    // process each key/value pair, <key=value>
    for property in properties {
      // check for unknown Keys
      guard let token = Token(rawValue: property.key) else {
        // log it and ignore the Key
        _log("MicAudioStream, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // known keys, in alphabetical order
      switch token {
        
      case .clientHandle: _clientHandle = property.value.handle ?? 0
      case .inUse:        break  // included to inhibit unknown token warnings
      case .ip:           _ip = property.value
      case .port:         _port = property.value.iValue
      }
    }
    // is the AudioStream acknowledged by the radio?
    if storage.markInitialized(\.initialized, when: { $0.ip != "" }) {

      // notify all observers
      _log("MicAudioStream, added: id = \(id.hex), ip = \(_ip)", .debug, #function, #file, #line)
      NC.post(.micAudioStreamHasBeenAdded, object: self as Any?)
    }
  }
  /// Remove this Mic Audio Stream
  ///
  /// - Parameters:
  ///   - callback:           ReplyHandler (optional)
  ///
  public func remove(callback: ReplyHandler? = nil) {
    _radio.sendCommand("stream remove " + "\(id.hex)", replyTo: callback)
    
    // notify all observers
    NC.post(.micAudioStreamWillBeRemoved, object: self as Any?)
  }

  // ------------------------------------------------------------------------------
  // MARK: - Stream methods

  /// Process the Mic Audio Stream Vita struct
  ///
  ///   VitaProcessor protocol method, executes on the streamQ
  ///      The payload of the incoming Vita struct is converted to a MicAudioStreamFrame and
  ///      passed to the Mic Audio Stream Handler, called by Radio
  ///
  /// - Parameters:
  ///   - vitaPacket:         a Vita struct
  ///
  func vitaProcessor(_ vita: Vita) {
    let received = vita.sequence
    switch receiveSequence.record(received) {
    case .delayed(let expected):
      _log("MicAudioStream, delayed frame(s) ignored: expected \(expected), received \(received)", .warning, #function, #file, #line)
      return
    case .gap(let expected, let percent):
      let lossPercent = String(format: "%04.2f", percent)
      _log("MicAudioStream, missing frame(s) skipped: expected \(expected), received \(received), loss = \(lossPercent) %", .warning, #function, #file, #line)
    case .accepted:
      break
    }

    // Pass the data frame to the Opus delegate
    delegate?.streamHandler( DaxRxAudioFrame(payload: vita.payloadData, numberOfSamples: vita.payloadSize / (4 * 2) ))
  }

}
