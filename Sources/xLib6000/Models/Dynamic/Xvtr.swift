//
//  Xvtr.swift
//  xLib6000
//
//  Created by Douglas Adams on 6/24/17.
//  Copyright © 2017 Douglas Adams. All rights reserved.
//

public typealias XvtrId = ObjectId

import Foundation

/// Xvtr Class implementation
///
///      creates an Xvtr instance to be used by a Client to support the
///      processing of an Xvtr. Xvtr objects are added, removed and updated by
///      the incoming TCP messages. They are collected in the xvtrs
///      collection on the Radio object.
///
public final class Xvtr : NSObject, DynamicModel {
  
  // ----------------------------------------------------------------------------
  // MARK: - Public properties
  
  public let id : XvtrId
  
  @objc dynamic public var ifFrequency: Hz {
    get { storage[\.ifFrequency] }
    set {
        storage.update(self, \.ifFrequency, \.ifFrequency, newValue) { xvtrCmd(.ifFrequency, newValue) }
    }
  }

  @objc dynamic public var isValid: Bool { storage[\.isValid] }
  @objc dynamic public var loError: Int {
    get { storage[\.loError] }
    set {
        storage.update(self, \.loError, \.loError, newValue) { xvtrCmd(.loError, newValue) }
    }
  }

  @objc dynamic public var name: String {
    get { storage[\.name] }
    set {
        storage.update(self, \.name, \.name, newValue) { xvtrCmd(.name, newValue) }
    }
  }

  @objc dynamic public var maxPower: Int {
    get { storage[\.maxPower] }
    set {
        storage.update(self, \.maxPower, \.maxPower, newValue) { xvtrCmd(.maxPower, newValue) }
    }
  }

  @objc dynamic public var order: Int {
    get { storage[\.order] }
    set {
        storage.update(self, \.order, \.order, newValue) { xvtrCmd(.order, newValue) }
    }
  }

  @objc dynamic public var preferred: Bool { storage[\.preferred] }
  @objc dynamic public var rfFrequency: Hz {
    get { storage[\.rfFrequency] }
    set {
        storage.update(self, \.rfFrequency, \.rfFrequency, newValue) { xvtrCmd(.rfFrequency, newValue) }
    }
  }

  @objc dynamic public var rxGain: Int {
    get { storage[\.rxGain] }
    set {
        storage.update(self, \.rxGain, \.rxGain, newValue) { xvtrCmd(.rxGain, newValue) }
    }
  }

  @objc dynamic public var rxOnly: Bool {
    get { storage[\.rxOnly] }
    set {
        storage.update(self, \.rxOnly, \.rxOnly, newValue) { xvtrCmd(.rxOnly, newValue) }
    }
  }

  @objc dynamic public var twoMeterInt: Int { storage[\.twoMeterInt] }
  
  // ----------------------------------------------------------------------------
  // MARK: - Internal properties

  enum Token : String {
    case name
    case ifFrequency        = "if_freq"
    case isValid            = "is_valid"
    case loError            = "lo_error"
    case maxPower           = "max_power"
    case order
    case preferred
    case rfFrequency        = "rf_freq"
    case rxGain             = "rx_gain"
    case rxOnly             = "rx_only"
    case twoMeterInt        = "two_meter_int"
  }

  // ----------------------------------------------------------------------------
  // MARK: - Private properties

  private let _log         = LogProxy.sharedInstance.libMessage
  private let _radio       : Radio

