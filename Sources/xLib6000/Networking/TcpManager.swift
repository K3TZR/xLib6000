//
//  TcpManager.swift
//  CommonCode
//
//  Created by Douglas Adams on 8/15/15.
//  Copyright © 2018 Douglas Adams & Mario Illgen. All rights reserved.
//

import Foundation
import Network
import CocoaAsyncSocket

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
final class TcpManager : NSObject, GCDAsyncSocketDelegate {

  private var interfaceAddress = "0.0.0.0"
  var interfaceIpAddress: String { _tcpSendQ.sync { interfaceAddress } }

  // ----------------------------------------------------------------------------
  // MARK: - Internal properties
  
  var isConnected: Bool {
    _tcpSendQ.sync { localSession?.connected ?? _tcpSocket.isConnected }
  }

  // The send queue owns session state and orders commands with their sequence numbers.
  private final class LocalSession {
    let connection: TcpConnection
    let commands = AsyncStream<Data>.makeStream()
    var connected = false
    var reading = false

    init(host: String, port: NWEndpoint.Port) {
      connection = TcpConnection(to: .hostPort(host: NWEndpoint.Host(host), port: port))
    }

    func stop() {
      commands.continuation.finish()
      Task { [connection] in await connection.disconnect() }
    }
  }

  private var localSession: LocalSession?

  deinit {
    localSession?.stop()
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Private properties
  
  private weak var _delegate    : TcpManagerDelegate?

  private var _tcpReceiveQ: DispatchQueue
  private var _tcpSendQ: DispatchQueue
  private var _tcpSocket: GCDAsyncSocket!
  private var _timeout = 0.0   // seconds

  private var _isWan: Bool {
    get { Api.objectQ.sync { __isWan } }
    set { Api.objectQ.sync(flags: .barrier) {__isWan = newValue }}}
  private var _seqNum: UInt {
    get { Api.objectQ.sync { __seqNum } }
    set { Api.objectQ.sync(flags: .barrier) {__seqNum = newValue }}}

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
    
    super.init()
    
    // get a socket & set it's parameters
    _tcpSocket = GCDAsyncSocket(delegate: self, delegateQueue: _tcpReceiveQ)
    _tcpSocket.isIPv4PreferredOverIPv6 = true
    _tcpSocket.isIPv6Enabled = false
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
    _tcpSendQ.sync {
      guard localSession == nil, _tcpSocket.isDisconnected else { return false }
      if !packet.isWan {
        guard !packet.publicIp.isEmpty, let port = UInt16(exactly: packet.port),
              port != 0, let endpointPort = NWEndpoint.Port(rawValue: port) else { return false }
        let session = LocalSession(host: packet.publicIp, port: endpointPort)
        localSession = session
        interfaceAddress = "0.0.0.0"
        _isWan = false
        _seqNum = 0
        startLocal(session, host: packet.publicIp, port: port)
        return true
      }

      let target = packet.requiresHolePunch ? packet.negotiatedHolePunchPort : packet.publicTlsPort
      guard let port = UInt16(exactly: target), port != 0 else { return false }
      _isWan = true
      do {
        if packet.requiresHolePunch {
          guard packet.localInterfaceIP != "0.0.0.0" else { return false }
          let local = packet.localInterfaceIP + ":" + String(port)
          try _tcpSocket.connect(toHost: packet.publicIp, onPort: port, viaInterface: local, withTimeout: _timeout)
        } else {
          try _tcpSocket.connect(toHost: packet.publicIp, onPort: port, withTimeout: _timeout)
        }
        _seqNum = 0
        return true
      } catch {
        return false
      }
    }
  }

