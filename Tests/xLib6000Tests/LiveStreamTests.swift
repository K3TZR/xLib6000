import AVFoundation
import Foundation
import Testing
@testable import AudioPackage
@testable import xLib6000

extension LiveRadioTests {
    // The parent suite also requires XLIB6000_LIVE_RADIO and serializes API access.
    @Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["XLIB6000_LIVE_STREAMS"] == "1"))
    @MainActor
    struct Streams {
        static let sample = Task { @MainActor in
            let probe = StreamProbe()
            _ = try await LiveRadioTests.capture { radio, handle in
                try await collect(radio, handle: handle, probe: probe)
            }
            return probe.stats
        }

        @Test func liveMeterStream() async throws {
            let stats = try await Self.sample.value
            #expect(stats.meters >= 5)
            #expect(stats.meterIDs.count > 1)
        }

        @Test func liveMeterScaling() async throws {
            let stats = try await Self.sample.value
            #expect(stats.scaledReadings > 0)
            #expect(stats.scalingErrors == 0)
        }

        @Test func livePanadapterStream() async throws {
            let stats = try await Self.sample.value
            #expect(stats.panFrames.count >= 3)
            #expect(stats.invalidPans == 0)
        }

        @Test func livePanadapterFrameOrder() async throws {
            let ids = try await Self.sample.value.panFrames
            try #require(ids.count >= 3)
            for (previous, next) in zip(ids, ids.dropFirst()) {
                let step = next &- previous
                #expect(step > 0 && step < 0x80000000)
            }
        }

        @Test func liveWaterfallStream() async throws {
            let stats = try await Self.sample.value
            #expect(stats.waterfalls >= 2)
            #expect(stats.invalidWaterfalls == 0)
        }

        @Test func liveWaterfallSynchronization() async throws {
            let stats = try await Self.sample.value
            #expect(stats.linked)
            // The two streams have independent resolutions and frame counters.
            // Verify pan frames advanced between consecutive waterfall deliveries.
            #expect(stats.interleavedLines >= 2)
        }

        @Test func liveDaxRxAudio() async throws {
            let stats = try await Self.sample.value
            #expect(stats.stereo >= 5)
            #expect(stats.invalidStereo == 0)
        }

        @Test func liveDaxReducedBandwidth() async throws {
            let stats = try await Self.sample.value
            #expect(stats.mono >= 5)
            #expect(stats.invalidMono == 0)
        }

        @Test func liveDaxIqStream() async throws {
            let stats = try await Self.sample.value
            #expect(stats.iq >= 5)
            #expect(stats.invalidIQ == 0)
        }

        @Test func liveRemoteRxAudio() async throws {
            let packets = try await Self.sample.value.opus
            #expect(packets.count >= 3)
            #expect(packets.allSatisfy { (1...1275).contains($0.count) })
        }

        @Test func liveOpusDecoding() async throws {
            let packets = try await Self.sample.value.opus
            try #require(packets.count >= 3)
            let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 24_000, channels: 2))
            let description = format.streamDescription.pointee
            let ring = RingBuffer(description)
            var available = false
            let decoder = OpusProcessor.Decoder(description, ring) { input, output in
                let converter = AVAudioConverter(from: input, to: output)
                available = converter != nil
                return converter
            }
            try #require(available, "The macOS Opus converter is unavailable")
            let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 241))
            buffer.frameLength = 241
            let channels = try #require(buffer.floatChannelData)
            let pcm = PcmProcessor.Decoder(description, ring)
            // A marker after each packet distinguishes decoded silence from an empty ring.
            for (index, packet) in packets.enumerated() {
                decoder.process(packet)
                pcm.process([0x7f, 0xff], reducedBandwidth: true)
                ring.deque(buffer.mutableAudioBufferList, 241)
                let end = try #require((0...240).last { channels[0][$0] == 1 && channels[1][$0] == 1 })
                #expect(index == 0 ? end > 0 : end == 240)
                #expect((0..<end).allSatisfy { channels[0][$0].isFinite && channels[1][$0].isFinite })
            }
        }

        @Test func livePacketLoss() async throws {
            let stats = try await Self.sample.value
            try #require(stats.audioPackets >= 20)
            print("DAX RX: \(stats.audioPackets) packets, \(stats.gaps) sequence gaps, \(stats.late) late packets")
            #expect(stats.gaps == 0)
            #expect(stats.late == 0)
        }

        static func collect(_ radio: Radio, handle: Handle, probe: StreamProbe) async throws {
            try await LiveRadioTests.waitFor("a display and slice owned by the test session") {
                radio.panadapters.values.contains { pan in
                    pan.clientHandle == handle && radio.waterfalls[pan.waterfallId] != nil &&
                    radio.slices.values.contains { $0.clientHandle == handle && $0.panadapterId == pan.id }
                }
            }
            guard let slice = radio.slices.values.first(where: {
                $0.clientHandle == handle && radio.panadapters[$0.panadapterId]?.clientHandle == handle
            }), let pan = radio.panadapters[slice.panadapterId],
                let waterfall = radio.waterfalls[pan.waterfallId] else { throw Failure("Display disappeared") }
            let originalIQ = pan.daxIqChannel
            let originalDAX = slice.daxChannel
            let iq = max(1, originalIQ)
            let dax = max(1, originalDAX)
            guard !radio.panadapters.values.contains(where: { $0 !== pan && $0.daxIqChannel == iq }),
                  !radio.slices.values.contains(where: { $0 !== slice && $0.daxChannel == dax }) else {
                throw Failure("Test channels are already in use")
            }

            probe.radio = radio
            Api.sharedInstance.delegate = probe
            probe.stats.linked = waterfall.panadapterId == pan.id && pan.waterfallId == waterfall.id
            pan.delegate = probe
            waterfall.delegate = probe
            let replies = Monitor()
            var reduced = false
            // Rely on the radio's status echo, rather than the optimistic local property setter,
            // to confirm the original channel assignments after collection.
            func cleanup() async throws {
                pan.delegate = nil
                waterfall.delegate = nil
                guard Api.sharedInstance.radio === radio else { throw Failure("Stream session changed") }
                if reduced { radio.requestDaxBandwidthLimit(false) }
                for stream in radio.daxRxAudioStreams.values where stream.clientHandle == handle {
                    stream.delegate = nil
                    stream.remove()
                }
                for stream in radio.daxIqStreams.values where stream.clientHandle == handle {
                    stream.delegate = nil
                    stream.remove()
                }
                for stream in radio.remoteRxAudioStreams.values where stream.clientHandle == handle {
                    stream.delegate = nil
                    stream.remove()
                }
                let cleanupReplies = Monitor()
                if originalIQ == 0 {
                    radio.sendCommand("display panafall set \(pan.id.hex) daxiq_channel=0", replyTo: cleanupReplies.record)
                }
                if originalDAX == 0 {
                    radio.sendCommand("slice set \(slice.id) dax=0", replyTo: cleanupReplies.record)
                }
                radio.sendCommand("ping", replyTo: cleanupReplies.record)
                let expected = 1 + (originalIQ == 0 ? 1 : 0) + (originalDAX == 0 ? 1 : 0)
                try await LiveRadioTests.waitFor("stream removal and channel restoration") {
                    cleanupReplies.replies.count == expected &&
                    pan.daxIqChannel == originalIQ && slice.daxChannel == originalDAX &&
                    radio.daxRxAudioStreams.isEmpty && radio.daxIqStreams.isEmpty && radio.remoteRxAudioStreams.isEmpty
                }
                guard cleanupReplies.replies.values.allSatisfy({ $0.code == "0" }) else {
                    throw Failure("The radio rejected a cleanup command")
                }
            }
            defer {
                if Api.sharedInstance.radio === radio { Api.sharedInstance.delegate = radio }
            }

            do {
                if originalIQ == 0 { pan.daxIqChannel = iq }
                if originalDAX == 0 { slice.daxChannel = dax }
                radio.requestRemoteRxAudioStream(callback: replies.record)
                radio.requestDaxRxAudioStream(String(dax), callback: replies.record)
                radio.requestDaxIqStream(String(iq), callback: replies.record)
                try await LiveRadioTests.waitFor("receive stream replies") { replies.replies.count == 3 }
                for (command, reply) in replies.replies where reply.code != "0" {
                    throw Failure("\(command) failed with \(reply.code)")
                }
                try await LiveRadioTests.waitFor("receive stream status") {
                    !radio.daxRxAudioStreams.isEmpty && !radio.daxIqStreams.isEmpty && !radio.remoteRxAudioStreams.isEmpty
                }
                guard let audio = radio.daxRxAudioStreams.values.first(where: { $0.clientHandle == handle }),
                      let iqStream = radio.daxIqStreams.values.first(where: { $0.clientHandle == handle }),
                      let remote = radio.remoteRxAudioStreams.values.first(where: { $0.clientHandle == handle })
                else { throw Failure("Receive streams belong to another client") }
                probe.stats.audioID = audio.id
                audio.delegate = probe
                iqStream.delegate = probe
                remote.delegate = probe
                try await Task.sleep(for: .seconds(2))
                radio.requestDaxBandwidthLimit(true)
                reduced = true
                try await Task.sleep(for: .seconds(2))
                let stats = probe.stats
                print("Live UDP: \(stats.meters) meters, \(stats.panFrames.count) pans, \(stats.waterfalls) waterfalls, " +
                      "\(stats.stereo) stereo, \(stats.mono) reduced, \(stats.iq) IQ, \(stats.opus.count) retained Opus")

            } catch {
                // Allow cleanup to complete even if the sampling task was cancelled.
                try await Task { @MainActor in try await cleanup() }.value
                throw error
            }
            try await cleanup()
        }
    }
}

