import Foundation
import Synchronization

/// Track one VITA stream without holding a lock during logging or delegate callbacks.
final class ReceiveSequence: Sendable {
    private struct State {
        var expected: Int?
        var packets = 0
        var lost = 0
    }

    enum Result {
        case accepted
        case delayed(expected: Int)
        case gap(expected: Int, lossPercent: Float)
    }

    private let state = Mutex(State())

    var lost: Int {
        get { state.withLock { $0.lost } }
        set { state.withLock { $0.lost = newValue } }
    }

    func record(_ received: Int) -> Result {
        state.withLock { state in
            if state.expected == nil { state.lost = 0 }
            let expected = state.expected ?? received
            state.packets += 1
            guard received >= expected else { return .delayed(expected: expected) }
            state.expected = (received + 1) % 16
            guard received > expected else { return .accepted }

            // Preserve the existing count of gap events, regardless of gap width.
            state.lost += 1
            return .gap(expected: expected, lossPercent: Float(state.lost) / Float(state.packets) * 100)
        }
    }
}