  private func startLocal(_ session: LocalSession, host: String, port: UInt16) {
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
            guard self.localSession === session else { return false }
            self.interfaceAddress = ip
            session.connected = true
            return true
          }
          if active { self._delegate?.didConnect(host: host, port: port) }
        }

        // One writer preserves FIFO ordering even when callers send concurrently.
        for await command in session.commands.stream {
          try await session.connection.send(command)
        }
      } catch {
        self?.finishLocal(session, reason: error.localizedDescription)
      }
    }
  }

  private func finishLocal(_ session: LocalSession, reason: String) {
    _tcpSendQ.sync {
      // Only the first of EOF, write failure, or explicit shutdown owns teardown.
      guard localSession === session else { return }
      localSession = nil
      session.stop()
      _tcpReceiveQ.async { [weak self] in
        self?._delegate?.didDisconnect(reason: reason)
      }
    }
  }
  /// Disconnect from the Radio (hardware)
  ///
  func disconnect() {
    if let session = _tcpSendQ.sync(execute: { localSession }) {
      finishLocal(session, reason: "User Initiated")
    } else {
      _tcpSocket.disconnect()
    }
  }
  /// Send a Command to the Radio (hardware)
  ///
  /// - Parameters:
  ///   - cmd:            a Command string
  ///   - diagnostic:     whether to add "D" suffix
  /// - Returns:          the Sequence Number of the Command
  ///
  func send(_ cmd: String, diagnostic: Bool = false) -> UInt {
    var lastSeqNum : UInt = 0
    var command = ""
    
    _tcpSendQ.sync {
      // assemble the command
      command =  "C" + "\(diagnostic ? "D" : "")" + "\(self._seqNum)|" + cmd + "\n"
      
      // send it, no timeout, tag = segNum
      let data = Data(command.utf8)
      if let session = localSession {
        session.commands.continuation.yield(data)
      } else if _isWan {
        _tcpSocket.write(data, withTimeout: -1, tag: Int(_seqNum))
      }
      
      lastSeqNum = _seqNum
      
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
      guard let session = localSession else {
        if _isWan { _tcpSocket.readData(to: GCDAsyncSocket.lfData(), withTimeout: -1, tag: 0) }
        return
      }
      guard session.connected, !session.reading else { return }
      session.reading = true
      Task { [weak self] in
        do {
          while let line = try await session.connection.receiveLine() {
            guard let self else { return }
            guard let text = String(data: line, encoding: .ascii) else { continue }
            self._tcpReceiveQ.sync {
              guard self._tcpSendQ.sync(execute: { self.localSession === session }) else { return }
              self._delegate?.didReceive(text)
            }
          }
          self?.finishLocal(session, reason: "Remote host closed the connection")
        } catch {
          self?.finishLocal(session, reason: error.localizedDescription)
        }
      }
    }
  }
  func secureTheConnection() {
    
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - GCDAsyncSocket Delegate methods
  //            executes on the tcpReceiveQ
  
  /// Called when the TCP/IP connection has been disconnected
  ///
  /// - Parameters:
  ///   - sock:       the disconnected socket
  ///   - err:        the error
  ///
  @objc func socketDidDisconnect(_ sock: GCDAsyncSocket, withError err: Error?) {
    _delegate?.didDisconnect(reason: (err == nil) ? "User Initiated" : err!.localizedDescription)
  }
  /// Called after the TCP/IP connection has been established
  ///
  /// - Parameters:
  ///   - sock:       the socket
  ///   - host:       the host
  ///   - port:       the port
  ///
  @objc func socket(_ sock: GCDAsyncSocket, didConnectToHost host: String, port: UInt16) {
    _tcpSendQ.sync { interfaceAddress = sock.localHost ?? "0.0.0.0" }
    sock.startTLS([GCDAsyncSocketManuallyEvaluateTrust: 1 as NSObject])
  }
  /// Called when data has been read from the TCP/IP connection
  ///
  /// - Parameters:
  ///   - sock:       the socket data was received on
  ///   - data:       the Data
  ///   - tag:        the Tag associated with this receipt
  ///
  @objc func socket(_ sock: GCDAsyncSocket, didRead data: Data, withTag tag: Int) {
    // pass the bytes read to the delegate
    if let text = String(data: data, encoding: .ascii) {
      _delegate?.didReceive(text)
    }
    // trigger the next read
    readNext()
  }
  /**
   * Called after the socket has successfully completed SSL/TLS negotiation.
   * This method is not called unless you use the provided startTLS method.
   *
   * If a SSL/TLS negotiation fails (invalid certificate, etc) then the socket will immediately close,
   * and the socketDidDisconnect:withError: delegate method will be called with the specific SSL error code.
   **/
  /// Called when a socket has been sceured
  ///
  /// - Parameter sock:       the socket that was secured
  ///
  @objc public func socketDidSecure(_ sock: GCDAsyncSocket) {
    // should not happen but...
    guard _isWan else { return }
    
    // now we're connected
    _delegate?.didConnect(host: sock.connectedHost ?? "", port: sock.connectedPort)
  }
  /**
   * Allows a socket delegate to hook into the TLS handshake and manually validate the peer it's connecting to.
   *
   * This is only called if startTLS is invoked with options that include:
   * - GCDAsyncSocketManuallyEvaluateTrust == YES
   *
   * Typically the delegate will use SecTrustEvaluate (and related functions) to properly validate the peer.
   *
   * Note from Apple's documentation:
   *   Because [SecTrustEvaluate] might look on the network for certificates in the certificate chain,
   *   [it] might block while attempting network access. You should never call it from your main thread;
   *   call it only from within a function running on a dispatch queue or on a separate thread.
   *
   * Thus this method uses a completionHandler block rather than a normal return value.
   * The completionHandler block is thread-safe, and may be invoked from a background queue/thread.
   * It is safe to invoke the completionHandler block even if the socket has been closed.
   **/
  @objc public func socket(_ sock: GCDAsyncSocket, didReceive trust: SecTrust, completionHandler: @escaping (Bool) -> Void) {    
    // should not happen but...
    guard _isWan else { completionHandler(false) ; return }
    
    // there are no validations for the radio connection
    completionHandler(true)
  }
  
  // ----------------------------------------------------------------------------
  // *** Backing properties (Do NOT use) ***
  
  private var __isWan   = false
  private var __seqNum  : UInt = 0
}
