//
//  Memory.swift
//  xLib6000
//
//  Created by Douglas Adams on 8/20/15.
//  Copyright © 2015 Douglas Adams. All rights reserved.
//

import Foundation

public typealias MemoryId = ObjectId

/// Memory Class implementation
///
///       creates a Memory instance to be used by a Client to support the
///       processing of a Memory. Memory objects are added, removed and
///       updated by the incoming TCP messages. They are collected in the
///       memories collection on the Radio object.
///

public final class Memory                   : NSObject, DynamicModel {
  
  // ----------------------------------------------------------------------------
  // MARK: - Public properties
  
  public let id                             : MemoryId
  
  @objc dynamic public var digitalLowerOffset: Int {
    get { storage[\.digitalLowerOffset] }
    set {
        storage.update(self, \.digitalLowerOffset, \.digitalLowerOffset, newValue) { memCmd(.digitalLowerOffset, newValue) }
    }
  }

  @objc dynamic public var digitalUpperOffset: Int {
    get { storage[\.digitalUpperOffset] }
    set {
        storage.update(self, \.digitalUpperOffset, \.digitalUpperOffset, newValue) { memCmd(.digitalUpperOffset, newValue) }
    }
  }

  @objc dynamic public var filterHigh: Int {
    get { storage[\.filterHigh] }
    set {
        storage.withWriter {
            storage.update(self, \.filterHigh, \.filterHigh, filterHighLimits(newValue)) { memCmd(.rxFilterHigh, newValue) }
        }
    }
  }

  @objc dynamic public var filterLow: Int {
    get { storage[\.filterLow] }
    set {
        storage.withWriter {
            storage.update(self, \.filterLow, \.filterLow, filterLowLimits(newValue)) { memCmd(.rxFilterLow, newValue) }
        }
    }
  }

  @objc dynamic public var frequency: Hz {
    get { storage[\.frequency] }
    set {
        storage.update(self, \.frequency, \.frequency, newValue) { memCmd(.frequency, newValue) }
    }
  }

  @objc dynamic public var group: String {
    get { storage[\.group] }
    set {
        storage.update(self, \.group, \.group, newValue.replacingSpaces()) { memCmd(.group, newValue) }
    }
  }
//  @objc dynamic public var highlight: Bool {
//    get { _highlight }
//    set { if _highlight != newValue { _highlight = newValue }}}
//  @objc dynamic public var highlightColor: UInt32 {
//    get { _highlightColor }
//    set { if _highlightColor != newValue { _highlightColor = newValue }}}
  @objc dynamic public var mode: String {
    get { storage[\.mode] }
    set {
        storage.update(self, \.mode, \.mode, newValue) { memCmd(.mode, newValue) }
    }
  }

  @objc dynamic public var name: String {
    get { storage[\.name] }
    set {
        storage.update(self, \.name, \.name, newValue) { memCmd(.name, newValue) }
    }
  }

  @objc dynamic public var offset: Int {
    get { storage[\.offset] }
    set {
        storage.update(self, \.offset, \.offset, newValue) { memCmd(.repeaterOffset, newValue) }
    }
  }

  @objc dynamic public var offsetDirection: String {
    get { storage[\.offsetDirection] }
    set {
        storage.update(self, \.offsetDirection, \.offsetDirection, newValue) { memCmd(.repeaterOffsetDirection, newValue) }
    }
  }

  @objc dynamic public var owner: String {
    get { storage[\.owner] }
    set {
        storage.update(self, \.owner, \.owner, newValue) { memCmd(.owner, newValue) }
    }
  }

  @objc dynamic public var rfPower: Int {
    get { storage[\.rfPower] }
    set {
        storage.update(self, \.rfPower, \.rfPower, newValue) { memCmd(.rfPower, newValue) }
    }
  }

  @objc dynamic public var rttyMark: Int {
    get { storage[\.rttyMark] }
    set {
        storage.update(self, \.rttyMark, \.rttyMark, newValue) { memCmd(.rttyMark, newValue) }
    }
  }

