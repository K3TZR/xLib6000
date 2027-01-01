import AVFoundation
import Testing
@testable import AudioPackage

struct ReceiveTests {
    private func setup() throws -> (RingBuffer, AVAudioPCMBuffer) {
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 24_000, channels: 2))
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 256))
        buffer.frameLength = 256
        for channel in UnsafeMutableAudioBufferListPointer(buffer.mutableAudioBufferList) {
            if let data = channel.mData { memset(data, 0xff, Int(channel.mDataByteSize)) }
        }
        return (RingBuffer(format.streamDescription.pointee), buffer)
    }

    @Test func opusConverterAvailability() throws {
        let (ring, buffer) = try setup()
        var created = false
        _ = OpusProcessor.Decoder(buffer.format.streamDescription.pointee, ring) { input, output in
            let converter = AVAudioConverter(from: input, to: output)
            created = converter != nil
            return converter
        }
        #expect(created, "AVAudioConverter could not create the 24 kHz stereo Opus-to-PCM decoder.")
    }

    @Test(arguments: [0, 3, 2048])
    func packetDurationAndUnderrun(size: Int) throws {
        let packet: [UInt8] = size == 3 ? [0xf0, 0xff, 0xfe] : Array(repeating: 1, count: size)
        let (ring, buffer) = try setup()
        let format = buffer.format.streamDescription.pointee
        let opus = OpusProcessor.Decoder(format, ring)
        let pcm = PcmProcessor.Decoder(format, ring)
        // Follow an erasure, 10 ms Opus silence, or oversized packet with a marker.
        opus.process(packet)
        pcm.process([0x7f, 0xff], reducedBandwidth: true)
        ring.deque(buffer.mutableAudioBufferList, buffer.frameLength)
        let channels = try #require(buffer.floatChannelData)
        // Converter priming can shorten the first decoded packet.
        let marker = try #require((0..<256).first { channels[0][$0] == 1 })
        if size == 3 {
            #expect((1...240).contains(marker))
            opus.process(packet)
            pcm.process([0x7f, 0xff], reducedBandwidth: true)
        } else {
            #expect(marker == (size == 0 ? 240 : 0))
        }
        for channel in 0..<2 {
            #expect(channels[channel][marker] == 1)
            #expect((0..<256).allSatisfy { $0 == marker || abs(channels[channel][$0]) < 0.001 })
        }
        if size == 3 {
            ring.deque(buffer.mutableAudioBufferList, buffer.frameLength)
            #expect(channels[0][240] == 1 && channels[1][240] == 1)
        }
    }

    @Test func unavailableOpusPreservesPCMAndRetriesOnReset() throws {
        let (ring, buffer) = try setup()
        let format = buffer.format.streamDescription.pointee
        var attempts = 0
        let opus = OpusProcessor.Decoder(format, ring) { _, _ in
            attempts += 1
            return nil
        }
        let pcm = PcmProcessor.Decoder(format, ring)
        let channels = try #require(buffer.floatChannelData)
        for _ in 0..<2 {
            opus.process([0xf0, 0xff, 0xfe])
            pcm.process([0x7f, 0xff], reducedBandwidth: true)
            ring.deque(buffer.mutableAudioBufferList, buffer.frameLength)
            for channel in 0..<2 {
                #expect((0..<240).allSatisfy { channels[channel][$0] == 0 })
                #expect(channels[channel][240] == 1)
            }
        }
        #expect(attempts == 1)
        opus.reset()
        #expect(attempts == 2)
    }

    @Test func stereoAndMalformedPCM() throws {
        let (ring, buffer) = try setup()
        let pcm = PcmProcessor.Decoder(buffer.format.streamDescription.pointee, ring)
        pcm.process([1], reducedBandwidth: true)
        pcm.process([0x3f, 0x80, 0, 0, 0xbf, 0x80, 0, 0], reducedBandwidth: false)
        ring.deque(buffer.mutableAudioBufferList, buffer.frameLength)
        let channels = try #require(buffer.floatChannelData)
        #expect(channels[0][0] == 1)
        #expect(channels[1][0] == -1)
        ring.deque(buffer.mutableAudioBufferList, buffer.frameLength)
        #expect(channels[0][0] == 0 && channels[1][0] == 0)
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["TEST_AUDIO_DEVICE"] == "1"))
    func restart() async throws {
        weak var released: RxAudioOutput?
        do {
            let player = RxAudioOutput(1)
            released = player
            for _ in 0..<2 {
                try await player.start()
                try await player.start()
                #expect(await player.active)
                await player.audioProcessor([])
                try await Task.sleep(for: .milliseconds(40))
                await player.stop()
                #expect(await !player.active)
            }
        }
        #expect(released == nil)
    }
}
