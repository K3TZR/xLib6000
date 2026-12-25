import Foundation
import Testing
@testable import xLib6000

struct DiscoveryTests {
    @Test func discoveryProperties() throws {
        let discovery = Discovery(discoveryPort: 0)
        let vita = Vita(packetType: .extDataWithStream, classCode: .discovery,
                        streamId: 0, tsi: .other, tsf: .sampleCount)
        for flag in [0, 1] {
            let region = flag == 0 ? "USA" : "EUR"
            let version = flag == 0 ? "0.0.0.0" : "4.1.2.3"
            let message = "model=FLEX-TEST serial=LOCAL ip=127.0.0.1 port=4992 " +
                "external_port_link=\(flag) license_is_unknown=\(flag) is_system_model=\(flag) " +
                "turf_region=\(region) min_software_version=\(version)"
            vita.payloadData = Array(message.utf8)
            vita.payloadSize = vita.payloadData.count
            let parsed = try #require(Vita.parseDiscovery(vita))
            discovery.processPacket(parsed)
            #expect(discovery.discoveryPackets.count == 1)
            let packet = try #require(discovery.discoveryPackets.first)
            #expect(packet.externalPortLink == flag)
            #expect(packet.licenseIsUnknown == (flag == 1))
            #expect(packet.isSystemModel == (flag == 1))
            #expect(packet.turfRegion == region)
            #expect(packet.minSoftwareVersion == version)
        }
    }

    @Test func localAnnouncements() async throws {
        let discovery = Discovery(discoveryPort: 0, checkInterval: 0.05, notSeenInterval: 0.5)
        let port = try #require(discovery.localPort)
        let sender = try UdpSocket(port: 0, queue: .global()) { _ in }
        defer { sender.close() }
        let destination = UdpSocket.Endpoint(host: "127.0.0.1", port: port)

        func announce(_ serial: String) throws {
            let vita = Vita(packetType: .extDataWithStream, classCode: .discovery,
                            streamId: 0, tsi: .other, tsf: .sampleCount)
            vita.payloadData = Array("model=FLEX-TEST serial=\(serial) ip=127.0.0.1 port=4992".utf8)
            while !vita.payloadData.count.isMultiple(of: 4) {
                vita.payloadData.append(0)
            }
            vita.payloadSize = vita.payloadData.count
            vita.packetSize = vita.headerSize + vita.payloadSize
            let data = try #require(Vita.encodeAsData(vita))
            try sender.send(data, to: destination)
        }

        discovery.pause()
        discovery.pause()
        try announce("PAUSED")
        try await Task.sleep(for: .milliseconds(150))
        #expect(discovery.discoveryPackets.isEmpty)
        discovery.resume()
        discovery.resume()
        try announce("LOCAL")
        for _ in 0..<100 {
            if !discovery.discoveryPackets.isEmpty { break }
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(discovery.discoveryPackets.map(\.serialNumber) == ["LOCAL"])
        discovery.pause()
        try await Task.sleep(for: .seconds(1))
        #expect(discovery.discoveryPackets.count == 1)
        discovery.resume()
        for _ in 0..<100 {
            if discovery.discoveryPackets.isEmpty { break }
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(discovery.discoveryPackets.isEmpty)
    }
}
