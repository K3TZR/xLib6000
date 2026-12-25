import Foundation
import Network
import Testing
@testable import xLib6000

struct TcpConnectionTests {
    @Test func framing() throws {
        var decoder = LineDecoder()
        #expect(try decoder.append(Data("A\r".utf8)).isEmpty)
        let lines = try decoder.append(Data("\n\nB\nC".utf8))
        #expect(lines == ["A\r\n", "\n", "B\n"].map { Data($0.utf8) })
        #expect(try decoder.append(Data("\n".utf8)) == [Data("C\n".utf8)])
        try decoder.finish()
    }

    @Test func framingErrors() throws {
        var decoder = LineDecoder(maximumLength: 3)
        #expect(try decoder.append(Data("AB\n".utf8)).count == 1)
        _ = try decoder.append(Data("AB".utf8))
        #expect(throws: LineDecoder.Failure.incompleteLine) { try decoder.finish() }
        #expect(throws: LineDecoder.Failure.lineTooLong) {
            _ = try decoder.append(Data("C\n".utf8))
        }
    }

    private func startListener(on queue: DispatchQueue, accept: @escaping @Sendable (NWConnection) -> Void) async throws -> (NWListener, NWEndpoint.Port) {
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        let listener = try NWListener(using: parameters)
        let (ports, continuation) = AsyncThrowingStream<NWEndpoint.Port, Error>.makeStream()
        listener.stateUpdateHandler = { [weak listener] state in
            switch state {
            case .ready:
                if let port = listener?.port { continuation.yield(port) }
            case .failed(let error):
                continuation.finish(throwing: error)
            default:
                break
            }
        }
        listener.newConnectionHandler = accept
        listener.start(queue: queue)
        queue.asyncAfter(deadline: .now() + 5) {
            continuation.finish(throwing: TcpConnection.Failure.timedOut)
        }
        var iterator = ports.makeAsyncIterator()
        let nextPort = try await iterator.next()
        let port = try #require(nextPort)
        return (listener, port)
    }

    @Test func cancelHandshake() async throws {
        let queue = DispatchQueue(label: "TcpConnectionTests.cancel")
        let (peers, continuation) = AsyncStream<NWConnection>.makeStream()
        let (listener, port) = try await startListener(on: queue) { peer in
            peer.start(queue: queue)
            continuation.yield(peer)
        }
        defer { listener.cancel() }
        // The peer accepts TCP but never answers the TLS handshake.
        let client = TcpConnection(to: .hostPort(host: "127.0.0.1", port: port), tls: NWProtocolTLS.Options())
        let opening = Task { try await client.connect(timeout: .seconds(5)) }
        defer { opening.cancel() }
        queue.asyncAfter(deadline: .now() + 5) { continuation.finish() }
        var iterator = peers.makeAsyncIterator()
        let accepted = await iterator.next()
        let peer = try #require(accepted)
        defer { peer.cancel() }
        opening.cancel()
        await #expect(throws: CancellationError.self) { try await opening.value }
    }

    @Test func loopback() async throws {
        let queue = DispatchQueue(label: "TcpConnectionTests")
        let request = Data("C1|info\n".utf8)
        let (listener, port) = try await startListener(on: queue) { peer in
            peer.start(queue: queue)
            peer.receive(minimumIncompleteLength: request.count, maximumLength: request.count) { data, _, _, _ in
                guard data == request else {
                    peer.cancel()
                    return
                }
                peer.send(content: Data("first\nsecond\r\n".utf8), contentContext: .finalMessage,
                          isComplete: true, completion: .contentProcessed { _ in peer.cancel() })
            }
        }
        defer { listener.cancel() }
        let client = TcpConnection(to: .hostPort(host: "127.0.0.1", port: port),
                                   local: .hostPort(host: "127.0.0.1", port: .any))
        let watchdog = Task {
            try await Task.sleep(for: .seconds(5))
            await client.disconnect()
        }
        defer { watchdog.cancel() }
        try await client.connect()
        #expect(await client.localEndpoint != nil)
        try await client.send(request)
        #expect(try await client.receiveLine() == Data("first\n".utf8))
        #expect(try await client.receiveLine() == Data("second\r\n".utf8))
        #expect(try await client.receiveLine() == nil)
        await client.disconnect()
        await client.disconnect()
        await #expect(throws: TcpConnection.Failure.invalidState) { try await client.send(request) }
    }
}
