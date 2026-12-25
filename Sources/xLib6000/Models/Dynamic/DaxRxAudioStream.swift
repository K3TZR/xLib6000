//
//  DaxRxAudioStream.swift
//  xLib6000
//
//  Created by Douglas Adams on 2/24/17.
//  Copyright © 2017 Douglas Adams & Mario Illgen. All rights reserved.
//

import Foundation

public typealias DaxRxStreamId = StreamId

/// DaxRxAudioStream Class implementation
///
///      creates a DaxRxAudioStream instance to be used by a Client to support the
///      processing of a stream of Audio from the Radio to the client. DaxRxAudioStream
///      objects are added / removed by the incoming TCP messages. DaxRxAudioStream
///      objects periodically receive Audio in a UDP stream. They are collected
///      in the daxRxAudioStreams collection on the Radio object.
///
public final class DaxRxAudioStream : NSObject, DynamicModelWithStream {
  
  // ------------------------------------------------------------------------------
  // MARK: - Public properties
  
  public let id           : DaxRxStreamId

  public var isStreaming  : Bool {
    get { storage[\.isStreaming] }
    set { storage.modify { $0.isStreaming = newValue } }
  }
  public var delegate : StreamHandler? {
    get { storage.withWriter { _delegate } }
    set { storage.withWriter { _delegate = newValue } }
  }
  @objc dynamic public var rxGain       : Int {
    get { _rxGain  }
    set {
      storage.update(self, \.rxGain, \.rxGain, newValue) {
        if !Api.sharedInstance.testerModeEnabled { audioStreamCmd("gain", newValue) }
      }
    }
  }
  @objc dynamic public var clientHandle : Handle {
    get { _clientHandle  }
    set { storage.update(self, \.clientHandle, \.clientHandle, newValue) }
  }
  @objc dynamic public var daxChannel   : Int {
    get { _daxChannel }
    set {
      storage.update(self, \.daxChannel, \.daxChannel, newValue) {
        slice = _radio.findSlice(using: newValue)
      }
    }
  }
  @objc dynamic public var ip : String {
    get { _ip  }
    set { storage.update(self, \.ip, \.ip, newValue) }
  }
  @objc dynamic public var slice : xLib6000.Slice? {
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
  var _ip : String {
    get { storage[\.ip] }
    set { storage.update(self, \.ip, \.ip, newValue) }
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
  
  enum Token: String {
    case clientHandle         = "client_handle"
    case daxChannel           = "dax_channel"
    case ip
    case slice
    case type
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Private properties

  private struct Storage {
    var initialized = false
    var isStreaming = false
    var clientHandle: Handle = 0
    var daxChannel = 0
    var ip = ""
    var rxGain = 50
  }

  private let storage = ModelStorage(Storage())
  // Access non-Sendable references only through storage.withWriter.
  private var _delegate: StreamHandler?
  private var associatedSlice: xLib6000.Slice?
  private let receiveSequence = ReceiveSequence()

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
    switch key {
    case "clientHandle", "daxChannel", "ip", "rxGain", "slice": return false
    default: return super.automaticallyNotifiesObservers(forKey: key)
    }
  }

  private let _log                = LogProxy.sharedInstance.libMessage
  private let _radio              : Radio

  // ------------------------------------------------------------------------------
  // MARK: - Class methods

  /// Parse an AudioStream status message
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
    // Format:  <streamId, > <"type", "dax_rx"> <"dax_channel", channel> <"slice", sliceLetter>  <"client_handle", handle> <"ip", ipAddress
    
    // get the Id
    if let id =  properties[0].key.streamId {
      // is the object in use?
      if inUse {
        // is it for this client?
        guard isForThisClient(properties, connectionHandle: Api.sharedInstance.connectionHandle) else { return }

        // YES, does it exist?
        if radio.daxRxAudioStreams[id] == nil {
          // NO, create a new object & add it to the collection
          radio.daxRxAudioStreams[id] = DaxRxAudioStream(radio: radio, id: id)
        }
        // pass the remaining key values for parsing
        radio.daxRxAudioStreams[id]!.parseProperties(radio, Array(properties.dropFirst(1)) )
        
      } else {
        // NO, does it exist?
        if radio.daxRxAudioStreams[id] != nil {
          // YES, remove it
          radio.daxRxAudioStreams[id] = nil
          
          LogProxy.sharedInstance.libMessage("DaxRxAudioStream removed: id = \(id.hex)", .debug, #function, #file, #line)
          NC.post(.daxRxAudioStreamHasBeenRemoved, object: id as Any?)
        }
      }
    }
  }

  // ------------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize a DaxRxAudioStream
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///   - id:           a DaxRxAudioStream Id
  ///
  init(radio: Radio, id: DaxRxStreamId) {
    self._radio = radio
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
      // check for unknown keys
      guard let token = Token(rawValue: property.key) else {
        // log it and ignore the Key
        _log("DaxRxAudioStream, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // known keys, in alphabetical order
      switch token {
        
      case .clientHandle: _clientHandle = property.value.handle ?? 0
      case .daxChannel:   _daxChannel = property.value.iValue
      case .ip:           _ip = property.value
      case .type:         break  // included to inhibit unknown token warnings
      case .slice:
        // do we have a good reference to the GUI Client?
        if let handle = _radio.findHandle(for: _radio.boundClientId) {
          // YES,
          let slice = _radio.findSlice(letter: property.value, guiClientHandle: handle)
          _slice = slice
          let gain = _rxGain
          _rxGain = 0
          rxGain = gain
        } else {
          // NO, clear the Slice reference and carry on
          _slice = nil
          continue
        }
      }
    }    
    // if this is not yet initialized and inUse becomes true
    if storage.markInitialized(\.initialized, when: { $0.clientHandle != 0 }) {

      // notify all observers
      _log("DaxRxAudioStream, added: id = \(id.hex), handle = \(clientHandle.hex)", .debug, #function, #file, #line)
      NC.post(.daxRxAudioStreamHasBeenAdded, object: self as Any?)
    }
  }
  /// Remove this DaxRxAudioStream
  ///
  /// - Parameter callback:   ReplyHandler (optional)
  /// - Returns:              success / failure
  ///
  public func remove(callback: ReplyHandler? = nil) {
    _radio.sendCommand("stream remove \(id.hex)", replyTo: callback)
    
    // notify all observers
    NC.post(.daxRxAudioStreamWillBeRemoved, object: self as Any?)
  }

  // ------------------------------------------------------------------------------
  // MARK: - Stream methods
  
  /// Process the DaxAudioStream Vita struct
  ///
  ///   VitaProcessor Protocol method, called by Radio, executes on the streamQ
  ///      The payload of the incoming Vita struct is converted to a Frame and
  ///      passed to the  Stream Handler
  ///
  /// - Parameters:
  ///   - vita:       a Vita struct
  ///
  func vitaProcessor(_ vita: Vita) {
    let received = vita.sequence
    switch receiveSequence.record(received) {
    case .delayed(let expected):
      _log("DaxRxAudioStream, delayed frame(s) ignored: expected \(expected), received \(received)", .warning, #function, #file, #line)
      return
    case .gap(let expected, let percent):
      let lossPercent = String(format: "%04.2f", percent)
      _log("DaxRxAudioStream, missing frame(s) skipped: expected \(expected), received \(received), loss = \(lossPercent) %", .warning, #function, #file, #line)
    case .accepted:
      break
    }

    if vita.classCode == .daxReducedBw {
      delegate?.streamHandler( DaxRxReducedAudioFrame(payload: vita.payloadData, numberOfSamples: vita.payloadSize / 2, daxChannel: daxChannel) )

    } else {
      delegate?.streamHandler( DaxRxAudioFrame(payload: vita.payloadData, numberOfSamples: vita.payloadSize / (4 * 2), daxChannel: daxChannel) )
    }
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Private methods

  /// Send a command to Set an Audio Stream property
  ///
  /// - Parameters:
  ///   - token:      the parse token
  ///   - value:      the new value
  ///
  private func audioStreamCmd(_ token: String, _ value: Any) {
    guard let slice = _slice else { return }
    _radio.sendCommand("audio stream \(id.hex) slice \(slice.id) " + token + " \(value)")
  }

}

/// Struct containing DaxRxAudioStream data
///
public struct DaxRxAudioFrame {
  
  // ----------------------------------------------------------------------------
  // MARK: - Public properties
  
  public var numberOfSamples  : Int
  public var daxChannel       : Int
  public var leftAudio        = [Float]()
  public var rightAudio       = [Float]()                     

  // ----------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize a DaxRxAudioFrame
  ///
  /// - Parameters:
  ///   - payload:            pointer to the Vita packet payload
  ///   - numberOfSamples:    number of Samples in the payload
  ///
  public init(payload: [UInt8], numberOfSamples: Int, daxChannel: Int = -1) {
    
    self.numberOfSamples = numberOfSamples
    self.daxChannel = daxChannel

    // allocate the samples arrays
    self.leftAudio = [Float](repeating: 0, count: numberOfSamples)
    self.rightAudio = [Float](repeating: 0, count: numberOfSamples)

    payload.withUnsafeBytes { (payloadPtr) in
      // 32-bit Float stereo samples
      // get a pointer to the data in the payload
      let wordsPtr = payloadPtr.bindMemory(to: UInt32.self)
      
      // allocate temporary data arrays
      var dataLeft = [UInt32](repeating: 0, count: numberOfSamples)
      var dataRight = [UInt32](repeating: 0, count: numberOfSamples)
      
      // Swap the byte ordering of the samples & place it in the dataFrame left and right samples
      for i in 0..<numberOfSamples {
        dataLeft[i] = CFSwapInt32BigToHost(wordsPtr[2*i])
        dataRight[i] = CFSwapInt32BigToHost(wordsPtr[(2*i) + 1])
      }
      // copy the data as is -- it is already floating point
      memcpy(&leftAudio, &dataLeft, numberOfSamples * 4)
      memcpy(&rightAudio, &dataRight, numberOfSamples * 4)
    }
  }
}

/// Struct containing DaxRxAudioStream data (reduced BW)
///
public struct DaxRxReducedAudioFrame {
  
  // ----------------------------------------------------------------------------
  // MARK: - Public properties
  
  public var numberOfSamples  : Int
  public var daxChannel       : Int
  public var leftAudio        = [Float]()
  public var rightAudio       = [Float]()                     

  // ----------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize a DaxRxReducedAudioFrame
  ///
  /// - Parameters:
  ///   - payload:            pointer to the Vita packet payload
  ///   - numberOfSamples:    number of Samples in the payload
  ///
  public init(payload: [UInt8], numberOfSamples: Int, daxChannel: Int = -1) {
    let oneOverMax: Float = 1.0 / Float(Int16.max)

    self.numberOfSamples = numberOfSamples
    self.daxChannel = daxChannel
    
    // allocate the samples arrays
    self.leftAudio = [Float](repeating: 0, count: numberOfSamples)
    self.rightAudio = [Float](repeating: 0, count: numberOfSamples)
        
    payload.withUnsafeBytes { (payloadPtr) in
      // Int16 Mono Samples
      // get a pointer to the data in the payload
      let wordsPtr = payloadPtr.bindMemory(to: Int16.self)
      
      // allocate temporary data arrays
      var dataLeft = [Float](repeating: 0, count: numberOfSamples)
      var dataRight = [Float](repeating: 0, count: numberOfSamples)
      
      // Swap the byte ordering of the samples & place it in the dataFrame left and right samples
      for i in 0..<numberOfSamples {        
        let uIntVal = CFSwapInt16BigToHost(UInt16(bitPattern: wordsPtr[i]))
        let intVal = Int16(bitPattern: uIntVal)
        
        let floatVal = Float(intVal) * oneOverMax
        
        dataLeft[i] = floatVal
        dataRight[i] = floatVal
      }
      // copy the data as is -- it is already floating point
      memcpy(&leftAudio, &dataLeft, numberOfSamples * 4)
      memcpy(&rightAudio, &dataRight, numberOfSamples * 4)
    }
  }
}


