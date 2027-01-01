//
//  UdpManager.swift
//  CommonCode
//
//  Created by Douglas Adams on 8/15/15.
//  Copyright © 2018 Douglas Adams & Mario Illgen. All rights reserved.
//

import Foundation
import Synchronization

/// Delegate protocol for the UdpManager class
///
protocol UdpManagerDelegate: AnyObject {

  // if any of theses are not needed, implement a stub in the delegate that does nothing

  /// Process a Udp bind
  ///
  /// - Parameters:
  ///   - receivePort:              Port for UDP receive
  ///   - sendPort:                 Port for UDP send
  ///
  func didBind(receivePort: UInt16, sendPort: UInt16)

  /// Process a Udp unbind
  ///
  /// - Parameters:
  ///   - reason:                   explanation
  ///
  func didUnbind(reason: String)

  /// Process a Udp Vita packet
  ///
  /// - Parameter vita:             a Vita packet
  ///
  func udpStreamHandler(_ vita: Vita)
}

//  UDP Manager Class implementation
//
//      manages all Udp communication between the API and the Radio (hardware)
//
// Session access is mutex-protected. The weak delegate is assigned only at
// initialization and receives packets serially, outside the session lock.
final class UdpManager: @unchecked Sendable {
    static let kUdpSendPort: UInt16 = 4991

    private struct Session {
        let id: UUID
        let socket: UdpSocket
        let destination: UdpSocket.Endpoint
        var registration: DispatchSourceTimer?
        var registered = false
    }

    private let session = Mutex<Session?>(nil)
    private weak var delegate: UdpManagerDelegate?
    private let log = LogProxy.sharedInstance.libMessage
    private let receiveQueue: DispatchQueue
    private let registrationQueue: DispatchQueue
    private let streamQueue = DispatchQueue(label: Api.kName + ".streamQ", qos: .userInteractive)
    private let preferredPort: UInt16

    var udpSuccessfulRegistration: Bool {
        session.withLock { $0?.registered == true }
    }

    init(udpReceiveQ: DispatchQueue, udpRegisterQ: DispatchQueue, delegate: UdpManagerDelegate,
         udpRcvPort: UInt16 = 4991) {
        receiveQueue = udpReceiveQ
        registrationQueue = udpRegisterQ
        self.delegate = delegate
        preferredPort = udpRcvPort
    }

    deinit {
        closeSession()
    }

    func sendData(_ data: Data) {
        send(data, registrationFor: nil)
    }

    private func send(_ data: Data, registrationFor id: UUID?) {
        do {
            // Keep the socket and registration timer inside their owning session.
            // A pending retry must never send through a replacement binding.
            try session.withLock { current in
                guard let current else { return }
                if let id, current.id != id || current.registered { return }
                try current.socket.send(data, to: current.destination)
            }
        } catch {
            log("UdpManager, send failed: \(error.localizedDescription)", .error, #function, #file, #line)
        }
    }

    /// The radio destination stays fixed even when the preferred receive port is busy.
    func bind(_ packet: DiscoveryPacket, clientHandle: Handle? = nil) -> Bool {
        let holePunch = packet.isWan && packet.requiresHolePunch
        let target = holePunch ? packet.negotiatedHolePunchPort : packet.publicUdpPort
        guard let sendPort = packet.isWan ? UInt16(exactly: target) : Self.kUdpSendPort,
              sendPort != 0, !packet.publicIp.isEmpty else { return false }
        let destination = UdpSocket.Endpoint(host: packet.publicIp, port: sendPort)
        let firstPort = packet.isWan ? sendPort : preferredPort
        let id = UUID()

        let boundPort = session.withLock { current -> UInt16? in
            guard current == nil else { return nil }
            for offset in 0..<(holePunch ? 1 : 20) {
                guard let port = UInt16(exactly: Int(firstPort) + offset) else { break }
                do {
                    let socket = try UdpSocket(port: port, queue: receiveQueue) { [weak self] result in
                        switch result {
                        case .success(let datagram):
                            self?.receive(datagram.data, sessionID: id)
                        case .failure(let error):
                            self?.log(
                                "UdpManager, receive failed: \(error.localizedDescription)", .error, #function,
                                #file, #line)
                        }
                    }
                    current = Session(id: id, socket: socket, destination: destination)
                    return socket.localPort
                } catch {
                    continue
                }
            }
            return nil
        }

        guard let boundPort else {
            log("UdpManager, unable to bind starting at port \(firstPort)", .error, #function, #file, #line)
            return false
        }
        // Api may start WAN registration synchronously from this callback.
        delegate?.didBind(receivePort: boundPort, sendPort: sendPort)
        return true
    }

    func unbind(reason: String) {
        closeSession()
        // Api also needs this transition when TCP fails before UDP binds.
        delegate?.didUnbind(reason: reason)
    }

    private func closeSession() {
        session.withLock { current in
            current?.registration?.cancel()
            current?.socket.close()
            current = nil
        }
    }

    /// Retry every 50 ms until a Flex VITA packet arrives or this binding ends.
    func register(clientHandle: Handle?) {
        guard let clientHandle else {
            log("UdpManager, missing client handle", .error, #function, #file, #line)
            return
        }
        let command = Data("client udp_register handle=\(clientHandle.hex)".utf8)
        session.withLock { current in
            guard let id = current?.id, current?.registered == false, current?.registration == nil else { return }
            let timer = DispatchSource.makeTimerSource(queue: registrationQueue)
            timer.schedule(deadline: .now(), repeating: .milliseconds(50))
            timer.setEventHandler { [weak self] in
                self?.send(command, registrationFor: id)
            }
            current?.registration = timer
            timer.activate()
        }
    }

    private func receive(_ data: Data, sessionID: UUID) {
        streamQueue.async { [weak self] in
            guard let self, let vita = Vita.decodeFrom(data: data), vita.oui == Vita.kFlexOui else { return }
            // A queued packet from an old socket must not register a replacement session.
            let active = self.session.withLock { current in
                guard current?.id == sessionID else { return false }
                if current?.registered == false {
                    current?.registered = true
                    current?.registration?.cancel()
                    current?.registration = nil
                }
                return true
            }
            guard active else { return }
            switch vita.packetType {
            case .ifDataWithStream, .extDataWithStream:
                self.delegate?.udpStreamHandler(vita)
            case .ifData, .extData, .ifContext, .extContext:
                self.log(
                    "UdpManager, unexpected VITA packet type: \(vita.packetType.rawValue)", .warning, #function,
                    #file, #line)
            }
        }
    }
}
