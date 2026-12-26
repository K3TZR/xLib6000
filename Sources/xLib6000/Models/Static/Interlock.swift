//
//  Interlock.swift
//  xLib6000
//
//  Created by Douglas Adams on 8/16/17.
//  Copyright © 2017 Douglas Adams. All rights reserved.
//

import Foundation

extension Interlock : Encodable {

  enum CodingKeys : String, CodingKey {
    case _accTxEnabled
    case _accTxDelay
    case _accTxReqEnabled
    case _accTxReqPolarity
    case _rcaTxReqEnabled
    case _rcaTxReqPolarity
    case _timeout
    case _txAllowed
    case _txDelay
    case _tx1Delay
    case _tx1Enabled
    case _tx2Delay
    case _tx2Enabled
    case _tx3Delay
    case _tx3Enabled
  }
//  enum CodingKeys : String, CodingKey {
//    case _accTxEnabled     = "_accTxEnabled"
//    case _accTxDelay       = "_accTxDelay"
//    case _accTxReqEnabled  = "_accTxReqEnabled"
//    case _accTxReqPolarity = "_accTxReqPolarity"
//    case _rcaTxReqEnabled  = "_rcaTxReqEnabled"
//    case _rcaTxReqPolarity = "_rcaTxReqPolarity"
//    case _timeout          = "_timeout"
//    case _txAllowed        = "_txAllowed"
//    case _txDelay          = "_txDelay"
//    case _tx1Delay         = "_tx1Delay"
//    case _tx1Enabled       = "_tx1Enabled"
//    case _tx2Delay         = "_tx2Delay"
//    case _tx2Enabled       = "_tx2Enabled"
//    case _tx3Delay         = "_tx3Delay"
//    case _tx3Enabled       = "_tx3Enabled"
//  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(_accTxEnabled, forKey: ._accTxEnabled)
    try container.encode(_accTxDelay, forKey: ._accTxDelay)
    try container.encode(_accTxReqEnabled, forKey: ._accTxReqEnabled)
    try container.encode(_accTxReqPolarity, forKey: ._accTxReqPolarity)
    try container.encode(_rcaTxReqEnabled, forKey: ._rcaTxReqEnabled)
    try container.encode(_rcaTxReqPolarity, forKey: ._rcaTxReqPolarity)
    try container.encode(_timeout, forKey: ._timeout)
    try container.encode(_txAllowed, forKey: ._txAllowed)
    try container.encode(_txDelay, forKey: ._txDelay)
    try container.encode(_tx1Delay, forKey: ._tx1Delay)
    try container.encode(_tx1Enabled, forKey: ._tx1Enabled)
    try container.encode(_tx2Delay, forKey: ._tx2Delay)
    try container.encode(_tx2Enabled, forKey: ._tx2Enabled)
    try container.encode(_tx3Delay, forKey: ._tx3Delay)
    try container.encode(_tx3Enabled, forKey: ._tx3Enabled)
  }
}

/// Interlock Class implementation
///
///      creates an Interlock instance to be used by a Client to support the
///      processing of interlocks. Interlock objects are added, removed and
///      updated by the incoming TCP messages.
///
public final class Interlock : NSObject, StaticModel {
    
  // ----------------------------------------------------------------------------
  // MARK: - Public properties
  
  @objc dynamic public var tuneTxSuppress: Bool { storage[\.tuneTxSuppress] }

  @objc dynamic public var accTxEnabled: Bool {
    get { storage[\.accTxEnabled] }
    set {
        storage.update(self, \.accTxEnabled, \.accTxEnabled, newValue) { interlockCmd(.accTxEnabled, newValue.asTF) }
    }
  }

  @objc dynamic public var accTxDelay: Int {
    get { storage[\.accTxDelay] }
    set {
        storage.update(self, \.accTxDelay, \.accTxDelay, newValue) { interlockCmd(.accTxDelay, newValue) }
    }
  }

