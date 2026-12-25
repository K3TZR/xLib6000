import Foundation
import Synchronization
import Testing
@testable import xLib6000

struct AmplifierTests {
    // Share only the amplifier under test and a synchronized command recorder across workers.
    private final class Fixture: @unchecked Sendable {
        let amplifier: Amplifier
        private final class Recorder: Sendable {
            let commands = Mutex<[String]>([])
        }
        private let recorded = Recorder()
        var commands: [String] { recorded.commands.withLock { $0 } }

        init() {
            amplifier = Amplifier(id: 42) { [recorded] command, _ in
                recorded.commands.withLock { $0.append(command) }
            }
        }
    }

    @Test func incomingStatusAndClientCommands() {
        let fixture = Fixture()
        let amp = fixture.amplifier
        amp.applyStatus([("ant", "ANT1:A"), ("handle", "0x1F"), ("ip", "192.0.2.1"),
                         ("model", "A"), ("port", "1234"), ("serial_num", "ABC"), ("state", "IDLE")])
        #expect(amp.handle == 31)
        #expect(amp.state == "IDLE")
        amp.ant = "ANT1:A"
        amp.ip = "192.0.2.1"
        amp.model = "A"
        amp.port = 1234
        amp.serialNumber = "ABC"
        #expect(fixture.commands.isEmpty)

        amp.ant = "ANT2:B"
        amp.ip = "192.0.2.2"
        amp.model = "B"
        amp.port = 5678
        amp.serialNumber = "XYZ"
        amp.applyStatus([("port", "5678"), ("model", "C")])
        #expect(amp.model == "C")
        #expect(fixture.commands == [
            "amplifier set 0x0000002A ant=ANT2:B",
            "amplifier set 0x0000002A ip=192.0.2.2",
            "amplifier set 0x0000002A model=B",
            "amplifier set 0x0000002A port=5678",
            "amplifier set 0x0000002A serial_num=XYZ"
        ])
    }

    @Test func antennaObservation() {
        let fixture = Fixture()
        let amp = fixture.amplifier
        let changes = Mutex<[String]>([])
        let observation = amp.observe(\.ant, options: [.old, .new]) { object, change in
            #expect(object.ant == change.newValue)
            let output = object.outputConfiguredForAntenna("ANT1") ?? "-"
            changes.withLock { $0.append("\(change.oldValue ?? "?")->\(output)") }
        }
        defer { observation.invalidate() }
        amp.applyStatus([("ant", "ANT1:A"), ("ant", "ANT1:A")])
        amp.ant = "ANT2:B"
        amp.ant = "ANT2:B"
        let history = changes.withLock { $0 }
        #expect(history == ["->A", "ANT1:A->-"])
        #expect(amp.outputConfiguredForAntenna("ANT2") == "B")
        #expect(fixture.commands.count == 1)
    }

    @Test func observersReadBeforeAndAfterMutation() {
        let fixture = Fixture()
        let amp = fixture.amplifier
        let readings = Mutex<[Int]>([])
        let observation = amp.observe(\.port, options: [.prior]) { object, _ in
            let value = object.port
            readings.withLock { $0.append(value) }
        }
        defer { observation.invalidate() }
        amp.applyStatus([("port", "1234")])
        amp.port = 5678
        amp.port = 5678
        let values = readings.withLock { $0 }
        #expect(values == [0, 1234, 1234, 5678])
        #expect(fixture.commands == ["amplifier set 0x0000002A port=5678"])
    }

    @Test func observerCanWriteAnotherProperty() {
        let fixture = Fixture()
        let amp = fixture.amplifier
        let observation = amp.observe(\.model) { object, _ in
            object.serialNumber = object.model + "-1"
        }
        defer { observation.invalidate() }
        amp.model = "ABC"
        #expect(fixture.commands == ["amplifier set 0x0000002A model=ABC",
                                     "amplifier set 0x0000002A serial_num=ABC-1"])
    }

    @Test func concurrentDuplicateWrites() {
        let fixture = Fixture()
        let notifications = Mutex(0)
        let observation = fixture.amplifier.observe(\.port) { _, _ in
            notifications.withLock { $0 += 1 }
        }
        defer { observation.invalidate() }
        DispatchQueue.concurrentPerform(iterations: 500) { _ in
            fixture.amplifier.port = 4992
            #expect(fixture.amplifier.port == 4992)
        }
        let count = notifications.withLock { $0 }
        #expect(count == 1)
        #expect(fixture.commands == ["amplifier set 0x0000002A port=4992"])
    }

    @Test func concurrentStatusAndClientUpdates() {
        let fixture = Fixture()
        let additions = Mutex(0)
        let token = NotificationCenter.default.addObserver(
            forName: Notification.Name(NotificationType.amplifierHasBeenAdded.rawValue),
            object: fixture.amplifier, queue: nil
        ) { _ in additions.withLock { $0 += 1 } }
        defer { NotificationCenter.default.removeObserver(token) }

        DispatchQueue.concurrentPerform(iterations: 500) { index in
            let amp = fixture.amplifier
            if index.isMultiple(of: 2) {
                amp.applyStatus([("ip", "192.0.2.1"), ("port", "1234"), ("ant", "ANT1:R\(index)")])
            } else {
                amp.ant = "ANT1:C\(index)"
            }
            _ = amp.outputConfiguredForAntenna("ANT1")
            _ = amp.ant
        }
        let count = additions.withLock { $0 }
        #expect(count == 1)
        let expected = stride(from: 1, to: 500, by: 2).map { "amplifier set 0x0000002A ant=ANT1:C\($0)" }
        #expect(fixture.commands.sorted() == expected.sorted())
        let amp = fixture.amplifier
        #expect(amp.outputConfiguredForAntenna("ANT1") == String(amp.ant.dropFirst(5)))
    }
}
