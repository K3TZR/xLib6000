//
//  UsbCable.swift
//  xLib6000
//
//  Created by Douglas Adams on 6/25/17.
//  Copyright © 2017 Douglas Adams. All rights reserved.
//

import Foundation

public typealias UsbCableId = String

/// USB Cable Class implementation
///
///      creates a USB Cable instance to be used by a Client to support the
///      processing of USB connections to the Radio (hardware). USB Cable objects
///      are added, removed and updated by the incoming TCP messages. They are
///      collected in the usbCables collection on the Radio object.
///
public final class UsbCable : NSObject, DynamicModel {
    
  // ----------------------------------------------------------------------------
  // MARK: - Public properties
  
  public let id                             : UsbCableId

  @objc dynamic public var autoReport: Bool {
    get { storage[\.autoReport] }
    set {
        storage.update(self, \.autoReport, \.autoReport, newValue) { usbCableCmd(.autoReport, newValue.as1or0) }
    }
  }

  @objc dynamic public var band: String {
    get { storage[\.band] }
    set {
        storage.update(self, \.band, \.band, newValue) { usbCableCmd(.band, newValue) }
    }
  }

  @objc dynamic public var dataBits: Int {
    get { storage[\.dataBits] }
    set {
        storage.update(self, \.dataBits, \.dataBits, newValue) { usbCableCmd(.dataBits, newValue) }
    }
  }

  @objc dynamic public var enable: Bool {
    get { storage[\.enable] }
    set {
        storage.update(self, \.enable, \.enable, newValue) { usbCableCmd(.enable, newValue.as1or0) }
    }
  }

  @objc dynamic public var flowControl: String {
    get { storage[\.flowControl] }
    set {
        storage.update(self, \.flowControl, \.flowControl, newValue) { usbCableCmd(.flowControl, newValue) }
    }
  }

  @objc dynamic public var name: String {
    get { storage[\.name] }
    set {
        storage.update(self, \.name, \.name, newValue) { usbCableCmd(.name, newValue) }
    }
  }

  @objc dynamic public var parity: String {
    get { storage[\.parity] }
    set {
        storage.update(self, \.parity, \.parity, newValue) { usbCableCmd(.parity, newValue) }
    }
  }

  @objc dynamic public var pluggedIn: Bool {
    get { storage[\.pluggedIn] }
    set {
        storage.update(self, \.pluggedIn, \.pluggedIn, newValue) { usbCableCmd(.pluggedIn, newValue.as1or0) }
    }
  }

  @objc dynamic public var polarity: String {
    get { storage[\.polarity] }
    set {
        storage.update(self, \.polarity, \.polarity, newValue) { usbCableCmd(.polarity, newValue) }
    }
  }

  @objc dynamic public var preamp: String {
    get { storage[\.preamp] }
    set {
        storage.update(self, \.preamp, \.preamp, newValue) { usbCableCmd(.preamp, newValue) }
    }
  }

  @objc dynamic public var source: String {
    get { storage[\.source] }
    set {
        storage.update(self, \.source, \.source, newValue) { usbCableCmd(.source, newValue) }
    }
  }

  @objc dynamic public var sourceRxAnt: String {
    get { storage[\.sourceRxAnt] }
    set {
        storage.update(self, \.sourceRxAnt, \.sourceRxAnt, newValue) { usbCableCmd(.sourceRxAnt, newValue) }
    }
  }

  @objc dynamic public var sourceSlice: Int {
    get { storage[\.sourceSlice] }
    set {
        storage.update(self, \.sourceSlice, \.sourceSlice, newValue) { usbCableCmd(.sourceSlice, newValue) }
    }
  }

  @objc dynamic public var sourceTxAnt: String {
    get { storage[\.sourceTxAnt] }
    set {
        storage.update(self, \.sourceTxAnt, \.sourceTxAnt, newValue) { usbCableCmd(.sourceTxAnt, newValue) }
    }
  }

  @objc dynamic public var speed: Int {
    get { storage[\.speed] }
    set {
        storage.update(self, \.speed, \.speed, newValue) { usbCableCmd(.speed, newValue) }
    }
  }

  @objc dynamic public var stopBits: Int {
    get { storage[\.stopBits] }
    set {
        storage.update(self, \.stopBits, \.stopBits, newValue) { usbCableCmd(.stopBits, newValue) }
    }
  }