  @objc dynamic public var accTxReqEnabled: Bool {
    get { storage[\.accTxReqEnabled] }
    set {
        storage.update(self, \.accTxReqEnabled, \.accTxReqEnabled, newValue) { interlockCmd(.accTxReqEnabled, newValue.as1or0) }
    }
  }

  @objc dynamic public var accTxReqPolarity: Bool {
    get { storage[\.accTxReqPolarity] }
    set {
        storage.update(self, \.accTxReqPolarity, \.accTxReqPolarity, newValue) { interlockCmd(.accTxReqPolarity, newValue.as1or0) }
    }
  }

  @objc dynamic public var rcaTxReqEnabled: Bool {
    get { storage[\.rcaTxReqEnabled] }
    set {
        storage.update(self, \.rcaTxReqEnabled, \.rcaTxReqEnabled, newValue) { interlockCmd(.rcaTxReqEnabled, newValue.asTF) }
    }
  }

  @objc dynamic public var rcaTxReqPolarity: Bool {
    get { storage[\.rcaTxReqPolarity] }
    set {
        storage.update(self, \.rcaTxReqPolarity, \.rcaTxReqPolarity, newValue) { interlockCmd(.rcaTxReqPolarity, newValue.asTF) }
    }
  }

  @objc dynamic public var timeout: Int {
    get { storage[\.timeout] }
    set {
        storage.update(self, \.timeout, \.timeout, newValue) { interlockCmd(.timeout, newValue) }
    }
  }

  @objc dynamic public var txDelay: Int {
    get { storage[\.txDelay] }
    set {
        storage.update(self, \.txDelay, \.txDelay, newValue) { interlockCmd(.txDelay, newValue) }
    }
  }

  @objc dynamic public var tx1Enabled: Bool {
    get { storage[\.tx1Enabled] }
    set {
        storage.update(self, \.tx1Enabled, \.tx1Enabled, newValue) { interlockCmd(.tx1Enabled, newValue.asTF) }
    }
  }

  @objc dynamic public var tx1Delay: Int {
    get { storage[\.tx1Delay] }
    set {
        storage.update(self, \.tx1Delay, \.tx1Delay, newValue) { interlockCmd(.tx1Delay, newValue) }
    }
  }

  @objc dynamic public var tx2Enabled: Bool {
    get { storage[\.tx2Enabled] }
    set {
        storage.update(self, \.tx2Enabled, \.tx2Enabled, newValue) { interlockCmd(.tx2Enabled, newValue.asTF) }
    }
  }

  @objc dynamic public var tx2Delay: Int {
    get { storage[\.tx2Delay] }
    set {
        storage.update(self, \.tx2Delay, \.tx2Delay, newValue) { interlockCmd(.tx2Delay, newValue) }
    }
  }

  @objc dynamic public var tx3Enabled: Bool {
    get { storage[\.tx3Enabled] }
    set {
        storage.update(self, \.tx3Enabled, \.tx3Enabled, newValue) { interlockCmd(.tx3Enabled, newValue.asTF) }
    }
  }

  @objc dynamic public var tx3Delay: Int {
    get { storage[\.tx3Delay] }
    set {
        storage.update(self, \.tx3Delay, \.tx3Delay, newValue) { interlockCmd(.tx3Delay, newValue) }
    }
  }

  @objc dynamic public var amplifier      : String  { _amplifier }
  @objc dynamic public var reason         : String  { _reason }
  @objc dynamic public var source         : String  { _source }
  @objc dynamic public var state          : String  { _state }
  @objc dynamic public var txAllowed      : Bool    { _txAllowed }
  @objc dynamic public var txClientHandle : Handle    { _txClientHandle }

  // ----------------------------------------------------------------------------
  // MARK: - Internal properties
  
