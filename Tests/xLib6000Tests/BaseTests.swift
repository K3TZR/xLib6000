//
//  BaseTests.swift
//  xLib6000Tests
//
//  Created by Douglas Adams on 2/10/20.
//
import Foundation
import Testing
@testable import xLib6000

// These suites share the same API singleton and radio connection.
@Suite(.serialized)
struct RadioTests {}

extension RadioTests {
    struct BaseTests {
      private func isPresent<T>(_ value: T?) -> Bool {
          value != nil
      }

      let showInfoMessages = false

      // ------------------------------------------------------------------------------
      // MARK: - Api

      @Test func api() {

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let api = Api.sharedInstance
        #expect(isPresent(api), "\n***** Api singleton not present *****\n")
        #expect(isPresent(api.tcp), "\n***** Failed to instantiate TcpManager *****\n")
        #expect(isPresent(api.udp), "\n***** Failed to instantiate UdpManager *****\n")
      }

      // ------------------------------------------------------------------------------
      // MARK: - Log

      @Test func log() {

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let log = LogProxy.sharedInstance
        #expect(isPresent(log), "\n***** Log singleton not present *****\n")
      }

      // ------------------------------------------------------------------------------
      // MARK: - Discovery

      @Test func discovery() {

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let discovery = Discovery.sharedInstance
        sleep(2)
        if discovery.discoveryPackets.count == 0 {
          Issue.record("----->>>>> No Radio(s) discovered <<<<<-----\n")
        }
      }

      // ------------------------------------------------------------------------------
      // MARK: - Objects

