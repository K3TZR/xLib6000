//
//  Amplifier.swift
//  xLib6000
//
//  Created by Douglas Adams on 8/7/17.
//  Copyright © 2017 Douglas Adams. All rights reserved.
//

import Foundation

public typealias AmplifierId = Handle

/// Amplifier Class implementation
///
///       creates an Amplifier instance to be used by a Client to support the
///       control of an external Amplifier. Amplifier objects are added, removed and
///       updated by the incoming TCP messages. They are collected in the amplifiers
///       collection on the Radio object.
///

public final class Amplifier  : NSObject, DynamicModel {

  // ----------------------------------------------------------------------------
  // MARK: - Public properties
  
  public let id               : AmplifierId

  @objc dynamic public var ant: String {
    get { storage[\.ant] }
    set { update(\.ant, \.ant, newValue, command: .ant) }
  }

  @objc dynamic public var handle: Handle {
    storage[\.handle]
  }

  @objc dynamic public var ip: String {
    get { storage[\.ip] }
    set { update(\.ip, \.ip, newValue, command: .ip) }
  }

  @objc dynamic public var model: String {
    get { storage[\.model] }
    set { update(\.model, \.model, newValue, command: .model) }
  }

  @objc dynamic public var port: Int {
    get { storage[\.port] }
    set { update(\.port, \.port, newValue, command: .port) }
  }

  @objc dynamic public var serialNumber: String {
    get { storage[\.serialNumber] }
    set { update(\.serialNumber, \.serialNumber, newValue, command: .serialNumber) }
  }

  @objc dynamic public var state: String {
    storage[\.state]
  }

