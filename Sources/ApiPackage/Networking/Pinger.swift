//
//  Pinger.swift
//  CommonCode
//
//  Created by Douglas Adams on 12/14/16.
//  Copyright © 2018 Douglas Adams & Mario Illgen. All rights reserved.
//

import Foundation
import Synchronization

///  Pinger Class implementation
///
///      generates "ping" messages every kPingInterval second(s)
///      if no reply is received after kTimeoutInterval
///      sends a .tcpPingTimeout Notification
///
final class Pinger: NSObject {

    private static let kPingInterval              = 1
    private static let kTimeoutInterval           = 30.0

    // MARK: - Private properties

    struct State {
        enum Action: Equatable {
            case ping
            case timeout(TimeInterval)
            case none
        }

        private var responses = 0
        private var lastReply: Date
        private var stopped = false

        init(now: Date = Date()) {
            lastReply = now
        }

        mutating func stop() {
            stopped = true
        }

        mutating func recordReply(at now: Date) -> Bool {
            guard !stopped else { return false }
            lastReply = now
            responses += 1
            return responses == 2
        }

        mutating func tick(at now: Date) -> Action {
            guard !stopped else { return .none }
            let elapsed = now.timeIntervalSince(lastReply)
            guard elapsed > Pinger.kTimeoutInterval else { return .ping }
            stopped = true
            return .timeout(elapsed)
        }
    }

    private let state = Mutex(State())
    private let timer = DispatchSource.makeTimerSource(queue: DispatchQueue(label: Api.kName + ".pingQ"))
    private let _tcpManager: TcpManager
    private let _log                          = LogProxy.sharedInstance.libMessage

    // MARK: - Initialization

    /// Initialize a Pinger
    ///
    /// - Parameters:
    ///   - tcpManager:     a TcpManager class instance
    ///
    init(tcpManager: TcpManager) {
        _tcpManager = tcpManager
        super.init()

        // start pinging
        start()
    }

    // MARK: - Internal methods

    /// Stop the Pinger
    ///
    func stop() {
        // stop Pinging
        state.withLock { $0.stop() }
        timer.cancel()
        _log("Pinger: stopped", .debug, #function, #file, #line)
    }

    /// Process the Response to a Ping
    ///
    func pingReply(_ command: String, seqNum: UInt, responseValue: String, reply: String) {
        let ready = state.withLock { $0.recordReply(at: Date()) }
        if ready { NC.post(.tcpPingResponse, object: nil) }
    }

    // MARK: - Private methods

    /// Start the Pinger
    ///
    private func start() {
        _log("Pinger: started", .debug, #function, #file, #line)

        // tell the Radio to expect pings
        Api.sharedInstance.send("keepalive enable")

        timer.schedule(deadline: .now(), repeating: .seconds(Pinger.kPingInterval))
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            switch state.withLock({ $0.tick(at: Date()) }) {
            case .none:
                return
            case .timeout(let elapsed):
                NC.post(.tcpPingTimeout, object: nil)
                let interval = String(format: "%02.1f", elapsed)
                _log("Pinger: timeout, interval = \(interval)", .debug, #function, #file, #line)
                stop()
            case .ping:
                Api.sharedInstance.send("ping", replyTo: pingReply)
            }
        }
        NC.post(.tcpPingStarted, object: nil)
        timer.activate()
    }
}
