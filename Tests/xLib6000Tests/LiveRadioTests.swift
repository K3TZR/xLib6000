import Foundation
import Testing
@testable import xLib6000

// The Streams subgroup also requires XLIB6000_LIVE_STREAMS for its temporary receive session.
@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["XLIB6000_LIVE_RADIO"] == "1"))
@MainActor
struct LiveRadioTests {
    struct Failure: Error, CustomStringConvertible {
        let description: String
        init(_ description: String) { self.description = description }
    }

    static func waitFor(_ description: String, seconds: Int = 8, until ready: () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(seconds)
        while !ready() {
            guard ContinuousClock.now < deadline else { throw Failure("Timed out waiting for " + description) }
            try await Task.sleep(for: .milliseconds(50))
        }
    }

    // Collect a discovery window before choosing a radio, never just take the first reply.
    static let selection = Task { @MainActor () throws -> DiscoveryPacket in
        let discovery = Discovery.sharedInstance
        let serial = ProcessInfo.processInfo.environment["XLIB6000_RADIO_SERIAL"]?.trimmed ?? ""
        let started = Date()
        try await Task.sleep(for: .seconds(5))
        let candidates = discovery.discoveryPackets.filter {
            !$0.isWan && $0.lastSeen >= started && !$0.serialNumber.isEmpty &&
            $0.publicIp.isValidIP4() && !$0.publicIp.hasPrefix("127.") && (1...65535).contains($0.port) &&
            (serial.isEmpty || $0.serialNumber == serial)
        }
        guard let packet = candidates.first else {
            throw Failure("No matching local radio announced on UDP 4992. Check LAN access and XLIB6000_RADIO_SERIAL.")
        }
        guard candidates.count == 1 else {
            throw Failure("Multiple local radios found. Set XLIB6000_RADIO_SERIAL to select one.")
        }
        print("Selected \(packet.model), firmware \(packet.firmwareVersion), \(packet.guiClients.count) GUI clients")
        return packet
    }

    @Test func liveDiscovery() async throws {
        let packet = try await Self.selection.value
        #expect(!packet.isWan)
        #expect(packet.publicIp != "0.0.0.0")
        #expect(packet.port > 0)
    }

    @Test func liveRadioIdentity() async throws {
        let packet = try await Self.selection.value
        #expect(!packet.serialNumber.isEmpty)
        #expect(!packet.model.isEmpty)
        let version = packet.firmwareVersion.split(separator: ".")
        #expect(version.count >= 3 && version.allSatisfy { UInt($0) != nil })
    }

    @Test func liveDiscoveryRefresh() async throws {
        let first = try await Self.selection.value
        try await Self.waitFor("a second announcement") {
            Discovery.sharedInstance.discoveryPackets.contains { $0 == first && $0.lastSeen > first.lastSeen }
        }
    }
}

extension LiveRadioTests {
    // Record actual status topics so default model values cannot masquerade as a reply.
    final class Monitor: ApiDelegate {
        @LockedValue var topics: Set<String> = []
        @LockedValue var replies: [String: Reply] = [:]

        struct Reply: Sendable {
            let sequence: UInt
            let code: String
            let text: String
        }

        func receivedMessage(_ text: String) {
            guard text.first == "S", let separator = text.firstIndex(of: "|"),
                  let topic = text[text.index(after: separator)...].split(separator: " ").first else { return }
            topics.insert(String(topic))
        }

        func record(_ command: String, _ sequence: UInt, _ code: String, _ text: String) {
            replies[command] = Reply(sequence: sequence, code: code, text: text)
        }

        func sentMessage(_ text: String) {}
        func addReplyHandler(_ sequenceNumber: SequenceNumber, replyTuple: ReplyTuple) {}
        func defaultReplyHandler(_ command: String, sequenceNumber: SequenceNumber, responseValue: String, reply: String) {}
        func vitaParser(_ vitaPacket: Vita) {}
    }

    @MainActor
    final class Session {
        let radio: Radio
        let monitor: Monitor
        let handle: Handle?
        let connected: Bool
        let disconnected: Bool

        init(radio: Radio, monitor: Monitor, handle: Handle?, connected: Bool, disconnected: Bool) {
            self.radio = radio
            self.monitor = monitor
            self.handle = handle
            self.connected = connected
            self.disconnected = disconnected
        }
    }

    // Retain the parsed models after closing our connection. All checks share one
    // observation, regardless of test order. Reconnect and streaming use separate sessions.
    static let session = Task { @MainActor in try await capture() }

