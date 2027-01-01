import Foundation
import Network
import Testing
@testable import xLib6000

struct TcpConnectionTests {
    @Test func framing() throws {
        var decoder = LineDecoder()
        #expect(try decoder.append(Data("A\r".utf8)).isEmpty)
        let lines = try decoder.append(Data("\n\nB\nC".utf8))
        #expect(lines == ["A\r\n", "\n", "B\n"].map { Data($0.utf8) })
        #expect(try decoder.append(Data("\n".utf8)) == [Data("C\n".utf8)])
        try decoder.finish()
    }

    @Test func framingErrors() throws {
        var decoder = LineDecoder(maximumLength: 3)
        #expect(try decoder.append(Data("AB\n".utf8)).count == 1)
        _ = try decoder.append(Data("AB".utf8))
        #expect(throws: LineDecoder.Failure.incompleteLine) { try decoder.finish() }
        #expect(throws: LineDecoder.Failure.lineTooLong) {
            _ = try decoder.append(Data("C\n".utf8))
        }
    }

    private func startListener(on queue: DispatchQueue, accept: @escaping @Sendable (NWConnection) -> Void)
        async throws -> (NWListener, NWEndpoint.Port) {
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        let listener = try NWListener(using: parameters)
        let (ports, continuation) = AsyncThrowingStream<NWEndpoint.Port, Error>.makeStream()
        listener.stateUpdateHandler = { [weak listener] state in
            switch state {
            case .ready:
                if let port = listener?.port { continuation.yield(port) }
            case .failed(let error):
                continuation.finish(throwing: error)
            default:
                break
            }
        }
        listener.newConnectionHandler = accept
        listener.start(queue: queue)
        queue.asyncAfter(deadline: .now() + 5) {
            continuation.finish(throwing: TcpConnection.Failure.timedOut)
        }
        var iterator = ports.makeAsyncIterator()
        let nextPort = try await iterator.next()
        let port = try #require(nextPort)
        return (listener, port)
    }

    @Test func cancelHandshake() async throws {
        let queue = DispatchQueue(label: "TcpConnectionTests.cancel")
        let (peers, continuation) = AsyncStream<NWConnection>.makeStream()
        let (listener, port) = try await startListener(on: queue) { peer in
            peer.start(queue: queue)
            continuation.yield(peer)
        }
        defer { listener.cancel() }
        // The peer accepts TCP but never answers the TLS handshake.
        let client = TcpConnection(to: .hostPort(host: "127.0.0.1", port: port), tls: NWProtocolTLS.Options())
        let opening = Task { try await client.connect(timeout: .seconds(5)) }
        defer { opening.cancel() }
        queue.asyncAfter(deadline: .now() + 5) { continuation.finish() }
        var iterator = peers.makeAsyncIterator()
        let accepted = await iterator.next()
        let peer = try #require(accepted)
        defer { peer.cancel() }
        opening.cancel()
        await #expect(throws: CancellationError.self) { try await opening.value }
    }

    @Test func loopback() async throws {
        let queue = DispatchQueue(label: "TcpConnectionTests")
        let request = Data("C1|info\n".utf8)
        let (listener, port) = try await startListener(on: queue) { peer in
            peer.start(queue: queue)
            peer.receive(minimumIncompleteLength: request.count, maximumLength: request.count) { data, _, _, _ in
                guard data == request else {
                    peer.cancel()
                    return
                }
                peer.send(content: Data("first\nsecond\r\n".utf8), contentContext: .finalMessage,
                          isComplete: true, completion: .contentProcessed { _ in peer.cancel() })
            }
        }
        defer { listener.cancel() }
        let client = TcpConnection(to: .hostPort(host: "127.0.0.1", port: port),
                                   local: .hostPort(host: "127.0.0.1", port: .any))
        let watchdog = Task {
            try await Task.sleep(for: .seconds(5))
            await client.disconnect()
        }
        defer { watchdog.cancel() }
        try await client.connect()
        #expect(await client.localEndpoint != nil)
        try await client.send(request, timeout: .seconds(2))
        #expect(try await client.receiveLine() == Data("first\n".utf8))
        #expect(try await client.receiveLine() == Data("second\r\n".utf8))
        #expect(try await client.receiveLine() == nil)
        await client.disconnect()
        await client.disconnect()
        await #expect(throws: TcpConnection.Failure.invalidState) { try await client.send(request) }
    }
}

extension TcpConnectionTests {
    private final class Delegate: TcpManagerDelegate, Sendable {
        let events = AsyncStream<String>.makeStream()

        func didConnect(host: String, port: UInt16) {
            events.continuation.yield("connected \(host):\(port)")
        }

        func didDisconnect(reason: String) {
            events.continuation.yield("disconnected " + reason)
        }

        func didReceive(_ text: String) { events.continuation.yield(text) }
        func didSend(_ text: String) { events.continuation.yield("sent " + text) }
    }

