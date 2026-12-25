//
//  Wan.swift
//  xLib6000
//
//  Created by Douglas Adams on 8/17/17.
//  Copyright © 2017 Douglas Adams. All rights reserved.
//

import Foundation

/// Wan Class implementation
///
///      creates a Wan instance to be used by a Client to support the
///      processing of the Wan-related activities. Wan objects are added,
///      removed and updated by the incoming TCP messages.
///
public final class Wan : NSObject, StaticModel {
  
  // ----------------------------------------------------------------------------
  // MARK: - Public properties
  
  @objc dynamic public var radioAuthenticated : Bool { _radioAuthenticated }
  @objc dynamic public var serverConnected    : Bool { _serverConnected }

  // ----------------------------------------------------------------------------
  // MARK: - Internal properties
  
  var _radioAuthenticated: Bool {
      get { storage[\.radioAuthenticated] }
      set { storage.update(self, \.radioAuthenticated, \.radioAuthenticated, newValue) }
  }
  var _serverConnected: Bool {
      get { storage[\.serverConnected] }
      set { storage.update(self, \.serverConnected, \.serverConnected, newValue) }
  }

  enum Token: String {
    case serverConnected    = "server_connected"
    case radioAuthenticated = "radio_authenticated"
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Private properties
  
  private let _log          = LogProxy.sharedInstance.libMessage
  private let _radio        : Radio

  // ------------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize Wan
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

  /// Parse a Wan status message
  ///
  ///   PropertiesParser Protocol method, executes on the parseQ
  ///
  /// - Parameter properties:       a KeyValuesArray
  ///
  func parseProperties(_ radio: Radio, _ properties: KeyValuesArray) {
    // process each key/value pair, <key=value>
    for property in properties {
      // Check for Unknown Keys
      guard let token = Token(rawValue: property.key)  else {
        // log it and ignore the Key
        _log("Wan, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // Known tokens, in alphabetical order
      switch token {
        
      case .serverConnected:    _serverConnected = property.value.bValue
      case .radioAuthenticated: _radioAuthenticated = property.value.bValue 
      }
    }
    // is it initialized?
    if storage.markInitialized(\.initialized) {

      // notify all observers
      _log("Wan, status: ServerConnected = \(_serverConnected), RadioAuthenticated = \(_radioAuthenticated)", .debug, #function, #file, #line)
      NC.post(.wanHasBeenAdded, object: self as Any?)
    }
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Synchronized storage

  private struct Storage {
      var radioAuthenticated = false
      var serverConnected = false
      var initialized = false
  }

  private let storage = ModelStorage(Storage())

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
      switch key {
      case "radioAuthenticated", "serverConnected":
          return false
      default:
          return super.automaticallyNotifiesObservers(forKey: key)
      }
  }
}
