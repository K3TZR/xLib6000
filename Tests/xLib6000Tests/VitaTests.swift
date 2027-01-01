import Foundation
import Testing
@testable import xLib6000

struct VitaTests {
    // Independent wire fixture so encoder and decoder cannot hide matching errors.
    private let wire = Data([
        0x38, 0x5D, 0, 8, 0x81, 0x23, 0x45, 0x67,
        0, 0, 0x1C, 0x2D, 0x53, 0x4C, 0x80, 0x03,
        1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12,
        0xDE, 0xAD, 0xBE, 0xEF
    ])

    @Test func networkByteOrder() {
        let packet = Vita()
        packet.streamId = 0x81234567
        packet.sequence = 13
        packet.integerTimestamp = 0x01020304
        packet.fracTimeStampMsb = 0x05060708
        packet.fracTimeStampLsb = 0x090A0B0C
        packet.payloadData = [0xDE, 0xAD, 0xBE, 0xEF]
        packet.payloadSize = 4
        packet.packetSize = 32
        #expect(Vita.encodeAsData(packet) == wire)
    }

    @Test func decodeHeaderAndPayload() throws {
        let packet = try #require(Vita.decodeFrom(data: wire))
        #expect(packet.packetType == .extDataWithStream)
        #expect(packet.classCode == .panadapter)
        #expect(packet.streamId == 0x81234567)
        #expect(packet.oui == 0x1C2D)
        #expect(packet.informationClassCode == 0x534C)
        #expect(packet.headerSize == 28)
        #expect(packet.packetSize == 32)
        #expect(packet.payloadSize == 4)
        #expect(packet.payloadData == [0xDE, 0xAD, 0xBE, 0xEF])
    }

    @Test func timestamps() throws {
        let packet = try #require(Vita.decodeFrom(data: wire))
        #expect(packet.tsiType == .utc)
        #expect(packet.tsfType == .sampleCount)
        #expect(packet.integerTimestamp == 0x01020304)
        #expect(packet.fracTimeStampMsb == 0x05060708)
        #expect(packet.fracTimeStampLsb == 0x090A0B0C)
    }

    @Test(arguments: 0..<16)
    func sequenceRoundTrip(sequence: Int) throws {
        var bytes = wire
        bytes[1] = 0x50 | UInt8(sequence)
        let packet = try #require(Vita.decodeFrom(data: bytes))
        #expect(packet.sequence == sequence)
        #expect(Vita.encodeAsData(packet) == bytes)
    }

    @Test func audioRoundTrip() throws {
        var bytes = wire
        bytes[0] = 0x18
        bytes[14] = 0x03
        bytes[15] = 0xE3
        let packet = try #require(Vita.decodeFrom(data: bytes))
        #expect(packet.packetType == .ifDataWithStream)
        #expect(packet.classCode == .daxAudio)
        #expect(Vita.encodeAsData(packet) == bytes)
    }

    @Test func unalignedOpusPayload() throws {
        let packet = Vita()
        packet.classCode = .opus
        packet.payloadData = [1, 2, 3, 4, 5]
        packet.payloadSize = 5
        packet.packetSize = 33
        let bytes = try #require(Vita.encodeAsData(packet))
        #expect(bytes.count == 33)
        #expect(bytes[3] == 9)
        let decoded = try #require(Vita.decodeFrom(data: bytes))
        #expect(decoded.payloadData == packet.payloadData)
    }

    @Test func trailerRoundTrip() throws {
        var bytes = wire
        bytes[0] |= 0x04
        bytes[3] = 9
        bytes.append(contentsOf: [1, 2, 3, 4])
        let packet = try #require(Vita.decodeFrom(data: bytes))
        #expect(packet.trailer == 0x01020304)
        #expect(packet.payloadSize == 4)
        #expect(Vita.encodeAsData(packet) == bytes)
    }

    @Test(arguments: 0..<28)
    func incompleteHeader(length: Int) {
        #expect(Vita.decodeFrom(data: wire.prefix(length)) == nil)
    }

    @Test func invalidPacketType() {
        var bytes = wire
        bytes[0] = 0xF8
        #expect(Vita.decodeFrom(data: bytes) == nil)
    }

    @Test func unknownClassCode() {
        var bytes = wire
        bytes[14] = 0xAB
        bytes[15] = 0xCD
        #expect(Vita.decodeFrom(data: bytes) == nil)
    }

    @Test(arguments: [0, 6, 7, 9, 65535])
    func inconsistentWordCount(words: UInt16) {
        var bytes = wire
        bytes[2] = UInt8(words >> 8)
        bytes[3] = UInt8(truncatingIfNeeded: words)
        #expect(Vita.decodeFrom(data: bytes) == nil)
    }

    @Test func truncatedPayload() {
        #expect(Vita.decodeFrom(data: wire.dropLast(4)) == nil)
        var missingTrailer = wire.dropLast(4)
        missingTrailer[0] |= 0x04
        missingTrailer[3] = 7
        #expect(Vita.decodeFrom(data: missingTrailer) == nil)
    }
}
