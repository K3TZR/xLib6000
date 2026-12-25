import Foundation

/// Frames TCP bytes without interpreting their encoding or removing the LF delimiter.
struct LineDecoder {
    enum Failure: Error {
        case lineTooLong
        case incompleteLine
    }

    private let maximumLength: Int
    private var pending = Data()

    /// The limit includes the delimiter and bounds storage if a peer never sends LF.
    init(maximumLength: Int = 1_048_576) {
        self.maximumLength = maximumLength
    }

    mutating func append(_ bytes: Data) throws -> [Data] {
        var lines = [Data]()
        var remaining = bytes[...]
        while !remaining.isEmpty {
            let newline = remaining.firstIndex(of: 0x0A)
            let end = newline.map { remaining.index(after: $0) } ?? remaining.endIndex
            let chunk = remaining[..<end]
            guard chunk.count <= maximumLength - pending.count else {
                throw Failure.lineTooLong
            }
            pending.append(chunk)
            guard newline != nil else { break }
            lines.append(pending)
            pending = Data()
            remaining = remaining[end...]
        }
        return lines
    }

    func finish() throws {
        guard pending.isEmpty else { throw Failure.incompleteLine }
    }
}
