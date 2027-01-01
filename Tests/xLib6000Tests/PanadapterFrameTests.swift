import Foundation
import Testing
@testable import xLib6000

final class DisplayReceiver<Frame>: StreamHandler {
    var frames: [Frame] = []

    func streamHandler<T>(_ frame: T) {
        if let frame = frame as? Frame { frames.append(frame) }
    }
}

// Construct the network fields individually to avoid relying on Swift struct padding.
func displayPacket(_ code: Vita.PacketClassCode, frame: UInt32, start: UInt16, total: UInt16,
                   bins: [UInt16]) -> Vita {
    var bytes: [UInt8] = []
    func append<T: FixedWidthInteger>(_ value: T) {
        withUnsafeBytes(of: value.bigEndian) { bytes.append(contentsOf: $0) }
    }
    if code == .panadapter {
        append(start)
        append(UInt16(bins.count))
        append(UInt16(2))
        append(total)
        append(frame)
    } else {
        append(UInt64(14_000_000) << 20)
        append(UInt64(25) << 19)
        append(UInt32(80))
        append(UInt16(bins.count))
        append(UInt16(1))
        append(frame)
        append(UInt32(0x12345678))
        append(total)
        append(start)
    }
    for bin in bins { append(bin) }
    let packet = Vita()
    packet.classCode = code
    packet.payloadData = bytes
    packet.payloadSize = bytes.count
    return packet
}

struct PanadapterFrameTests {
    private let stream = Panadapter(radio: RadioCommandFixture().radio, id: 1)
    private let receiver = DisplayReceiver<PanadapterFrame>()

    init() {
        stream.delegate = receiver
    }

    private func send(_ bins: [UInt16], start: UInt16 = 0, total: UInt16 = 4, frame: UInt32 = 7) {
        stream.vitaProcessor(displayPacket(.panadapter, frame: frame, start: start, total: total, bins: bins))
    }

    @Test func singlePacketMetadata() throws {
        send([1, 0x1234, 0xABCD, 65535])
        let frame = try #require(receiver.frames.first)
        #expect(frame.receivedFrame == 7)
        #expect(frame.totalBins == 4)
        #expect(Array(frame.bins.prefix(4)) == [1, 0x1234, 0xABCD, 65535])
        #expect(frame.binSize == 2)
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
        let packet = displayPacket(.panadapter, frame: 99, start: 0, total: 2, bins: [1, 2])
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