  var _accTxEnabled: Bool {
      get { storage[\.accTxEnabled] }
      set { storage.update(self, \.accTxEnabled, \.accTxEnabled, newValue) }
  }
  var _accTxDelay: Int {
      get { storage[\.accTxDelay] }
      set { storage.update(self, \.accTxDelay, \.accTxDelay, newValue) }
  }
  var _accTxReqEnabled: Bool {
      get { storage[\.accTxReqEnabled] }
      set { storage.update(self, \.accTxReqEnabled, \.accTxReqEnabled, newValue) }
  }
  var _accTxReqPolarity: Bool {
      get { storage[\.accTxReqPolarity] }
      set { storage.update(self, \.accTxReqPolarity, \.accTxReqPolarity, newValue) }
  }
  var _amplifier: String {
      get { storage[\.amplifier] }
      set { storage.update(self, \.amplifier, \.amplifier, newValue) }
  }
  var _rcaTxReqEnabled: Bool {
      get { storage[\.rcaTxReqEnabled] }
      set { storage.update(self, \.rcaTxReqEnabled, \.rcaTxReqEnabled, newValue) }
  }
  var _rcaTxReqPolarity: Bool {
      get { storage[\.rcaTxReqPolarity] }
      set { storage.update(self, \.rcaTxReqPolarity, \.rcaTxReqPolarity, newValue) }
  }
  var _reason: String {
      get { storage[\.reason] }
      set { storage.update(self, \.reason, \.reason, newValue) }
  }
  var _source: String {
      get { storage[\.source] }
      set { storage.update(self, \.source, \.source, newValue) }
  }
  var _state: String {
      get { storage[\.state] }
      set { storage.update(self, \.state, \.state, newValue) }
  }
  var _timeout: Int {
      get { storage[\.timeout] }
      set { storage.update(self, \.timeout, \.timeout, newValue) }
  }
  var _txAllowed: Bool {
      get { storage[\.txAllowed] }
      set { storage.update(self, \.txAllowed, \.txAllowed, newValue) }
  }
  var _txClientHandle: Handle {
      get { storage[\.txClientHandle] }
      set { storage.update(self, \.txClientHandle, \.txClientHandle, newValue) }
  }
  var _txDelay: Int {
      get { storage[\.txDelay] }
      set { storage.update(self, \.txDelay, \.txDelay, newValue) }
  }
  var _tx1Delay: Int {
      get { storage[\.tx1Delay] }
      set { storage.update(self, \.tx1Delay, \.tx1Delay, newValue) }
  }
  var _tx1Enabled: Bool {
      get { storage[\.tx1Enabled] }
      set { storage.update(self, \.tx1Enabled, \.tx1Enabled, newValue) }
  }
  var _tx2Delay: Int {
      get { storage[\.tx2Delay] }
      set { storage.update(self, \.tx2Delay, \.tx2Delay, newValue) }
  }
  var _tx2Enabled: Bool {
      get { storage[\.tx2Enabled] }
      set { storage.update(self, \.tx2Enabled, \.tx2Enabled, newValue) }
  }
  var _tx3Delay: Int {
      get { storage[\.tx3Delay] }
      set { storage.update(self, \.tx3Delay, \.tx3Delay, newValue) }
  }
  var _tx3Enabled: Bool {
      get { storage[\.tx3Enabled] }
      set { storage.update(self, \.tx3Enabled, \.tx3Enabled, newValue) }
  }
  
  enum Token: String {
    case tuneTxSuppress = "tune_tx_suppress"
    case accTxEnabled       = "acc_tx_enabled"
    case accTxDelay         = "acc_tx_delay"
    case accTxReqEnabled    = "acc_txreq_enable"
    case accTxReqPolarity   = "acc_txreq_polarity"
    case amplifier
    case rcaTxReqEnabled    = "rca_txreq_enable"
    case rcaTxReqPolarity   = "rca_txreq_polarity"
    case reason
    case source
    case state
    case timeout
    case txAllowed          = "tx_allowed"
    case txClientHandle     = "tx_client_handle"
    case txDelay            = "tx_delay"
    case tx1Enabled         = "tx1_enabled"
    case tx1Delay           = "tx1_delay"
    case tx2Enabled         = "tx2_enabled"
    case tx2Delay           = "tx2_delay"
    case tx3Enabled         = "tx3_enabled"
    case tx3Delay           = "tx3_delay"
  }
  enum State: String {
    case receive            = "RECEIVE"
    case ready              = "READY"
    case notReady           = "NOT_READY"
    case pttRequested       = "PTT_REQUESTED"
    case transmitting       = "TRANSMITTING"
    case txFault            = "TX_FAULT"
    case timeout            = "TIMEOUT"
    case stuckInput         = "STUCK_INPUT"
    case unKeyRequested     = "UNKEY_REQUESTED"
  }
  enum PttSource: String {
    case software           = "SW"
    case mic                = "MIC"
    case acc                = "ACC"
    case rca                = "RCA"
  }
  enum Reasons: String {
    case rcaTxRequest       = "RCA_TXREQ"
    case accTxRequest       = "ACC_TXREQ"
    case badMode            = "BAD_MODE"
    case tooFar             = "TOO_FAR"
    case outOfBand          = "OUT_OF_BAND"
    case paRange            = "PA_RANGE"
    case clientTxInhibit    = "CLIENT_TX_INHIBIT"
    case xvtrRxOnly         = "XVTR_RX_OLY"
  }

