import Foundation

/// Tracks distinct bins in one display frame. The owning stream holds its receive lock.
struct DisplayFrameCoverage {
    private var expected: UInt32?
    private var totalBins = 0
    private var received = IndexSet()

    mutating func accept(frame: UInt32, start: Int, count: Int, total: Int, capacity: Int,
                         availableBytes: Int) -> Bool {
        guard count > 0, total <= capacity, start + count <= total, count * 2 <= availableBytes else {
            return false
        }
        if let expected, frame != expected {
            // Compare modulo 2^32 so zero follows the maximum frame number.
            guard frame &- expected < 0x80000000 else { return false }
            received.removeAll()
        }
        if !received.isEmpty && total != totalBins { return false }
        expected = frame
        totalBins = total
        received.insert(integersIn: start..<(start + count))
        return true
    }

    mutating func finishIfComplete() -> Bool {
        guard let expected, received.count == totalBins else { return false }
        self.expected = expected &+ 1
        received.removeAll()
        return true
    }
}