// Forward every packet through the production parser before comparing its decoded models.
final class StreamProbe: ApiDelegate, StreamHandler {
    struct Stats: Sendable {
        var meters = 0
        var meterIDs: Set<UInt16> = []
        var scaledReadings = 0
        var scalingErrors = 0
        var panFrames: [UInt32] = []
        var pansAtLastLine: Int?
        var interleavedLines = 0
        var invalidPans = 0
        var waterfalls = 0
        var invalidWaterfalls = 0
        var linked = false
        var stereo = 0
        var mono = 0
        var iq = 0
        var invalidStereo = 0
        var invalidMono = 0
        var invalidIQ = 0
        var opus: [[UInt8]] = []
        var audioID: UInt32?
        var audioPackets = 0
        var gaps = 0
        var late = 0
    }

    @LockedValue var stats = Stats()
    var radio: Radio?
    private let sequence = ReceiveSequence()

    func receivedMessage(_ text: String) { radio?.receivedMessage(text) }
    func sentMessage(_ text: String) { radio?.sentMessage(text) }
    func addReplyHandler(_ sequenceNumber: SequenceNumber, replyTuple: ReplyTuple) {
        radio?.addReplyHandler(sequenceNumber, replyTuple: replyTuple)
    }
    func defaultReplyHandler(_ command: String, sequenceNumber: SequenceNumber, responseValue: String, reply: String) {
        radio?.defaultReplyHandler(command, sequenceNumber: sequenceNumber, responseValue: responseValue, reply: reply)
    }

