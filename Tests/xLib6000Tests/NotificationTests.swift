import Foundation
import Synchronization
import Testing
@testable import xLib6000

struct NotificationTests {
    private let radio = RadioCommandFixture().radio

    // Scope each observer to its own model so parallel suites cannot inflate counts.
    private func count(_ type: NotificationType, object: NSObject, during action: () -> Void) -> Int {
        let calls = Mutex(0)
        let token = NotificationCenter.default.addObserver(
            forName: Notification.Name(type.rawValue), object: object, queue: nil
        ) { _ in calls.withLock { $0 += 1 } }
        defer { NotificationCenter.default.removeObserver(token) }
        action()
        return calls.withLock { $0 }
    }

    @Test func amplifierWaitsForAddressAndPort() {
        let amp = Amplifier(radio: radio, id: 42)
        let early = count(.amplifierHasBeenAdded, object: amp) {
            amp.applyStatus([("ip", "192.0.2.1")])
        }
        #expect(early == 0)
        let ready = count(.amplifierHasBeenAdded, object: amp) {
            amp.applyStatus([("port", "4123")])
            amp.applyStatus([("port", "4124")])
        }
        #expect(ready == 1)
    }

    @Test func filterAddedOnceWhenFrequencyArrives() {
        let filter = Tnf(radio: radio, id: 31)
        radio.tnfs[31] = filter
        let added = count(.tnfHasBeenAdded, object: filter) {
            radio.receivedMessage("S1|tnf 31 freq=7.050000")
            radio.receivedMessage("S1|tnf 31 freq=7.051000")
        }
        #expect(added == 1)
    }

    @Test func repeatedMemoryRemovalIsSilent() {
        let memory = Memory(radio: radio, id: 32)
        radio.memories[32] = memory
        let removed = count(.memoryWillBeRemoved, object: memory) {
            radio.receivedMessage("S1|memory 32 removed")
            radio.receivedMessage("S1|memory 32 removed")
        }
        #expect(removed == 1)
    }

    @Test func removalOrderAndIdentifier() {
        let filter = Tnf(radio: radio, id: 61423)
        radio.tnfs[filter.id] = filter
        let events = Mutex<[String]>([])
        let center = NotificationCenter.default
        let before = center.addObserver(forName: Notification.Name(NotificationType.tnfWillBeRemoved.rawValue),
                                        object: filter, queue: nil) { note in
            let first = events.withLock { recorded in
                recorded.append("will")
                return recorded.count == 1
            }
            if first { (note.object as? Tnf)?.remove() }
        }
        let after = center.addObserver(forName: Notification.Name(NotificationType.tnfHasBeenRemoved.rawValue),
                                       object: nil, queue: nil) { note in
            if note.object as? TnfId == 61423 { events.withLock { $0.append("did") } }
        }
        defer {
            center.removeObserver(before)
            center.removeObserver(after)
        }
        filter.remove()
        filter.remove()
        let recorded = events.withLock { $0 }
        #expect(recorded == ["will", "did"])
    }

    @Test func unchangedMeterReadingIsSilent() {
        let meter = Meter(radio: radio, id: 42)
        radio.meters[42] = meter
        meter.parseProperties(radio, [("42.unit", "watts"), ("42.num", "1")])
        let packet = Vita()
        packet.classCode = .meter
        packet.payloadSize = 4
        let updates = count(.meterUpdated, object: meter) {
            for value: UInt8 in [1, 1, 2, 2] {
                packet.payloadData = [0, 42, 0, value]
                radio.vitaParser(packet)
            }
        }
        #expect(updates == 2)
    }

    @Test func teardownNotifiesStreamOnce() {
        let stream = DaxRxAudioStream(radio: radio, id: 15)
        radio.daxRxAudioStreams[15] = stream
        let removals = count(.daxRxAudioStreamWillBeRemoved, object: stream) {
            radio.removeAllObjects()
            radio.removeAllObjects()
        }
        #expect(removals == 1)
    }
}
