//
//  AudioStream.swift
//  xLib6000
//
//  Created by Douglas Adams on 2/24/17.
//  Copyright © 2017 Douglas Adams & Mario Illgen. All rights reserved.
//

import Foundation

public typealias AudioStreamId = StreamId

/// AudioStream Class implementation
///
///       creates an AudioStream instance to be used by a Client to support the
///       processing of a stream of Audio from the Radio to the client. AudioStream
///       objects are added / removed by the incoming TCP messages. AudioStream
///       objects periodically receive Audio in a UDP stream.
///

public final class AudioStream : NSObject, DynamicModelWithStream {
  
  // ------------------------------------------------------------------------------
  // MARK: - Public properties
  
  public let id           : AudioStreamId
  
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
  @objc dynamic public var daxChannel: Int {
    get { _daxChannel }
    set { storage.update(self, \.daxChannel, \.daxChannel, newValue) { _slice = _radio.findSlice(using: _daxChannel) } }
  }
  @objc dynamic public var daxClients: Int {
    get { _daxClients  }
    set { storage.update(self, \.daxClients, \.daxClients, newValue) }
  }
  @objc dynamic public var ip: String {
    get { _ip }
    set { storage.update(self, \.ip, \.ip, newValue) }
  }
  @objc dynamic public var port: Int {
    get { _port  }
    set { storage.update(self, \.port, \.port, newValue) }
  }
  @objc dynamic public var rxGain: Int {
    get { _rxGain  }
    set { storage.update(self, \.rxGain, \.rxGain, newValue) { if _slice != nil && !Api.sharedInstance.testerModeEnabled { audioStreamCmd( "gain", newValue) } } }
  }
  @objc dynamic public var slice: xLib6000.Slice? {
    get { _slice }
    set { _slice = newValue }
  }
  public private(set) var rxLostPacketCount: Int {
    get { receiveSequence.lost }
    set { receiveSequence.lost = newValue }
  }
    
  // ------------------------------------------------------------------------------
  // MARK: - Internal properties
    
  var _clientHandle : Handle {
    get { storage[\.clientHandle] }
    set { storage.update(self, \.clientHandle, \.clientHandle, newValue) }
  }
  var _daxChannel : Int {
    get { storage[\.daxChannel] }
    set { storage.update(self, \.daxChannel, \.daxChannel, newValue) }
  }
  var _daxClients : Int {
    get { storage[\.daxClients] }
    set { storage.update(self, \.daxClients, \.daxClients, newValue) }
  }
  var _ip : String {
    get { storage[\.ip] }
    set { storage.update(self, \.ip, \.ip, newValue) }
  }
  var _port : Int {
    get { storage[\.port] }
    set { storage.update(self, \.port, \.port, newValue) }
  }
  var _rxGain : Int {
    get { storage[\.rxGain] }
    set { storage.update(self, \.rxGain, \.rxGain, newValue) }
  }
  var _slice : xLib6000.Slice? {
    get { storage.withWriter { associatedSlice } }
    set {
      storage.withWriter {
          guard associatedSlice != newValue else { return }
          willChangeValue(for: \.slice)
          associatedSlice = newValue
          didChangeValue(for: \.slice)
      }
    }
  }
  
  internal enum Token: String {
    case clientHandle = "client_handle"
    case daxChannel   = "dax"
    case daxClients   = "dax_clients"
    case inUse        = "in_use"
    case ip
    case port
    case slice
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Private properties

  private struct Storage {
    var initialized = false
    var isStreaming = false
    var clientHandle: Handle = 0
    var daxChannel = 0
    var daxClients = 0
    var ip = ""
    var port = 0
    var rxGain = 50
  }

  private let storage = ModelStorage(Storage())
  // Access non-Sendable references only through storage.withWriter.
  private var _delegate: StreamHandler?
  private var associatedSlice: xLib6000.Slice?
  private let receiveSequence = ReceiveSequence()

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
    switch key {
    case "clientHandle", "daxChannel", "daxClients", "ip", "port": return false
    case "rxGain", "slice": return false
    default: return super.automaticallyNotifiesObservers(forKey: key)
    }
  }
  
  private let _log                = LogProxy.sharedInstance.libMessage
  private let _radio              : Radio
  private var _txSampleCount      = 0

  // ------------------------------------------------------------------------------
  // MARK: - Class methods