      // swiftlint:disable:next function_body_length - Hardware setup and teardown.
      @Test func objectCreation() {

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let discovery = Discovery.sharedInstance
        sleep(2)
        if discovery.discoveryPackets.count > 0 {

          let radio = Radio(discovery.discoveryPackets[0], api: Api.sharedInstance)

          #expect(isPresent(radio), "\n***** Failed to instantiate Radio *****\n")

          #expect(isPresent(radio.atu), "\n***** Failed to instantiate Atu *****\n")
          #expect(isPresent(radio.cwx), "\n***** Failed to instantiate Cwx *****\n")
          #expect(isPresent(radio.gps), "\n***** Failed to instantiate Gps *****\n")
          #expect(isPresent(radio.interlock), "\n***** Failed to instantiate Interlock *****\n")
          #expect(isPresent(radio.netCwStream), "\n***** Failed to instantiate NetCwStream *****\n")
          #expect(isPresent(radio.transmit), "\n***** Failed to instantiate Transmit *****\n")
          #expect(isPresent(radio.wan), "\n***** Failed to instantiate Wan *****\n")
          #expect(isPresent(radio.waveform), "\n***** Failed to instantiate Waveform *****\n")

          let amplifier = Amplifier(radio: radio, id: "0x1234abcd".streamId!)
          #expect(isPresent(amplifier), "\n***** Failed to instantiate Amplifier *****\n")

          let audioStream = AudioStream(radio: radio, id: "0x41000000".streamId!)
          #expect(isPresent(audioStream), "\n***** Failed to instantiate AudioStream *****\n")

          let daxIqStream = DaxIqStream(radio: radio, id: 1)
          #expect(isPresent(daxIqStream), "\n***** Failed to instantiate DaxIqStream *****\n")

          let daxMicAudioStream = DaxMicAudioStream(radio: radio, id: "0x42000000".streamId!)
          #expect(isPresent(daxMicAudioStream), "\n***** Failed to instantiate DaxMicAudioStream *****\n")

          let daxRxAudioStream = DaxRxAudioStream(radio: radio, id: "0x43000000".streamId!)
          #expect(isPresent(daxRxAudioStream), "\n***** Failed to instantiate DaxRxAudioStream *****\n")

          let daxTxAudioStream = DaxTxAudioStream(radio: radio, id: "0x44000000".streamId!)
          #expect(isPresent(daxTxAudioStream), "\n***** Failed to instantiate DaxTxAudioStream *****\n")

          let rxEqualizer = Equalizer(radio: radio, id: "rxsc")
          #expect(isPresent(rxEqualizer), "\n***** Failed to instantiate Rx Equalizer *****\n")

          let txEqualizer = Equalizer(radio: radio, id: "txsc")
          #expect(isPresent(txEqualizer), "\n***** Failed to instantiate Tx Equalizer *****\n")

          let iqStream = IqStream(radio: radio, id: 1)
          #expect(isPresent(iqStream), "\n***** Failed to instantiate IqStream *****\n")

          let memory = Memory(radio: radio, id: "0".objectId!)
          #expect(isPresent(memory), "\n***** Failed to instantiate Memory *****\n")

          let meter = Meter(radio: radio, id: 1)
          #expect(isPresent(meter), "\n***** Failed to instantiate Meter *****\n")

          let micAudioStream = MicAudioStream(radio: radio, id: "0x45000000".streamId!)
          #expect(isPresent(micAudioStream), "\n***** Failed to instantiate MicAudioStream *****\n")

          let opus = OpusAudioStream(radio: radio, id: "0x46000000".streamId!)
          #expect(isPresent(opus), "\n***** Failed to instantiate Opus *****\n")

          let pan = Panadapter(radio: radio, id: "0x40000000".streamId!)
          #expect(isPresent(pan), "\n***** Failed to instantiate Panadapter *****\n")

          let globalProfile = Profile(radio: radio, id: "global")
          #expect(isPresent(globalProfile), "\n***** Failed to instantiate Global Profile *****\n")

          let micProfile = Profile(radio: radio, id: "mic")
          #expect(isPresent(micProfile), "\n***** Failed to instantiate Mic Profile *****\n")

          let txProfile = Profile(radio: radio, id: "tx")
          #expect(isPresent(txProfile), "\n***** Failed to instantiate Tx Profile *****\n")

          let remoteRxAudioStream = RemoteRxAudioStream(radio: radio, id: "0x47000000".streamId!)
          #expect(isPresent(remoteRxAudioStream), "\n***** Failed to instantiate RemoteRxAudioStream *****\n")

          let remoteTxAudioStream = RemoteTxAudioStream(radio: radio, id: "0x48000000".streamId!)
          #expect(isPresent(remoteTxAudioStream), "\n***** Failed to instantiate RemoteTxAudioStream *****\n")

          let slice = Slice(radio: radio, id: "1".objectId!)
          #expect(isPresent(slice), "\n***** Failed to instantiate Slice *****\n")

          let tnf = Tnf(radio: radio, id: 1)
          #expect(isPresent(tnf), "\n***** Failed to instantiate Tnf *****\n")

          let txAudioStream = TxAudioStream(radio: radio, id: "0x49000000".streamId!)
          #expect(isPresent(txAudioStream), "\n***** Failed to instantiate TxAudioStream *****\n")

          let usbCableBcd = UsbCable(radio: radio, id: "abcd", cableType: .bcd)
          #expect(isPresent(usbCableBcd), "\n***** Failed to instantiate BCD UsbCable *****\n")

          let usbCableBit = UsbCable(radio: radio, id: "defg", cableType: .bit)
          #expect(isPresent(usbCableBit), "\n***** Failed to instantiate BIT UsbCable *****\n")

          let usbCableCat = UsbCable(radio: radio, id: "hijk", cableType: .cat)
          #expect(isPresent(usbCableCat), "\n***** Failed to instantiate CAT UsbCable *****\n")

          let usbCableDstar = UsbCable(radio: radio, id: "lmno", cableType: .dstar)
          #expect(isPresent(usbCableDstar), "\n***** Failed to instantiate DSTAR UsbCable *****\n")

          let usbCableLdpa = UsbCable(radio: radio, id: "pqrs", cableType: .ldpa)
          #expect(isPresent(usbCableLdpa), "\n***** Failed to instantiate LDPA UsbCable *****\n")

          let waterfall = Waterfall(radio: radio, id: "0x40000001".streamId!)
          #expect(isPresent(waterfall), "\n***** Failed to instantiate Waterfall *****\n")

          let xvtr = Xvtr(radio: radio, id: "1".objectId!)
          #expect(isPresent(xvtr), "\n***** Failed to instantiate Xvtr *****\n")
        } else {
          Issue.record("----->>>>> No Radio(s) discovered <<<<<-----\n")
        }
      }
    }
}
