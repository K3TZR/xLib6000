//
//  Equalizer.swift
//  xLib6000
//
//  Created by Douglas Adams on 5/31/15.
//  Copyright (c) 2015 Douglas Adams, K3TZR
//

import Foundation

public typealias EqualizerId = String

/// Equalizer Class implementation
///
///      creates an Equalizer instance to be used by a Client to support the
///      rendering of an Equalizer. Equalizer objects are added, removed and
///      updated by the incoming TCP messages. They are collected in the equalizers
///      collection on the Radio object.
///
///      Note: ignores the non-"sc" version of Equalizer messages
///            The "sc" version is the standard for API Version 1.4 and greater
///

public final class Equalizer : NSObject, DynamicModel {
  
  // ----------------------------------------------------------------------------
  // MARK: - Public properties
  
  public let id             : EqualizerId

  @objc dynamic public var eqEnabled: Bool {
    get { storage[\.eqEnabled] }
    set {
        storage.update(self, \.eqEnabled, \.eqEnabled, newValue) { eqCmd(.enabled, newValue.as1or0) }
    }
  }

  @objc dynamic public var level63Hz: Int {
    get { storage[\.level63Hz] }
    set {
        storage.update(self, \.level63Hz, \.level63Hz, newValue) { eqCmd("63Hz", newValue) }
    }
  }

  @objc dynamic public var level125Hz: Int {
    get { storage[\.level125Hz] }
    set {
        storage.update(self, \.level125Hz, \.level125Hz, newValue) { eqCmd("125Hz", newValue) }
    }
  }

  @objc dynamic public var level250Hz: Int {
    get { storage[\.level250Hz] }
    set {
        storage.update(self, \.level250Hz, \.level250Hz, newValue) { eqCmd("250Hz", newValue) }
    }
  }

  @objc dynamic public var level500Hz: Int {
    get { storage[\.level500Hz] }
    set {
        storage.update(self, \.level500Hz, \.level500Hz, newValue) { eqCmd("500Hz", newValue) }
    }
  }

  @objc dynamic public var level1000Hz: Int {
    get { storage[\.level1000Hz] }
    set {
        storage.update(self, \.level1000Hz, \.level1000Hz, newValue) { eqCmd("1000Hz", newValue) }
    }
  }

  @objc dynamic public var level2000Hz: Int {
    get { storage[\.level2000Hz] }
    set {
        storage.update(self, \.level2000Hz, \.level2000Hz, newValue) { eqCmd("2000Hz", newValue) }
    }
  }

  @objc dynamic public var level4000Hz: Int {
    get { storage[\.level4000Hz] }
    set {
        storage.update(self, \.level4000Hz, \.level4000Hz, newValue) { eqCmd("4000Hz", newValue) }
    }
  }

  @objc dynamic public var level8000Hz: Int {
    get { storage[\.level8000Hz] }
    set {
        storage.update(self, \.level8000Hz, \.level8000Hz, newValue) { eqCmd("8000Hz", newValue) }
    }
  }

  public enum EqType: String, Sendable {
    case rx      // deprecated type
    case rxsc
    case tx      // deprecated type
    case txsc
  }

  // ------------------------------------------------------------------------------
  // MARK: - Internal properties

  enum Token : String {
    case level63Hz                          = "63hz"
    case level125Hz                         = "125hz"
    case level250Hz                         = "250hz"
    case level500Hz                         = "500hz"
    case level1000Hz                        = "1000hz"
    case level2000Hz                        = "2000hz"
    case level4000Hz                        = "4000hz"
    case level8000Hz                        = "8000hz"
    case enabled                            = "mode"
  }

  // ------------------------------------------------------------------------------
  // MARK: - Private properties
  
  private let _log          = LogProxy.sharedInstance.libMessage
  private let _radio        : Radio

  // ------------------------------------------------------------------------------
  // MARK: - Class methods
  
  /// Parse a Stream status message
  ///   Format: <type, ""> <"mode", 1|0>, <"63Hz", value> <"125Hz", value> <"250Hz", value> <"500Hz", value>
  ///         <"1000Hz", value> <"2000Hz", value> <"4000Hz", value> <"8000Hz", value>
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
    var equalizer: Equalizer?
    