  // Both radio and client changes use the same manual KVO notifications.
  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
    switch key {
    case "ant", "handle", "ip", "model", "port", "serialNumber", "state":
      return false
    default:
      return super.automaticallyNotifiesObservers(forKey: key)
    }
  }

  enum Token : String {
    case ant
    case handle
    case ip
    case model
    case port
    case serialNumber         = "serial_num"
    case state
  }
  
  enum State : String {
    case fault                = "FAULT"
    case idle                 = "IDLE"
    case powerUp              = "POWERUP"
    case selfCheck            = "SELFCHECK"
    case standby              = "STANDBY"
    case transmitA            = "TRANSMIT_A"
    case transmitB            = "TRANSMIT_B"
    case unknown              = "UNKNOWN"
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Private properties
  
  private struct Storage {
    var ant = "" {
      didSet { antennaDict = Amplifier.parseAntennaSettings(ant) }
    }
    var antennaDict = [String: String]()
    var handle: Handle = 0
    var ip = ""
    var model = ""
    var port = 0
    var serialNumber = ""
    var state = ""
    var initialized = false
  }

  private let storage = ModelStorage(Storage())
  private let _log          = LogProxy.sharedInstance.libMessage
  private let sendCommand: (String, ReplyHandler?) -> Void
  
  // ------------------------------------------------------------------------------
  // MARK: - Class methods
  
  /// Parse an Amplifier status message
  ///   format: 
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
    ///   Format:  <Id, > <"ant", ant> <"ip", ip> <"model", model> <"port", port> <"serial_num", serialNumber>
    
    // TODO: verify
        
    // get the handle
    if let id = properties[0].key.handle {
      // is the object in use
      if inUse {
        // YES, does it exist?
        if radio.amplifiers[id] == nil {
          // NO, create a new Amplifier & add it to the Amplifiers collection
          radio.amplifiers[id] = Amplifier(radio: radio, id: id)
        }
        // pass the remaining key values to the Amplifier for parsing
        radio.amplifiers[id]!.parseProperties(radio, Array(properties.dropFirst(1)) )
        
      } else {
        // does it exist?
        if radio.amplifiers[id] != nil {
          // YES, remove it, notify observers
          NC.post(.amplifierWillBeRemoved, object: radio.amplifiers[id] as Any?)
          
          radio.amplifiers[id] = nil
          LogProxy.sharedInstance.libMessage("Amplifier removed: id = \(id.hex)", .debug, #function, #file, #line)
          NC.post(.amplifierHasBeenRemoved, object: id as Any?)
        }
      }
    }
  }

  // ------------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize an Amplifier
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///   - id:           an Amplifier Id
  ///
  public convenience init(radio: Radio, id: AmplifierId) {
    self.init(id: id) { command, callback in
      radio.sendCommand(command, replyTo: callback)
    }
  }

  init(id: AmplifierId, sendCommand: @escaping (String, ReplyHandler?) -> Void) {
    self.sendCommand = sendCommand
    self.id = id
    super.init()
  }

  // ------------------------------------------------------------------------------
  // MARK: - Instance methods
  
  /// Parse Amplifier key/value pairs
  ///
  ///   PropertiesParser Protocol method, , executes on the parseQ
  ///
  /// - Parameter properties:       a KeyValuesArray
  ///
  func parseProperties(_ radio: Radio, _ properties: KeyValuesArray) {
    applyStatus(properties)
  }

  func applyStatus(_ properties: KeyValuesArray) {
    // process each key/value pair, <key=value>
    for property in properties {
      // check for unknown Keys
      guard let token = Token(rawValue: property.key) else {
        // log it and ignore the Key
        _log("Amplifier, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // Known keys, in alphabetical order
      switch token {
      case .ant: update(\.ant, \.ant, property.value)
      case .handle: update(\.handle, \.handle, property.value.handle ?? 0)
      case .ip: update(\.ip, \.ip, property.value)
      case .model: update(\.model, \.model, property.value)
      case .port: update(\.port, \.port, property.value.iValue)
      case .serialNumber: update(\.serialNumber, \.serialNumber, property.value)
      case .state: update(\.state, \.state, property.value)
      }
    }

    let addedModel = storage.modify { values -> String? in
      guard !values.initialized, !values.ip.isEmpty, values.port != 0 else { return nil }
      values.initialized = true
      return values.model
    }
    if let addedModel {
      _log("Amplifier, added: id = \(id.hex), model = \(addedModel)", .debug, #function, #file, #line)
      NC.post(.amplifierHasBeenAdded, object: self)
    }
  }
  /// Remove this Amplifier record
  ///
  /// - Parameter callback:   ReplyHandler (optional)
  ///
  public func remove(callback: ReplyHandler? = nil) {
    
    // TODO: DOES NOT WORK
    
    // tell the Radio to remove the Amplifier
    sendCommand("amplifier remove \(id.hex)", callback)
    
    // notify all observers
//    NC.post(.amplifierWillBeRemoved, object: self as Any?)
  }
  /// Returns the name of the output associated with an antenna
  ///
  /// - Parameter antenna: a radio antenna port name
  ///
  public func outputConfiguredForAntenna(_ antenna: String) -> String? {
    storage[\.antennaDict][antenna]
  }

  /// Change the Amplifier Mode
  ///
  /// - Parameters:
  ///   - mode:           mode (String)
  ///   - callback:       ReplyHandler (optional)
  ///
  public func setMode(_ mode: Bool, callback: ReplyHandler? = nil) {    
    // TODO: add code
  }

  // ----------------------------------------------------------------------------
  // MARK: - Private methods


  private func update<Value: Equatable & Sendable>(
    _ field: WritableKeyPath<Storage, Value>,
    _ property: KeyPath<Amplifier, Value>,
    _ value: Value,
    command: Token? = nil
  ) {
    storage.update(self, field, property, value) {
      if let command { amplifierCmd(command, value) }
    }
  }

  /// Parse a list of antenna pairs
  /// - Parameter settings:     the list
  ///
  private static func parseAntennaSettings(_ settings: String) -> [String:String] {
    var antDict = [String:String]()
    
    // pairs are comma delimited
    let pairs = settings.split(separator: ",")
    // each setting is <ant:ant>
    for setting in pairs {
      if !setting.contains(":") { continue }
      let parts = setting.split(separator: ":")
      if parts.count != 2 {continue }
      antDict[String(parts[0])] = String(parts[1])
    }
    return antDict
  }
  /// Set an Amplifier property on the Radio
  ///
  /// - Parameters:
  ///   - token:      the parse token
  ///   - value:      the new value
  ///
  private func amplifierCmd(_ token: Token, _ value: Any) {
    sendCommand("amplifier set \(id.hex) \(token.rawValue)=\(value)", nil)
  }
}

