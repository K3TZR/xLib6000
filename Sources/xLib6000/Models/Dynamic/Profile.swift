//
//  Profile.swift
//  xLib6000
//
//  Created by Douglas Adams on 8/17/17.
//  Copyright © 2017 Douglas Adams. All rights reserved.
//

import Foundation

public typealias ProfileId                   = String
public typealias ProfileName                 = String

/// Profile Class implementation
///
///      creates a Profiles instance to be used by a Client to support the
///      processing of the profiles. Profile objects are added, removed and
///      updated by the incoming TCP messages. They are collected in the profiles
///      collection on the Radio object.
///
public final class Profile                  : NSObject, StaticModel {

  // ----------------------------------------------------------------------------
  // MARK: - Static properties
  
  public static let kGlobal                 = "global"
  public static let kMic                    = "mic"
  public static let kTx                     = "tx"

  // ----------------------------------------------------------------------------
  // MARK: - Public properties
  
  public let id                             : ProfileId

  @objc dynamic public var selection: ProfileName {
    get { storage[\.selection] }
    set {
        storage.update(self, \.selection, \.selection, newValue) { profileCmd(newValue) }
    }
  }

  @objc dynamic public var list: [ProfileName] { _list }

  public enum Group : String {
    case global
    case mic
    case tx
  }
  public enum Token: String {
    case list       = "list"
    case selection  = "current"
  }

  // ----------------------------------------------------------------------------
  // MARK: - Internal properties
  
  var _list: [ProfileName] {
      get { storage[\.list] }
      set { storage.update(self, \.list, \.list, newValue) }
  }

  // ----------------------------------------------------------------------------
  // MARK: - Private properties
  
  private let _log                          = LogProxy.sharedInstance.libMessage
  private let _radio                        : Radio

  // ------------------------------------------------------------------------------
  // MARK: - Class methods
  
  /// Parse a Profile status message
  ///   Format: global list=<value>^<value>^...<value>^
  ///   Format: global current=<value>
  ///   Format: tx list=<value>^<value>^...<value>^
  ///   Format: tx current=<value>
  ///   Format: mic list=<value>^<value>^...<value>^
  ///   Format: mic current=<value>
  ///
  ///   StatusParser protocol method, executes on the parseQ
  ///
  /// - Parameters:
  ///   - keyValues:          a KeyValuesArray
  ///   - radio:              the current Radio class
  ///   - queue:              a parse Queue for the object
  ///   - inUse:              false = "to be deleted"
  ///
  class func parseStatus(_ radio: Radio, _ properties: KeyValuesArray, _ inUse: Bool = true) {
    let components = properties[0].key.split(separator: " ")
    
    // get the Id
    let id = String(components[0])

    // check for unknown Keys
    guard let _ = Group(rawValue: id) else {
      // log it and ignore the Key
      LogProxy.sharedInstance.libMessage("Unknown Profile group: \(id)", .warning, #function, #file, #line)
      return
    }
    // remove the Id from the KeyValues
    var adjustedProperties = properties
    adjustedProperties[0].key = String(components[1])
    
    // does the object exist?
    if  radio.profiles[id] == nil {
      // NO, create a new Profile & add it to the Profiles collection
      radio.profiles[id] = Profile(radio: radio, id: id)
    }
    // pass the remaining values to Profile for parsing
    radio.profiles[id]!.parseProperties(radio, adjustedProperties )
  }

  // ------------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize Profile
  ///
  /// - Parameters:
  ///   - radio:              the Radio instance
  ///   - id:                 a Profile Id
  ///
  public init(radio: Radio, id: ProfileId) {
    _radio = radio
    self.id = id
    super.init()
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Instance methods

  /// Parse a Profile status message
  ///
  ///   PropertiesParser protocol method, executes on the parseQ
  ///
  /// - Parameter properties:       a KeyValuesArray
  ///
  func parseProperties(_ radio: Radio, _ properties: KeyValuesArray) {
    //              <-properties[0]->     <--- properties[1] (if any) --->
    //     format:  <global list, "">     <value, "">^<value, "">^...<value, "">^
    //     format:  <global current, "">  <value, "">
    //     format:  <tx list, "">         <value, "">^<value, "">^...<value, "">^
    //     format:  <tx current, "">      <value, "">
    //     format:  <mic list, "">        <value, "">^<value, "">^...<value, "">^
    //     format:  <mic current, "">     <value, "">

    // check for unknown Keys
    guard let token = Token(rawValue: properties[0].key) else {
      // log it and ignore the Key
      _log("Profile, unknown token: \(properties[0].key) = \(properties[0].value)", .warning, #function, #file, #line)
      return
    }
    
    switch token {
    case .list:         let temp = Array(properties[1].key.valuesArray( delimiter: "^" )) ; _list = (temp.last == "" ? Array(temp.dropLast()) : temp)
    case .selection:    storage.update(self, \.selection, \.selection, (properties.count > 1 ? properties[1].key : ""))
      
    }
    // is the Profile initialized?
    if storage.markInitialized(\.initialized, when: { !$0.list.isEmpty }) {

      // notify all observers
      _log("Profile, added: id = \(id)", .debug, #function, #file, #line)
      NC.post(.profileHasBeenAdded, object: self as Any?)
    }
  }
  /// Remove a Profile entry
  ///
  /// - Parameters:
  ///   - token:              profile type
  ///   - name:               profile name
  ///   - callback:           ReplyHandler (optional)
  ///
  public func remove(_ name: String, callback: ReplyHandler? = nil) {
    _radio.sendCommand("profile "  + "\(id)" + " delete \"" + name + "\"", replyTo: callback)
    
    // notify all observers
    NC.post(.profileWillBeRemoved, object: self as Any?)
  }
  /// Save a Profile entry
  ///
  /// - Parameters:
  ///   - token:              profile type
  ///   - name:               profile name
  ///   - callback:           ReplyHandler (optional)
  ///
  public func saveProfile(_ name: String, callback: ReplyHandler? = nil) {
    _radio.sendCommand("profile "  + "\(id)" + " save \"" + name + "\"", replyTo: callback)
  }

  // ----------------------------------------------------------------------------
  // MARK: - Private methods

  /// Set a Profile property on the Radio
  ///
  /// - Parameters:
  ///   - token:      a String
  ///   - value:      the new value
  ///
  private func profileCmd(_ value: Any) {
    _radio.sendCommand("profile "  + id + " load \"\(value)\"")
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Synchronized storage

  private struct Storage {
      var list = [ProfileName]()
      var selection: ProfileId = ""
      var initialized = false
  }

  private let storage = ModelStorage(Storage())

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
      switch key {
      case "list", "selection":
          return false
      default:
          return super.automaticallyNotifiesObservers(forKey: key)
      }
  }
}
