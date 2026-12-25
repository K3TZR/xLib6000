//
//  DaxMicAudioStream.swift
//  xLib6000
//
//  Created by Mario Illgen on 27.03.17.
//  Copyright © 2017 Douglas Adams & Mario Illgen. All rights reserved.
//

public typealias DaxMicStreamId = StreamId

import Foundation

/// DaxMicAudioStream Class implementation
///
///      creates a DaxMicAudioStream instance to be used by a Client to support the
///      processing of a stream of Mic Audio from the Radio to the client. DaxMicAudioStream
///      objects are added / removed by the incoming TCP messages. DaxMicAudioStream
///      objects periodically receive Mic Audio in a UDP stream. They are collected
///      in the daxMicAudioStreams collection on the Radio object.
///
public final class DaxMicAudioStream    : NSObject, DynamicModelWithStream {
  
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
  @objc dynamic public var clientHandle : Handle {
    get { _clientHandle  }
    set { storage.update(self, \.clientHandle, \.clientHandle, newValue) }
  }
  @objc dynamic public var ip : String {
    get { _ip  }
    set { storage.update(self, \.ip, \.ip, newValue) }
  }
  @objc dynamic public var micGain      : Int {
    get { _micGain }
    set { _micGain = min(100, max(0, newValue)) }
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
  var _micGain : Int {
    get { storage[\.micGain] }
    set { storage.update(self, \.micGain, \.micGain, newValue) }
  }
  var _micGainScalar : Float {
    get { storage[\.micGainScalar] }
    set { storage.modify { $0.micGainScalar = newValue } }
  }
  
  enum Token: String {
    case clientHandle           = "client_handle"
    case ip
    case type
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Private properties

  private struct Storage {
    var initialized = false
    var isStreaming = false
    var clientHandle: Handle = 0
    var ip = ""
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
    case "clientHandle", "ip", "micGain": return false
    default: return super.automaticallyNotifiesObservers(forKey: key)
    }
  }

  private let _log              = LogProxy.sharedInstance.libMessage
  private let _radio            : Radio

  // ------------------------------------------------------------------------------
  // MARK: - Class methods
  
  /// Parse a DAX Mic AudioStream status message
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
    // Format:  <streamId, > <"type", "dax_mic"> <"client_handle", handle> <"ip", ipAddress>
    
    // get the Id
    if let id =  properties[0].key.streamId {
      // is the object in use?
      if inUse {
        // YES, is it for this client?
        guard isForThisClient(properties, connectionHandle: Api.sharedInstance.connectionHandle) else { return }
        
        // does it exist?
        if radio.daxMicAudioStreams[id] == nil {
          // NO, create a new object & add it to the collection
          radio.daxMicAudioStreams[id] = DaxMicAudioStream(radio: radio, id: id)
        }
        // pass the remaining key values for parsing
        radio.daxMicAudioStreams[id]!.parseProperties(radio, Array(properties.dropFirst(1)) )
      
      } else {
        // NO, does it exist?
        if radio.daxMicAudioStreams[id] != nil {
          // YES, remove it
          radio.daxMicAudioStreams[id] = nil
          
          LogProxy.sharedInstance.libMessage("DaxMicAudioStream removed: id = \(id.hex)", .debug, #function, #file, #line)
          NC.post(.daxMicAudioStreamHasBeenRemoved, object: id as Any?)
        }
      }
    }
  }

  // ----------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize a DaxMicAudioStream
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///   - id:           a DaxMicAudioStream Id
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
      // check for unknown keys
      guard let token = Token(rawValue: property.key) else {
        // unknown Key, log it and ignore the Key
        _log("DaxMicAudioStream, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // known keys, in alphabetical order
      switch token {

        case .clientHandle: _clientHandle = property.value.handle ?? 0
        case .ip:           _ip = property.value
        case .type:         break  // included to inhibit unknown token warnings
      }
    }
    // is the AudioStream acknowledged by the radio?
    if storage.markInitialized(\.initialized, when: { $0.clientHandle != 0 }) {

      // notify all observers
      _log("DaxMicAudioStream, added: id = \(id.hex), handle = \(clientHandle.hex)", .debug, #function, #file, #line)
      NC.post(.daxMicAudioStreamHasBeenAdded, object: self as Any?)
    }
  }
  /// Remove this DaxMicAudioStream
  ///
  /// - Parameter callback:   ReplyHandler (optional)
  /// - Returns:              success / failure
  ///
  public func remove(callback: ReplyHandler? = nil) {
    _radio.sendCommand("stream remove \(id.hex)", replyTo: callback)

    // notify all observers
    NC.post(.daxMicAudioStreamWillBeRemoved, object: self as Any?)
  }

  // ------------------------------------------------------------------------------
  // MARK: - Stream methods

  /// Process the Mic Audio Stream Vita struct
  ///
  ///   VitaProcessor protocol method, called by Radio, executes on the streamQ
  ///      The payload of the incoming Vita struct is converted to a MicAudioStreamFrame and
  ///      passed to the Mic Audio Stream Handler
  ///
  /// - Parameters:
  ///   - vitaPacket:         a Vita struct
  ///
  func vitaProcessor(_ vita: Vita) {
    let received = vita.sequence
    switch receiveSequence.record(received) {
    case .delayed(let expected):
      _log("DaxMicAudioStream delayed frame(s) ignored: expected \(expected), received \(received)", .warning, #function, #file, #line)
      return
    case .gap(let expected, let percent):
      let lossPercent = String(format: "%04.2f", percent)
      _log("DaxMicAudioStream missing frame(s) skipped: expected \(expected), received \(received), loss = \(lossPercent) %", .warning, #function, #file, #line)
    case .accepted:
      break
    }

    if vita.classCode == .daxReducedBw {
      delegate?.streamHandler( DaxRxReducedAudioFrame(payload: vita.payloadData, numberOfSamples: vita.payloadSize / 2 ))

    } else {
      delegate?.streamHandler( DaxRxAudioFrame(payload: vita.payloadData, numberOfSamples: vita.payloadSize / (4 * 2) ))
    }
  }

}