    @Test func localManagerSessions() async throws {
        let queue = DispatchQueue(label: "TcpManagerTests.peer")
        let expected = Data("C0|info\nCD1|version\n".utf8)
        let (listener, port) = try await startListener(on: queue) { peer in
            peer.start(queue: queue)
            peer.receive(minimumIncompleteLength: expected.count, maximumLength: expected.count) { data, _, _, _ in
                guard data == expected else {
                    peer.cancel()
                    return
                }
                peer.send(content: Data("R0|0|ok\nR1|0|version\n".utf8), completion: .contentProcessed { _ in
                    peer.receive(minimumIncompleteLength: 1, maximumLength: 64) { _, _, _, _ in peer.cancel() }
                })
            }
        }
        defer { listener.cancel() }
        let delegate = Delegate()
        let manager = TcpManager(tcpReceiveQ: DispatchQueue(label: "TcpManagerTests.receive"),
                                 tcpSendQ: DispatchQueue(label: "TcpManagerTests.send"),
                                 delegate: delegate, timeout: 2)
        defer { manager.disconnect() }
        var packet = DiscoveryPacket()
        packet.publicIp = "127.0.0.1"
        packet.port = Int(port.rawValue)
        queue.asyncAfter(deadline: .now() + 5) { delegate.events.continuation.finish() }
        var events = delegate.events.stream.makeAsyncIterator()
        for attempt in 0..<2 {
            try #require(manager.connect(packet))
            #expect(!manager.connect(packet))
            try #require(await events.next() == "connected 127.0.0.1:\(port.rawValue)")
            #expect(manager.isConnected)
            #expect(manager.interfaceIpAddress == "127.0.0.1")
            #expect(manager.send("info") == 0)
            #expect(manager.send("version", diagnostic: true) == 1)
            manager.readNext()
            manager.readNext()
            #expect(await events.next() == "sent C0|info\n")
            #expect(await events.next() == "sent CD1|version\n")
            #expect(await events.next() == "R0|0|ok\n")
            #expect(await events.next() == "R1|0|version\n")
            if attempt == 0 {
                manager.disconnect()
                #expect(await events.next() == "disconnected User Initiated")
            } else {
                #expect(manager.send("quit") == 2)
                #expect(await events.next() == "sent C2|quit\n")
                #expect(await events.next() == "disconnected Remote host closed the connection")
            }
            #expect(!manager.isConnected)
        }
    }
}

extension TcpConnectionTests {
    @Test func smartLinkRequiresTLS() async throws {
        try await verifyTLS(smartLink: true)
    }

    @Test func remoteRadioRequiresTLS() async throws {
        try await verifyTLS(smartLink: false)
    }

    private func verifyTLS(smartLink: Bool) async throws {
        let queue = DispatchQueue(label: "WanTests.peer")
        let (records, continuation) = AsyncStream<Data>.makeStream()
        let (listener, port) = try await startListener(on: queue) { peer in
            peer.start(queue: queue)
            peer.receive(minimumIncompleteLength: 5, maximumLength: 4096) { data, _, _, _ in
                if let data { continuation.yield(data) }
                peer.cancel()
            }
        }
        defer { listener.cancel() }
        let delegate = Delegate()
        let manager = TcpManager(tcpReceiveQ: DispatchQueue(label: "WanTests.receive"),
                                 tcpSendQ: DispatchQueue(label: "WanTests.send"),
                                 delegate: delegate, timeout: 2)
        defer { manager.disconnect() }
        queue.asyncAfter(deadline: .now() + 5) {
            continuation.finish()
            delegate.events.continuation.finish()
        }
        if smartLink {
            try #require(manager.connectSmartLink(host: "127.0.0.1", port: Int(port.rawValue),
                                                  registration: "application register token=test"))
        } else {
            var packet = DiscoveryPacket()
            packet.isWan = true
            packet.publicIp = "127.0.0.1"
            packet.publicTlsPort = Int(port.rawValue)
            packet.requiresHolePunch = true
            packet.negotiatedHolePunchPort = Int(port.rawValue)
            packet.localInterfaceIP = "0.0.0.0"
            #expect(!manager.connect(packet))
            packet.localInterfaceIP = "127.0.0.1"
            packet.negotiatedHolePunchPort = -1
            #expect(!manager.connect(packet))
            packet.requiresHolePunch = false
            try #require(manager.connect(packet))
        }
        var incoming = records.makeAsyncIterator()
        let record = await incoming.next()
        // First record must be a TLS handshake, before any application data.
        #expect(record?.prefix(2) == Data([0x16, 0x03]))
        var events = delegate.events.stream.makeAsyncIterator()
        let event = await events.next()
        #expect(event?.hasPrefix("disconnected ") == true)
        #expect(!manager.isConnected)
    }
}
