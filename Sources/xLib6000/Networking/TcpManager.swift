//
//  TcpManager.swift
//  CommonCode
//
//  Created by Douglas Adams on 8/15/15.
//  Copyright © 2018 Douglas Adams & Mario Illgen. All rights reserved.
//

import Foundation
import Network

public typealias SequenceNumber = UInt
public typealias ReplyHandler = (_ command: String, _ seqNumber: SequenceNumber, _ responseValue: String, _ reply: String) -> Void
public typealias ReplyTuple = (replyTo: ReplyHandler?, command: String)


/// Delegate protocol for the TcpManager class
///
protocol TcpManagerDelegate: AnyObject {

  // if any of theses are not needed, implement a stub in the delegate that does nothing

  /// A Tcp message was received the Radio
  ///
  /// - Parameter text:             text of the message
  ///
  func didReceive(_ text: String)

  /// A Tcp message was sent to the Radio
  ///
  /// - Parameter text:             text of the message
  ///
  func didSend(_ text: String)

  /// Process a Tcp connection
  ///
  /// - Parameters:
  ///   - host:                     host Ip address
  ///   - port:                     host Port number
  ///   - error:                    error message (may be blank)
  ///
  func didConnect(host: String, port: UInt16)
  /// Process a Tcp disconnection
  ///
  /// - Parameters:
  ///   - reason:                   explanation
  ///
  func didDisconnect(reason: String)
}

///  TcpManager Class implementation
///
///      manages all TCP communication between the API and the Radio (hardware)
///
// The serial send queue owns all mutable connection state. The weak delegate
// is assigned only during initialization and callbacks run outside that queue.
final class TcpManager: @unchecked Sendable {

  private var interfaceAddress = "0.0.0.0"
  var interfaceIpAddress: String { _tcpSendQ.sync { interfaceAddress } }

  // ----------------------------------------------------------------------------
  // MARK: - Internal properties

  var isConnected: Bool {
    _tcpSendQ.sync { connected }
  }

  // The send queue owns session state and orders commands with their sequence numbers.
  private final class Session: Sendable {
    let connection: TcpConnection
    let commands = AsyncStream<Data>.makeStream()

    init(remote: NWEndpoint, tls: Bool, local: NWEndpoint?) {
      connection = TcpConnection(to: remote, tls: tls ? NWProtocolTLS.Options() : nil, local: local)
    }

    func stop() {
      commands.continuation.finish()
      Task { [connection] in await connection.disconnect() }
    }
  }

  private var activeSession: Session?
  private var connected = false
  private var reading = false

  deinit {
    activeSession?.stop()
  }

  // ----------------------------------------------------------------------------
  // MARK: - Private properties

  private weak var _delegate    : TcpManagerDelegate?

  private let _tcpReceiveQ: DispatchQueue
  private let _tcpSendQ: DispatchQueue
  private let _timeout: Double
  private var _seqNum: UInt = 0

  // ----------------------------------------------------------------------------
  // MARK: - Initialization

  /// Initialize a TcpManager
  ///
  /// - Parameters:
  ///   - tcpReceiveQ:    a serial Queue for Tcp receive activity
  ///   - tcpSendQ:       a serial Queue for Tcp send activity
  ///   - delegate:       a delegate for Tcp activity
  ///   - timeout:        connection timeout (seconds)
  ///
  init(tcpReceiveQ: DispatchQueue, tcpSendQ: DispatchQueue, delegate: TcpManagerDelegate, timeout: Double = 0.5) {
    _tcpReceiveQ = tcpReceiveQ
    _tcpSendQ = tcpSendQ
    _delegate = delegate
    _timeout = timeout
  }

  // ----------------------------------------------------------------------------
  // MARK: - Internal methods

  /// Attempt to connect to the Radio (hardware)
  ///
  /// - Parameters:
  ///   - packet:                 a DiscoveryPacket instance
  /// - Returns:                  success / failure
  ///
  func connect(_ packet: DiscoveryPacket) -> Bool {
    if !packet.isWan {
      return open(host: packet.publicIp, port: packet.port, tls: false)
    }
    let port = packet.requiresHolePunch ? packet.negotiatedHolePunchPort : packet.publicTlsPort
    let localIP = packet.requiresHolePunch ? packet.localInterfaceIP : nil
    return open(host: packet.publicIp, port: port, tls: true, localIP: localIP)
  }

  /// SmartLink uses the same ordered transport with unnumbered, LF-terminated commands.
  func connectSmartLink(host: String, port: Int, registration: String) -> Bool {
    open(host: host, port: port, tls: true, registration: registration)
  }

