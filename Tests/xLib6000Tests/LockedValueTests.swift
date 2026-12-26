import Foundation
import Testing
@testable import xLib6000

struct LockedValueTests {
    @Test func concurrentInPlaceMutation() {
        let count = LockedValue(wrappedValue: 0)
        let entries = LockedValue(wrappedValue: [Int: Int]())
        DispatchQueue.concurrentPerform(iterations: 500) { index in
            count.wrappedValue += 1
            entries.wrappedValue[index] = index
        }
        #expect(count.wrappedValue == 500)
        #expect(entries.wrappedValue.count == 500)
    }

    @Test func restoreUsesReceivingInterlock() throws {
        var packet = DiscoveryPacket()
        packet.firmwareVersion = "3.2.14"
        packet.model = "FLEX-6600"
        let api = Api.sharedInstance
        let previous = api.delegate
        let radio = Radio(packet, api: api)
        api.delegate = previous

        let original = try #require(radio.interlock)
        original._txDelay = 25
        let snapshot = try original.export()
        original._txDelay = 50
        let receiver = Interlock(radio: radio)
        try receiver.restore(from: snapshot)
        #expect(receiver.txDelay == 25)
        #expect(original.txDelay == 50)
    }
}