  @objc dynamic public var rttyShift: Int {
    get { storage[\.rttyShift] }
    set {
        storage.update(self, \.rttyShift, \.rttyShift, newValue) { memCmd(.rttyShift, newValue) }
    }
  }

  @objc dynamic public var squelchEnabled: Bool {
    get { storage[\.squelchEnabled] }
    set {
        storage.update(self, \.squelchEnabled, \.squelchEnabled, newValue) { memCmd(.squelchEnabled, newValue.as1or0) }
    }
  }

  @objc dynamic public var squelchLevel: Int {
    get { storage[\.squelchLevel] }
    set {
        storage.update(self, \.squelchLevel, \.squelchLevel, newValue) { memCmd(.squelchLevel, newValue) }
    }
  }

  @objc dynamic public var step: Int {
    get { storage[\.step] }
    set {
        storage.update(self, \.step, \.step, newValue) { memCmd(.step, newValue) }
    }
  }

  @objc dynamic public var toneMode: String {
    get { storage[\.toneMode] }
    set {
        storage.update(self, \.toneMode, \.toneMode, newValue) { memCmd(.toneMode, newValue) }
    }
  }

  @objc dynamic public var toneValue: Float {
    get { storage[\.toneValue] }
    set {
        storage.update(self, \.toneValue, \.toneValue, newValue) { memCmd(.toneValue, newValue) }
    }
  }

  public enum TXOffsetDirection : String {
    case down
    case simplex
    case up
  }
  public enum ToneMode : String {
    case ctcssTx = "ctcss_tx"
    case off
  }

  // ----------------------------------------------------------------------------
  // MARK: - Internal properties
  
  var _name: String {
      get { storage[\.name] }
      set { storage.update(self, \.name, \.name, newValue) }
  }

  enum Token : String {
    case digitalLowerOffset         = "digl_offset"
    case digitalUpperOffset         = "digu_offset"
    case frequency                  = "freq"
    case group
    case highlight
    case highlightColor             = "highlight_color"
    case mode
    case name
    case owner
    case repeaterOffsetDirection    = "repeater"
    case repeaterOffset             = "repeater_offset"
    case rfPower                    = "power"
    case rttyMark                   = "rtty_mark"
    case rttyShift                  = "rtty_shift"
    case rxFilterHigh               = "rx_filter_high"
    case rxFilterLow                = "rx_filter_low"
    case step
    case squelchEnabled             = "squelch"
    case squelchLevel               = "squelch_level"
    case toneMode                   = "tone_mode"
    case toneValue                  = "tone_value"
  }

  // ------------------------------------------------------------------------------
  // MARK: - Private properties
  
  private let _log                  = LogProxy.sharedInstance.libMessage
  private let _radio                : Radio

  // ------------------------------------------------------------------------------
  // MARK: - Class methods
  
  /// Parse a Memory status message
  ///   Format:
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
    // get the Id
    if let id = properties[0].key.objectId {
      // is the object in use?
      if inUse {
        // YES, does it exist?
        if radio.memories[id] == nil {
          // NO, create a new object & add it to the collection
          radio.memories[id] = Memory(radio: radio, id: id)
        }
        // pass the key values to the Memory for parsing
        radio.memories[id]!.parseProperties(radio, Array(properties.dropFirst(1)) )
        
      } else {
        // does it exist?
        if radio.memories[id] != nil {
          // YES, remove it, notify observers
          NC.post(.memoryWillBeRemoved, object: radio.memories[id] as Any?)
          
          radio.memories[id] = nil
          
          LogProxy.sharedInstance.libMessage("Memory removed: id = \(id)", .debug, #function, #file, #line)
          NC.post(.memoryHasBeenRemoved, object: id as Any?)
        }
      }
    }
  }

