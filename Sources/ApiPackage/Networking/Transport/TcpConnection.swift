import Foundation
import Network

/// One IPv4 command session. Create a fresh instance after disconnection.
actor TcpConnection {
    enum Failure: Error {
        case invalidState
        case timedOut
    }

    private let connection: NWConnection
    private let requiredPort: NWEndpoint.Port?
    private var started = false
    private var closed = false
    private var opening: CheckedContinuation<Void, Error>?
    private var reading = false
    private var decoder = LineDecoder()
    private var lines = ArraySlice<Data>()
    private var endOfStream = false

    init(to remote: NWEndpoint, tls: NWProtocolTLS.Options? = nil, local: NWEndpoint? = nil) {
        let parameters = NWParameters(tls: tls, tcp: NWProtocolTCP.Options())
        let ip = parameters.defaultProtocolStack.internetProtocol as? NWProtocolIP.Options
        ip?.version = .v4
        parameters.requiredLocalEndpoint = local
        if case let .hostPort(_, port) = local, port != .any {
            requiredPort = port
        } else {
            requiredPort = nil
        }
        connection = NWConnection(to: remote, using: parameters)
    }

    var localEndpoint: NWEndpoint? { connection.currentPath?.localEndpoint }
    var remoteEndpoint: NWEndpoint? { connection.currentPath?.remoteEndpoint }

    deinit {
        connection.cancel()
    }

    /// Wait for TCP and any requested TLS handshake. Waiting for a route also counts.
    func connect(timeout: Duration = .seconds(10)) async throws {
        guard !started, !closed else { throw Failure.invalidState }
        try Task.checkCancellation()
        started = true
        let deadline = Task {
            try await Task.sleep(for: timeout)
            if opening != nil { close(with: Failure.timedOut) }
        }
        defer { deadline.cancel() }
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                opening = continuation
                connection.stateUpdateHandler = { [weak self] state in
                    Task { await self?.handle(state) }
                }
                connection.start(queue: DispatchQueue(label: "xLib6000.TcpConnection"))
            }
        } onCancel: {
            Task { await self.disconnect() }
        }
    }

    private func handle(_ state: NWConnection.State) {
        guard opening != nil else { return }
        switch state {
        case .ready:
            if let requiredPort {
                guard case let .hostPort(_, actualPort) = localEndpoint, actualPort == requiredPort else {
                    close(with: POSIXError(.EADDRNOTAVAIL))
                    return
                }
            }
            opening?.resume()
            opening = nil
        case .failed(let error):
            close(with: error)
        case .cancelled:
            disconnect()
        default:
            break
        }
    }

    /// Cancelling a stalled write closes the session so later commands cannot overtake it.
    func send(_ data: Data, timeout: Duration) async throws {
        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask { try await self.send(data) }
            group.addTask {
                try await Task.sleep(for: timeout)
                throw Failure.timedOut
            }
            defer { group.cancelAll() }
            try await group.next()
        }
    }

    /// Send exactly the supplied bytes, including any protocol-specific terminator.
    func send(_ data: Data) async throws {
        guard started, opening == nil, !closed else { throw Failure.invalidState }
        try Task.checkCancellation()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                connection.send(content: data, completion: .contentProcessed { error in
                    if let error { continuation.resume(throwing: error) } else { continuation.resume() }
                })
            }
        } onCancel: {
            Task { await self.disconnect() }
        }
    }

    /// Only one reader may be active. Cancelling a pending read closes the session.
    func receiveLine() async throws -> Data? {
        guard started, opening == nil, !closed, !reading else { throw Failure.invalidState }
        reading = true
        defer { reading = false }
        do {
            while lines.isEmpty {
                try Task.checkCancellation()
                if endOfStream {
                    try decoder.finish()
                    return nil
                }
                let (data, complete) = try await receiveChunk()
                try Task.checkCancellation()
                guard !closed else { throw CancellationError() }
                endOfStream = complete
                lines = try decoder.append(data)[...]
            }
            return lines.popFirst()
        } catch {
            disconnect()
            throw error
        }
    }

    private func receiveChunk() async throws -> (Data, Bool) {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { data, _, complete, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: (data ?? Data(), complete))
                    }
                }
            }
        } onCancel: {
            Task { await self.disconnect() }
        }
    }

    func disconnect() {
        close(with: CancellationError())
    }

    private func close(with error: Error) {
        guard !closed else { return }
        closed = true
        connection.cancel()
        opening?.resume(throwing: error)
        opening = nil
    }
}
