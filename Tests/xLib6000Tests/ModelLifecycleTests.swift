import Testing
@testable import xLib6000

struct ModelLifecycleTests {
    private final class WeakReference {
        weak var value: AnyObject?

        init(_ value: AnyObject?) {
            self.value = value
        }
    }

    private let fixture = RadioCommandFixture()
    private var radio: Radio { fixture.radio }

    @Test func memoryUpdatesInPlace() throws {
        radio.receivedMessage("S1|memory 12 name=Home")
        let original = try #require(radio.memories[12])
        radio.receivedMessage("S1|memory 12 name=Field")
        #expect(radio.memories[12] === original)
        #expect(original.name == "Field")
    }

    @Test func removedMemoryIsReleased() {
        radio.receivedMessage("S1|memory 12 name=Home")
        let memory = WeakReference(radio.memories[12])
        #expect(memory.value != nil)
        radio.receivedMessage("S1|memory 12 removed")
        #expect(memory.value == nil)
    }

    @Test func reusedIDGetsFreshState() throws {
        radio.receivedMessage("S1|tnf 10 freq=7.050000 permanent=1")
        let old = try #require(radio.tnfs[10])
        radio.receivedMessage("S1|tnf 10 removed")
        radio.receivedMessage("S1|tnf 10 freq=14.070000")
        let current = try #require(radio.tnfs[10])
        #expect(current !== old)
        #expect(!current.permanent)
        #expect(current.frequency == 14_070_000)
    }

    @Test func staleReferenceCannotRemoveReplacement() throws {
        radio.receivedMessage("S1|tnf 10 depth=2")
        let stale = try #require(radio.tnfs[10])
        radio.receivedMessage("S1|tnf 10 removed")
        radio.receivedMessage("S1|tnf 10 depth=3")
        stale.remove()
        #expect(radio.tnfs[10]?.depth == 3)
        #expect(fixture.commands.isEmpty)
    }

    @Test func localRemovalIsImmediateAndIdempotent() throws {
        radio.receivedMessage("S1|tnf 10 depth=2")
        let filter = try #require(radio.tnfs[10])
        filter.remove()
        #expect(radio.tnfs[10] == nil)
        filter.remove()
        #expect(fixture.commands == ["tnf remove 10"])
    }

    @Test func sameIDOnDifferentRadiosIsIndependent() {
        let other = RadioCommandFixture().radio
        radio.receivedMessage("S1|memory 12 name=Home")
        other.receivedMessage("S1|memory 12 name=Field")
        radio.removeAllObjects()
        #expect(radio.memories.isEmpty)
        #expect(other.memories[12]?.name == "Field")
    }

    @Test func amplifierReleasedAfterStatusRemoval() {
        radio.receivedMessage("S1|amplifier 0xA5 ip=192.0.2.1 port=4123")
        let amplifier = WeakReference(radio.amplifiers[0xA5])
        #expect(amplifier.value != nil)
        radio.receivedMessage("S1|amplifier 0xA5 removed")
        #expect(amplifier.value == nil)
    }

    @Test func streamRemovalReleasesDelegate() {
        final class Receiver: StreamHandler {
            func streamHandler<T>(_ frame: T) {}
        }
        radio.daxMicAudioStreams[1] = DaxMicAudioStream(radio: radio, id: 1)
        radio.daxMicAudioStreams[1]?.delegate = Receiver()
        let receiver = WeakReference(radio.daxMicAudioStreams[1]?.delegate)
        #expect(receiver.value != nil)
        radio.receivedMessage("S1|stream 0x00000001 removed")
        #expect(receiver.value == nil)
    }

    @Test func teardownReleasesPendingCallbackCaptures() {
        final class Owner {}
        weak var retained: Owner?
        do {
            let owner = Owner()
            retained = owner
            radio.sendCommand("info") { _, _, _, _ in _ = owner }
        }
        #expect(retained != nil)
        radio.removeAllObjects()
        #expect(retained == nil)
    }

    @Test func repeatedTeardownReleasesDisplayPair() {
        radio.panadapters[1] = Panadapter(radio: radio, id: 1)
        radio.waterfalls[2] = Waterfall(radio: radio, id: 2)
        let pan = WeakReference(radio.panadapters[1])
        let waterfall = WeakReference(radio.waterfalls[2])
        #expect(pan.value != nil && waterfall.value != nil)
        radio.removeAllObjects()
        radio.removeAllObjects()
        #expect(pan.value == nil)
        #expect(waterfall.value == nil)
    }
}