  // ------------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize a Memory
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///   - id:           a Memory Id
  ///
  init(radio: Radio, id: MemoryId) {
    _radio = radio
    self.id = id
    super.init()
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Instance methods
  
  /// Restrict the Filter High value
  ///
  /// - Parameters:
  ///   - value:          the value
  /// - Returns:          adjusted value
  ///
  func filterHighLimits(_ value: Int) -> Int {
    
    var newValue = (value < filterLow + 10 ? filterLow + 10 : value)
    
    switch mode.uppercased() {
      
    case "CW":
      newValue = (newValue > 12_000 - _radio.transmit.cwPitch ? 12_000 - _radio.transmit.cwPitch : newValue)
    case "RTTY":
      newValue = (newValue > 4_000 ? 4_000 : newValue)
    case "AM", "SAM", "DFM", "FM", "NFM":
      newValue = (newValue > 12_000 ? 12_000 : newValue)
      newValue = (newValue < 10 ? 10 : newValue)
    case "LSB", "DIGL":
      newValue = (newValue > 0 ? 0 : newValue)
    case "USB", "DIGU":
      newValue = (newValue > 12_000 ? 12_000 : newValue)
    case "RAW", "ARQ":
      newValue = (newValue > 12_000 ? 12_000 : newValue)
      newValue = (newValue < 50 ? 50 : newValue)
    default:
      newValue = (newValue > 12_000 ? 12_000 : newValue)
      newValue = (newValue < 50 ? 50 : newValue)
    }
    return newValue
  }
  /// Restrict the Filter Low value
  ///
  /// - Parameters:
  ///   - value:          the value
  /// - Returns:          adjusted value
  ///
  func filterLowLimits(_ value: Int) -> Int {
    
    var newValue = (value > filterHigh - 10 ? filterHigh - 10 : value)
    
    switch mode.uppercased() {
      
    case "CW":
      newValue = (newValue < -12_000 - _radio.transmit.cwPitch ? -12_000 - _radio.transmit.cwPitch : newValue)
    case "RTTY":
      newValue = (newValue < -12_000 ? -12_000 : newValue)
    case "AM", "SAM", "DFM", "FM", "NFM":
      newValue = (newValue < -12_000 ? -12_000 : newValue)
      newValue = (newValue > -10 ? -10 : newValue)
    case "LSB", "DIGL":
      newValue = (newValue < -12_000 ? -12_000 : newValue)
    case "USB", "DIGU":
      newValue = (newValue < 0 ? 0 : newValue)
    case "RAW", "ARQ":
      newValue = (newValue < 0 ? 0 : newValue)
    default:
      newValue = (newValue < 0 ? 0 : newValue)
    }
    return newValue
  }
  /// Validate the Tone Value
  ///
  /// - Parameters:
  ///   - value:          a Tone Value
  /// - Returns:          true = Valid
  ///
  func toneValueValid( _ value: Float) -> Bool {
    
    return toneMode == ToneMode.ctcssTx.rawValue && toneValue.within(0.0, 301.0)
  }
  /// Parse Memory key/value pairs
  ///
  ///   PropertiesParser Protocol method, executes on the parseQ
  ///
  /// - Parameter properties:       a KeyValuesArray
  ///
  func parseProperties(_ radio: Radio, _ properties: KeyValuesArray)  {
    // process each key/value pair, <key=value>
    for property in properties {
      // Check for Unknown Keys
      guard let token = Token(rawValue: property.key) else {
        // log it and ignore the Key
        _log("Memory, unknown  token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // Known tokens, in alphabetical order
      switch (token) {
        case .digitalLowerOffset:       storage.update(self, \.digitalLowerOffset, \.digitalLowerOffset, property.value.iValue)
        case .digitalUpperOffset:       storage.update(self, \.digitalUpperOffset, \.digitalUpperOffset, property.value.iValue)
        case .frequency:                storage.update(self, \.frequency, \.frequency, property.value.mhzToHz)
        case .group:                    storage.update(self, \.group, \.group, property.value.replacingSpaces())
        case .highlight:                break   // ignored here
        case .highlightColor:           break   // ignored here
        case .mode:                     storage.update(self, \.mode, \.mode, property.value.replacingSpaces())
        case .name:                     _name = property.value.replacingSpaces()
        case .owner:                    storage.update(self, \.owner, \.owner, property.value.replacingSpaces())
        case .repeaterOffsetDirection:  storage.update(self, \.offsetDirection, \.offsetDirection, property.value.replacingSpaces())
        case .repeaterOffset:           storage.update(self, \.offset, \.offset, property.value.iValue)
        case .rfPower:                  storage.update(self, \.rfPower, \.rfPower, property.value.iValue)
        case .rttyMark:                 storage.update(self, \.rttyMark, \.rttyMark, property.value.iValue)
        case .rttyShift:                storage.update(self, \.rttyShift, \.rttyShift, property.value.iValue)
        case .rxFilterHigh:             storage.update(self, \.filterHigh, \.filterHigh, property.value.iValue)
        case .rxFilterLow:              storage.update(self, \.filterLow, \.filterLow, property.value.iValue)
        case .squelchEnabled:           storage.update(self, \.squelchEnabled, \.squelchEnabled, property.value.bValue)
        case .squelchLevel:             storage.update(self, \.squelchLevel, \.squelchLevel, property.value.iValue)
        case .step:                     storage.update(self, \.step, \.step, property.value.iValue)
        case .toneMode:                 storage.update(self, \.toneMode, \.toneMode, property.value.replacingSpaces())
        case .toneValue:                storage.update(self, \.toneValue, \.toneValue, property.value.fValue)
      }
    }
    // is the Memory initialized?
    if storage.markInitialized(\.initialized) {

      // notify all observers
      _log("Memory, added: id = \(id), name = \(_name)", .debug, #function, #file, #line)
      NC.post(.memoryHasBeenAdded, object: self as Any?)
    }
  }
  /// Apply a Memory
  ///
  /// - Parameter callback:   ReplyHandler (optional)
  ///
  public func apply(callback: ReplyHandler? = nil) {
    _radio.sendCommand("memory apply " + "\(id)", replyTo: callback)
  }
  /// Remove a Memory
  ///
  /// - Parameters:
  ///   - callback:           ReplyHandler (optional)
  ///
  public func remove(callback: ReplyHandler? = nil) {
    _radio.sendCommand("memory remove " + "\(id)", replyTo: callback)
    
    // notify all observers
//    NC.post(.memoryWillBeRemoved, object: self as Any?)
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Private methods

  /// Set a Memory property on the Radio
  ///
  /// - Parameters:
  ///   - token:      the parse token
  ///   - value:      the new value
  ///
  private func memCmd(_ token: Token, _ value: Any) {
    _radio.sendCommand("memory set " + "\(id) " + token.rawValue + "=\(value)")
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Synchronized storage

  private struct Storage {
      var digitalLowerOffset = 0
      var digitalUpperOffset = 0
      var filterHigh = 0
      var filterLow = 0
      var frequency: Hz = 0
      var group = ""
      var mode = ""
      var name = ""
      var offset: Hz = 0
      var offsetDirection = ""
      var owner = ""
      var rfPower = 0
      var rttyMark = 0
      var rttyShift = 0
      var squelchEnabled = false
      var squelchLevel = 0
      var step = 0
      var toneMode = ""
      var toneValue: Float = 0
      var initialized = false
  }

  private let storage = ModelStorage(Storage())

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
      switch key {
      case "digitalLowerOffset", "digitalUpperOffset", "filterHigh", "filterLow":
          return false
      case "frequency", "group", "mode", "name":
          return false
      case "offset", "offsetDirection", "owner", "rfPower":
          return false
      case "rttyMark", "rttyShift", "squelchEnabled", "squelchLevel":
          return false
      case "step", "toneMode", "toneValue":
          return false
      default:
          return super.automaticallyNotifiesObservers(forKey: key)
      }
  }
}
