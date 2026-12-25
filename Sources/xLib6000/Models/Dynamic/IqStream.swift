//
//  IqStream.swift
//  xLib6000
//
//  Created by Douglas Adams on 3/9/17.
//  Copyright © 2017 Douglas Adams & Mario Illgen. All rights reserved.
//

import Foundation
import Accelerate

/// IqStream Class implementation
///
///       creates an IqStream instance to be used by a Client to support the
///       processing of a stream of IQ data from the Radio to the client. IqStream
///       objects are added / removed by the incoming TCP messages. IqStream
///       objects periodically receive IQ data in a UDP stream.
///

public final class IqStream : NSObject, DynamicModelWithStream {  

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
  @objc dynamic public var rate: Int {
    get { _rate }
    set {
      guard [24000, 48000, 96000, 192000].contains(newValue) else { return }
      storage.update(self, \.rate, \.rate, newValue) {
        iqCmd(.rate, newValue)
      }
    }
  }
  
  @objc dynamic public var available    : Int     { _available }
  @objc dynamic public var capacity     : Int     { _capacity }
  @objc dynamic public var clientHandle : Handle  { _clientHandle }
  @objc dynamic public var daxIqChannel : Int     { _daxIqChannel }
  @objc dynamic public var ip           : String  { _ip }
  @objc dynamic public var port         : Int     { _port  }
  @objc dynamic public var pan          : PanadapterStreamId { _pan }
  @objc dynamic public var streaming    : Bool    { _streaming  }
  public private(set) var rxLostPacketCount: Int {
    get { receiveSequence.lost }
    set { receiveSequence.lost = newValue }
  }

  // ------------------------------------------------------------------------------
  // MARK: - Internal properties
  
  var _available : Int {
    get { storage[\.available] }
    set { storage.update(self, \.available, \.available, newValue) }
  }
  var _capacity : Int {
    get { storage[\.capacity] }
    set { storage.update(self, \.capacity, \.capacity, newValue) }
  }
  var _clientHandle : Handle {
    get { storage[\.clientHandle] }
    set { storage.update(self, \.clientHandle, \.clientHandle, newValue) }
  }
  var _daxIqChannel : Int {
    get { storage[\.daxIqChannel] }
    set { storage.update(self, \.daxIqChannel, \.daxIqChannel, newValue) }
  }
  var _ip : String {
    get { storage[\.ip] }
    set { storage.update(self, \.ip, \.ip, newValue) }
  }
  var _pan : PanadapterStreamId {
    get { storage[\.pan] }
    set { storage.update(self, \.pan, \.pan, newValue) }
  }
  var _port : Int {
    get { storage[\.port] }
    set { storage.update(self, \.port, \.port, newValue) }
  }
  var _rate : Int {
    get { storage[\.rate] }
    set { storage.update(self, \.rate, \.rate, newValue) }
  }
  var _streaming : Bool {
    get { storage[\.streaming] }
    set { storage.update(self, \.streaming, \.streaming, newValue) }
  }
  
  enum Token: String {
    case available
    case capacity
    case clientHandle         = "client_handle"
    case daxIqChannel         = "daxiq"
    case daxIqRate            = "daxiq_rate"
    case inUse                = "in_use"
    case ip
    case pan
    case port
    case rate
    case streaming
  }

  // ------------------------------------------------------------------------------
  // MARK: - Private properties

  private struct Storage {
    var initialized = false
    var isStreaming = false
    var available = 0
    var capacity = 0
    var clientHandle: Handle = 0
    var daxIqChannel = 0
    var inUse = false
    var ip = ""
    var pan: PanadapterStreamId = 0
    var port = 0
    var rate = 0
    var streaming = false
  }

