import Foundation
import Testing
@testable import xLib6000

struct UdpManagerTests {
    private final class Delegate: UdpManagerDelegate {
        var receivePort: UInt16 = 0
        var sendPort: UInt16 = 0
        var reason: String?
        let streams = AsyncStream<UInt32>.makeStream()

        func didBind(receivePort: UInt16, sendPort: UInt16) {
            self.receivePort = receivePort
            self.sendPort = sendPort
        }

        func didUnbind(reason: String) { self.reason = reason }
        func udpStreamHandler(_ vita: Vita) { streams.continuation.yield(vita.streamId) }
    }

    // swiftlint:disable:next function_body_length - Hardware setup and teardown.
    @Test func registrationAndStreaming() async throws {
        let queue = DispatchQueue(label: "UdpManagerTests.peer")
        let (messages, continuation) = AsyncStream<UdpSocket.Datagram>.makeStream()
        let peer = try UdpSocket(port: 0, queue: queue) { result in
            if case .success(let datagram) = result { continuation.yield(datagram) }
        }
        defer { peer.close() }
        let delegate = Delegate()
        let manager = UdpManager(udpReceiveQ: DispatchQueue(label: "UdpManagerTests.receive"),
                                 udpRegisterQ: DispatchQueue(label: "UdpManagerTests.register"),
                                 delegate: delegate, udpRcvPort: 0)
        var packet = DiscoveryPacket()
        packet.publicIp = "127.0.0.1"
        packet.isWan = true
        packet.publicUdpPort = Int(peer.localPort)
        packet.requiresHolePunch = true
        packet.negotiatedHolePunchPort = Int(peer.localPort)
        // The negotiated port is occupied. Only ordinary WAN sessions may fall back.
        #expect(!manager.bind(packet))
        packet.requiresHolePunch = false
        try #require(manager.bind(packet))
        #expect(delegate.receivePort != peer.localPort)
        #expect(delegate.sendPort == peer.localPort)
        let streams = delegate.streams.continuation
        queue.asyncAfter(deadline: .now() + 4) {
            continuation.finish()
            streams.finish()
        }
        var incoming = messages.makeAsyncIterator()
        let handle: Handle = 123
        manager.register(clientHandle: handle)
        for _ in 0..<2 {
            let message = await incoming.next()
            #expect(message?.data == Data("client udp_register handle=\(handle.hex)".utf8))
            #expect(message?.sender.port == delegate.receivePort)
        }
        let destination = UdpSocket.Endpoint(host: packet.publicIp, port: delegate.receivePort)
        let vita = Vita(packetType: .extDataWithStream, classCode: .daxAudio,
                        streamId: 42, tsi: .other, tsf: .sampleCount)
        vita.payloadData = [1, 2, 3, 4]
        vita.payloadSize = 4
        vita.packetSize = vita.headerSize + 4
        let data = try #require(Vita.encodeAsData(vita))
        var foreign = data
        foreign[11] ^= 1
        try peer.send(foreign, to: destination)
        let retry = await incoming.next()
        #expect(retry != nil)
        #expect(!manager.udpSuccessfulRegistration)
        try peer.send(data, to: destination)
        var received = delegate.streams.stream.makeAsyncIterator()
        #expect(await received.next() == 42)
        #expect(manager.udpSuccessfulRegistration)
        manager.sendData(Data([9, 8, 7]))
        var reply = await incoming.next()
        while let message = reply, message.data.count > 3 { reply = await incoming.next() }
        #expect(reply?.data == Data([9, 8, 7]))
        #expect(reply?.sender.port == delegate.receivePort)
        manager.unbind(reason: "done")
        #expect(delegate.reason == "done")
        #expect(!manager.udpSuccessfulRegistration)

        packet.isWan = false
        try #require(manager.bind(packet))
        #expect(delegate.sendPort == 4991)
        #expect(delegate.receivePort != 0)
        manager.unbind(reason: "finished")
    }
}
