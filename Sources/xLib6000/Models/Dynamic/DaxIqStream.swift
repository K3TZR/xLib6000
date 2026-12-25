//
//  DaxIqStream.swift
//  xLib6000
//
//  Created by Douglas Adams on 3/9/17.
//  Copyright © 2017 Douglas Adams & Mario Illgen. All rights reserved.
//

public typealias DaxIqStreamId = StreamId

import Foundation
import Accelerate

/// DaxIqStream Class implementation
///
///      creates an DaxIqStream instance to be used by a Client to support the
///      processing of a stream of IQ data from the Radio to the client. DaxIqStream
///      objects are added / removed by the incoming TCP messages. DaxIqStream
///      objects periodically receive IQ data in a UDP stream. They are collected
///      in the daxIqStreams collection on the Radio object.
///
public final class DaxIqStream : NSObject, DynamicModelWithStream {

  // ------------------------------------------------------------------------------
  // MARK: - Public properties
  
  public let id           : DaxIqStreamId

  public var isStreaming  : Bool {
    get { storage[\.isStreaming] }
    set { storage.modify { $0.isStreaming = newValue } }
  }
  public var delegate : StreamHandler? {
    get { storage.withWriter { _delegate } }
    set { storage.withWriter { _delegate = newValue } }
  }
  @objc dynamic public var ip : String {
    get { _ip  }
    set { storage.update(self, \.ip, \.ip, newValue) }
  }
  @objc dynamic public  var rate        : Int {
    get { _rate }
    set {
      guard [24000, 48000, 96000, 192000].contains(newValue) else { return }
      storage.update(self, \.rate, \.rate, newValue) {
        _radio.sendCommand("stream set \(id.hex) daxiq_rate=\(newValue)")
      }
    }
  }
  @objc dynamic public var channel      : Int     { _channel }
  @objc dynamic public var clientHandle : Handle  { _clientHandle }
  @objc dynamic public var pan          : PanadapterStreamId { _pan }
  @objc dynamic public var isActive     : Bool    { _isActive  }
  public private(set) var rxLostPacketCount: Int {
    get { receiveSequence.lost }
    set { receiveSequence.lost = newValue }
  }

  // ------------------------------------------------------------------------------
  // MARK: - Internal properties
  
  var _channel : Int {
    get { storage[\.channel] }
    set { storage.update(self, \.channel, \.channel, newValue) }
  }
  var _clientHandle : Handle {
    get { storage[\.clientHandle] }
    set { storage.update(self, \.clientHandle, \.clientHandle, newValue) }
  }
  var _ip : String {
    get { storage[\.ip] }
    set { storage.update(self, \.ip, \.ip, newValue) }
  }
  var _pan : PanadapterStreamId {
    get { storage[\.pan] }
    set { storage.update(self, \.pan, \.pan, newValue) }
  }
  var _rate : Int {
    get { storage[\.rate] }
    set { storage.update(self, \.rate, \.rate, newValue) }
  }
  var _isActive : Bool {
    get { storage[\.isActive] }
    set { storage.update(self, \.isActive, \.isActive, newValue) }
  }
  
  enum Token: String {
    case channel              = "daxiq_channel"
    case clientHandle         = "client_handle"
    case ip
    case isActive             = "active"
    case pan
    case rate                 = "daxiq_rate"
    case type
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Private properties

  private struct Storage {
    var initialized = false
    var isStreaming = false
    var channel = 0
    var clientHandle: Handle = 0
    var ip = ""
    var isActive = false
    var pan: PanadapterStreamId = 0
    var rate = 0
  }

  private let storage = ModelStorage(Storage())
  // Access non-Sendable references only through storage.withWriter.
  private var _delegate: StreamHandler?
  private let receiveSequence = ReceiveSequence()

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
    switch key {
    case "channel", "clientHandle", "ip", "pan", "rate": return false
    case "isActive": return false
    default: return super.automaticallyNotifiesObservers(forKey: key)
    }
  }
  
  private let _log                = LogProxy.sharedInstance.libMessage
  public  let _radio              : Radio
  private var _txSampleCount      = 0
  
  // ------------------------------------------------------------------------------
  // MARK: - Class methods

  /// Parse a Stream status message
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
    // Format:  <streamId, > <"type", "dax_iq"> <"daxiq_channel", channel> <"pan", panStreamId> <"daxiq_rate", rate> <"client_handle", handle>