  // ----------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize an Xvtr
  ///
  /// - Parameters:
  ///   - radio:              the Radio instance
  ///   - id:                 an Xvtr Id
  ///
  public init(radio: Radio, id: XvtrId) {
    _radio = radio
    self.id = id
    super.init()
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Class methods

  /// Parse an Xvtr status message
  ///
  ///   StatusParser protocol method, executes on the parseQ
  ///
  /// - Parameters:
  ///   - keyValues:      a KeyValuesArray
  ///   - radio:          the current Radio class
  ///   - queue:          a parse Queue for the object
  ///   - inUse:          false = "to be deleted"
  ///
  class func parseStatus(_ radio: Radio, _ properties: KeyValuesArray, _ inUse: Bool = true ) {
    // Format:  <id, > <name, > <"rf_freq", value> <"if_freq", value> <"lo_error", value> <"max_power", value>
    //              <"rx_gain",value> <"order", value> <"rx_only", 1|0> <"is_valid", 1|0> <"preferred", 1|0>
    //              <"two_meter_int", value>
    //      OR
    // Format: <id, > <"in_use", 0>
    
    // get the id
    if let id = properties[0].key.objectId {
      // isthe Xvtr in use?
      if inUse {
        // YES, does the object exist?
        if radio.xvtrs[id] == nil {
          // NO, create a new Xvtr & add it to the Xvtrs collection
          radio.xvtrs[id] = Xvtr(radio: radio, id: id)
        }
        // pass the remaining key values to the Xvtr for parsing
        radio.xvtrs[id]!.parseProperties(radio, Array(properties.dropFirst(1)) )
        
      } else {
        // does it exist?
        if radio.xvtrs[id] != nil {
          // YES, remove it, notify all observers
          NC.post(.xvtrWillBeRemoved, object: radio.xvtrs[id] as Any?)

          radio.xvtrs[id] = nil
          
          LogProxy.sharedInstance.libMessage("Xvtr, removed: id = \(id)", .debug, #function, #file, #line)
          NC.post(.xvtrHasBeenRemoved, object: id as Any?)
        }
      }
    }
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Instance methods
  
  /// Parse Xvtr key/value pairs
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
        _log("Xvtr, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // Known keys, in alphabetical order
      switch token {

        case .name:         storage.update(self, \.name, \.name, property.value)
        case .ifFrequency:  storage.update(self, \.ifFrequency, \.ifFrequency, property.value.mhzToHz)
        case .isValid:      storage.update(self, \.isValid, \.isValid, property.value.bValue)
        case .loError:      storage.update(self, \.loError, \.loError, property.value.iValue)
        case .maxPower:     storage.update(self, \.maxPower, \.maxPower, property.value.iValue)
        case .order:        storage.update(self, \.order, \.order, property.value.iValue)
        case .preferred:    storage.update(self, \.preferred, \.preferred, property.value.bValue)
        case .rfFrequency:  storage.update(self, \.rfFrequency, \.rfFrequency, property.value.mhzToHz)
        case .rxGain:       storage.update(self, \.rxGain, \.rxGain, property.value.iValue)
        case .rxOnly:       storage.update(self, \.rxOnly, \.rxOnly, property.value.bValue)
        case .twoMeterInt:  storage.update(self, \.twoMeterInt, \.twoMeterInt, property.value.iValue)
      }
    }
    // is the waterfall initialized?
    if storage.markInitialized(\.initialized) {

      // notify all observers
      _log("Xvtr, added: id = \(id), name = \(name)", .debug, #function, #file, #line)
      NC.post(.xvtrHasBeenAdded, object: self as Any?)
    }
  }
  /// Remove this Xvtr
  ///
  /// - Parameters:
  ///   - callback:           ReplyHandler (optional)
  ///
  public func remove(callback: ReplyHandler? = nil) {
    _radio.sendCommand("xvtr remove " + "\(id)", replyTo: callback)
    
    // notify all observers
//    NC.post(.xvtrWillBeRemoved, object: self as Any?)
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Private methods
  
  /// Set an Xvtr property on the Radio
  ///
  /// - Parameters:
  ///   - token:      the parse token
  ///   - value:      the new value
  ///
  private func xvtrCmd(_ token: Token, _ value: Any) {
    _radio.sendCommand("xvtr set " + "\(id) " + token.rawValue + "=\(value)")
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Synchronized storage

  private struct Storage {
      var ifFrequency: Hz = 0
      var isValid = false
      var loError = 0
      var name = ""
      var maxPower = 0
      var order = 0
      var preferred = false
      var rfFrequency: Hz = 0
      var rxGain = 0
      var rxOnly = false
      var twoMeterInt = 0
      var initialized = false
  }

  private let storage = ModelStorage(Storage())

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
      switch key {
      case "ifFrequency", "isValid", "loError", "name":
          return false
      case "maxPower", "order", "preferred", "rfFrequency":
          return false
      case "rxGain", "rxOnly", "twoMeterInt":
          return false
      default:
          return super.automaticallyNotifiesObservers(forKey: key)
      }
  }
}
