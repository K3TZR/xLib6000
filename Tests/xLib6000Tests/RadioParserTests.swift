import Testing
@testable import xLib6000

struct RadioParserTests {
    private let fixture = RadioCommandFixture()
    private var radio: Radio { fixture.radio }

    @Test func successfulReply() {
        var replies: [String] = []
        radio.sendCommand("info") { command, sequence, response, reply in
            #expect(command == "info")
            #expect(sequence == 0)
            #expect(response == "0")
            replies.append(reply)
        }
        radio.receivedMessage("R0|0|model=FLEX-6600")
        #expect(replies == ["model=FLEX-6600"])
        #expect(radio.replyHandlers.isEmpty)
    }

    @Test func errorReply() {
        var code: String?
        radio.sendCommand("bad") { _, _, response, reply in
            code = response
            #expect(reply == "invalid command")
        }
        radio.receivedMessage("R0|50000001|invalid command")
        #expect(code == "50000001")
        #expect(radio.replyHandlers.isEmpty)
    }

    @Test func diagnosticReplyKeepsMessage() {
        var result: String?
        radio.sendCommand("info", diagnostic: true) { _, _, _, reply in result = reply }
        radio.receivedMessage("r0|0|model=FLEX-6600|debug output")
        #expect(result == "model=FLEX-6600")
    }

    @Test func unknownSequencePreservesPendingReply() {
        radio.sendCommand("info")
        radio.receivedMessage("R99|0|unrelated")
        #expect(radio.replyHandlers[0]?.command == "info")
    }

    @Test func duplicateReplyDeliveredOnce() {
        var results: [String] = []
        radio.sendCommand("info") { _, _, _, reply in results.append(reply) }
        radio.receivedMessage("R0|0|first")
        radio.receivedMessage("R0|0|duplicate")
        #expect(results == ["first"])
    }

    @Test(arguments: ["R0", "R|0|missing", "Rabc|0|invalid", "R0||missing"])
    func malformedReplyPreservesSequenceZero(message: String) {
        radio.sendCommand("info")
        radio.receivedMessage(message)
        #expect(radio.replyHandlers[0]?.command == "info")
    }

    @Test(arguments: ["", "S1", "S1|", "S1|tnf", "S1|tnf   ", "S1|stream 0x40000001", "S1|unknown 7"])
    func malformedStatusDoesNotPreventNextUpdate(message: String) {
        radio.receivedMessage(message)
        #expect(radio.tnfs.isEmpty)
        #expect(radio.daxMicAudioStreams.isEmpty)
        radio.receivedMessage("S1|tnf 7 depth=3")
        #expect(radio.tnfs[7]?.depth == 3)
    }

    @Test func unknownAndMissingProperties() throws {
        radio.receivedMessage("S1|tnf 7 future_key=abc width= depth=2")
        let tnf = try #require(radio.tnfs[7])
        #expect(tnf.depth == 2)
    }

    @Test func incrementalStatusPreservesIdentity() throws {
        radio.receivedMessage("S1|tnf 7 freq=7.050000 depth=2")
        let first = try #require(radio.tnfs[7])
        radio.receivedMessage("s1|tnf 7 depth=3")
        #expect(radio.tnfs[7] === first)
        #expect(first.frequency == 7_050_000)
        #expect(first.depth == 3)
    }

    @Test func removalTargetsOnlySpecifiedObject() {
        radio.receivedMessage("S1|tnf 7 depth=2")
        radio.receivedMessage("S1|tnf 8 depth=3")
        #expect(radio.tnfs.count == 2)
        radio.receivedMessage("S1|tnf 7 removed")
        #expect(radio.tnfs[7] == nil)
        #expect(radio.tnfs[8]?.depth == 3)
    }

    @Test func legacyStreamRemoval() {
        let legacy = RadioCommandFixture(version: "1.12.1").radio
        legacy.audioStreams[1] = AudioStream(radio: legacy, id: 1)
        legacy.receivedMessage("S1|stream 0x00000001 in_use=0")
        #expect(legacy.audioStreams[1] == nil)
    }

    @Test func modernStreamRemoval() {
        radio.daxMicAudioStreams[1] = DaxMicAudioStream(radio: radio, id: 1)
        radio.receivedMessage("S1|stream 0x00000001 removed")
        #expect(radio.daxMicAudioStreams[1] == nil)
    }
}
