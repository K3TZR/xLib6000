import Testing
@testable import xLib6000

struct ReceiveSequenceTests {
    private let tracker = ReceiveSequence()

    private func expectAccepted(_ number: Int, sourceLocation: SourceLocation = SourceLocation(fileID: #fileID, filePath: #filePath, line: #line, column: #column)) {
        guard case .accepted = tracker.record(number) else {
            Issue.record("Expected packet \(number) to be accepted", sourceLocation: sourceLocation)
            return
        }
    }

    @Test(arguments: 0..<16)
    func firstPacket(number: Int) {
        expectAccepted(number)
        #expect(tracker.lost == 0)
    }

    @Test func consecutivePackets() {
        for number in 0..<16 { expectAccepted(number) }
        #expect(tracker.lost == 0)
    }

    @Test func gapCountsEventsNotMissingPackets() {
        expectAccepted(2)
        guard case .gap(expected: 3, lossPercent: _) = tracker.record(6) else {
            Issue.record("Expected a gap starting at 3")
            return
        }
        #expect(tracker.lost == 1)
        expectAccepted(7)
    }

    @Test func duplicate() {
        expectAccepted(5)
        guard case .delayed(expected: 6) = tracker.record(5) else {
            Issue.record("Duplicate advanced the sequence")
            return
        }
        expectAccepted(6)
        #expect(tracker.lost == 0)
    }

    @Test func latePacketAfterRollover() {
        expectAccepted(15)
        expectAccepted(0)
        guard case .delayed(expected: 1) = tracker.record(15) else {
            Issue.record("Late packet from previous cycle should be ignored")
            return
        }
        expectAccepted(1)
        #expect(tracker.lost == 0)
    }

    @Test func rollover() {
        for number in [14, 15, 0, 1] { expectAccepted(number) }
        #expect(tracker.lost == 0)
    }

    @Test func gapAcrossRollover() {
        expectAccepted(14)
        guard case .gap(expected: 15, lossPercent: _) = tracker.record(0) else {
            Issue.record("Missing packet 15 should register a gap")
            return
        }
        expectAccepted(1)
        #expect(tracker.lost == 1)
    }

    @Test func lossPercentage() {
        for number in [1, 2, 3] { expectAccepted(number) }
        guard case let .gap(expected, percentage) = tracker.record(5) else {
            Issue.record("Expected a gap")
            return
        }
        #expect(expected == 4)
        #expect(percentage == 25)
    }
}
