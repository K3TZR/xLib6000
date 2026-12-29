//
//  BandSetting.swift
//  xLib6000
//
//  Created by Douglas Adams on 4/6/19.
//  Copyright © 2019 Douglas Adams. All rights reserved.
//

import Foundation

public typealias BandId = ObjectId

/// BandSetting Class implementation
///
///      creates a BandSetting instance to be used by a Client to support the
///      processing of the band settings. BandSetting objects are added, removed and
///      updated by the incoming TCP messages. They are collected in the bandSettings
///      collection on the Radio object.
///
public final class BandSetting  : NSObject, DynamicModel {
  
  // ------------------------------------------------------------------------------
  // MARK: - Public properties
  
  public let id : BandId
  
  @objc dynamic public var tuneTxSuppress: Bool { storage[\.tuneTxSuppress] }

  @objc dynamic public var accTxEnabled: Bool {
    get { storage[\.accTxEnabled] }
    set {
        storage.update(self, \.accTxEnabled, \.accTxEnabled, newValue) { interlockSet(.accTxEnabled, newValue.as1or0) }
    }
  }

  @objc dynamic public var accTxReqEnabled: Bool {
    get { storage[\.accTxReqEnabled] }
    set {
        storage.update(self, \.accTxReqEnabled, \.accTxReqEnabled, newValue) { interlockSet(.accTxReqEnabled, newValue.as1or0) }
    }
  }

  @objc dynamic public var bandName: String {
    get { storage[\.bandName] }
    set {
        storage.update(self, \.bandName, \.bandName, newValue)
    }
  }

  @objc dynamic public var hwAlcEnabled: Bool {
    get { storage[\.hwAlcEnabled] }
    set {
        storage.update(self, \.hwAlcEnabled, \.hwAlcEnabled, newValue) { transmitSet(.hwAlcEnabled, newValue.as1or0) }
    }
  }

  @objc dynamic public var inhibit: Bool {
    get { storage[\.inhibit] }
    set {
        storage.update(self, \.inhibit, \.inhibit, newValue) { transmitSet(.inhibit, newValue.as1or0) }
    }
  }

  @objc dynamic public var rcaTxReqEnabled: Bool {
    get { storage[\.rcaTxReqEnabled] }
    set {
        storage.update(self, \.rcaTxReqEnabled, \.rcaTxReqEnabled, newValue) { interlockSet(.rcaTxReqEnabled, newValue.as1or0) }
    }
  }

  @objc dynamic public var rfPower: Int {
    get { storage[\.rfPower] }
    set {
        storage.update(self, \.rfPower, \.rfPower, newValue) { transmitSet(.rfPower, newValue) }
    }
  }

  @objc dynamic public var tunePower: Int {
    get { storage[\.tunePower] }
    set {
        storage.update(self, \.tunePower, \.tunePower, newValue) { transmitSet(.tunePower, newValue) }
    }
  }

  @objc dynamic public var tx1Enabled: Bool {
    get { storage[\.tx1Enabled] }
    set {
        storage.update(self, \.tx1Enabled, \.tx1Enabled, newValue) { interlockSet(.tx1Enabled, newValue.as1or0) }
    }
  }

  @objc dynamic public var tx2Enabled: Bool {
    get { storage[\.tx2Enabled] }
    set {
        storage.update(self, \.tx2Enabled, \.tx2Enabled, newValue) { interlockSet(.tx2Enabled, newValue.as1or0) }
    }
  }

