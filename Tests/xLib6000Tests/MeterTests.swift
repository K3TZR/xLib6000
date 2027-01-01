import Testing
@testable import xLib6000

struct MeterTests {
    private let radio = RadioCommandFixture().radio

    private func add(_ unit: String, id: UInt16 = 1, to radio: Radio) -> Meter {
        let meter = Meter(radio: radio, id: id)
        radio.meters[id] = meter
        meter.parseProperties(radio, [("\(id).unit", unit), ("\(id).num", "1")])
        return meter
    }

    private func send(_ readings: [(UInt16, Int16)], to radio: Radio) {
        let packet = Vita()
        packet.classCode = .meter
        for (id, value) in readings {
            for word in [id, UInt16(bitPattern: value)] {
                packet.payloadData += [UInt8(word >> 8), UInt8(truncatingIfNeeded: word)]
            }
        }
        packet.payloadSize = packet.payloadData.count
        radio.vitaParser(packet)
    }

    @Test(arguments: ["DB", "DBM", "DBFS"])
    func negativeDecibels(unit: String) {
        let meter = add(unit, to: radio)
        send([(1, -1344)], to: radio)
        #expect(meter.value == -10.5)
    }

    @Test func standingWaveRatio() {
        let meter = add("SWR", to: radio)
        send([(1, 192)], to: radio)
        #expect(meter.value == 1.5)
    }

    @Test(arguments: ["VOLTS", "AMPS"])
    func electricalUnits(unit: String) {
        let meter = add(unit, to: radio)
        send([(1, 3456)], to: radio)
        #expect(meter.value == 13.5)
    }

    @Test(arguments: ["volts", "amps"])
    func legacyElectricalUnits(unit: String) {
        let legacy = RadioCommandFixture(version: "1.10.0").radio
        let meter = add(unit, to: legacy)
        send([(1, 1536)], to: legacy)
        #expect(meter.value == 1.5)
    }

    @Test(arguments: ["DEGC", "DEGF"])
    func signedTemperature(unit: String) {
        let meter = add(unit, to: radio)
        send([(1, -160)], to: radio)
        #expect(meter.value == -2.5)
    }

    @Test(arguments: ["rpm", "watts", "percent", "none"])
    func unscaledUnits(unit: String) {
        let meter = add(unit, id: 0x1234, to: radio)
        send([(0x1234, 75)], to: radio)
        #expect(meter.value == 75)
    }

    @Test func firstDuplicateWinsPerPacket() {
        let meter = add("watts", to: radio)
        send([(1, 11), (1, 22)], to: radio)
        #expect(meter.value == 11)
        send([(1, 33)], to: radio)
        #expect(meter.value == 33)
    }

    @Test func unknownUnitsDoNotSuppressOtherReadings() {
        let unknown = add("future", to: radio)
        let valid = add("dbm", id: 2, to: radio)
        send([(9, 123), (1, 50), (2, .min)], to: radio)
        #expect(unknown.value == 0)
        #expect(valid.value == -256)
    }
}
