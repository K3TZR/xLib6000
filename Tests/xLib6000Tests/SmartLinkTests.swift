import Foundation
import Network
import Testing
@testable import xLib6000

struct SmartLinkTests {
    private final class Delegate: WanServerDelegate, UdpManagerDelegate {
        var settings: (String, String)?
        var ready: (String, String)?
        var results: WanTestConnectionResults?
        var ports: (UInt16, UInt16)?
        let streams = AsyncStream<UInt32>.makeStream()

        func wanSettings(name: String, call: String) { settings = (name, call) }
        func wanConnectReady(handle: String, serial: String) { ready = (handle, serial) }
        func wanTestResults(_ results: WanTestConnectionResults) { self.results = results }
        func didBind(receivePort: UInt16, sendPort: UInt16) { ports = (receivePort, sendPort) }
        func didUnbind(reason: String) { ports = nil }
        func udpStreamHandler(_ vita: Vita) { streams.continuation.yield(vita.streamId) }
    }

    @Test func smartLinkReplies() {
        let delegate = Delegate()
        let server = WanServer(delegate: delegate)
        server.didReceive("\n")
        server.didReceive("radio\n")
        server.didReceive("application info public_ip=192.0.2.10\r\n")
        #expect(server.sslClientPublicIp == "192.0.2.10")
        server.didReceive("application user_settings callsign=TEST first_name=Test last_name=User\n")
        #expect(delegate.settings?.0 == "Test User")
        #expect(delegate.settings?.1 == "TEST")
        server.didReceive("radio connect_ready serial=TEST\n")
        #expect(delegate.ready == nil)
        server.didReceive("radio connect_ready handle=1234 serial=TEST\n")
        #expect(delegate.ready?.0 == "1234")
        #expect(delegate.ready?.1 == "TEST")
        server.didReceive(
            "radio test_connection serial=TEST nat_supports_hole_punch=true forward_tcp_port_working=false"
                + " upnp_udp_port_working=true\n"
        )
        #expect(delegate.results?.radioSerial == "TEST")
        #expect(delegate.results?.natSupportsHolePunch == true)
        #expect(delegate.results?.forwardTcpPortWorking == false)
        #expect(delegate.results?.upnpUdpPortWorking == true)
    }

    @Test func negotiatedUDPPort() async throws {
        let delegate = Delegate()
        let manager = UdpManager(udpReceiveQ: DispatchQueue(label: "SmartLinkTests.receive"),
                                 udpRegisterQ: DispatchQueue(label: "SmartLinkTests.register"),
                                 delegate: delegate)
        defer { manager.unbind(reason: "test complete") }
        var packet = DiscoveryPacket()
        packet.isWan = true
        packet.requiresHolePunch = true
        packet.publicIp = "127.0.0.1"
        for _ in 0..<10 {
            packet.negotiatedHolePunchPort = Int.random(in: 49152...65535)
            if manager.bind(packet) { break }
        }
        let ports = try #require(delegate.ports)
        #expect(Int(ports.0) == packet.negotiatedHolePunchPort)
        #expect(ports.0 == ports.1)
        // Loop back a VITA frame through the negotiated destination and bound source.
        let vita = Vita(packetType: .extDataWithStream, classCode: .daxAudio,
                        streamId: 73, tsi: .other, tsf: .sampleCount)
        vita.payloadData = [1, 2, 3, 4]
        vita.payloadSize = 4
        vita.packetSize = vita.headerSize + 4
        manager.sendData(try #require(Vita.encodeAsData(vita)))
        let continuation = delegate.streams.continuation
        DispatchQueue.global().asyncAfter(deadline: .now() + 3) { continuation.finish() }
        var iterator = delegate.streams.stream.makeAsyncIterator()
        #expect(await iterator.next() == 73)
        #expect(manager.udpSuccessfulRegistration)
    }

    /// Contact only the SmartLink TLS endpoint. No credentials or commands are sent.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["XLIB6000_LIVE_SMARTLINK"] == "1"))
    func liveSmartLinkTLS() async throws {
        let remote = NWEndpoint.hostPort(host: "smartlink.flexradio.com", port: .https)
        let probe = TcpConnection(to: remote, tls: NWProtocolTLS.Options())
        try await probe.connect(timeout: .seconds(8))
        let local = await probe.localEndpoint
        let resolved = await probe.remoteEndpoint
        await probe.disconnect()
        guard case let .hostPort(host, _) = local else {
            Issue.record("SmartLink did not provide a local endpoint")
            return
        }
        let udp = try UdpSocket(port: 0, queue: .global()) { _ in }
        defer { udp.close() }
        let port = try #require(NWEndpoint.Port(rawValue: udp.localPort))
        let tls = NWProtocolTLS.Options()
        sec_protocol_options_set_tls_server_name(tls.securityProtocolOptions, "smartlink.flexradio.com")
        let bound = TcpConnection(to: try #require(resolved), tls: tls,
                                  local: .hostPort(host: host, port: port))
        try await bound.connect(timeout: .seconds(8))
        let actual = await bound.localEndpoint
        await bound.disconnect()
        #expect(actual == .hostPort(host: host, port: port))
    }
}