  @objc dynamic public var usbLog: Bool {
    get { storage[\.usbLog] }
    set {
        storage.update(self, \.usbLog, \.usbLog, newValue) { usbCableCmd(.usbLog, newValue.as1or0) }
    }
  }

  public private(set) var cableType         : UsbCableType

  public enum UsbCableType: String {
    case bcd
    case bit
    case cat
    case dstar
    case invalid
    case ldpa
  }

  // ----------------------------------------------------------------------------
  // MARK: - Internal properties

  enum Token : String {
    case autoReport       = "auto_report"
    case band
    case cableType        = "type"
    case dataBits         = "data_bits"
    case enable
    case flowControl      = "flow_control"
    case name
    case parity
    case pluggedIn        = "plugged_in"
    case polarity
    case preamp
    case source
    case sourceRxAnt      = "source_rx_ant"
    case sourceSlice      = "source_slice"
    case sourceTxAnt      = "source_tx_ant"
    case speed
    case stopBits         = "stop_bits"
    case usbLog           = "log"
    //        case usbLogLine = "log_line"
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Private properties
  
  private let _log                          = LogProxy.sharedInstance.libMessage
  private let _radio                        : Radio

  // ------------------------------------------------------------------------------
  // MARK: - Class methods
  
  /// Parse a USB Cable status message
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
    // TYPE: CAT
    //      <id, > <type, > <enable, > <pluggedIn, > <name, > <source, > <sourceTxAnt, > <sourceRxAnt, > <sourceSLice, >
    //      <autoReport, > <preamp, > <polarity, > <log, > <speed, > <dataBits, > <stopBits, > <parity, > <flowControl, >
    //
    
    // FIXME: Need other formats
    
    // get the Id
    let id = properties[0].key
    