    func vitaParser(_ packet: Vita) {
        guard let radio else { return }
        radio.vitaParser(packet)
        if packet.streamId == stats.audioID && (packet.classCode == .daxAudio || packet.classCode == .daxReducedBw) {
            stats.audioPackets += 1
            switch sequence.record(packet.sequence) {
            case .accepted: break
            case .gap: stats.gaps += 1
            case .delayed: stats.late += 1
            }
        }
        guard packet.classCode == .meter else { return }
        stats.meters += 1
        let bytes = packet.payloadData
        var seen: Set<UInt16> = []
        for offset in stride(from: 0, to: bytes.count - 3, by: 4) {
            let id = UInt16(bytes[offset]) << 8 | UInt16(bytes[offset + 1])
            guard seen.insert(id).inserted, let meter = radio.meters[id] else { continue }
            stats.meterIDs.insert(id)
            let raw = Int16(bitPattern: UInt16(bytes[offset + 2]) << 8 | UInt16(bytes[offset + 3]))
            let divisor: Float
            switch meter.units {
            case "db", "dbm", "dbfs", "swr": divisor = 128
            case "volts", "amps": divisor = 256
            case "degc", "degf": divisor = 64
            default: continue
            }
            stats.scaledReadings += 1
            if meter.value != Float(raw) / divisor { stats.scalingErrors += 1 }
        }
    }

    func streamHandler<T>(_ frame: T) {
        switch frame {
        case let pan as PanadapterFrame:
            stats.panFrames.append(UInt32(pan.receivedFrame))
            if pan.totalBins <= 0 || pan.totalBins > pan.bins.count || pan.binsInThisFrame != pan.totalBins {
                stats.invalidPans += 1
            }
        case let line as WaterfallFrame:
            stats.waterfalls += 1
            if let previous = stats.pansAtLastLine, stats.panFrames.count > previous {
                stats.interleavedLines += 1
            }
            stats.pansAtLastLine = stats.panFrames.count
            if line.totalBins <= 0 || line.totalBins > line.bins.count || line.binsInThisFrame != line.totalBins ||
                line.binBandwidth <= 0 || line.lineDuration <= 0 { stats.invalidWaterfalls += 1 }
        case let audio as DaxRxAudioFrame:
            stats.stereo += 1
            if !valid(audio.leftAudio, audio.rightAudio, audio.numberOfSamples) { stats.invalidStereo += 1 }
        case let audio as DaxRxReducedAudioFrame:
            stats.mono += 1
            if !valid(audio.leftAudio, audio.rightAudio, audio.numberOfSamples) ||
                audio.leftAudio != audio.rightAudio { stats.invalidMono += 1 }
        case let iq as IqStreamFrame:
            stats.iq += 1
            if !valid(iq.realSamples, iq.imagSamples, iq.numberOfSamples) { stats.invalidIQ += 1 }
        case let audio as RemoteRxAudioFrame where audio.numberOfSamples > 0:
            if stats.opus.count < 8 { stats.opus.append(audio.samples) }
        default: break
        }
    }

    private func valid(_ left: [Float], _ right: [Float], _ count: Int) -> Bool {
        count > 0 && left.count == count && right.count == count &&
            left.allSatisfy(\.isFinite) && right.allSatisfy(\.isFinite)
    }
}
