//
//  GuiClient.swift
//  
//
//  Created by Douglas Adams on 9/17/20.
//

import Foundation

public struct GuiClient: Sendable {
  
  // ----------------------------------------------------------------------------
  // MARK: - Public properties
    
  public var clientId: String?
  public var handle: Handle
  public var host: String
  public var ip: String
  public var isLocalPtt: Bool
  public var isThisClient: Bool
  public var program: String
  public var station: String
  
  // ----------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize a GuiClient
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///   - id:           a Tnf Id
  ///
  public init(handle: Handle, station: String, program: String, clientId: String? = nil, host: String = "", ip: String = "", isLocalPtt: Bool = false, isThisClient: Bool = false) {
    self.handle = handle
    self.station = station
    self.program = program
    self.clientId = clientId
    self.host = host
    self.ip = ip
    self.isLocalPtt = isLocalPtt
    self.isThisClient = isThisClient
  }
}