    // is the object in use?
    if inUse {
      // YES, does it exist?
      if radio.usbCables[id] == nil {
        // NO, is it a valid cable type?
        if let cableType = UsbCable.UsbCableType(rawValue: properties[1].value) {
          // YES, create a new UsbCable & add it to the UsbCables collection
          radio.usbCables[id] = UsbCable(radio: radio, id: id, cableType: cableType)
          
        } else {
          // NO, log the error and ignore it
          LogProxy.sharedInstance.libMessage("USBCable invalid Type: \(properties[1].value)", .warning, #function, #file, #line)
          return
        }
      }
      // pass the remaining key values to the Usb Cable for parsing
      radio.usbCables[id]!.parseProperties(radio, Array(properties.dropFirst(1)) )
      
    } else {
      // does the object exist?
      if radio.usbCables[id] != nil {
        // YES, remove it, notify observers
        NC.post(.usbCableWillBeRemoved, object: radio.usbCables[id] as Any?)

        radio.usbCables[id] = nil
        
        LogProxy.sharedInstance.libMessage("USBCable removed: id = \(id)", .debug, #function, #file, #line)
        NC.post(.usbCableHasBeenRemoved, object: id as Any?)
      }
    }
  }

  // ------------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize a UsbCable
  ///
  /// - Parameters:
  ///   - radio:              the Radio instance
  ///   - id:                 a Cable Id
  ///   - cableType:          the type of UsbCable
  ///
  public init(radio: Radio, id: UsbCableId, cableType: UsbCableType) {
    _radio = radio
    self.id = id
    self.cableType = cableType
    super.init()
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Instance methods

  /// Parse USB Cable key/value pairs
  ///
  ///   PropertiesParser protocol method, executes on the parseQ
  ///
  /// - Parameter properties:       a KeyValuesArray
  ///
  func parseProperties(_ radio: Radio, _ properties: KeyValuesArray) {
    // TYPE: CAT
    //      <type, > <enable, > <pluggedIn, > <name, > <source, > <sourceTxAnt, > <sourceRxAnt, > <sourceSLice, > <autoReport, >
    //      <preamp, > <polarity, > <log, > <speed, > <dataBits, > <stopBits, > <parity, > <flowControl, >
    //
    // SA3923BB8|usb_cable A5052JU7 type=cat enable=1 plugged_in=1 name=THPCATCable source=tx_ant source_tx_ant=ANT1 source_rx_ant=ANT1 source_slice=0 auto_report=1 preamp=0 polarity=active_low band=0 log=0 speed=9600 data_bits=8 stop_bits=1 parity=none flow_control=none

    // FIXME: Need other formats
    
    // is the Status for a cable of this type?
    if cableType.rawValue == properties[0].value {
      // YES,
      // process each key/value pair, <key=value>
      for property in properties {
        // check for unknown Keys
        guard let token = Token(rawValue: property.key) else {
          // log it and ignore the Key
          _log("USBCable, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
          continue
        }
        // Known keys, in alphabetical order
        switch token {
          
        case .autoReport:   storage.update(self, \.autoReport, \.autoReport, property.value.bValue)
        case .band:         storage.update(self, \.band, \.band, property.value)
        case .cableType:    break   // FIXME:
        case .dataBits:     storage.update(self, \.dataBits, \.dataBits, property.value.iValue)
        case .enable:       storage.update(self, \.enable, \.enable, property.value.bValue)
        case .flowControl:  storage.update(self, \.flowControl, \.flowControl, property.value)
        case .name:         storage.update(self, \.name, \.name, property.value)
        case .parity:       storage.update(self, \.parity, \.parity, property.value)
        case .pluggedIn:    storage.update(self, \.pluggedIn, \.pluggedIn, property.value.bValue)
        case .polarity:     storage.update(self, \.polarity, \.polarity, property.value)
        case .preamp:       storage.update(self, \.preamp, \.preamp, property.value)
        case .source:       storage.update(self, \.source, \.source, property.value)
        case .sourceRxAnt:  storage.update(self, \.sourceRxAnt, \.sourceRxAnt, property.value)
        case .sourceSlice:  storage.update(self, \.sourceSlice, \.sourceSlice, property.value.iValue)
        case .sourceTxAnt:  storage.update(self, \.sourceTxAnt, \.sourceTxAnt, property.value)
        case .speed:        storage.update(self, \.speed, \.speed, property.value.iValue)
        case .stopBits:     storage.update(self, \.stopBits, \.stopBits, property.value.iValue)
        case .usbLog:       storage.update(self, \.usbLog, \.usbLog, property.value.bValue)
        }
      }
      
    } else {
      // NO, log the error
      _log("USBCable, status type: \(properties[0].key) != Cable type: \(cableType.rawValue)", .warning, #function, #file, #line)
    }
    
    // is the waterfall initialized?
    if storage.markInitialized(\.initialized) {

      // notify all observers
      _log("USBCable, added: id = \(id)", .debug, #function, #file, #line)
      NC.post(.usbCableHasBeenAdded, object: self as Any?)
    }
  }
  /// Remove this UsbCable
  ///
  /// - Parameters:
  ///   - callback:           ReplyHandler (optional)
  ///
  public func remove(callback: ReplyHandler? = nil){
    _radio.sendCommand("usb_cable " + "remove" + " \(id)")
    
    // notify all observers
//    NC.post(.usbCableWillBeRemoved, object: self as Any?)
  }
  
  // ----------------------------------------------------------------------------
  // Private methods

  /// Send a command to Set a USB Cable property
  ///
  /// - Parameters:
  ///   - token:      the parse token
  ///   - value:      the new value
  ///
  private func usbCableCmd(_ token: Token, _ value: Any) {
    _radio.sendCommand("usb_cable set " + "\(id) " + token.rawValue + "=\(value)")
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Synchronized storage

  private struct Storage {
      var autoReport = false
      var band = ""
      var dataBits = 0
      var enable = false
      var flowControl = ""
      var name = ""
      var parity = ""
      var pluggedIn = false
      var polarity = ""
      var preamp = ""
      var source = ""
      var sourceRxAnt = ""
      var sourceSlice = 0
      var sourceTxAnt = ""
      var speed = 0
      var stopBits = 0
      var usbLog = false
      var initialized = false
  }

  private let storage = ModelStorage(Storage())

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
      switch key {
      case "autoReport", "band", "dataBits", "enable":
          return false
      case "flowControl", "name", "parity", "pluggedIn":
          return false
      case "polarity", "preamp", "source", "sourceRxAnt":
          return false
      case "sourceSlice", "sourceTxAnt", "speed", "stopBits":
          return false
      case "usbLog":
          return false
      default:
          return super.automaticallyNotifiesObservers(forKey: key)
      }
  }
}