    // get the Id
    if let id =  properties[0].key.streamId {
      // is the object in use?
      if inUse {
        // YES, is it for this client?
        guard isForThisClient(properties, connectionHandle: Api.sharedInstance.connectionHandle) else { return }

        // does it exist?
        if radio.daxIqStreams[id] == nil {
          // create a new object & add it to the collection
          radio.daxIqStreams[id] = DaxIqStream(radio: radio, id: id)
        }
        // pass the remaining key values for parsing
        radio.daxIqStreams[id]!.parseProperties(radio, Array(properties.dropFirst(1)) )
        
      } else {
        // NO, does it exist?
        if radio.daxIqStreams[id] != nil {
          // YES, remove it
          radio.daxIqStreams[id] = nil
          
          LogProxy.sharedInstance.libMessage("DaxIqStream removed: id = \(id.hex)", .debug, #function, #file, #line)
          NC.post(.daxIqStreamHasBeenRemoved, object: id as Any?)
        }
      }
    }
  }

  // ----------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize a DaxIqStream
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///   - id:           a DaxIqStream Id
  ///
  init(radio: Radio, id: DaxIqStreamId) {
    _radio = radio
    self.id = id
    super.init()
  }

  // ------------------------------------------------------------------------------
  // MARK: - Instance methods

  /// Parse IQ Stream key/value pairs
  ///
  ///   PropertiesParser Protocol method, executes on the parseQ
  ///
  /// - Parameter properties:       a KeyValuesArray
  ///
  func parseProperties(_ radio: Radio, _ properties: KeyValuesArray) {
    // process each key/value pair, <key=value>
    for property in properties {
      
      guard let token = Token(rawValue: property.key) else {
        // unknown Key, log it and ignore the Key
        _log("DaxIqStream, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // known keys, in alphabetical order
      switch token {
        
      case .clientHandle: _clientHandle = property.value.handle ?? 0
      case .channel:      _channel = property.value.iValue
      case .ip:           _ip = property.value
      case .isActive:     _isActive = property.value.bValue
      case .pan:          _pan = property.value.streamId ?? 0
      case .rate:         _rate = property.value.iValue               
      case .type:         break  // included to inhibit unknown token warnings
      }
    }
    // is the Stream initialized?
    if storage.markInitialized(\.initialized, when: { $0.clientHandle != 0 }) {

      // notify all observers
      _log("DaxIqStream, added: id = \(id.hex), channel = \(_channel)", .debug, #function, #file, #line)
      NC.post(.daxIqStreamHasBeenAdded, object: self as Any?)
    }
  }
  /// Remove this DaxIqStream
  ///
  /// - Parameter callback:   ReplyHandler (optional)
  /// - Returns:              success / failure
  ///
  public func remove(callback: ReplyHandler? = nil) {
    _radio.sendCommand("stream remove \(id.hex)", replyTo: callback)

    // notify all observers
    NC.post(.daxIqStreamWillBeRemoved, object: self as Any?)
  }
  /// Get error ???
  ///
  /// - Parameters:
  ///   - id:                 IQ Stream Id
  ///   - callback:           ReplyHandler (optional)
  ///
  public func getError(callback: ReplyHandler? = nil) {
    _radio.sendCommand("stream get_error \(id.hex)", replyTo: callback)
  }

  // ------------------------------------------------------------------------------
  // MARK: - Stream methods

  /// Process the IqStream Vita struct
  ///
  ///   VitaProcessor Protocol method, called by Radio, executes on the streamQ
  ///      The payload of the incoming Vita struct is converted to an IqStreamFrame and
  ///      passed to the IQ Stream Handler
  ///
  /// - Parameters:
  ///   - vita:       a Vita struct
  ///
  func vitaProcessor(_ vita: Vita) {
    let received = vita.sequence
    switch receiveSequence.record(received) {
    case .delayed(let expected):
      _log("DaxIqStream, delayed frame(s) ignored: expected \(expected), received \(received)", .warning, #function, #file, #line)
      return
    case .gap(let expected, let percent):
      let lossPercent = String(format: "%04.2f", percent)
      _log("DaxIqStream, missing frame(s) skipped: expected \(expected), received \(received), loss = \(lossPercent) %", .warning, #function, #file, #line)
    case .accepted:
      break
    }

    // Pass the data frame to the Opus delegate
    delegate?.streamHandler( IqStreamFrame(payload: vita.payloadData, numberOfBytes: vita.payloadSize, daxIqChannel: channel ))
  }

}

