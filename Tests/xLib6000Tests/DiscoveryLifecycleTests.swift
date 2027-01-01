import Foundation
import Testing
@testable import xLib6000

struct DiscoveryLifecycleTests {
    private let discovery = Discovery(discoveryPort: 0, checkInterval: 3600, notSeenInterval: 3600)
    private let start = Date()

    private func packet(_ serial: String = "123", wan: Bool = false) -> DiscoveryPacket {
        var packet = DiscoveryPacket()
        packet.serialNumber = serial
        packet.isWan = wan
        packet.lastSeen = start
        return packet
    }

    @Test func repeatedAnnouncementRefreshesRecord() throws {
        var first = packet()
        first.lastSeen = start.addingTimeInterval(-60)
        discovery.processPacket(first)
        var updated = packet()
        updated.status = "In_Use"
        discovery.processPacket(updated)
        #expect(discovery.discoveryPackets.count == 1)
        let current = try #require(discovery.discoveryPackets.first)
        #expect(current.status == "In_Use")
        #expect(current.lastSeen > first.lastSeen)
    }

    @Test func localAndWANDefaultsAreDistinct() {
        discovery.processPacket(packet())
        discovery.processPacket(packet(wan: true))
        #expect(discovery.discoveryPackets.count == 2)
        #expect(discovery.defaultFound("local.123")?.isWan == false)
        #expect(discovery.defaultFound("wan.123")?.isWan == true)
    }

    @Test func invalidDefaultDoesNotSelectLocalRadio() {
        discovery.processPacket(packet())
        #expect(discovery.defaultFound(nil) == nil)
        for value in ["", "123", "unknown.123", "local..123", "local.456"] {
            #expect(discovery.defaultFound(value) == nil)
        }
    }

    @Test func expirationBoundaryAndWANExemption() {
        discovery.processPacket(packet())
        discovery.processPacket(packet(wan: true))
        discovery.expireRadios(at: start.addingTimeInterval(10), after: 10)
        #expect(discovery.discoveryPackets.count == 2)
        discovery.expireRadios(at: start.addingTimeInterval(11), after: 10)
        #expect(discovery.discoveryPackets == [packet(wan: true)])
    }

    @Test func pauseAndResumeExpiration() {
        discovery.processPacket(packet())
        discovery.pause()
        discovery.expireRadios(at: start.addingTimeInterval(15), after: 10)
        #expect(discovery.discoveryPackets.count == 1)
        discovery.resume()
        discovery.expireRadios(at: start.addingTimeInterval(16), after: 10)
        #expect(discovery.discoveryPackets.isEmpty)
    }

    @Test func clockRollbackDoesNotExpireRadio() {
        discovery.processPacket(packet())
        discovery.expireRadios(at: start.addingTimeInterval(-60), after: 10)
        #expect(discovery.discoveryPackets == [packet()])
    }

    @Test func removeOnlySmartLinkRadios() {
        discovery.processPacket(packet(wan: true))
        discovery.processPacket(packet())
        discovery.processPacket(packet("456", wan: true))
        discovery.removeSmartLinkRadios()
        #expect(discovery.discoveryPackets == [packet()])
    }

    @Test func clientRefreshPreservesTCPMetadata() throws {
        var announcement = packet()
        announcement.guiClients = [GuiClient(handle: 1, station: "A", program: "Test"),
                                   GuiClient(handle: 2, station: "B", program: "Test")]
        discovery.processPacket(announcement)
        let client = GuiClient(handle: 1, station: "Desk", program: "Test", clientId: "abc")
        #expect(discovery.updateClient(client, in: announcement)?.added == false)
        announcement.guiClients[1] = GuiClient(handle: 3, station: "C", program: "Test")
        discovery.processPacket(announcement)
        let current = try #require(discovery.discoveryPackets.first)
        #expect(current.guiClients.map(\.handle) == [1, 3])
        #expect(current.guiClients.first?.clientId == "abc")
        #expect(current.guiClients.first?.station == "Desk")
    }
}
