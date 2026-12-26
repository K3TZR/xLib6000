import Foundation
import Synchronization
import Testing
@testable import xLib6000

@Suite(.serialized)
struct PhaseFiveTests {
    private final class Receiver: StreamHandler {
        var frames = 0

        func streamHandler<T>(_ frame: T) {
            if frame is DaxRxAudioFrame { frames += 1 }
        }
    }

    private func makeRadio() -> Radio {
        var packet = DiscoveryPacket()
        packet.firmwareVersion = "3.2.14"
        packet.model = "FLEX-6600"
        let api = Api.sharedInstance
        let previousDelegate = api.delegate
        let radio = Radio(packet, api: api)
        api.delegate = previousDelegate
        return radio
    }

    @Test func packetDeliveryAndMeterScaling() {
        let radio = makeRadio()
        let mic = DaxMicAudioStream(radio: radio, id: 1)
        let receiver = Receiver()
        mic.delegate = receiver
        let audio = Vita()
        audio.classCode = .daxAudio
        audio.payloadData = Array(repeating: 0, count: 8)
        audio.payloadSize = audio.payloadData.count
        for sequence in [0, 2, 1] {
            audio.sequence = sequence
            mic.vitaProcessor(audio)
        }
        #expect(receiver.frames == 2)
        #expect(mic.rxLostPacketCount == 1)

        let meter = Meter(radio: radio, id: 2)
        radio.meters[2] = meter
        defer { radio.meters[2] = nil }
        meter.parseProperties(radio, [("2.unit", "DBM"), ("2.num", "1")])
        let samples = Vita()
        // Two readings for meter 2. The first is -1280 in units of 1/128 dBm.
        samples.payloadData = [0, 2, 0xfb, 0, 0, 2, 0, 0]
        samples.payloadSize = samples.payloadData.count
        Meter.vitaProcessor(samples, radio: radio)
        #expect(meter.value == -10)
    }

    // Exercise the synchronized properties concurrently without serializing
    // the workers or declaring the production model classes Sendable.
    private struct ModelFixture: @unchecked Sendable {
        let slice: xLib6000.Slice
        let pan: Panadapter
        let waterfall: Waterfall
        let stream: DaxRxAudioStream

        init(radio: Radio) {
            slice = xLib6000.Slice(radio: radio, id: 1)
            pan = Panadapter(radio: radio, id: 2)
            waterfall = Waterfall(radio: radio, id: 3)
            stream = DaxRxAudioStream(radio: radio, id: 4)
        }
    }

    @Test func concurrentModelUpdates() {
        let radio = makeRadio()

        let cw = NetCwStream(radio: radio)
        cw.updateStreamId("stream create netcw", 0, "0", "0x40000001")
        #expect(cw.isActive)
        #expect(cw.id == 0x40000001)
        let models = ModelFixture(radio: radio)
        let changes = Mutex<[Int]>([])
        let observer = models.pan.observe(\.average, options: [.new]) { model, _ in
            let value = model.average
            changes.withLock { $0.append(value) }
        }
        defer { observer.invalidate() }

        DispatchQueue.concurrentPerform(iterations: 100) { _ in
            models.pan._average = 17
            models.slice._locked = true
            models.waterfall._blackLevel = 42
            models.stream.slice = models.slice
            models.stream.isStreaming = true
        }
        let values = changes.withLock { $0 }
        #expect(values == [17])
        #expect(models.waterfall.blackLevel == 42)
        #expect(models.stream.slice === models.slice)
        #expect(models.stream.isStreaming)
        models.slice._frequency = 14_100_000
        models.slice.frequency = 14_200_000
        #expect(models.slice.frequency == 14_100_000)

        let mic = DaxMicAudioStream(radio: radio, id: 5)
        mic.micGain = -5
        #expect(mic.micGain == 0)
        #expect(mic._micGainScalar == 0)
        mic.micGain = 150
        #expect(mic.micGain == 100)
        #expect(mic._micGainScalar > 3)
    }
}
