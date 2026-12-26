//
//  LogProxy.swift
//  CommonCode
//
//  Created by Douglas Adams on 9/6/15.
//  Copyright © 2018 Douglas Adams & Mario Illgen. All rights reserved.
//

import Foundation

// ----------------------------------------------------------------------------
// MARK: - LogProxy implementation
//
//      provides a singleton Log instance which optionally, given a delegate,
//      forwards log messages to the Client for processing by the Client's
//      choice (if any) of logging software
//
// ----------------------------------------------------------------------------

public final class LogProxy {
    
    // ----------------------------------------------------------------------------
    // MARK: - Public properties
    
    private let delegateLock = NSLock()
    private weak var weakDelegate: LogHandler?
    public var delegate: LogHandler? {
        get { delegateLock.withLock { weakDelegate } }
        set { delegateLock.withLock { weakDelegate = newValue } }
    }
    
    // ----------------------------------------------------------------------------
    // MARK: - Singleton
    
    private static let sharedStorage = SingletonStorage(LogProxy())

    public static var sharedInstance: LogProxy {
        get { sharedStorage.instance }
        set { sharedStorage.instance = newValue }
    }
    
    private init() {
        // "private" prevents others from calling init()
    }
    
    // ----------------------------------------------------------------------------
    // MARK: - Public methods
    
    public func libMessage(_ msg: String, _ level: MessageLevel, _ function: StaticString, _ file: StaticString, _ line: Int ) {
        logMessage("(" + Api.kName.prefix(4) + ") " + msg, level, function, file, line)
    }
    
    /// Create an entry in a Log (if any).
    /// - Parameters:
    ///   - msg:        a message String
    ///   - level:      the severity level
    ///   - function:   the function where the message originated
    ///   - file:       the file where the message originated
    ///   - line:       the line where the message originated
    ///
    public func logMessage(_ msg: String, _ level: MessageLevel, _ function: StaticString, _ file: StaticString, _ line: Int ) {
        // pass the entry to the delegate (if any)
        if let delegate {
            delegate.logMessage(msg, level, function, file, line)
            
        } else {
            let state = Api.sharedInstance.nsLogState
            
            switch state {
            case .normal:                   NSLog(Api.kName.prefix(4) + ": " + msg)
            case .limited (let exceptions): exceptions.forEach { if URL(fileURLWithPath: file.description).lastPathComponent == $0 { NSLog(Api.kName.prefix(4) + ": " + msg) }}
            case .none:                     break
            }
        }
    }
}

public enum MessageLevel: Int, Sendable {
    case debug = -2
    case verbose = -1
    case info = 0
    case warning = 1
    case error = 2
    case severe = 3
    
    /// Return the MessageLevel of a Flex Command response
    /// - Parameters:
    ///   - response:           the Flex response as a hex String
    /// - Returns:              the equivalent xLib6000 MessageLevel
    ///
    public static func from(_ response: String) -> MessageLevel {
        var value = MessageLevel.verbose            // "1" is converted to .verbose
        
        // is the response "informational"
        if response.first != "1" {
            // NO, convert the hex String to an Int
            let number = Int(response, radix: 16) ?? 0
            
            // mask out the error status (bits 24-25) & slide right
            let bitValue =  ( number & 0x03000000 ) >> 24
            
            // convert to a Message Level
            value = MessageLevel(rawValue: bitValue)!
        }
        return value
    }    
    public var prefix :String {
        switch self {

        case .debug:    return String(repeating: " ", count: 2)
        case .verbose:  return String(repeating: " ", count: 0)
        case .info:     return String(repeating: " ", count: 3)
        case .warning:  return String(repeating: " ", count: 0)
        case .error:    return String(repeating: " ", count: 2)
        case .severe:   return String(repeating: " ", count: 1)
        }
    }
}

