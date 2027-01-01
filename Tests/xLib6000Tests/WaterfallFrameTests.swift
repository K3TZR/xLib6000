import Testing
@testable import xLib6000

struct WaterfallFrameTests {
    private let stream = Waterfall(radio: RadioCommandFixture().radio, id: 1)
    private let receiver = DisplayReceiver<WaterfallFrame>()

    init() {
        stream.delegate = receiver
    }

    private func send(_ bins: [UInt16], start: UInt16 = 0, total: UInt16 = 4, frame: UInt32 = 7) {
        stream.vitaProcessor(displayPacket(.waterfall, frame: frame, start: start, total: total, bins: bins))
    }

    @Test func singlePacketMetadata() throws {
        send([1, 0x1234, 0xABCD, 65535])
        let frame = try #require(receiver.frames.first)
        #expect(frame.receivedFrame == 7)
        #expect(frame.totalBins == 4)
        #expect(Array(frame.bins.prefix(4)) == [1, 0x1234, 0xABCD, 65535])
        #expect(frame.firstBinFreq == 14_000_000)
        #expect(frame.binBandwidth == 12.5)
        #expect(frame.lineDuration == 80)
        #expect(frame.height == 1)
        #expect(frame.autoBlackLevel == 0x12345678)
    }

    @Test func orderedSegments() throws {
        send([1, 2])
        #expect(receiver.frames.isEmpty)
        send([3, 4], start: 2)
        let frame = try #require(receiver.frames.first)
        #expect(frame.binsInThisFrame == 4)
        #expect(Array(frame.bins.prefix(4)) == [1, 2, 3, 4])
    }

    @Test func lastSegmentArrivesFirst() throws {
        send([3, 4], start: 2)
        #expect(receiver.frames.isEmpty)
        send([1, 2])
        let frame = try #require(receiver.frames.first)
        #expect(Array(frame.bins.prefix(4)) == [1, 2, 3, 4])
        #expect(receiver.frames.count == 1)
    }

    @Test func duplicateDoesNotFillGap() {
        send([1, 2])
        send([1, 2])
        send([4], start: 3)
        #expect(receiver.frames.isEmpty)
        send([3], start: 2)
        #expect(receiver.frames.count == 1)
    }

    @Test func newerFrameDiscardsPartialData() throws {
        send([1, 2])
        send([7, 8], start: 2, frame: 9)
        send([3, 4], start: 2, frame: 7)
        #expect(receiver.frames.isEmpty)
        send([5, 6], frame: 9)
        let frame = try #require(receiver.frames.first)
        #expect(frame.receivedFrame == 9)
        #expect(Array(frame.bins.prefix(4)) == [5, 6, 7, 8])
    }

    @Test func repeatedCompletedFrameIgnored() {
        send([1, 2, 3, 4])
        send([5, 6, 7, 8])
        #expect(receiver.frames.count == 1)
    }

    @Test func malformedSegmentsDoNotAdvanceFrame() {
        send([], total: 0, frame: 99)
        send([1, 2], start: 3, frame: 99)
        send([1], total: .max, frame: 99)
        let packet = displayPacket(.waterfall, frame: 99, start: 0, total: 2, bins: [1, 2])
        for size in [packet.payloadSize - 2, 3, 0] {
            packet.payloadData = Array(packet.payloadData.prefix(size))
            packet.payloadSize = size
            stream.vitaProcessor(packet)
        }
        #expect(receiver.frames.isEmpty)
        send([1, 2, 3, 4])
        #expect(receiver.frames.count == 1)
    }

    @Test func frameCounterWraps() {
        send([1, 2, 3, 4], frame: .max)
        send([5, 6, 7, 8], frame: 0)
        #expect(receiver.frames.map { $0.receivedFrame } == [Int(UInt32.max), 0])
    }
}