  private let storage = ModelStorage(Storage())
  // Access non-Sendable references only through storage.withWriter.
  private var _delegate: StreamHandler?
  private let receiveSequence = ReceiveSequence()

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
    switch key {
    case "available", "capacity", "clientHandle", "daxIqChannel", "ip": return false
    case "pan", "port", "rate", "streaming": return false
    default: return super.automaticallyNotifiesObservers(forKey: key)
    }
  }
  
  private let _log                = LogProxy.sharedInstance.libMessage
  private let _radio              : Radio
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
    
    // get the Id
    if let id =  properties[0].key.streamId {
      // is the object in use?
      if inUse {
        // YES, does it exist?
        if radio.iqStreams[id] == nil {

          // create a new object & add it to the collection
          radio.iqStreams[id] = IqStream(radio: radio, id: id)
        }
        // pass the remaining key values for parsing
        radio.iqStreams[id]!.parseProperties(radio, Array(properties.dropFirst(1)) )
        
      } else {
        // does it exist?
        if radio.iqStreams[id] != nil {
          // YES, remove it
          radio.iqStreams[id] = nil
          
          LogProxy.sharedInstance.libMessage("IqStream removed: id = \(id.hex)", .debug, #function, #file, #line)
          NC.post(.iqStreamHasBeenRemoved, object: id as Any?)
        }
      }
    }
  }

  // ----------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize an IQ Stream
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///   - id:           an IqStream Id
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
      // check for unknown Keys
      guard let token = Token(rawValue: property.key) else {
        // log it and ignore the Key
        _log("IqStream, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // known keys, in alphabetical order
      switch token {
        
      case .available:    _available = property.value.iValue
      case .capacity:     _capacity = property.value.iValue
      case .clientHandle: _clientHandle = property.value.handle ?? 0
      case .daxIqChannel: _daxIqChannel = property.value.iValue
      case .daxIqRate:    _rate = property.value.iValue
      case .inUse:        break   // included to inhibit unknown token warnings
      case .ip:           _ip = property.value
      case .pan:          _pan = property.value.streamId ?? 0
      case .port:         _port = property.value.iValue
      case .rate:         _rate = property.value.iValue
      case .streaming:    _streaming = property.value.bValue          
      }
    }
    // is the Stream initialized?
    if storage.markInitialized(\.initialized, when: { $0.ip != "" }) {
      
      _pan = _radio.findPanadapterId(using: _daxIqChannel) ?? 0

      // notify all observers
      _log("IqStream, added: id = \(id.hex), channel = \(_daxIqChannel)", .debug, #function, #file, #line)
      NC.post(.iqStreamHasBeenAdded, object: self as Any?)
    }
  }
  /// Remove this IQ Stream
  ///
  /// - Parameters:
  ///   - callback:           ReplyHandler (optional)
  ///
  public func remove(callback: ReplyHandler? = nil) {

    _radio.sendCommand("stream remove " + "\(id.hex)", replyTo: callback)
    
    // notify all observers
    NC.post(.iqStreamWillBeRemoved, object: self as Any?)
  }

  // ------------------------------------------------------------------------------
  // MARK: - Stream methods

  /// Process the IqStream Vita struct
  ///
  ///   VitaProcessor Protocol method, executes on the streamQ
  ///      The payload of the incoming Vita struct is converted to an IqStreamFrame and
  ///      passed to the IQ Stream Handler, called by Radio
  ///
  /// - Parameters:
  ///   - vita:       a Vita struct
  ///
  func vitaProcessor(_ vita: Vita) {
    let received = vita.sequence
    switch receiveSequence.record(received) {
    case .delayed(let expected):
      _log("IqStream, delayed frame(s) ignored: expected \(expected), received \(received)", .warning, #function, #file, #line)
      return
    case .gap(let expected, let percent):
      let lossPercent = String(format: "%04.2f", percent)
      _log("IqStream, missing frame(s) skipped: expected \(expected), received \(received), loss = \(lossPercent) %", .warning, #function, #file, #line)
    case .accepted:
      break
    }

    // Pass the data frame to the Opus delegate
    delegate?.streamHandler( IqStreamFrame(payload: vita.payloadData, numberOfBytes: vita.payloadSize, daxIqChannel: daxIqChannel ))
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Private methods

  /// Set an IQ Stream property on the Radio
  ///
  /// - Parameters:
  ///   - token:      the parse token
  ///   - value:      the new value
  ///
  private func iqCmd(_ token: Token, _ value: Any) {
    _radio.sendCommand("dax iq " + "\(_daxIqChannel) " + token.rawValue + "=\(value)")
  }

}

/// Struct containing IQ Stream data
///
///   populated by the IQ Stream vitaHandler
///
public struct IqStreamFrame {
  
  // ----------------------------------------------------------------------------
  // MARK: - Public properties
  
  public var daxIqChannel                   = -1
  public private(set) var numberOfSamples   = 0
  public var realSamples                    = [Float]()
  public var imagSamples                    = [Float]()
  
  // ----------------------------------------------------------------------------
  // MARK: - Private properties
  
    private var _kOneOverZeroDBfs  : Float = 1.0 / pow(2.0, 15.0)

  // ----------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize an IqStreamFrame
  ///
  /// - Parameters:
  ///   - payload:        pointer to a Vita packet payload
  ///   - numberOfBytes:  number of bytes in the payload
  ///
  public init(payload: [UInt8], numberOfBytes: Int, daxIqChannel: Int) {
    
    // 4 byte each for left and right sample (4 * 2)
    numberOfSamples = numberOfBytes / (4 * 2)
    self.daxIqChannel = daxIqChannel

    // allocate the samples arrays
    realSamples = [Float](repeating: 0, count: numberOfSamples)
    imagSamples = [Float](repeating: 0, count: numberOfSamples)
    
    payload.withUnsafeBytes { (payloadPtr) in            
      // get a pointer to the data in the payload
      let wordsPtr = payloadPtr.bindMemory(to: Float32.self)
      
      // allocate temporary data arrays
      var dataLeft = [Float32](repeating: 0, count: numberOfSamples)
      var dataRight = [Float32](repeating: 0, count: numberOfSamples)
      
      // FIXME: is there a better way
      // de-interleave the data
      for i in 0..<numberOfSamples {
        dataLeft[i] = wordsPtr[2*i]
        dataRight[i] = wordsPtr[(2*i) + 1]
      }
      // copy & normalize the data
      vDSP_vsmul(&dataLeft, 1, &_kOneOverZeroDBfs, &realSamples, 1, vDSP_Length(numberOfSamples))
      vDSP_vsmul(&dataRight, 1, &_kOneOverZeroDBfs, &imagSamples, 1, vDSP_Length(numberOfSamples))
    }
  }
}

