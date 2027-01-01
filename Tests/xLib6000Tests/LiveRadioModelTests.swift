import Foundation
import Testing
@testable import xLib6000

extension LiveRadioTests {
    @Test func liveRadioProperties() async throws {
        let radio = try await Self.session.value.radio
        #expect(radio.radioModel.uppercased() == radio.packet.model.uppercased())
        #expect(radio.chassisSerial == radio.packet.serialNumber)
        #expect(radio.ipAddress == radio.packet.publicIp)
        #expect(radio.numberOfScus > 0)
        #expect(radio.numberOfSlices > 0)
        #expect(Version(radio.softwareVersion) == radio.version)
    }

    @Test func liveAntennaList() async throws {
        let ports = try await Self.session.value.radio.antennaList
        #expect(!ports.isEmpty)
        #expect(ports.allSatisfy { !$0.trimmed.isEmpty })
        #expect(Set(ports).count == ports.count)
    }

    @Test func liveMicrophoneList() async throws {
        let ports = try await Self.session.value.radio.micList
        #expect(!ports.isEmpty)
        #expect(ports.allSatisfy { !$0.trimmed.isEmpty })
        #expect(Set(ports).count == ports.count)
    }

    @Test func liveSliceProperties() async throws {
        let session = try await Self.session.value
        let reply = try #require(session.monitor.replies["slice list"])
        try #require(reply.code == "0")
        let ids = try reply.text.split(whereSeparator: { $0 == "," || $0.isWhitespace }).map { token in
            try #require(UInt16(token))
        }
        let slices = session.radio.slices
        #expect(Set(ids) == Set(slices.keys))
        for slice in slices.values {
            #expect(slice.frequency > 0)
            #expect(!slice.mode.isEmpty)
            #expect(slice.filterLow < slice.filterHigh)
        }
    }

    @Test func livePanadapterProperties() async throws {
        let radio = try await Self.session.value.radio
        let packet = radio.packet
        if packet.maxPanadapters > 0 {
            #expect(radio.panadapters.count == packet.maxPanadapters - packet.availablePanadapters)
        } else {
            try #require(!radio.panadapters.isEmpty, "No panadapter or advertised display capacity")
        }
        for pan in radio.panadapters.values {
            #expect(pan.center > 0)
            #expect(pan.bandwidth > 0)
            #expect(pan.minDbm < pan.maxDbm)
        }
    }

    @Test func liveWaterfallProperties() async throws {
        let radio = try await Self.session.value.radio
        let linked = radio.panadapters.values.map(\.waterfallId).filter { $0 != 0 }
        #expect(Set(linked) == Set(radio.waterfalls.keys))
        if radio.waterfalls.isEmpty {
            #expect(radio.packet.maxPanadapters == radio.packet.availablePanadapters)
        }
        for waterfall in radio.waterfalls.values {
            #expect(waterfall.lineDuration > 0)
            #expect(radio.panadapters[waterfall.panadapterId]?.waterfallId == waterfall.id)
        }
    }

    @Test func liveMeterDefinitions() async throws {
        let meters = try await Self.session.value.radio.meters
        try #require(!meters.isEmpty)
        for (id, meter) in meters {
            #expect(meter.id == id)
            #expect(!meter.name.isEmpty)
            #expect(!meter.source.isEmpty)
            #expect(!meter.units.isEmpty)
        }
    }

    @Test func liveInterlockStatus() async throws {
        let session = try await Self.session.value
        #expect(session.monitor.topics.contains("interlock"))
        let interlock = try #require(session.radio.interlock)
        #expect(Interlock.State(rawValue: interlock.state) != nil)
        #expect(interlock.txDelay >= 0)
    }

    @Test func liveTransmitProperties() async throws {
        let session = try await Self.session.value
        #expect(session.monitor.topics.contains("transmit"))
        let tx = try #require(session.radio.transmit)
        #expect((0...100).contains(tx.rfPower))
        #expect((0...100).contains(tx.tunePower))
        #expect((0...100).contains(tx.micLevel))
        #expect(tx.txFilterLow < tx.txFilterHigh)
    }

    @Test func liveAtuStatus() async throws {
        let session = try await Self.session.value
        let atu = try #require(session.radio.atu)
        if session.radio.atuPresent {
            #expect(session.monitor.topics.contains("atu"))
            #expect(Atu.Status(rawValue: atu._status) != nil)
        } else {
            #expect(!atu.enabled)
        }
    }

    @Test func liveProfileLists() async throws {
        let session = try await Self.session.value
        #expect(session.monitor.topics.contains("profile"))
        for group in ["global", "mic", "tx"] {
            let profile = try #require(session.radio.profiles[group], "Missing profile group \(group)")
            #expect(profile.list.allSatisfy { !$0.trimmed.isEmpty })
            if !profile.selection.isEmpty {
                #expect(profile.list.contains(profile.selection))
            }
        }
    }

    @Test func liveGuiClients() async throws {
        let session = try await Self.session.value
        let packet = session.radio.packet
        let handles = try packet.guiClientHandles.split(separator: ",").map { field in
            try #require(String(field).handle)
        }
        let clients = packet.guiClients
        #expect(Set(handles) == Set(clients.map(\.handle)))
        #expect(Set(handles).count == clients.count)
        for client in clients {
            #expect(client.handle != 0 && client.handle != session.handle)
            #expect(!client.station.isEmpty && !client.program.isEmpty)
        }
    }
}
