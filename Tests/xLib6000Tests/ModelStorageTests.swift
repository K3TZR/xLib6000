import Foundation
import Synchronization
import Testing
@testable import xLib6000

struct ModelStorageTests {
    // swiftlint:disable:next function_body_length - Hardware setup and teardown.
    @Test func statusUpdates() throws {
        var packet = DiscoveryPacket()
        packet.firmwareVersion = "3.2.14"
        packet.model = "FLEX-6600"
        let api = Api.sharedInstance
        let previousDelegate = api.delegate
        let radio = Radio(packet, api: api)
        api.delegate = previousDelegate

        let atu = try #require(radio.atu)
        let statuses = Mutex<[String]>([])
        let observer = atu.observe(\.status, options: [.new]) { object, _ in
            let status = object.status
            statuses.withLock { $0.append(status) }
        }
        defer { observer.invalidate() }
        atu.parseProperties(radio, [("status", "TUNE_IN_PROGRESS"), ("status", "TUNE_IN_PROGRESS"),
                                    ("status", "TUNE_SUCCESSFUL")])
        let received = statuses.withLock { $0 }
        #expect(received == ["Tuning", "Success"])

        radio.cwx.parseProperties(radio, [("macro1", "CQ"), ("macro12", "END"), ("wpm", "23")])
        var macro = ""
        #expect(radio.cwx.getMacro(index: 0, macro: &macro))
        #expect(macro == "CQ")
        #expect(radio.cwx.getMacro(index: 11, macro: &macro))
        #expect(macro == "END")
        #expect(radio.cwx.wpm == 23)
        let cwx = try #require(radio.cwx)
        let positions = Mutex<[Int]>([])
        cwx.charSentEventHandler = { [weak cwx] position in
            positions.withLock { $0.append(position) }
            cwx?.charSentEventHandler = nil
        }
        cwx.parseProperties(radio, [("sent", "3"), ("sent", "4")])
        let callbacks = positions.withLock { $0 }
        #expect(callbacks == [3])
        radio.gps.parseProperties(radio, [("status", "present"), ("freq_error", "1.25")])
        #expect(radio.gps.status)
        #expect(radio.gps.frequencyError == 1.25)
        radio.interlock.parseProperties(radio, [("tx_delay", "45")])
        #expect(radio.interlock.txDelay == 45)
        #expect(radio.transmit.cwSpeed == 5)
        radio.transmit.parseProperties(radio, [("speed", "24"), ("rfpower", "60")])
        #expect(radio.transmit.cwSpeed == 24)
        #expect(radio.transmit.rfPower == 60)
        radio.wan.parseProperties(radio, [("server_connected", "1")])
        #expect(radio.wan.serverConnected)
        radio.waveform.parseProperties(radio, [("installed_list", "TEST")])
        #expect(radio.waveform.waveformList == "TEST")

        let band = BandSetting(radio: radio, id: 1)
        band.parseProperties(radio, [("band_name", "20m"), ("tunepower", "10")])
        #expect(band.bandName == "20m")
        #expect(band.tunePower == 10)
        let equalizer = try #require(radio.equalizers[.rxsc])
        equalizer.parseProperties(radio, [("63hz", "-3"), ("mode", "1")])
        #expect(equalizer.level63Hz == -3)
        #expect(equalizer.eqEnabled)
        let memory = Memory(radio: radio, id: 1)
        memory.parseProperties(radio, [("freq", "14.100000")])
        #expect(memory.frequency == 14_100_000)
        let profile = Profile(radio: radio, id: "global")
        profile.parseProperties(radio, [("list", ""), ("One^Two^", "")])
        profile.parseProperties(radio, [("current", ""), ("Two", "")])
        #expect(profile.list == ["One", "Two"])
        #expect(profile.selection == "Two")
        let tnf = Tnf(radio: radio, id: 1)
        #expect(tnf.width == 100)
        tnf.parseProperties(radio, [("freq", "7.100000"), ("depth", "2")])
        #expect(tnf.frequency == 7_100_000)
        #expect(tnf.depth == 2)
        let cable = UsbCable(radio: radio, id: "TEST", cableType: .cat)
        cable.parseProperties(radio, [("type", "cat"), ("speed", "9600")])
        #expect(cable.speed == 9600)
        let xvtr = Xvtr(radio: radio, id: 1)
        xvtr.parseProperties(radio, [("name", "VHF")])
        #expect(xvtr.name == "VHF")
    }

    @Test func initializationIsClaimedOnce() {
        struct State: Sendable {
            var initialized = false
            var ready = false
        }
        let storage = ModelStorage(State())
        #expect(!storage.markInitialized(\.initialized, when: { $0.ready }))
        storage.modify { $0.ready = true }
        let count = Mutex(0)
        DispatchQueue.concurrentPerform(iterations: 500) { _ in
            if storage.markInitialized(\.initialized, when: { $0.ready }) {
                count.withLock { $0 += 1 }
            }
        }
        let claims = count.withLock { $0 }
        #expect(claims == 1)
    }
}
