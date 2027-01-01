import Foundation
import Testing
@testable import xLib6000

// Each test owns its command log and sequence space. No TCP connection is opened.
final class RadioCommandFixture {
    private final class Recorder {
        var commands: [String] = []
        var diagnostics: [Bool] = []
        var datagrams: [Data] = []
    }

    private let recorder = Recorder()
    let radio: Radio
    var commands: [String] { recorder.commands }
    var diagnostics: [Bool] { recorder.diagnostics }
    var datagrams: [Data] { recorder.datagrams }

    init(version: String = "3.2.14") {
        var packet = DiscoveryPacket()
        packet.model = "FLEX-6600"
        packet.firmwareVersion = version
        radio = Radio(packet, api: Api.sharedInstance, sendUDP: { [recorder] in
            recorder.datagrams.append($0)
        }) { [recorder] command, diagnostic, register in
            register(UInt(recorder.commands.count))
            recorder.commands.append(command)
            recorder.diagnostics.append(diagnostic)
        }
    }
}

struct CommandTests {
    private let fixture = RadioCommandFixture()
    private var radio: Radio { fixture.radio }

    @Test func frequencyInMHz() {
        let tnf = Tnf(radio: radio, id: 7)
        tnf.frequency = 14_074_123
        #expect(fixture.commands == ["tnf set 7 freq=14.074123"])
    }

    @Test func subKilohertzWidth() {
        let tnf = Tnf(radio: radio, id: 7)
        tnf.width = 250
        #expect(fixture.commands == ["tnf set 7 width=0.000250"])
    }

    @Test func booleanTransitions() {
        let tnf = Tnf(radio: radio, id: 7)
        tnf.permanent = true
        tnf.permanent = false
        #expect(fixture.commands == ["tnf set 7 permanent=1", "tnf set 7 permanent=0"])
    }

    @Test func suppressRepeatedWrites() {
        let tnf = Tnf(radio: radio, id: 7)
        tnf.depth = 2
        tnf.depth = 2
        #expect(fixture.commands == ["tnf set 7 depth=2"])
    }

    @Test func incomingStatusDoesNotEcho() throws {
        radio.receivedMessage("S1|tnf 7 freq=14.070000 width=0.000250 permanent=1 depth=2")
        let tnf = try #require(radio.tnfs[7])
        #expect(tnf.frequency == 14_070_000)
        tnf.frequency = 14_070_000
        #expect(fixture.commands.isEmpty)
        tnf.frequency = 14_071_000
        #expect(fixture.commands == ["tnf set 7 freq=14.071000"])
    }

    @Test func emptyClientID() {
        radio.bindGuiClient("")
        #expect(fixture.commands.isEmpty)
        #expect(radio.replyHandlers.isEmpty)
    }

    @Test func legacyAudioStream() {
        radio.requestAudioStream("3")
        #expect(fixture.commands == ["stream create dax=3"])
    }

    @Test func daxStreamChannels() {
        radio.requestDaxIqStream("2")
        radio.requestDaxRxAudioStream("4")
        #expect(fixture.commands == ["stream create type=dax_iq daxiq_channel=2",
                                     "stream create type=dax_rx dax_channel=4"])
    }

    @Test func diagnosticFlagIsPerCommand() {
        radio.sendCommand("info", diagnostic: true)
        radio.sendCommand("version")
        #expect(fixture.commands == ["info", "version"])
        #expect(fixture.diagnostics == [true, false])
    }

    @Test func requestForwardsCallback() {
        var result: String?
        radio.requestDaxMicAudioStream { command, _, _, reply in
            #expect(command == "stream create type=dax_mic")
            result = reply
        }
        radio.receivedMessage("R0|0|0x40000001")
        #expect(result == "0x40000001")
    }
}
