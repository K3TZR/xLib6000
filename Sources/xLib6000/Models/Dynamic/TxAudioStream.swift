//
//  TxAudioStream.swift
//  xLib6000
//
//  Created by Mario Illgen on 27.03.17.
//  Copyright © 2017 Douglas Adams & Mario Illgen. All rights reserved.
//

public typealias TxStreamId = StreamId

import Foundation

/// TxAudioStream Class implementation
///
///      creates a TxAudioStream instance to be used by a Client to support the
///      processing of a stream of Audio from the client to the Radio. TxAudioStream
///      objects are added / removed by the incoming TCP messages. TxAudioStream
///      objects periodically send Tx Audio in a UDP stream.
///
public final class TxAudioStream : NSObject, DynamicModel {
  
  // ------------------------------------------------------------------------------
  // MARK: - Public properties
  
  public let id : TxStreamId
  
  public var isStreaming : Bool {
    get { storage[\.isStreaming] }
    set { storage.modify { $0.isStreaming = newValue } }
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
  @objc dynamic public var transmit: Bool {
    get { _transmit  }
    set { storage.update(self, \.transmit, \.transmit, newValue) { txAudioCmd( newValue.as1or0) } }
  }
  @objc dynamic public var txGain: Int {
    get { _txGain }
    set { _txGain = newValue }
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
  var _transmit : Bool {
    get { storage[\.transmit] }
    set { storage.update(self, \.transmit, \.transmit, newValue) }
  }
  var _txGain : Int {
    get { storage[\.txGain] }
    set { storage.update(self, \.txGain, \.txGain, newValue) }
  }
  var _txGainScalar : Float {
    get { storage[\.txGainScalar] }
    set { storage.modify { $0.txGainScalar = newValue } }
  }
  
  enum Token: String {
    case clientHandle   = "client_handle"
    case daxTx          = "dax_tx"
    case inUse          = "in_use"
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
    var transmit = false
    var txGain = 50 {
      didSet {
        let decibels = -10 + (Float(txGain) / 100) * 20
        txGainScalar = txGain == 0 ? 0 : pow(10, decibels / 20)
      }
    }
    var txGainScalar: Float = 1.0
  }

  private let storage = ModelStorage(Storage())
  private let transmitLock = NSRecursiveLock()

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
    switch key {
    case "clientHandle", "ip", "port", "transmit", "txGain": return false
    default: return super.automaticallyNotifiesObservers(forKey: key)
    }
  }
  
  private var _api                          = Api.sharedInstance
  private var _log                          = LogProxy.sharedInstance.libMessage
  private let _radio                        : Radio
  private var _txSequenceNumber             = 0
  
  // ------------------------------------------------------------------------------
  // MARK: - Class methods
  
  /// Parse a TxAudioStream status message
  ///   format: <TxAudioStreamId> <key=value> <key=value> ...<key=value>
  ///
  ///   StatusParser protocol method, executes on the parseQ
  ///
  /// - Parameters:
  ///   - properties:     a KeyValuesArray
  ///   - radio:          the current Radio class
  ///   - queue:          a parse Queue for the object
  ///   - inUse:          false = "to be deleted"
  ///
  class func parseStatus(_ radio: Radio, _ properties: KeyValuesArray, _ inUse: Bool = true) {
    // Format:  <streamId, > <"dax_tx", channel> <"in_use", 1|0> <"ip", ip> <"port", port>
    
    // get the Id
    if let id =  properties[0].key.streamId {
      // is the object in use?
      if inUse {
        // YES, does it exist?
        if radio.txAudioStreams[id] == nil {
          // NO, is it for this client?
          if !isForThisClient(properties, connectionHandle: Api.sharedInstance.connectionHandle) { return }
          
          // create a new object & add it to the collection
          radio.txAudioStreams[id] = TxAudioStream(radio: radio, id: id)
        }
        // pass the remaining key values for parsing
        radio.txAudioStreams[id]!.parseProperties(radio, Array(properties.dropFirst(1)) )
        
      } else {
        // NOTE: This code will never be called
        //    TxAudioStream does not send status on removal
        
        // does the object exist?
        if radio.txAudioStreams[id] != nil {
          // YES, remove it
          radio.txAudioStreams[id] = nil
          
          // notify all observers
          LogProxy.sharedInstance.libMessage("TxAudioStream removed: id = \(id.hex)", .debug, #function, #file, #line)
          NC.post(.txAudioStreamHasBeenRemoved, object: id as Any?)
        }
      }
    }
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize an TX Audio Stream
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///   - id:           a TxAudioStream Id
  ///
  init(radio: Radio, id: TxStreamId) {
    _radio = radio
    self.id = id
    super.init()
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Instance methods
  
  /// Parse TX Audio Stream key/value pairs
  ///
  ///   PropertiesParser protocol method, executes on the parseQ
  ///
  /// - Parameter properties:       a KeyValuesArray
  ///
  func parseProperties(_ radio: Radio, _ properties: KeyValuesArray) {
    // process each key/value pair, <key=value>
    for property in properties {
      // check for unknown Keys
      guard let token = Token(rawValue: property.key) else {
        // log it and ignore the Key
        _log("TxAudioStream, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // known keys, in alphabetical order
      switch token {
      
      case .clientHandle: _clientHandle = property.value.handle ?? 0
      case .daxTx:        _transmit = property.value.bValue
      case .inUse:        break   // included to inhibit unknown token warnings
      case .ip:           _ip = property.value
      case .port:         _port = property.value.iValue               
      }
    }
    // is the AudioStream acknowledged by the radio?
    if storage.markInitialized(\.initialized, when: { $0.ip != "" }) {
      
      // notify all observers
      _log("TxAudioStream, added: id = \(id.hex), handle = \(_clientHandle.hex)", .debug, #function, #file, #line)
      NC.post(.txAudioStreamHasBeenAdded, object: self as Any?)
    }
  }
  /// Remove this Tx Audio Stream
  ///
  /// - Parameters:
  ///   - callback:           ReplyHandler (optional)
  ///
  public func remove(callback: ReplyHandler? = nil) {
    _radio.sendCommand("stream remove \(id.hex)", replyTo: callback)
    
    NC.post(.txAudioStreamWillBeRemoved, object: self as Any?)
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Stream methods
  
  private var _vita: Vita?
  /// Send Tx Audio to the Radio
  ///
  /// - Parameters:
  ///   - left:                   array of left samples
  ///   - right:                  array of right samples
  ///   - samples:                number of samples
  /// - Returns:                  success
  ///
  public func sendTXAudio(left: [Float], right: [Float], samples: Int) -> Bool {
    transmitLock.lock()
    defer { transmitLock.unlock() }
    let gainScalar = _txGainScalar
    // skip this if we are not the DAX TX Client
    guard _transmit else { return false }
    
    // get a TxAudio Vita
    if _vita == nil { _vita = Vita(type: .txAudio, streamId: id) }
    
    let kMaxSamplesToSend = 128     // maximum packet samples (per channel)
    let kNumberOfChannels = 2       // 2 channels
    
    // create new array for payload (interleaved L/R samples)
    var floatArray = [Float](repeating: 0, count: kMaxSamplesToSend * kNumberOfChannels)
    
    var samplesSent = 0
    while samplesSent < samples {
      // how many samples this iteration? (kMaxSamplesToSend or remainder if < kMaxSamplesToSend)
      let samplesToSend = min(kMaxSamplesToSend, samples - samplesSent)
      let numFloatsToSend = samplesToSend * kNumberOfChannels
      
      // interleave the payload & scale with tx gain
      for i in 0..<samplesToSend {                                         // TODO: use Accelerate
        floatArray[2 * i] = left[i + samplesSent] * gainScalar
        floatArray[(2 * i) + 1] = left[i + samplesSent] * gainScalar
      }
      
      floatArray.withUnsafeMutableBytes{ bytePtr in
        let uint32Ptr = bytePtr.bindMemory(to: UInt32.self)
        
        // swap endianess of the samples
        for i in 0..<numFloatsToSend {
          uint32Ptr[i] = CFSwapInt32HostToBig(uint32Ptr[i])
        }
      }
      _vita!.payloadData = floatArray.withUnsafeBytes { Array($0) }
      
      // set the length of the packet
      _vita!.payloadSize = numFloatsToSend * MemoryLayout<UInt32>.size            // 32-Bit L/R samples
      _vita!.packetSize = _vita!.payloadSize + MemoryLayout<VitaHeader>.size      // payload size + header size
      
      // set the sequence number
      _vita!.sequence = _txSequenceNumber
      
      // encode the Vita class as data and send to radio
      if let data = Vita.encodeAsData(_vita!) { _radio.sendVita(data) }
      
      // increment the sequence number (mod 16)
      _txSequenceNumber = (_txSequenceNumber + 1) % 16
      
      // adjust the samples sent
      samplesSent += samplesToSend
    }
    return true
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Private methods
  
  /// Send a command to Set a TxAudioStream property
  ///
  /// - Parameters:
  ///   - id:         the TxAudio Stream Id
  ///   - value:      the new value
  ///
  private func txAudioCmd(_ value: Any) {
    _radio.sendCommand("dax " + "tx" + " \(value)")
  }

}