  /// Parse an AudioStream status message
  ///   Format:  <streamId, > <"dax", channel> <"in_use", 1|0> <"slice", number> <"ip", ip> <"port", port>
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
    if let id = properties[0].key.streamId {
      // is the object in use?
      if inUse {
        // YES, does it exist?
        if radio.audioStreams[id] == nil {
          // NO, is it for this client?
          if !isForThisClient(properties, connectionHandle: Api.sharedInstance.connectionHandle) { return }

          // create a new object & add it to the collection
          radio.audioStreams[id] = AudioStream(radio: radio, id: id)
        }
        // pass the remaining key values for parsing
        radio.audioStreams[id]!.parseProperties(radio, Array(properties.dropFirst(1)) )
        
      } else {
        // does it exist?
        if radio.audioStreams[id] != nil {
          // YES, remove it
          radio.audioStreams[id] = nil
          
          LogProxy.sharedInstance.libMessage("AudioStream removed: id = \(id.hex)", .debug, #function, #file, #line)
          NC.post(.audioStreamHasBeenRemoved, object: id as Any?)
        }
      }
    }
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize an AudioStream
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///   - id:           an AudioStream Id
  ///
  init(radio: Radio, id: AudioStreamId) {
    _radio = radio
    self.id = id
    super.init()
  }

  // ------------------------------------------------------------------------------
  // MARK: - Instance methods
  
  /// Parse Audio Stream key/value pairs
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
        _log("AudioStream, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // known keys, in alphabetical order
      switch token {
        
      case .clientHandle: _clientHandle = property.value.handle ?? 0
      case .daxChannel:   _daxChannel = property.value.iValue
      case .daxClients:   _daxClients = property.value .iValue
      case .inUse:        break   // included to inhibit unknown token warnings
      case .ip:           _ip = property.value
      case .port:         _port = property.value.iValue
      case .slice:
        if let sliceId = property.value.objectId { _slice = _radio.slices[sliceId] }
        let gain = _rxGain
        _rxGain = 0
        rxGain = gain
      }
    }    
    // if this is not yet initialized and inUse becomes true
    if storage.markInitialized(\.initialized, when: { $0.ip != "" }) {

      // notify all observers
      _log("AudioStream, added: id = \(id.hex), channel = \(_daxChannel)", .debug, #function, #file, #line)
      NC.post(.audioStreamHasBeenAdded, object: self as Any?)
    }
  }
  /// Remove this Audio Stream
  ///
  /// - Parameters:
  ///   - callback:           ReplyHandler (optional)
  ///
  public func remove(callback: ReplyHandler? = nil) {
    _radio.sendCommand("stream remove " + "\(id.hex)", replyTo: callback)
    
    // notify all observers
    NC.post(.audioStreamWillBeRemoved, object: self as Any?)
  }

  // ------------------------------------------------------------------------------
  // MARK: - Stream methods
  
  /// Process the AudioStream Vita struct
  ///
  ///   VitaProcessor Protocol method, executes on the streamQ
  ///      The payload of the incoming Vita struct is converted to an AudioStreamFrame and
  ///      passed to the Audio Stream Handler, called by Radio
  ///
  /// - Parameters:
  ///   - vita:       a Vita struct
  ///
  func vitaProcessor(_ vita: Vita) {
    let received = vita.sequence
    switch receiveSequence.record(received) {
    case .delayed(let expected):
      _log("AudioStream, delayed frame(s) ignored: expected \(expected), received \(received)", .warning, #function, #file, #line)
      return
    case .gap(let expected, let percent):
      let lossPercent = String(format: "%04.2f", percent)
      _log("AudioStream, missing frame(s) skipped: expected \(expected), received \(received), loss = \(lossPercent) %", .warning, #function, #file, #line)
    case .accepted:
      break
    }

    // Pass the data frame to the Opus delegate
    delegate?.streamHandler( DaxRxAudioFrame(payload: vita.payloadData, numberOfSamples: vita.payloadSize / (4 * 2), daxChannel: daxChannel ))
  }

  // ----------------------------------------------------------------------------
  // MARK: - Private methods

  /// Set an Audio Stream property on the Radio
  ///
  /// - Parameters:
  ///   - token:      the parse token
  ///   - value:      the new value
  ///
  private func audioStreamCmd(_ token: String, _ value: Any) {
    guard let slice = _slice else { return }
    _radio.sendCommand("audio stream " + "\(id.hex) slice \(slice.id) " + token + " \(value)")
  }

}
