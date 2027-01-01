import Darwin
import Dispatch
import Foundation
import Synchronization

/// An IPv4 datagram socket. Create a new instance to bind again after closing.
final class UdpSocket {
    struct Endpoint: Equatable, Sendable {
        let host: String
        let port: UInt16
    }

    struct Datagram: Sendable {
        let data: Data
        let sender: Endpoint
    }

    let localPort: UInt16
    private let descriptor: Int32
    private let source: DispatchSourceRead
    private let closed = Mutex(false)
    // Accessed only by the read source, which serializes its event handler.
    private var buffer = [UInt8](repeating: 0, count: 65_535)

    // swiftlint:disable cyclomatic_complexity - Validate socket setup before use.
    /// Port zero requests an ephemeral port. Enable reuse for shared discovery listeners.
    init(port: UInt16, reusePort: Bool = false, queue: DispatchQueue,
    // swiftlint:enable cyclomatic_complexity
         onReceive: @escaping @Sendable (Result<Datagram, POSIXError>) -> Void) throws {
        let fd = Darwin.socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP)
        guard fd >= 0 else { throw Self.socketError() }

        do {
            let flags = fcntl(fd, F_GETFL)
            guard flags >= 0, fcntl(fd, F_SETFL, flags | O_NONBLOCK) == 0 else {
                throw Self.socketError()
            }
            if reusePort {
                var enabled: Int32 = 1
                guard setsockopt(fd, SOL_SOCKET, SO_REUSEPORT, &enabled,
                                 socklen_t(MemoryLayout<Int32>.size)) == 0 else {
                    throw Self.socketError()
                }
            }

            var address = Self.address(port: port)
            var length = socklen_t(address.sin_len)
            try withUnsafeMutablePointer(to: &address) { pointer in
                try pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    guard Darwin.bind(fd, $0, length) == 0,
                          getsockname(fd, $0, &length) == 0 else {
                        throw Self.socketError()
                    }
                }
            }
            localPort = UInt16(bigEndian: address.sin_port)
        } catch {
            Darwin.close(fd)
            throw error
        }

        descriptor = fd
        source = DispatchSource.makeReadSource(fileDescriptor: fd, queue: queue)
        // Dispatch must finish any active read before the descriptor can be reused.
        source.setCancelHandler { Darwin.close(fd) }
        source.setEventHandler { [weak self] in
            guard let self else { return }
            // Bound each batch so sustained traffic leaves time for other queue work.
            for _ in 0..<64 {
                guard !self.source.isCancelled else { return }
                do throws(POSIXError) {
                    onReceive(.success(try self.receive()))
                } catch {
                    if error.code == .EINTR { continue }
                    if error.code != .EAGAIN { onReceive(.failure(error)) }
                    return
                }
            }
        }
        source.activate()
    }

    deinit {
        close()
    }

    /// Sends from the bound port to a numeric IPv4 address.
    func send(_ data: Data, to endpoint: Endpoint) throws {
        var address = Self.address(port: endpoint.port)
        guard inet_pton(AF_INET, endpoint.host, &address.sin_addr) == 1 else {
            throw POSIXError(.EINVAL)
        }
        let length = socklen_t(address.sin_len)
        try closed.withLock { isClosed in
            guard !isClosed else { throw POSIXError(.EBADF) }
            try withUnsafePointer(to: &address) { pointer in
                try pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { destination in
                    try data.withUnsafeBytes { bytes in
                        guard sendto(descriptor, bytes.baseAddress, bytes.count, 0,
                                     destination, length) >= 0 else {
                            throw Self.socketError()
                        }
                    }
                }
            }
        }
    }

    /// Stops new sends immediately. An in-flight receive callback may still finish.
    func close() {
        closed.withLock { isClosed in
            guard !isClosed else { return }
            isClosed = true
            source.cancel()
        }
    }

    private func receive() throws(POSIXError) -> Datagram {
        var address = sockaddr_in()
        var length = socklen_t(MemoryLayout<sockaddr_in>.size)
        let count = withUnsafeMutablePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { sender in
                buffer.withUnsafeMutableBytes {
                    recvfrom(descriptor, $0.baseAddress, $0.count, 0, sender, &length)
                }
            }
        }
        guard count >= 0 else { throw Self.socketError() }

        var host = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
        guard inet_ntop(AF_INET, &address.sin_addr, &host, socklen_t(INET_ADDRSTRLEN)) != nil else {
            throw Self.socketError()
        }
        let bytes = host.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        guard let hostAddress = String(bytes: bytes, encoding: .utf8) else { throw POSIXError(.EINVAL) }
        let sender = Endpoint(host: hostAddress, port: UInt16(bigEndian: address.sin_port))
        return Datagram(data: Data(buffer.prefix(count)), sender: sender)
    }

    private static func address(port: UInt16) -> sockaddr_in {
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = port.bigEndian
        return address
    }

    private static func socketError() -> POSIXError {
        POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
    }
}
