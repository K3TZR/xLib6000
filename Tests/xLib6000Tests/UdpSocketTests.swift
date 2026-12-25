import Foundation
import Testing
@testable import xLib6000

struct UdpSocketTests {
    @Test func loopback() async throws {
        let queue = DispatchQueue(label: "UdpSocketTests.loopback")
        let (stream, continuation) = AsyncThrowingStream<UdpSocket.Datagram, Error>.makeStream()
        let receiver = try UdpSocket(port: 0, queue: queue) { result in
            continuation.yield(with: result.mapError { $0 as Error })
        }
        let sender = try UdpSocket(port: 0, queue: queue) { _ in }
        defer {
            sender.close()
            receiver.close()
            continuation.finish()
        }
        queue.asyncAfter(deadline: .now() + 3) {
            continuation.finish(throwing: POSIXError(.ETIMEDOUT))
        }

        let destination = UdpSocket.Endpoint(host: "127.0.0.1", port: receiver.localPort)
        let packets = [Data([0, 255, 10]), Data(), Data(repeating: 42, count: 4096)]
        for packet in packets {
            try sender.send(packet, to: destination)
        }
        var iterator = stream.makeAsyncIterator()
        for packet in packets {
            let received = try await iterator.next()
            #expect(received?.data == packet)
            #expect(received?.sender == UdpSocket.Endpoint(host: "127.0.0.1", port: sender.localPort))
        }
    }

    @Test func sharedBinding() throws {
        let queue = DispatchQueue(label: "UdpSocketTests.shared")
        let first = try UdpSocket(port: 0, reusePort: true, queue: queue) { _ in }
        defer { first.close() }
        let second = try UdpSocket(port: first.localPort, reusePort: true, queue: queue) { _ in }
        defer { second.close() }
        #expect(first.localPort != 0)
        #expect(second.localPort == first.localPort)
    }

    @Test func invalidAddressAndClose() throws {
        let socket = try UdpSocket(port: 0, queue: .global()) { _ in }
        #expect(throws: POSIXError(.EINVAL)) {
            try socket.send(Data(), to: .init(host: "invalid", port: 4991))
        }
        socket.close()
        socket.close()
        #expect(throws: POSIXError(.EBADF)) {
            try socket.send(Data(), to: .init(host: "127.0.0.1", port: 4991))
        }
    }
}
