import Foundation
import Synchronization
import Testing
@testable import xLib6000

@Suite(.serialized)
struct PhaseSixTests {
    // Only the synchronized collections, reply handling and backlight property
    // are exercised across workers. Setup and observation stay on the test thread.
    private struct RadioFixture: @unchecked Sendable {
        let radio: Radio
    }

    private func makeFixture() -> RadioFixture {
        var packet = DiscoveryPacket()
        packet.firmwareVersion = "3.2.14"
        packet.model = "FLEX-6600"
        let api = Api.sharedInstance
        let previous = api.delegate
        defer { api.delegate = previous }
        return RadioFixture(radio: Radio(packet, api: api))
    }

    @Test func concurrentCollectionMutations() {
        let fixture = makeFixture()
        let radio = fixture.radio
        let count = 500
        DispatchQueue.concurrentPerform(iterations: count) { index in
            let radio = fixture.radio
            let id = MeterId(index)
            radio.meters[id] = Meter(radio: radio, id: id)
            radio.packet.guiClients.append(GuiClient(handle: Handle(index), station: "", program: ""))
        }
        let snapshot = radio.meters
        #expect(snapshot.count == count)
        #expect(radio.packet.guiClients.count == count)
        DispatchQueue.concurrentPerform(iterations: count) { index in
            if index.isMultiple(of: 2) { fixture.radio.meters[MeterId(index)] = nil }
        }
        #expect(radio.meters.count == count / 2)
        #expect(snapshot.count == count)
    }

    @Test func modelIdentityAndReplacement() {
        let fixture = makeFixture()
        let radio = fixture.radio
        let identities = Mutex<Set<ObjectIdentifier>>([])
        DispatchQueue.concurrentPerform(iterations: 100) { _ in
            let radio = fixture.radio
            let candidate = Meter(radio: radio, id: 1)
            let model = radio.meters.insertIfAbsent(candidate, forKey: 1)
            identities.withLock { _ = $0.insert(ObjectIdentifier(model)) }
        }
        let count = identities.withLock { $0.count }
        #expect(count == 1)
        let previous = radio.meters[1]
        let replacement = Meter(radio: radio, id: 1)
        radio.meters[1] = replacement
        if let previous {
            let removed = radio.meters.remove(previous, forKey: 1)
            #expect(!removed)
        }
        #expect(radio.meters[1] === replacement)
    }

    @Test func replyClaimAndReentry() {
        let fixture = makeFixture()
        let radio = fixture.radio
        let calls = Mutex(0)
        radio.addReplyHandler(42, replyTuple: ({ _, _, _, _ in
            calls.withLock { $0 += 1 }
        }, "test"))
        DispatchQueue.concurrentPerform(iterations: 100) { _ in
            fixture.radio.receivedMessage("R42|0|ok")
        }
        let count = calls.withLock { $0 }
        #expect(count == 1)
        radio.addReplyHandler(42, replyTuple: ({ _, _, _, _ in
            radio.addReplyHandler(42, replyTuple: (nil, "replacement"))
        }, "first"))
        radio.receivedMessage("R42|0|ok")
        #expect(radio.replyHandlers[42]?.command == "replacement")
    }

    @Test func observableRadioState() {
        let fixture = makeFixture()
        let radio = fixture.radio
        let values = Mutex<[Int]>([])
        let observation = radio.observe(\.backlight, options: [.new]) { model, _ in
            let value = model.backlight
            values.withLock { $0.append(value) }
        }
        defer { observation.invalidate() }
        DispatchQueue.concurrentPerform(iterations: 100) { _ in fixture.radio.backlight = 50 }
        radio._backlight = 75
        let received = values.withLock { $0 }
        #expect(received == [50, 75])
    }

    @Test func concurrentDiscoveryUpdates() {
        let discovery = Discovery(discoveryPort: 0)
        var packet = DiscoveryPacket()
        packet.serialNumber = "TEST"
        packet.guiClients = [GuiClient(handle: 1, station: "Desk", program: "App")]
        let announcement = packet
        DispatchQueue.concurrentPerform(iterations: 100) { _ in
            discovery.processPacket(announcement)
            let client = GuiClient(handle: 1, station: "", program: "", clientId: "ID")
            _ = discovery.updateClient(client, in: announcement)
        }
        let packets = discovery.discoveryPackets
        #expect(packets.count == 1)
        #expect(packets.first?.guiClients.count == 1)
        #expect(packets.first?.guiClients.first?.clientId == "ID")
        #expect(packets.first?.guiClients.first?.station == "Desk")
        #expect(announcement.guiClients.first?.clientId == nil)
    }
}