    // get the Type
    let type = properties[0].key
    
    // determine the type of Equalizer
    switch type {
      
    case EqType.txsc.rawValue:  equalizer = radio.equalizers[.txsc]
    case EqType.rxsc.rawValue:  equalizer = radio.equalizers[.rxsc]
    case EqType.rx.rawValue, EqType.tx.rawValue:  break // obslete types, ignore
    default: LogProxy.sharedInstance.libMessage("Unknown Equalizer type: \(type)", .warning, #function, #file, #line)
    }
    // if an equalizer was found
    if let equalizer = equalizer {
      // pass the key values to the Equalizer for parsing (dropping the Type)
      equalizer.parseProperties(radio, Array(properties.dropFirst(1)) )
    }
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize an Equalizer
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///   - id:           an Equalizer Id
  ///
  init(radio: Radio, id: EqualizerId) {
    self._radio = radio
    self.id = id
    super.init()
  }

  // ------------------------------------------------------------------------------
  // MARK: - Instance methods

  /// Parse Equalizer key/value pairs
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
        _log("Equalizer, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // known Keys, in alphabetical order
      switch token {
        
      case .level63Hz:    storage.update(self, \.level63Hz, \.level63Hz, property.value.iValue)
      case .level125Hz:   storage.update(self, \.level125Hz, \.level125Hz, property.value.iValue)
      case .level250Hz:   storage.update(self, \.level250Hz, \.level250Hz, property.value.iValue)
      case .level500Hz:   storage.update(self, \.level500Hz, \.level500Hz, property.value.iValue)
      case .level1000Hz:  storage.update(self, \.level1000Hz, \.level1000Hz, property.value.iValue)
      case .level2000Hz:  storage.update(self, \.level2000Hz, \.level2000Hz, property.value.iValue)
      case .level4000Hz:  storage.update(self, \.level4000Hz, \.level4000Hz, property.value.iValue)
      case .level8000Hz:  storage.update(self, \.level8000Hz, \.level8000Hz, property.value.iValue)
      case .enabled:      storage.update(self, \.eqEnabled, \.eqEnabled, property.value.bValue)
      }
    }
    // is the Equalizer initialized?
    if storage.markInitialized(\.initialized) {

      // notify all observers
      _log("Equalizer, added: id = \(id)", .debug, #function, #file, #line)
      NC.post(.equalizerHasBeenAdded, object: self as Any?)
    }
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Private  methods

  /// Set an Equalizer property on the Radio
  ///
  /// - Parameters:
  ///   - token:      the parse token
  ///   - value:      the new value
  ///
  private func eqCmd(_ token: Token, _ value: Any) {    
    _radio.sendCommand("eq " + id + " " + token.rawValue + "=\(value)")
  }
  /// Set an Equalizer property on the Radio
  ///
  /// - Parameters:
  ///   - token:      a String
  ///   - value:      the new value
  ///
  private func eqCmd( _ token: String, _ value: Any) {
    // NOTE: commands use this format when the Token received does not match the Token sent
    //      e.g. see EqualizerCommands.swift where "63hz" is received vs "63Hz" must be sent
    _radio.sendCommand("eq " + id + " " + token + "=\(value)")
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Synchronized storage

  private struct Storage {
      var eqEnabled = false
      var level63Hz = 0
      var level125Hz = 0
      var level250Hz = 0
      var level500Hz = 0
      var level1000Hz = 0
      var level2000Hz = 0
      var level4000Hz = 0
      var level8000Hz = 0
      var initialized = false
  }

  private let storage = ModelStorage(Storage())

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
      switch key {
      case "eqEnabled", "level63Hz", "level125Hz", "level250Hz":
          return false
      case "level500Hz", "level1000Hz", "level2000Hz", "level4000Hz":
          return false
      case "level8000Hz":
          return false
      default:
          return super.automaticallyNotifiesObservers(forKey: key)
      }
  }
}