  @objc dynamic public var tx3Enabled: Bool {
    get { storage[\.tx3Enabled] }
    set {
        storage.update(self, \.tx3Enabled, \.tx3Enabled, newValue) { interlockSet(.tx3Enabled, newValue.as1or0) }
    }
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Internal properties
  
  var _bandName: String {
      get { storage[\.bandName] }
      set { storage.update(self, \.bandName, \.bandName, newValue) }
  }
  
  enum Token : String {
    case tuneTxSuppress = "tune_tx_suppress"
    case accTxEnabled             = "acc_tx_enabled"
    case accTxReqEnabled          = "acc_txreq_enable"
    case bandName                 = "band_name"
    case hwAlcEnabled             = "hwalc_enabled"
    case inhibit
    case rcaTxReqEnabled          = "rca_txreq_enable"
    case rfPower                  = "rfpower"
    case tunePower                = "tunepower"
    case tx1Enabled               = "tx1_enabled"
    case tx2Enabled               = "tx2_enabled"
    case tx3Enabled               = "tx3_enabled"
  }

  // ----------------------------------------------------------------------------
  // MARK: - Private properties
  
  private let _api                          = Api.sharedInstance
  private let _log                          = LogProxy.sharedInstance.libMessage
  private let _radio                        : Radio

  // ------------------------------------------------------------------------------
  // MARK: - Protocol class methods
  
  /// Parse a BandSetting status message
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
    // Format:  <band, > <bandId, > <"band_name", name> <"rfpower", power> <"tunepower", tunepower> <"hwalc_enabled", 0/1> <"inhinit", 0/1>
    //              OR
    //          <band, > <bandId, > <"band_name", name> <"acc_txreq_enabled", 0/1> <"rca_txreq_enabled", 0/1> <"acc_tx_enabled", 0/1> <"tx1_enabled", 0/1> <"tx2_enabled", 0/1> <"tx3_enabled", 0/1>
    //              OR
    //          <band, > <bandId, > <"removed", >
    
    // get the Id
    if let id = properties[0].key.objectId {
      // is the object in use?
      if inUse {
        let model = radio.bandSettings[id] ?? radio.bandSettings.insertIfAbsent(BandSetting(radio: radio, id: id), forKey: id)
        model.parseProperties(radio, Array(properties.dropFirst(1)) )
      
      } else {
        // does it exist?
        if let model = radio.bandSettings[id] {
          // YES, remove it, notify observers
          NC.post(.bandSettingWillBeRemoved, object: model)
          
          guard radio.bandSettings.remove(model, forKey: id) else { return }
          
          LogProxy.sharedInstance.libMessage("BandSetting removed: id = \(id)", .debug, #function, #file, #line)
          NC.post(.bandSettingHasBeenRemoved, object: id as Any?)
        }
      }
    }
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize a BandSetting
  ///
  /// - Parameters:
  ///   - id:                 an Band Id
  ///   - queue:              Concurrent queue
  ///
  public init(radio: Radio, id: BandId) {
    _radio = radio
    self.id = id    
    super.init()
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Protocol instance methods
  
  /// Parse BandSetting key/value pairs
  ///
  ///   PropertiesParser Protocol method, , executes on the parseQ
  ///
  /// - Parameter properties:       a KeyValuesArray
  ///
  func parseProperties(_ radio: Radio, _ properties: KeyValuesArray) {
    // process each key/value pair, <key=value>
    for property in properties {
      // check for unknown Keys
      guard let token = Token(rawValue: property.key) else {
        // log it and ignore the Key
        _log("BandSetting, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // Known keys, in alphabetical order
      switch token {

        case .tuneTxSuppress: storage.update(self, \.tuneTxSuppress, \.tuneTxSuppress, property.value.bValue)
        case .accTxEnabled:     storage.update(self, \.accTxEnabled, \.accTxEnabled, property.value.bValue)
        case .accTxReqEnabled:  storage.update(self, \.accTxReqEnabled, \.accTxReqEnabled, property.value.bValue)
        case .bandName:         _bandName = property.value
        case .hwAlcEnabled:     storage.update(self, \.hwAlcEnabled, \.hwAlcEnabled, property.value.bValue)
        case .inhibit:          storage.update(self, \.inhibit, \.inhibit, property.value.bValue)
        case .rcaTxReqEnabled:  storage.update(self, \.rcaTxReqEnabled, \.rcaTxReqEnabled, property.value.bValue)
        case .rfPower:          storage.update(self, \.rfPower, \.rfPower, property.value.iValue)
        case .tunePower:        storage.update(self, \.tunePower, \.tunePower, property.value.iValue)
        case .tx1Enabled:       storage.update(self, \.tx1Enabled, \.tx1Enabled, property.value.bValue)
        case .tx2Enabled:       storage.update(self, \.tx2Enabled, \.tx2Enabled, property.value.bValue)
        case .tx3Enabled:       storage.update(self, \.tx3Enabled, \.tx3Enabled, property.value.bValue)
      }
    }
    // is the BandSetting initialized?
    if storage.markInitialized(\.initialized) {

      // notify all observers
      _log("BandSetting, added: id = \(id), bandName = \(_bandName)", .debug, #function, #file, #line)
      NC.post(.bandSettingHasBeenAdded, object: self as Any?)
    }
  }
  /// Remove this BandSetting record
  ///
  /// - Parameter callback:   ReplyHandler (optional)
  ///
  public func remove(callback: ReplyHandler? = nil) {
    
    // TODO: test this
    
    // tell the Radio to remove a Stream
    _radio.sendCommand("transmit band remove " + "\(id)", replyTo: callback)
    
    // notify all observers
//    NC.post(.bandSettingWillBeRemoved, object: self as Any?)
  }
  
  // ----------------------------------------------------------------------------
  // Mark: - Private methods
  
  /// Set a Transmit property on the Radio
  ///
  /// - Parameters:
  ///   - token:      the parse token
  ///   - value:      the new value
  ///
  private func transmitSet(_ token: Token, _ value: Any) {
    _radio.sendCommand("transmit bandset \(id) " + token.rawValue + "=\(value)")
  }
  /// Set a nInterlock property on the Radio
  ///
  /// - Parameters:
  ///   - token:      the parse token
  ///   - value:      the new value
  ///
  private func interlockSet(_ token: Token, _ value: Any) {    
    _radio.sendCommand("interlock bandset \(id) " + token.rawValue + "=\(value)")
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Synchronized storage

  private struct Storage {
      var tuneTxSuppress = false
      var accTxEnabled = false
      var accTxReqEnabled = false
      var bandName = ""
      var hwAlcEnabled = false
      var inhibit = false
      var rcaTxReqEnabled = false
      var rfPower = 0
      var tunePower = 0
      var tx1Enabled = false
      var tx2Enabled = false
      var tx3Enabled = false
      var initialized = false
  }

  private let storage = ModelStorage(Storage())

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
      switch key {
      case "tuneTxSuppress": return false
      case "accTxEnabled", "accTxReqEnabled", "bandName", "hwAlcEnabled":
          return false
      case "inhibit", "rcaTxReqEnabled", "rfPower", "tunePower":
          return false
      case "tx1Enabled", "tx2Enabled", "tx3Enabled":
          return false
      default:
          return super.automaticallyNotifiesObservers(forKey: key)
      }
  }
}