    static func capture(streaming: (@MainActor (Radio, Handle) async throws -> Void)? = nil) async throws -> Session {
        let packet = try await selection.value
        if streaming != nil {
            guard let current = Discovery.sharedInstance.discoveryPackets.first(where: { $0 == packet }),
                  current.guiClients.isEmpty, current.guiClientHandles.isEmpty,
                  current.availablePanadapters > 0, current.availableSlices > 0 else {
                throw Failure("Streaming requires an idle radio with a free display and slice")
            }
        }
        let api = Api.sharedInstance
        guard api.radio == nil, api.state == .clientDisconnected, !api.tcp.isConnected,
              api.testerDelegate == nil else { throw Failure("The API is already in use") }
        let previousDelegate = api.delegate
        let previousHandle = api.connectionHandle
        let previousGUI = api.isGui
        let previousLogging = api.nsLogState
        let previousIP = api.localIP
        let previousPort = api.localUDPPort
        let previousBandwidth = api.reducedDaxBw
        let previousCW = api.needsNetCwStream
        let monitor = Monitor()
        api.testerDelegate = monitor
        api.connectionHandle = nil
        defer {
            api.testerDelegate = nil
            api.delegate = previousDelegate
            api.connectionHandle = previousHandle
            api.isGui = previousGUI
            api.nsLogState = previousLogging
            api.localIP = previousIP
            api.localUDPPort = previousPort
            api.reducedDaxBw = previousBandwidth
            api.needsNetCwStream = previousCW
        }
        api.connect(packet, station: streaming == nil ? "" : "xLib6000Tests",
                    program: "xLib6000Tests", isGui: streaming != nil, logState: .none)
        guard let radio = api.radio else { throw Failure("Could not open a local radio session") }
        defer { if api.radio === radio { api.disconnect() } }
        try await waitFor("connection and initial radio status") {
            guard case .clientConnected(let current) = api.state else { return false }
            return current === radio && api.tcp.isConnected && !radio.radioModel.isEmpty
        }
        let handle = api.connectionHandle
        let connected = api.tcp.isConnected && api.isGui == (streaming != nil) && api.localUDPPort != 0
        for command in ["info", "version", "ping", "slice list"] {
            radio.sendCommand(command, replyTo: monitor.record)
        }
        try await waitFor("info, version, ping and slice list replies") { monitor.replies.count == 4 }
        try await waitFor("initial status subscriptions") {
            monitor.topics.isSuperset(of: ["radio", "transmit", "interlock", "meter"]) &&
            !radio.antennaList.isEmpty && !radio.micList.isEmpty && !radio.meters.isEmpty
        }
        print("Live status: \(monitor.topics.sorted()), profiles: \(radio.profiles.keys.sorted()), " +
              "\(radio.slices.count) slices, \(radio.panadapters.count) pans, \(radio.waterfalls.count) waterfalls")
        if let streaming {
            guard let handle, handle != 0 else { throw Failure("No stream client handle") }
            try await streaming(radio, handle)
        }
        guard api.radio === radio else { throw Failure("Radio session changed unexpectedly") }
        api.disconnect()
        try await waitFor("TCP and UDP shutdown") { api.state == .clientDisconnected && !api.tcp.isConnected }
        return Session(radio: radio, monitor: monitor, handle: handle, connected: connected,
                       disconnected: api.radio == nil && api.delegate == nil)
    }

    @Test func liveConnection() async throws {
        let session = try await Self.session.value
        #expect(session.connected)
    }

    @Test func liveClientHandle() async throws {
        let session = try await Self.session.value
        let handle = try #require(session.handle)
        #expect(handle != 0)
    }

    @Test func liveInitialStatus() async throws {
        let session = try await Self.session.value
        #expect(session.monitor.topics.contains("radio"))
        #expect(session.radio.radioType != nil)
        #expect(!session.radio.radioModel.isEmpty)
    }

    @Test func liveCommandReply() async throws {
        let session = try await Self.session.value
        let info = try #require(session.monitor.replies["info"])
        let version = try #require(session.monitor.replies["version"])
        #expect(info.sequence != version.sequence)
        #expect(info.code == "0" && version.code == "0")
        #expect(info.text.lowercased().contains("model="))
        #expect(!version.text.isEmpty)
    }

    @Test func livePing() async throws {
        let session = try await Self.session.value
        #expect(session.monitor.replies["ping"]?.code == "0")
    }

    @Test func liveDisconnect() async throws {
        let session = try await Self.session.value
        #expect(session.disconnected)
    }

    @Test func liveReconnect() async throws {
        let first = try await Self.session.value
        let second = try await Self.capture()
        #expect(first.disconnected && second.connected && second.disconnected)
        #expect(first.radio !== second.radio)
        #expect(first.radio.serialNumber == second.radio.serialNumber)
        #expect(second.monitor.replies["ping"]?.code == "0")
    }
}
