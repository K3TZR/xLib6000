//
//  Cwx.swift
//  xLib6000
//
//  Created by Douglas Adams on 6/30/15.
//  Copyright © 2015 Douglas Adams. All rights reserved.
//

import Foundation

/// Cwx Class implementation
///
///      creates a Cwx instance to be used by a Client to support the
///      rendering of a Cwx. Cwx objects are added, removed and updated
///      by the incoming TCP messages.
///
public final class Cwx : NSObject, StaticModel {

  // ----------------------------------------------------------------------------
  // MARK: - Public properties
  
  // Keep the existing non-Sendable callback API. Copy handlers under the lock and invoke outside it.
  private let handlerLock = NSLock()
  private var charSent: ((Int) -> Void)?
  private var eraseSent: ((Int, Int) -> Void)?
  private var messageQueued: ((Int, Int) -> Void)?

  public var charSentEventHandler: ((_ index: Int) -> Void)? {
    get { handlerLock.withLock { charSent } }
    set { handlerLock.withLock { charSent = newValue } }
  }

  public var eraseSentEventHandler: ((_ start: Int, _ stop: Int) -> Void)? {
    get { handlerLock.withLock { eraseSent } }
    set { handlerLock.withLock { eraseSent = newValue } }
  }

  public var messageQueuedEventHandler: ((_ sequence: Int, _ bufferIndex: Int) -> Void)? {
    get { handlerLock.withLock { messageQueued } }
    set { handlerLock.withLock { messageQueued = newValue } }
  }

  @objc dynamic public var daxSidetoneEnabled: Bool { storage[\.daxSidetoneEnabled] }
  @objc dynamic public var mfSidetoneEnabled: Bool { storage[\.mfSidetoneEnabled] }

  @objc dynamic public var breakInDelay: Int {
    get { storage[\.breakInDelay] }
    set {
        storage.update(self, \.breakInDelay, \.breakInDelay, newValue) { cwxCmd("delay", newValue) }
    }
  }

  @objc dynamic public var qskEnabled: Bool {
    get { storage[\.qskEnabled] }
    set {
        storage.update(self, \.qskEnabled, \.qskEnabled, newValue) { cwxCmd(.qskEnabled, newValue.as1or0) }
    }
  }

  @objc dynamic public var wpm: Int {
    get { storage[\.wpm] }
    set {
        storage.update(self, \.wpm, \.wpm, newValue) { cwxCmd(.wpm, newValue) }
    }
  }

  // ------------------------------------------------------------------------------
  // MARK: - Internal properties

  private static let macroCount = 12
  internal var kMaxNumberOfMacros: Int { Self.macroCount }

  internal enum Token : String {
    case daxSidetoneEnabled = "dax_sidetone_enabled"
    case mfSidetoneEnabled = "mf_sidetone_enabled"
    case breakInDelay   = "break_in_delay"
    case qskEnabled     = "qsk_enabled"
    case erase
    case sent
    case wpm            = "wpm"
  }

  // ------------------------------------------------------------------------------
  // MARK: - Private properties
  
  private let _log                          = LogProxy.sharedInstance.libMessage
  private let _radio                        : Radio

