import Foundation
import Testing
@testable import xLib6000

struct TransmitAudioTests {
    private let fixture = RadioCommandFixture()
    private let stream: DaxTxAudioStream

    init() {
        stream = DaxTxAudioStream(radio: fixture.radio, id: 0x81234567)
        stream.isTransmitChannel = true
    }

    private func packets() throws -> [Vita] {
        try fixture.datagrams.map { data in
            try #require(Vita.decodeFrom(data: data))
        }
    }

    @Test func inactiveChannelSendsNothing() {
        #expect(!stream.sendTXAudio(left: [1], right: [], samples: 1))
        #expect(!stream.sendTXAudio(left: [], right: [], samples: 1, sendReducedBW: true))
        stream.isTransmitChannel = false
        #expect(!stream.sendTXAudio(left: [1], right: [1], samples: 1))
        #expect(fixture.datagrams.isEmpty)
    }

    @Test(arguments: [false, true])
    func stereoInterleaving(legacy: Bool) throws {
        if legacy {
            let old = TxAudioStream(radio: fixture.radio, id: 0x81234567)
            old.transmit = true
            #expect(old.sendTXAudio(left: [1], right: [-0.5], samples: 1))
        } else {
            #expect(stream.sendTXAudio(left: [1], right: [-0.5], samples: 1))
        }
        let packet = try #require(try packets().first)
        #expect(packet.streamId == 0x81234567)
        #expect(packet.classCode == .daxAudio)
        #expect(packet.payloadData == [0x3F, 0x80, 0, 0, 0xBF, 0, 0, 0])
    }

    @Test func reducedBandwidthClipping() throws {
        #expect(stream.sendTXAudio(left: [-2, 0, 2], right: [], samples: 3, sendReducedBW: true))
        let packet = try #require(try packets().first)
        #expect(packet.classCode == .daxReducedBw)
        #expect(packet.payloadData == [0x80, 1, 0, 0, 0x7F, 0xFF])
    }

    @Test func switchingBandwidthUpdatesClassCode() throws {
        for reduced in [false, true, false] {
            #expect(stream.sendTXAudio(left: [1], right: [1], samples: 1, sendReducedBW: reduced))
        }
        let sent = try packets()
        #expect(sent.map(\.classCode) == [.daxAudio, .daxReducedBw, .daxAudio])
        #expect(sent.map(\.payloadSize) == [8, 2, 8])
        #expect(sent.map(\.sequence) == [0, 1, 2])
    }

    @Test func packetBoundaryPreservesRemainder() throws {
        let samples = [Float](repeating: 0, count: 128) + [1]
        #expect(stream.sendTXAudio(left: samples, right: samples, samples: 129))
        let sent = try packets()
        #expect(sent.map(\.payloadSize) == [1024, 8])
        #expect(sent.last?.payloadData == [0x3F, 0x80, 0, 0, 0x3F, 0x80, 0, 0])
    }

    @Test func sequenceWrapsAcrossPackets() throws {
        let samples = [Float](repeating: 0, count: 2049)
        #expect(stream.sendTXAudio(left: samples, right: [], samples: samples.count, sendReducedBW: true))
        let sent = try packets()
        #expect(sent.map(\.sequence) == Array(0..<16) + [0])
        #expect(sent.last?.payloadSize == 2)
    }

    @Test func zeroGainMutesBothChannels() throws {
        stream.txGain = 0
        #expect(stream.sendTXAudio(left: [1], right: [0.5], samples: 1))
        let packet = try #require(try packets().first)
        #expect(packet.payloadData == Array(repeating: 0, count: 8))
    }

    @Test func remoteOpusRequiresTransmitInterlock() throws {
        let remote = RemoteTxAudioStream(radio: fixture.radio, id: 5)
        remote.compression = "opus"
        let bytes: [UInt8] = [0xF8, 0xFF, 0xFE]
        remote.sendTxAudio(buffer: bytes, samples: bytes.count)
        #expect(fixture.datagrams.isEmpty)
        fixture.radio.interlock._state = "TRANSMITTING"
        remote.sendTxAudio(buffer: bytes, samples: bytes.count)
        let packet = try #require(try packets().first)
        #expect(packet.classCode == .opus)
        #expect(packet.streamId == 5)
        #expect(packet.payloadData == bytes)
    }
}
