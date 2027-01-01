import Foundation
import Testing
@testable import xLib6000

struct PingerTests {
    private let start = Date(timeIntervalSince1970: 1000)

    @Test func initialPingAndTimeoutBoundary() {
        var state = Pinger.State(now: start)
        #expect(state.tick(at: start) == .ping)
        #expect(state.tick(at: start.addingTimeInterval(30)) == .ping)
    }

    @Test func secondReplySignalsReadinessOnce() {
        var state = Pinger.State(now: start)
        let first = state.recordReply(at: start)
        #expect(!first)
        let second = state.recordReply(at: start.addingTimeInterval(1))
        #expect(second)
        let third = state.recordReply(at: start.addingTimeInterval(2))
        #expect(!third)
    }

    @Test func replyExtendsDeadline() {
        var state = Pinger.State(now: start)
        _ = state.recordReply(at: start.addingTimeInterval(25))
        #expect(state.tick(at: start.addingTimeInterval(55)) == .ping)
        #expect(state.tick(at: start.addingTimeInterval(56)) == .timeout(31))
    }

    @Test func timeoutIsTerminal() {
        var state = Pinger.State(now: start)
        _ = state.recordReply(at: start)
        #expect(state.tick(at: start.addingTimeInterval(31)) == .timeout(31))
        let afterTimeout = state.recordReply(at: start.addingTimeInterval(32))
        #expect(!afterTimeout)
        #expect(state.tick(at: start.addingTimeInterval(33)) == .none)
    }

    @Test func explicitStopIgnoresRepliesAndTicks() {
        var state = Pinger.State(now: start)
        _ = state.recordReply(at: start)
        state.stop()
        state.stop()
        let afterStop = state.recordReply(at: start.addingTimeInterval(1))
        #expect(!afterStop)
        #expect(state.tick(at: start.addingTimeInterval(2)) == .none)
        #expect(state.tick(at: start.addingTimeInterval(60)) == .none)
    }
}