  // ------------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize Cwx
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///
  init(radio: Radio) {
    _radio = radio
    
    super.init()
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Public instance methods
  
  /// Get the specified Cwx Macro
  ///
  ///     NOTE:
  ///         Macros are numbered 0..<kMaxNumberOfMacros internally
  ///         Macros are numbered 1...kMaxNumberOfMacros in commands
  ///
  /// - Parameters:
  ///   - index:              the index of the macro
  ///   - macro:              on return, contains the text of the macro
  /// - Returns:              true if found, false otherwise
  ///
  public func getMacro(index: Int, macro: inout String) -> Bool {
    if index < 0 || index > kMaxNumberOfMacros - 1 { return false }
    
    macro = storage[\.macros][index]
    return true
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Instance methods
  
  /// Process a Cwx command reply
  ///
  /// - Parameters:
  ///   - command:        the original command
  ///   - seqNum:         the Sequence Number of the original command
  ///   - responseValue:  the response value
  ///   - reply:          the reply
  ///
  func replyHandler(_ command: String, seqNum: UInt, responseValue: String, reply: String) {
    
    // if a block was specified for the "cwx send" command the response is "charPos,block"
    // if no block was given the response is "charPos"
    let values = reply.components(separatedBy: ",")
    
    let components = values.count
    
    // if zero or anything greater than 2 it's an error, log it and ignore the Reply
    guard components == 1 || components == 2 else {
      _log("Cwx, Invalid reply: to \(command)", .warning, #function, #file, #line)
      return
    }
    // get the character position
    let charPos = Int(values[0])
    
    // if not an integer, log it and ignore the Reply
    guard charPos != nil else {
      _log("Cwx, Invalid character position: for \(command)", .warning, #function, #file, #line)
      return
    }

    if components == 1 {
      // 1 component - no block number
      
      // inform the Event Handler (if any), use 0 as a block identifier
      messageQueuedEventHandler?(charPos!, 0)
      
    } else {
      // 2 components - get the block number
      let block = Int(values[1])
      
      // not an integer, log it and ignore the Reply
      guard block != nil else {
        
        _log("Cwx, Invalid block: for \(command)", .warning, #function, #file, #line)
        return
      }
      // inform the Event Handler (if any)
      messageQueuedEventHandler?(charPos!, block!)
    }
  }
  /// Parse Cwx key/value pairs, called by Radio
  ///   Format:
  ///
  ///   PropertiesParser protocol method, executes on the parseQ
  ///
  /// - Parameter properties:       a KeyValuesArray
  ///
  func parseProperties(_ radio: Radio, _ properties: KeyValuesArray)  {
    // process each key/value pair, <key=value>
    for property in properties {
      // is it a Macro?
      if property.key.hasPrefix("macro") && property.key.lengthOfBytes(using: String.Encoding.ascii) > 5 {
        
        // YES, get the index
        let oIndex = property.key.firstIndex(of: "o")!
        let numberIndex = property.key.index(after: oIndex)
        let index = Int( property.key[numberIndex...] ) ?? 0
        
        // ignore invalid indexes
        if index < 1 || index > kMaxNumberOfMacros { continue }
        
        // update the macro after "unFixing" the string
        storage.modify { $0.macros[index - 1] = property.value.unfix() }
        
      } else {
        // Check for Unknown Keys
        guard let token = Token(rawValue: property.key) else {
          // log it and ignore the Key
          _log("Cwx, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
          continue
        }
        // Known tokens, in alphabetical order
        switch token {
          
        case .daxSidetoneEnabled: storage.update(self, \.daxSidetoneEnabled, \.daxSidetoneEnabled, property.value.bValue)
        case .mfSidetoneEnabled: storage.update(self, \.mfSidetoneEnabled, \.mfSidetoneEnabled, property.value.bValue)
        case .erase:
          let values = property.value.components(separatedBy: ",")
          if values.count != 2 { break }
          let start = Int(values[0])
          let stop = Int(values[1])
          if let start = start, let stop = stop {
            // inform the Event Handler (if any)
            eraseSentEventHandler?(start, stop)
          }
        case .breakInDelay: storage.update(self, \.breakInDelay, \.breakInDelay, property.value.iValue)
        case .qskEnabled:   storage.update(self, \.qskEnabled, \.qskEnabled, property.value.bValue)
        case .wpm:          storage.update(self, \.wpm, \.wpm, property.value.iValue)

        case .sent:         charSentEventHandler?(property.value.iValue)
        }
      }
    }
  }
  /// Clear the character buffer
  ///
  public func clearBuffer() {
    _radio.sendCommand("cwx " + "clear")
  }
  /// Erase "n" characters
  ///
  /// - Parameter numberOfChars:  number of characters to erase
  ///
  public func erase(numberOfChars: Int) {
    _radio.sendCommand("cwx " + "erase \(numberOfChars)")
  }
  /// Erase "n" characters
  ///
  /// - Parameters:
  ///   - numberOfChars:          number of characters to erase
  ///   - radioIndex:             ???
  ///
  public func erase(numberOfChars: Int, radioIndex: Int) {
    _radio.sendCommand("cwx " + "erase \(numberOfChars)" + " \(radioIndex)")
  }
  /// Insert a string of Cw, optionally with a block
  ///
  /// - Parameters:
  ///   - string:                 the text to insert
  ///   - index:                  the index at which to insert the messagek
  ///   - block:                  an optional block
  ///
  public func insert(_ string: String, index: Int, block: Int? = nil) {
    // replace spaces with 0x7f
    let msg = String(string.map { $0 == " " ? "\u{7f}" : $0 })
    
    if let block = block {
      _radio.sendCommand("cwx insert " + "\(index) \"" + msg + "\" \(block)", replyTo: replyHandler)
      
    } else {
      _radio.sendCommand("cwx insert " + "\(index) \"" + msg + "\"", replyTo: replyHandler)
    }
  }
  /// Save the specified Cwx Macro and tell the Radio (hardware)
  ///
  ///     NOTE:
  ///         Macros are numbered 0..<kMaxNumberOfMacros internally
  ///         Macros are numbered 1...kMaxNumberOfMacros in commands
  ///
  /// - Parameters:
  ///   - index:              the index of the macro
  ///   - msg:                the text of the macro
  /// - Returns:              true if found, false otherwise
  ///
  public func saveMacro(index: Int, msg: String) -> Bool {
    if index < 0 || index > kMaxNumberOfMacros - 1 { return false }
    
    storage.modify { $0.macros[index] = msg }
    _radio.sendCommand("cwx macro " + "save \(index+1)" + " \"" + msg + "\"")
    
    return true
  }
  /// Send a string of Cw, optionally with a block
  ///
  /// - Parameters:
  ///   - string:         the text to send
  ///   - block:          an optional block
  ///
  public func send(_ string: String, block: Int? = nil) {
    // replace spaces with 0x7f
    let msg = String(string.map { $0 == " " ? "\u{7f}" : $0 })
    
    if let block = block {
      _radio.sendCommand("cwx send " + "\"" + msg + "\" \(block)", replyTo: replyHandler)
      
    } else {
      _radio.sendCommand("cwx send " + "\"" + msg + "\"", replyTo: replyHandler)
    }
  }
  /// Send the specified Cwx Macro
  ///
  /// - Parameters:
  ///   - index: the index of the macro
  ///   - block: an optional block ( > 0)
  ///
  public func sendMacro(index: Int, block: Int? = nil) {
    if index < 0 || index > kMaxNumberOfMacros { return }
    
    if let block = block {
      _radio.sendCommand("cwx macro " + "send \(index) \(block)", replyTo: replyHandler)
      
    } else {
      _radio.sendCommand("cwx macro " + "send \(index)", replyTo: replyHandler)
    }
  }

  // ----------------------------------------------------------------------------
  // MARK: - Private methods

  /// Set a Cwx property on the Radio
  ///
  /// - Parameters:
  ///   - token:      the parse token
  ///   - value:      the new value
  ///
  private func cwxCmd(_ token: Token, _ value: Any) {
    _radio.sendCommand("cwx " + token.rawValue + " \(value)")
  }
  /// Send a command to Set a Cwx property
  ///
  /// - Parameters:
  ///   - token:      a String
  ///   - value:      the new value
  ///
  private func cwxCmd(_ token: String, _ value: Any) {
    _radio.sendCommand("cwx " + token + " \(value)")
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Synchronized storage

  private struct Storage {
      var daxSidetoneEnabled = false
      var mfSidetoneEnabled = false
      var breakInDelay = 0
      var qskEnabled = false
      var wpm = 0
      var macros = [String](repeating: "", count: Cwx.macroCount)
  }

  private let storage = ModelStorage(Storage())

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
      switch key {
      case "daxSidetoneEnabled", "mfSidetoneEnabled": return false
      case "breakInDelay", "qskEnabled", "wpm":
          return false
      default:
          return super.automaticallyNotifiesObservers(forKey: key)
      }
  }
}
