import Foundation
import Network
import Testing
@testable import xLib6000

struct ConnectionLifecycleTests {
    private let queue = DispatchQueue(label: "ConnectionLifecycleTests.peer")

    private func listener() async throws -> (NWListener, NWEndpoint.Port, AsyncStream<NWConnection>) {
        let peers = AsyncStream<NWConnection>.makeStream()
        let (listener, port) = try await TcpConnectionTests().startListener(on: queue) { [queue] peer in
            peer.start(queue: queue)
            peers.continuation.yield(peer)
        }
        queue.asyncAfter(deadline: .now() + 5) { peers.continuation.finish() }
        return (listener, port, peers.stream)
    }

    private func manager(_ delegate: TcpConnectionTests.Delegate) -> TcpManager {
        queue.asyncAfter(deadline: .now() + 5) { delegate.events.continuation.finish() }
        return TcpManager(tcpReceiveQ: DispatchQueue(label: "Lifecycle.receive"),
                          tcpSendQ: DispatchQueue(label: "Lifecycle.send"), delegate: delegate, timeout: 1)
    }

    private func packet(_ port: NWEndpoint.Port) -> DiscoveryPacket {
        var packet = DiscoveryPacket()
        packet.publicIp = "127.0.0.1"
        packet.port = Int(port.rawValue)
        return packet
    }

    @Test func connectAndDisconnect() async throws {
        let (server, port, peers) = try await listener()
        defer { server.cancel() }
        let delegate = TcpConnectionTests.Delegate()
        let client = manager(delegate)
        defer { client.disconnect() }
        var events = delegate.events.stream.makeAsyncIterator()
        var connections = peers.makeAsyncIterator()
        try #require(client.connect(packet(port)))
        let accepted = await connections.next()
        let peer = try #require(accepted)
        defer { peer.cancel() }
        #expect(await events.next() == "connected 127.0.0.1:\(port.rawValue)")
        #expect(client.isConnected)
        client.disconnect()
        #expect(await events.next() == "disconnected User Initiated")
        #expect(!client.isConnected)
    }

    @Test func silentTLSHandshakeTimesOut() async throws {
        let (server, port, peers) = try await listener()
        defer { server.cancel() }
        let client = TcpConnection(to: .hostPort(host: "127.0.0.1", port: port), tls: NWProtocolTLS.Options())
        var connections = peers.makeAsyncIterator()
        let opening = Task { try await client.connect(timeout: .seconds(1)) }
        defer { opening.cancel() }
        let accepted = await connections.next()
        let peer = try #require(accepted)
        defer { peer.cancel() }
        await #expect(throws: TcpConnection.Failure.timedOut) { try await opening.value }
        await #expect(throws: TcpConnection.Failure.invalidState) { try await client.receiveLine() }
    }

    @Test func unexpectedEOF() async throws {
        let (server, port, peers) = try await listener()
        defer { server.cancel() }
        let delegate = TcpConnectionTests.Delegate()
        let client = manager(delegate)
        defer { client.disconnect() }
        var events = delegate.events.stream.makeAsyncIterator()
        var connections = peers.makeAsyncIterator()
        try #require(client.connect(packet(port)))
        try #require(await events.next()?.hasPrefix("connected ") == true)
        let accepted = await connections.next()
        let peer = try #require(accepted)
        defer { peer.cancel() }
        client.readNext()
        peer.send(content: Data("R0|0|last\n".utf8), contentContext: .finalMessage,
                  isComplete: true, completion: .idempotent)
        #expect(await events.next() == "R0|0|last\n")
        #expect(await events.next() == "disconnected Remote host closed the connection")
        #expect(!client.isConnected)
    }

    @Test func reconnectAfterFailedHandshake() async throws {
        let (server, port, peers) = try await listener()
        defer { server.cancel() }
        let delegate = TcpConnectionTests.Delegate()
        let client = manager(delegate)
        defer { client.disconnect() }
        var connections = peers.makeAsyncIterator()
        var events = delegate.events.stream.makeAsyncIterator()
        try #require(client.connectSmartLink(host: "127.0.0.1", port: Int(port.rawValue), registration: "test"))
        let first = await connections.next()
        let failed = try #require(first)
        failed.cancel()
        try #require(await events.next()?.hasPrefix("disconnected ") == true)
        #expect(!client.isConnected)
        try #require(client.connect(packet(port)))
        let second = await connections.next()
        let peer = try #require(second)
        defer { peer.cancel() }
        #expect(await events.next()?.hasPrefix("connected ") == true)
        #expect(client.isConnected)
        #expect(client.send("info") == 0)
    }

    @Test func repeatedDisconnectDuringHandshake() async throws {
        let (server, port, peers) = try await listener()
        defer { server.cancel() }
        let delegate = TcpConnectionTests.Delegate()
        let client = manager(delegate)
        defer { client.disconnect() }
        var connections = peers.makeAsyncIterator()
        var events = delegate.events.stream.makeAsyncIterator()
        try #require(client.connectSmartLink(host: "127.0.0.1", port: Int(port.rawValue), registration: "test"))
        let accepted = await connections.next()
        let peer = try #require(accepted)
        defer { peer.cancel() }
        client.disconnect()
        client.disconnect()
        #expect(await events.next() == "disconnected User Initiated")
        try #require(client.connect(packet(port)))
        let next = await connections.next()
        let replacement = try #require(next)
        defer { replacement.cancel() }
        #expect(await events.next()?.hasPrefix("connected ") == true)
        #expect(client.isConnected)
    }

    @Test func pendingRepliesCleared() {
        let radio = RadioCommandFixture().radio
        radio.sendCommand("info")
        radio.sendCommand("version")
        #expect(radio.replyHandlers.count == 2)
        radio.removeAllObjects()
        #expect(radio.replyHandlers.isEmpty)
    }

    @Test func disconnectClearsStreamsAndModels() {
        let radio = RadioCommandFixture().radio
        radio.iqStreams[1] = IqStream(radio: radio, id: 1)
        radio.daxRxAudioStreams[2] = DaxRxAudioStream(radio: radio, id: 2)
        radio.remoteRxAudioStreams[3] = RemoteRxAudioStream(radio: radio, id: 3)
        radio.amplifiers[4] = Amplifier(radio: radio, id: 4)
        radio.bandSettings[5] = BandSetting(radio: radio, id: 5)
        radio.removeAllObjects()
        #expect(radio.iqStreams.isEmpty)
        #expect(radio.daxRxAudioStreams.isEmpty)
        #expect(radio.remoteRxAudioStreams.isEmpty)
        #expect(radio.amplifiers.isEmpty)
        #expect(radio.bandSettings.isEmpty)
    }

    @Test func lateReplyCannotInvokePreviousSessionCallback() {
        let old = RadioCommandFixture().radio
        var replies: [String] = []
        old.sendCommand("info") { _, _, _, reply in replies.append(reply) }
        old.removeAllObjects()
        let current = RadioCommandFixture().radio
        current.sendCommand("info") { _, _, _, reply in replies.append(reply) }
        old.receivedMessage("R0|0|stale")
        current.receivedMessage("R0|0|current")
        #expect(replies == ["current"])
    }
}
