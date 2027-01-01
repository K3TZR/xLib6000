import Testing
@testable import xLib6000

struct StreamRoutingTests {
    private final class Receiver: StreamHandler {
        var frames: [Any] = []

        func streamHandler<T>(_ frame: T) {
            frames.append(frame)
        }
    }

    private let radio = RadioCommandFixture().radio
    private let receiver = Receiver()

    private func packet(_ code: Vita.PacketClassCode, id: UInt32 = 1) -> Vita {
        let packet = Vita()
        packet.classCode = code
        packet.streamId = id
        packet.payloadData = Array(repeating: 0, count: 8)
        packet.payloadSize = packet.payloadData.count
        packet.packetSize = packet.headerSize + packet.payloadSize
        return packet
    }

    @Test func audioUsesMatchingStreamID() {
        let target = DaxRxAudioStream(radio: radio, id: 1)
        let other = DaxRxAudioStream(radio: radio, id: 2)
        radio.daxRxAudioStreams[1] = target
        radio.daxRxAudioStreams[2] = other
        target.delegate = receiver
        other.delegate = receiver
        radio.vitaParser(packet(.daxAudio))
        #expect(target.isStreaming)
        #expect(!other.isStreaming)
        #expect(receiver.frames.count == 1)
        #expect(receiver.frames.first is DaxRxAudioFrame)
    }

    @Test func reducedBandwidthMicrophone() {
        let mic = DaxMicAudioStream(radio: radio, id: 1)
        radio.daxMicAudioStreams[1] = mic
        mic.delegate = receiver
        radio.vitaParser(packet(.daxReducedBw))
        #expect(mic.isStreaming)
        #expect(receiver.frames.first is DaxRxReducedAudioFrame)
    }

    @Test func legacyAudioUsesLegacyCollection() {
        let legacy = RadioCommandFixture(version: "1.12.1").radio
        let audio = AudioStream(radio: legacy, id: 1)
        let modern = DaxRxAudioStream(radio: legacy, id: 1)
        legacy.audioStreams[1] = audio
        legacy.daxRxAudioStreams[1] = modern
        audio.delegate = receiver
        legacy.vitaParser(packet(.daxAudio))
        #expect(audio.isStreaming)
        #expect(!modern.isStreaming)
        #expect(receiver.frames.first is DaxRxAudioFrame)
    }

    @Test(arguments: [Vita.PacketClassCode.daxIq24, .daxIq48, .daxIq96, .daxIq192])
    func modernIQ(code: Vita.PacketClassCode) {
        let iq = DaxIqStream(radio: radio, id: 1)
        radio.daxIqStreams[1] = iq
        iq.delegate = receiver
        radio.vitaParser(packet(code))
        #expect(iq.isStreaming)
        #expect(receiver.frames.first is IqStreamFrame)
    }

    @Test(arguments: [Vita.PacketClassCode.daxIq24, .daxIq48, .daxIq96, .daxIq192])
    func legacyIQ(code: Vita.PacketClassCode) {
        let legacy = RadioCommandFixture(version: "1.12.1").radio
        let iq = IqStream(radio: legacy, id: 1)
        legacy.iqStreams[1] = iq
        iq.delegate = receiver
        legacy.vitaParser(packet(code))
        #expect(iq.isStreaming)
        #expect(receiver.frames.first is IqStreamFrame)
    }

    @Test(arguments: ["1.12.1", "3.2.14"])
    func opusUsesFirmwareSpecificStream(version: String) {
        let session = RadioCommandFixture(version: version).radio
        let remote = RemoteRxAudioStream(radio: session, id: 1)
        remote.compression = "opus"
        let legacy = OpusAudioStream(radio: session, id: 1)
        session.remoteRxAudioStreams[1] = remote
        session.opusAudioStreams[1] = legacy
        remote.delegate = receiver
        legacy.delegate = receiver
        session.vitaParser(packet(.opus))
        #expect(remote.isStreaming == (version == "3.2.14"))
        #expect(legacy.isStreaming == (version == "1.12.1"))
        #expect(receiver.frames.count == 1)
        #expect(receiver.frames.first is RemoteRxAudioFrame)
    }

    @Test func meterUsesEmbeddedID() {
        let meter = Meter(radio: radio, id: 2)
        radio.meters[2] = meter
        meter.parseProperties(radio, [("2.unit", "DBM"), ("2.num", "1")])
        let samples = packet(.meter, id: 99)
        samples.payloadData = [0, 2, 0xFB, 0, 0, 3, 0, 0]
        radio.vitaParser(samples)
        #expect(meter.value == -10)
        #expect(radio.meters[3] == nil)
    }

    @Test func unknownRemovedAndMismatchedStreams() {
        let mic = DaxMicAudioStream(radio: radio, id: 1)
        radio.daxMicAudioStreams[1] = mic
        mic.delegate = receiver
        radio.vitaParser(packet(.daxAudio, id: 2))
        radio.vitaParser(packet(.daxIq48))
        radio.daxMicAudioStreams[1] = nil
        radio.vitaParser(packet(.daxAudio))
        #expect(receiver.frames.isEmpty)
        #expect(!mic.isStreaming)
    }
}
