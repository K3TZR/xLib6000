//
//  Gps.swift
//  xLib6000
//
//  Created by Douglas Adams on 8/15/17.
//  Copyright © 2017 Douglas Adams. All rights reserved.
//

import Foundation

/// Gps Class implementation
///
///      creates a Gps instance to be used by a Client to support the
///      processing of the internal Gps (if installed). Gps objects are added,
///      removed and updated by the incoming TCP messages.
///
public final class Gps : NSObject, StaticModel {

  // ----------------------------------------------------------------------------
  // MARK: - Static properties
  
  static let kGpsCmd                        = "radio gps "
  
  // ----------------------------------------------------------------------------
  // MARK: - Public properties
  
  @objc dynamic public var altitude       : String  { storage[\.altitude] }
  @objc dynamic public var frequencyError : Double  { storage[\.frequencyError] }
  @objc dynamic public var grid           : String  { storage[\.grid] }
  @objc dynamic public var latitude       : String  { storage[\.latitude] }
  @objc dynamic public var longitude      : String  { storage[\.longitude] }
  @objc dynamic public var speed          : String  { storage[\.speed] }
  @objc dynamic public var status         : Bool    { storage[\.status] }
  @objc dynamic public var time           : String  { storage[\.time] }
  @objc dynamic public var track          : Double  { storage[\.track] }
  @objc dynamic public var tracked        : Bool    { storage[\.tracked] }
  @objc dynamic public var visible        : Bool    { storage[\.visible] }

  // ----------------------------------------------------------------------------
  // MARK: - Internal properties

  enum Token: String {
    case altitude
    case frequencyError = "freq_error"
    case grid
    case latitude = "lat"
    case longitude = "lon"
    case speed
    case status
    case time
    case track
    case tracked
    case visible
  }

  // ----------------------------------------------------------------------------
  // MARK: - Private properties
  
  private let _log        = LogProxy.sharedInstance.libMessage
  private let _radio      : Radio

  // ----------------------------------------------------------------------------
  // MARK: - Class methods
  
  /// Gps Install
  ///
  /// - Parameters:
  ///   - callback:           ReplyHandler (optional)
  ///
  public class func gpsInstall(callback: ReplyHandler? = nil) {
    Api.sharedInstance.send(kGpsCmd + "install", replyTo: callback)
  }
  /// Gps Un-Install
  ///
  /// - Parameters:
  ///   - callback:           ReplyHandler (optional)
  ///
  public class func gpsUnInstall(callback: ReplyHandler? = nil) {
    Api.sharedInstance.send(kGpsCmd + "uninstall", replyTo: callback)
  }

  // ------------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize Gps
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

  /// Parse a Gps status message
  ///   Format: <"lat", value> <"lon", value> <"grid", value> <"altitude", value> <"tracked", value> <"visible", value> <"speed", value>
  ///         <"freq_error", value> <"status", "Not Present" | "Present"> <"time", value> <"track", value>
  ///
  ///   PropertiesParser protocol method, executes on the parseQ
  ///
  /// - Parameter properties:       a KeyValuesArray
  ///
  func parseProperties(_ radio: Radio, _ properties: KeyValuesArray) {
    // process each key/value pair, <key=value>
    for property in properties {      
      // Check for Unknown Keys
      guard let token = Token(rawValue: property.key)  else {
        // log it and ignore the Key
        _log("Gps, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // Known tokens, in alphabetical order
      switch token {
      case .altitude:       storage.update(self, \.altitude, \.altitude, property.value)
      case .frequencyError: storage.update(self, \.frequencyError, \.frequencyError, property.value.dValue)
      case .grid:           storage.update(self, \.grid, \.grid, property.value)
      case .latitude:       storage.update(self, \.latitude, \.latitude, property.value)
      case .longitude:      storage.update(self, \.longitude, \.longitude, property.value)
      case .speed:          storage.update(self, \.speed, \.speed, property.value)
      case .status:         storage.update(self, \.status, \.status, property.value == "present" ? true : false)
      case .time:           storage.update(self, \.time, \.time, property.value)
      case .track:          storage.update(self, \.track, \.track, property.value.dValue)
      case .tracked:        storage.update(self, \.tracked, \.tracked, property.value.bValue)
      case .visible:        storage.update(self, \.visible, \.visible, property.value.bValue)
      }
    }
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Synchronized storage

  private struct Storage {
      var altitude = ""
      var frequencyError: Double = 0.0
      var grid = ""
      var latitude = ""
      var longitude = ""
      var speed = ""
      var status = false
      var time = ""
      var track: Double = 0.0
      var tracked = false
      var visible = false
  }

  private let storage = ModelStorage(Storage())

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
      switch key {
      case "altitude", "frequencyError", "grid", "latitude":
          return false
      case "longitude", "speed", "status", "time":
          return false
      case "track", "tracked", "visible":
          return false
      default:
          return super.automaticallyNotifiesObservers(forKey: key)
      }
  }
}