  // ----------------------------------------------------------------------------
  // MARK: - Private properties
  
  private let _radio        : Radio
  private let _log          = LogProxy.sharedInstance.libMessage

  // ------------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize Interlock
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///
  public init(radio: Radio) {
    _radio = radio
    super.init()
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Instance methods

  /// Parse an Interlock status message
  ///   Format: <"timeout", value> <"acc_txreq_enable", 1|0> <"rca_txreq_enable", 1|0> <"acc_txreq_polarity", 1|0> <"rca_txreq_polarity", 1|0>
  ///              <"tx1_enabled", 1|0> <"tx1_delay", value> <"tx2_enabled", 1|0> <"tx2_delay", value> <"tx3_enabled", 1|0> <"tx3_delay", value>
  ///              <"acc_tx_enabled", 1|0> <"acc_tx_delay", value> <"tx_delay", value>
  ///           OR
  ///   Format: <"state", value> <"tx_allowed", 1|0>
  ///
  ///   PropertiesParser protocol method, executes on the parseQ
  ///
  /// - Parameter properties:       a KeyValuesArray
  ///
  func parseProperties(_ radio: Radio, _ properties: KeyValuesArray) {
    // is it a Band Setting?
    if properties[0].key == "band" {
      // YES, drop the "band", parse in BandSetting model
      BandSetting.parseStatus(radio, Array(properties.dropFirst()))
    
    } else {
      // NO, process each key/value pair, <key=value>
      for property in properties {        
        // Check for Unknown Keys
        guard let token = Token(rawValue: property.key)  else {
          // log it and ignore the Key
          _log("Interlock, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
          continue
        }
        // Known tokens, in alphabetical order
        switch token {
          
        case .tuneTxSuppress: storage.update(self, \.tuneTxSuppress, \.tuneTxSuppress, property.value.bValue)
        case .accTxEnabled:     _accTxEnabled = property.value.bValue
        case .accTxDelay:       _accTxDelay = property.value.iValue
        case .accTxReqEnabled:  _accTxReqEnabled = property.value.bValue
        case .accTxReqPolarity: _accTxReqPolarity = property.value.bValue
        case .amplifier:        _amplifier = property.value
        case .rcaTxReqEnabled:  _rcaTxReqEnabled = property.value.bValue
        case .rcaTxReqPolarity: _rcaTxReqPolarity = property.value.bValue
        case .reason:           _reason = property.value
        case .source:           _source = property.value
        case .state:            _state = property.value
        // determine if a Mox change is needed
        _radio.interlockStateChange(_state)
        case .timeout:          _timeout = property.value.iValue
        case .txAllowed:        _txAllowed = property.value.bValue
        case .txClientHandle:   _txClientHandle = property.value.handle ?? 0
        case .txDelay:          _txDelay = property.value.iValue
        case .tx1Delay:         _tx1Delay = property.value.iValue
        case .tx1Enabled:       _tx1Enabled = property.value.bValue
        case .tx2Delay:         _tx2Delay = property.value.iValue
        case .tx2Enabled:       _tx2Enabled = property.value.bValue
        case .tx3Delay:         _tx3Delay = property.value.iValue
        case .tx3Enabled:       _tx3Enabled = property.value.bValue           
        }
      }
    }
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Public methods
  
  /// Export model properties as a JSON String
  /// - Throws:       encoding errors
  /// - Returns:      a JSON encoded String
  ///
  public func export() throws -> String {
    // encode the JSON (may fail & throw)
    let encoder = JSONEncoder()
    encoder.outputFormatting = .prettyPrinted
    return String(data: try encoder.encode(self), encoding: .utf8)!
  }
  /// Restore model properties from a JSON String
  /// - Parameter json:   a JSON encoded String
  /// - Throws:           decoding errors
  ///
  public func restore(from json: String) throws {
    // properties to be restored
    struct Values : Codable {
      var _accTxEnabled      : Bool
      var _accTxDelay        : Int
      var _accTxReqEnabled   : Bool
      var _accTxReqPolarity  : Bool
      var _rcaTxReqEnabled   : Bool
      var _rcaTxReqPolarity  : Bool
      var _timeout           : Int
      var _txAllowed         : Bool
      var _txDelay           : Int
      var _tx1Delay          : Int
      var _tx1Enabled        : Bool
      var _tx2Delay          : Int
      var _tx2Enabled        : Bool
      var _tx3Delay          : Int
      var _tx3Enabled        : Bool
    }
    let values = try JSONDecoder().decode(Values.self, from: Data(json.utf8))

    // Restore this instance even if the active radio changed during decoding.
    self._accTxEnabled = values._accTxEnabled
    self._accTxDelay = values._accTxDelay
    self._accTxReqEnabled = values._accTxReqEnabled
    self._accTxReqPolarity = values._accTxReqPolarity
    self._rcaTxReqEnabled = values._rcaTxReqEnabled
    self._rcaTxReqPolarity = values._rcaTxReqPolarity
    self._timeout = values._timeout
    self._txAllowed = values._txAllowed
    self._txDelay = values._txDelay
    self._tx1Delay = values._tx1Delay
    self._tx1Enabled = values._tx1Enabled
    self._tx2Delay = values._tx2Delay
    self._tx2Enabled = values._tx2Enabled
    self._tx3Delay = values._tx3Delay
    self._tx3Enabled = values._tx3Enabled
  }

  // ----------------------------------------------------------------------------
  // MARK: - Private methods

  /// Send a command to Set a Interlock property
  ///
  /// - Parameters:
  ///   - token:      the parse token
  ///   - value:      the new value
  ///
  private func interlockCmd(_ token: Token, _ value: Any) {
    _radio.sendCommand("interlock " + token.rawValue + "=\(value)")
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Synchronized storage

  private struct Storage {
      var tuneTxSuppress = false
      var accTxEnabled = false
      var accTxDelay = 0
      var accTxReqEnabled = false
      var accTxReqPolarity = false
      var amplifier = ""
      var rcaTxReqEnabled = false
      var rcaTxReqPolarity = false
      var reason = ""
      var source = ""
      var state = ""
      var timeout = 0
      var txAllowed = false
      var txClientHandle: Handle = 0
      var txDelay = 0
      var tx1Delay = 0
      var tx1Enabled = false
      var tx2Delay = 0
      var tx2Enabled = false
      var tx3Delay = 0
      var tx3Enabled = false
  }

  private let storage = ModelStorage(Storage())

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
      switch key {
      case "tuneTxSuppress": return false
      case "accTxEnabled", "accTxDelay", "accTxReqEnabled", "accTxReqPolarity":
          return false
      case "amplifier", "rcaTxReqEnabled", "rcaTxReqPolarity", "reason":
          return false
      case "source", "state", "timeout", "txAllowed":
          return false
      case "txClientHandle", "txDelay", "tx1Delay", "tx1Enabled":
          return false
      case "tx2Delay", "tx2Enabled", "tx3Delay", "tx3Enabled":
          return false
      default:
          return super.automaticallyNotifiesObservers(forKey: key)
      }
  }
}