  private func open(host: String, port: Int, tls: Bool, localIP: String? = nil,
                    registration: String? = nil) -> Bool {
    guard !host.isEmpty, let number = UInt16(exactly: port), number != 0,
          let endpointPort = NWEndpoint.Port(rawValue: number) else { return false }
    var local: NWEndpoint?
    var remoteHost = NWEndpoint.Host(host)
    if let localIP {
      // Name resolution can select a different source port. Hole punching needs a numeric peer.
      guard let address = IPv4Address(localIP), address != .any,
            let peer = IPv4Address(host), peer != .any else { return false }
      remoteHost = .ipv4(peer)
      local = .hostPort(host: .ipv4(address), port: endpointPort)
    }
    return _tcpSendQ.sync {
      guard activeSession == nil else { return false }
      let remote = NWEndpoint.hostPort(host: remoteHost, port: endpointPort)
      let session = Session(remote: remote, tls: tls, local: local)
      activeSession = session
      interfaceAddress = "0.0.0.0"
      _seqNum = 0
      if let registration {
        session.commands.continuation.yield(Data((registration + "\n").utf8))
      }
      startSession(session, host: host, port: number, smartLink: registration != nil)
      return true
    }
  }

  func sendSmartLink(_ command: String) {
    _tcpSendQ.sync {
      guard let session = activeSession, connected else { return }
      session.commands.continuation.yield(Data((command + "\n").utf8))
    }
  }

  private func startSession(_ session: Session, host: String, port: UInt16, smartLink: Bool) {
    let timeout = _timeout
    Task { [weak self] in
      do {
        try await session.connection.connect(timeout: .seconds(timeout))
        guard case let .hostPort(address, _) = await session.connection.localEndpoint else {
          throw POSIXError(.EADDRNOTAVAIL)
        }
        let ip = String(describing: address).split(separator: "%").first.map(String.init) ?? ""
        self?._tcpReceiveQ.async { [weak self] in
          guard let self else { return }
          let active = self._tcpSendQ.sync {
            guard self.activeSession === session else { return false }
            self.interfaceAddress = ip
            self.connected = true
            return true
          }
          if active { self._delegate?.didConnect(host: host, port: port) }
        }

        // One writer preserves FIFO ordering even when callers send concurrently.
        for await command in session.commands.stream {
          if smartLink && timeout > 0 {
            try await session.connection.send(command, timeout: .seconds(timeout))
          } else {
            try await session.connection.send(command)
          }
        }
      } catch {
        self?.finishSession(session, reason: error.localizedDescription)
      }
    }
  }

  private func finishSession(_ session: Session, reason: String) {
    _tcpSendQ.sync {
      // Only the first of EOF, write failure, or explicit shutdown owns teardown.
      guard activeSession === session else { return }
      activeSession = nil
      connected = false
      reading = false
      session.stop()
      _tcpReceiveQ.async { [weak self] in
        self?._delegate?.didDisconnect(reason: reason)
      }
    }
  }
  /// Disconnect from the Radio (hardware)
  ///
  func disconnect() {
    if let session = _tcpSendQ.sync(execute: { activeSession }) {
      finishSession(session, reason: "User Initiated")
    }
  }
  /// Send a Command to the Radio (hardware)
  ///
  /// - Parameters:
  ///   - cmd:            a Command string
  ///   - diagnostic:     whether to add "D" suffix
  /// - Returns:          the Sequence Number of the Command
  ///
  /// Register the radio's reply before publishing the command to the transport.
  /// Registration runs on the send queue and must not call out to delegates.
  @discardableResult
  func send(_ cmd: String, diagnostic: Bool = false, register: (UInt) -> Void = { _ in }) -> UInt {
    var lastSeqNum : UInt = 0
    var command = ""

    _tcpSendQ.sync {
      // assemble the command
      command =  "C" + "\(diagnostic ? "D" : "")" + "\(self._seqNum)|" + cmd + "\n"

      // send it, no timeout, tag = segNum
      let data = Data(command.utf8)
      lastSeqNum = _seqNum
      register(lastSeqNum)
      activeSession?.commands.continuation.yield(data)

      // increment the Sequence Number
      _seqNum += 1
    }
    self._delegate?.didSend(command)

    // return the Sequence Number of the last command
    return lastSeqNum
  }
  /// Read the next data block (with an indefinite timeout)
  ///
  func readNext() {
    _tcpSendQ.sync {
      guard let session = activeSession else { return }
      guard connected, !reading else { return }
      reading = true
      Task { [weak self] in
        do {
          while let line = try await session.connection.receiveLine() {
            guard let self else { return }
            guard let text = String(data: line, encoding: .ascii) else { continue }
            self._tcpReceiveQ.sync {
              guard self._tcpSendQ.sync(execute: { self.activeSession === session }) else { return }
              self._delegate?.didReceive(text)
            }
          }
          self?.finishSession(session, reason: "Remote host closed the connection")
        } catch {
          self?.finishSession(session, reason: error.localizedDescription)
        }
      }
    }
  }
}
