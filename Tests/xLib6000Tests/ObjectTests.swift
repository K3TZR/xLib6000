//
//  ObjectTests.swift
//  xLib6000Tests
//
//  Created by Douglas Adams on 2/11/20.
//
import Foundation
import Testing
@testable import xLib6000

extension RadioTests {
    // swiftlint:disable:next type_body_length - Keep existing members together for private storage access.
    struct ObjectTests {
      let connectAsGui = true
      let showInfoMessages = true

      // Helper functions
      func discoverRadio(logState: Api.NSLogging = .normal) -> Radio? {
        let discovery = Discovery.sharedInstance
        sleep(2)
        if discovery.discoveryPackets.count > 0 {

                Swift.print(
                    "***** Radio found: \(discovery.discoveryPackets[0].nickname)"
                        + " (v\(discovery.discoveryPackets[0].firmwareVersion)) @"
                        + " \(discovery.discoveryPackets[0].publicIp)"
                )

                Api.sharedInstance.connect(
                    discovery.discoveryPackets[0], program: "ObjectTests", isGui: connectAsGui, logState: logState)
            sleep(2)
            if showInfoMessages { Swift.print("***** Connected") }
            return Api.sharedInstance.radio

        } else {
          Issue.record("----->>>>> No Radio(s) found <<<<<-----\n")
          return nil
        }
      }

      func disconnect() {
        Api.sharedInstance.disconnect()

        Swift.print("***** Disconnected\n")
      }

      // ------------------------------------------------------------------------------
      // MARK: - Amplifier

      ///   Format:  <Id, > <"ant", ant> <"ip", ip> <"model", model> <"port", port> <"serial_num", serialNumber>
        private var amplifierStatus =
            "0x12345678 ant=ANT1 ip=10.0.1.106 model=PGXL port=4123 serial_num=1234-5678-9012 state=STANDBY"
      @Test func amplifierParse() {
        let type = "Amplifier"

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if showInfoMessages { Swift.print("\n***** \(type) requested") }

        Amplifier.parseStatus(radio!, amplifierStatus.keyValuesArray(), true)

        if let object = radio!.amplifiers["0x12345678".streamId!] {

          if showInfoMessages { Swift.print("***** \(type) added\n") }

          #expect(object.id == "0x12345678".handle!)
          #expect(object.ant == "ANT1", "ant")
          #expect(object.ip == "10.0.1.106")
          #expect(object.model == "PGXL")
          #expect(object.port == 4123)
          #expect(object.serialNumber == "1234-5678-9012")
          #expect(object.state == "STANDBY")

          if showInfoMessages { Swift.print("***** \(type) Parameters verified\n") }

          object.ant = "ANT2"
          object.ip = "11.1.217"
          object.model = "QIYM"
          object.port = 3214
          object.serialNumber = "2109-8765-4321"

          if showInfoMessages { Swift.print("***** \(type) Parameters modified") }

          #expect(object.id == "0x12345678".handle!)
          #expect(object.ant == "ANT2")
          #expect(object.ip == "11.1.217")
          #expect(object.model == "QIYM")
          #expect(object.port == 3214)
          #expect(object.serialNumber == "2109-8765-4321")
          #expect(object.state == "STANDBY")

          if showInfoMessages { Swift.print("***** Modified \(type) parameters verified\n") }

        } else {
          Issue.record("----->>>>> \(type) NOT added <<<<<-----")
        }

        // disconnect the radio
        disconnect()
      }

      @Test func amplifier() {
    //    let type = "Amplifier"

        Issue.record("\n----->>>>> \(#function) NOT implemented, NEED MORE INFORMATION  <<<<<-----\n")
      }

      // ------------------------------------------------------------------------------
      // MARK: - Equalizer

        private var equalizerRxStatus =
            "rxsc mode=0 63Hz=0 125Hz=10 250Hz=20 500Hz=30 1000Hz=-10 2000Hz=-20 4000Hz=-30 8000Hz=-40"
        private var equalizerTxStatus =
            "txsc mode=0 63Hz=0 125Hz=10 250Hz=20 500Hz=30 1000Hz=-10 2000Hz=-20 4000Hz=-30 8000Hz=-40"

      @Test func equalizerRxParse() {

        Swift.print("\n-------------------- \(#function) --------------------\n")

        equalizerParse(.rxsc)
      }
      @Test func equalizerTxParse() {

        Swift.print("\n-------------------- \(#function) --------------------\n")

        equalizerParse(.txsc)
      }

      func equalizerParse(_ eqType: Equalizer.EqType) {
        let type = "Equalizer"

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        switch eqType {
        case .rxsc: Equalizer.parseStatus(radio!, equalizerRxStatus.keyValuesArray(), true)
        case .txsc: Equalizer.parseStatus(radio!, equalizerTxStatus.keyValuesArray(), true)
        default:
          Issue.record("----->>>>> Invalid \(type) type - \(eqType.rawValue) <<<<<-----")
          return
        }

        if let object = radio!.equalizers[eqType] {

          if showInfoMessages { Swift.print("\n***** \(eqType.rawValue) \(type) found") }

          #expect(object.eqEnabled == false, "eqEnabled")
          #expect(object.level63Hz == 0, "level63Hz")
          #expect(object.level125Hz == 10, "level125Hz")
          #expect(object.level250Hz == 20, "level250Hz")
          #expect(object.level500Hz == 30, "level500Hz")
          #expect(object.level1000Hz == -10, "level1000Hz")
          #expect(object.level2000Hz == -20, "level2000Hz")
          #expect(object.level4000Hz == -30, "level4000Hz")
          #expect(object.level8000Hz == -40, "level8000Hz")

          if showInfoMessages { Swift.print("***** \(eqType.rawValue) \(type) parameters verified\n") }

        } else {
          Issue.record("----->>>>> \(eqType.rawValue) \(type) NOT found <<<<<-----")
        }
        disconnect()
      }

      @Test func equalizerRx() {

        Swift.print("\n-------------------- \(#function) --------------------\n")

        equalizer(.rxsc)
      }
      @Test func equalizerTx() {

        Swift.print("\n-------------------- \(#function) --------------------\n")

        equalizer(.txsc)
      }

      func equalizer(_ eqType: Equalizer.EqType) {
        let type = "Equalizer"

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if let object = radio!.equalizers[eqType] {

          if showInfoMessages { Swift.print("\n***** \(eqType.rawValue) \(type) found") }

          object.eqEnabled = true
          object.level63Hz    = 10
          object.level125Hz   = -10
          object.level250Hz   = 15
          object.level500Hz   = -20
          object.level1000Hz  = 30
          object.level2000Hz  = -30
          object.level4000Hz  = 40
          object.level8000Hz  = -35

          if showInfoMessages { Swift.print("***** \(eqType.rawValue) \(type) Parameters modified") }

          #expect(object.eqEnabled == true, "eqEnabled")
          #expect(object.level63Hz == 10, "level63Hz")
          #expect(object.level125Hz == -10, "level125Hz")
          #expect(object.level250Hz == 15, "level250Hz")
          #expect(object.level500Hz == -20, "level500Hz")
          #expect(object.level1000Hz == 30, "level1000Hz")
          #expect(object.level2000Hz == -30, "level2000Hz")
          #expect(object.level4000Hz == 40, "level4000Hz")
          #expect(object.level8000Hz == -35, "level8000Hz")

          if showInfoMessages { Swift.print("***** Modified \(eqType.rawValue) \(type) parameters verified\n") }

          object.eqEnabled = false
          object.level63Hz    = 0
          object.level125Hz   = 0
          object.level250Hz   = 0
          object.level500Hz   = 0
          object.level1000Hz  = 0
          object.level2000Hz  = 0
          object.level4000Hz  = 0
          object.level8000Hz  = 0

          if showInfoMessages { Swift.print("***** \(eqType.rawValue) \(type) Parameters zeroed") }

          #expect(object.eqEnabled == false, "eqEnabled")
          #expect(object.level63Hz == 0, "level63Hz")
          #expect(object.level125Hz == 0, "level125Hz")
          #expect(object.level250Hz == 0, "level250Hz")
          #expect(object.level500Hz == 0, "level500Hz")
          #expect(object.level1000Hz == 0, "level1000Hz")
          #expect(object.level2000Hz == 0, "level2000Hz")
          #expect(object.level4000Hz == 0, "level4000Hz")
          #expect(object.level8000Hz == 0, "level8000Hz")

          if showInfoMessages { Swift.print("***** Zeroed \(eqType.rawValue) \(type) parameters verified\n") }

        } else {
          Issue.record("----->>>>> \(eqType.rawValue) \(type) NOT found <<<<<-----")
        }
        disconnect()
      }

      // ------------------------------------------------------------------------------
      // MARK: - Memory

        private let memoryStatus =
            "1 owner=K3TZR group= freq=14.100000 name= mode=USB step=100 repeater=SIMPLEX repeater_offset=0.000000"
                + " tone_mode=OFF tone_value=67.0 power=100 rx_filter_low=100 rx_filter_high=2900 highlight=0"
                + " highlight_color=0x00000000 squelch=1 squelch_level=20 rtty_mark=2 rtty_shift=170 digl_offset=2210"
                + " digu_offset=1500"

      // swiftlint:disable:next function_body_length - Hardware setup and teardown.
      @Test func memoryParse() {
        let type = "Memory"

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if showInfoMessages { Swift.print("\n***** \(type) requested") }

        Memory.parseStatus(radio!, memoryStatus.keyValuesArray(), true)

        if let object = radio!.memories["1".objectId!] {

          if showInfoMessages { Swift.print("***** \(type) added\n") }

          #expect(object.owner == "K3TZR", "owner")
          #expect(object.group == "", "Group")
          #expect(object.frequency == 14_100_000, "frequency")
          #expect(object.name == "", "name")
          #expect(object.mode == "USB", "mode")
          #expect(object.step == 100, "step")
          #expect(object.offsetDirection == "SIMPLEX", "offsetDirection")
          #expect(object.offset == 0, "offset")
          #expect(object.toneMode == "OFF", "toneMode")
          #expect(object.toneValue == 67.0, "toneValue")
          #expect(object.filterLow == 100, "filterLow")
          #expect(object.filterHigh == 2_900, "filterHigh")
    //      #expect(object.highlight == false, "highlight")
    //      #expect(object.highlightColor == "0x00000000".streamId, "highlightColor")
          #expect(object.squelchEnabled == true, "squelchEnabled")
          #expect(object.squelchLevel == 20, "squelchLevel")
          #expect(object.rttyMark == 2, "rttyMark")
          #expect(object.rttyShift == 170, "rttyShift")
          #expect(object.digitalLowerOffset == 2210, "digitalLowerOffset")
          #expect(object.digitalUpperOffset == 1500, "digitalUpperOffset")

          if showInfoMessages { Swift.print("***** \(type) Parameters verified") }

          object.owner = "DL3LSM"
          object.group = "X"
          object.frequency = 7_125_000
          object.name = "40"
          object.mode = "LSB"
          object.step = 212
          object.offsetDirection = "UP"
          object.offset = 10
          object.toneMode = "ON"
          object.toneValue = 76.0
          object.filterLow = 200
          object.filterHigh = 3_000
    //      object.highlight = true
    //      object.highlightColor = "0x01010101".streamId!
          object.squelchEnabled = false
          object.squelchLevel = 19
          object.rttyMark = 3
          object.rttyShift = 269
          object.digitalLowerOffset = 3321
          object.digitalUpperOffset = 2612

          if showInfoMessages { Swift.print("***** \(type) Parameters modified") }

          #expect(object.owner == "DL3LSM", "owner")
          #expect(object.group == "X", "group")
          #expect(object.frequency == 7_125_000, "frequency")
          #expect(object.name == "40", "name")
          #expect(object.mode == "LSB", "mode")
          #expect(object.step == 212, "step")
          #expect(object.offsetDirection == "UP", "offsetDirection")
          #expect(object.offset == 10, "offset")
          #expect(object.toneMode == "ON", "toneMode")
          #expect(object.toneValue == 76.0, "toneValue")
          #expect(object.filterLow == 200, "filterLow")
          #expect(object.filterHigh == 3_000, "filterHigh")
    //      #expect(object.highlight == true, "highlight")
    //      #expect(object.highlightColor == "0x01010101".streamId, "highlightColor")
          #expect(object.squelchEnabled == false, "squelchEnabled")
          #expect(object.squelchLevel == 19, "squelchLevel")
          #expect(object.rttyMark == 3, "rttyMark")
          #expect(object.rttyShift == 269, "rttyShift")
          #expect(object.digitalLowerOffset == 3321, "digitalLowerOffset")
          #expect(object.digitalUpperOffset == 2612, "digitalUpperOffset")

          if showInfoMessages { Swift.print("***** Modified \(type) parameters verified\n") }

        } else {
          Issue.record("----->>>>> \(type) NOT added <<<<<-----")
        }
        disconnect()
      }

      // swiftlint:disable:next cyclomatic_complexity function_body_length - Hardware setup and teardown.
      @Test func memory() {
        let type = "Memory"
        var existingObjects = false

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.memories.count > 0 {
          existingObjects = true
          if showInfoMessages { Swift.print("\n***** Existing \(type) object(s) removed") }

          // remove all
          radio!.memories.forEach( {$0.value.remove() })
          sleep(2)
        }
        if radio!.memories.count == 0 {

          if showInfoMessages && existingObjects { Swift.print("***** Existing \(type)(s) removed\n") }

          if showInfoMessages { Swift.print("\n***** 1st MEMORY requested") }

          radio!.requestMemory()
          sleep(2)
          if radio!.memories.count == 1 {

            if showInfoMessages { Swift.print("***** 1st \(type) added\n") }

            if let object = radio!.memories.first?.value {

              // save params
              let firstId = object.id

              let owner = object.owner
              let group = object.group
              let frequency = object.frequency
              let name = object.name
              let mode = object.mode
              let step = object.step
              let offsetDirection = object.offsetDirection
              let offset = object.offset
              let toneMode = object.toneMode
              let toneValue = object.toneValue
              let filterLow = object.filterLow
              let filterHigh = object.filterHigh
    //          let highlight = object.highlight
    //          let highlightColor = object.highlightColor
              let squelchEnabled = object.squelchEnabled
              let squelchLevel = object.squelchLevel
              let rttyMark = object.rttyMark
              let rttyShift = object.rttyShift
              let digitalLowerOffset = object.digitalLowerOffset
              let digitalUpperOffset = object.digitalUpperOffset

              if showInfoMessages { Swift.print("***** 1st \(type) parameters saved") }

              if showInfoMessages { Swift.print("\n***** 1st \(type) removed") }

              radio!.memories[firstId]!.remove()
              sleep(2)

              if radio!.memories.count == 0 {

                if showInfoMessages { Swift.print("***** 1st \(type) removal confirmed") }

                if showInfoMessages { Swift.print("\n***** 2nd \(type) requested") }

                radio!.requestMemory()
                sleep(2)
                if radio!.memories.count == 1 {

                  if showInfoMessages { Swift.print("***** 2nd \(type) added\n") }

                  if let object = radio!.memories.first?.value {

                    let secondId = object.id

                    #expect(object.owner == owner, "owner")
                    #expect(object.group == group, "Group")
                    #expect(object.frequency == frequency, "frequency")
                    #expect(object.name == name, "name")
                    #expect(object.mode == mode, "mode")
                    #expect(object.step == step, "step")
                    #expect(object.offsetDirection == offsetDirection, "offsetDirection")
                    #expect(object.offset == offset, "offset")
                    #expect(object.toneMode == toneMode, "toneMode")
                    #expect(object.toneValue == toneValue, "toneValue")
                    #expect(object.filterLow == filterLow, "filterLow")
                    #expect(object.filterHigh == filterHigh, "filterHigh")
    //                #expect(object.highlight == highlight, "highlight")
    //                #expect(object.highlightColor == highlightColor, "highlightColor")
                    #expect(object.squelchEnabled == squelchEnabled, "squelchEnabled")
                    #expect(object.squelchLevel == squelchLevel, "squelchLevel")
                    #expect(object.rttyMark == rttyMark, "rttyMark")
                    #expect(object.rttyShift == rttyShift, "rttyShift")
                    #expect(object.digitalLowerOffset == digitalLowerOffset, "digitalLowerOffset")
                    #expect(object.digitalUpperOffset == digitalUpperOffset, "digitalUpperOffset")

                    if showInfoMessages { Swift.print("***** 2nd \(type) parameters verified") }

                    object.owner = "DL3LSM"
                    object.group = "X"
                    object.frequency = 7_125_000
                    object.name = "40"
                    object.mode = "LSB"
                    object.step = 212
                    object.offsetDirection = "UP"
                    object.offset = 10
                    object.toneMode = "ON"
                    object.toneValue = 76.0
                    object.filterLow = 200
                    object.filterHigh = 3_000
    //                object.highlight = true
    //                object.highlightColor = "0x01010101".streamId!
                    object.squelchEnabled = false
                    object.squelchLevel = 19
                    object.rttyMark = 3
                    object.rttyShift = 269
                    object.digitalLowerOffset = 3321
                    object.digitalUpperOffset = 2612

                    if showInfoMessages { Swift.print("***** 2nd \(type) parameters modified") }

                    #expect(object.owner == "DL3LSM", "owner")
                    #expect(object.group == "X", "group")
                    #expect(object.frequency == 7_125_000, "frequency")
                    #expect(object.name == "40", "name")
                    #expect(object.mode == "LSB", "mode")
                    #expect(object.step == 212, "step")
                    #expect(object.offsetDirection == "UP", "offsetDirection")
                    #expect(object.offset == 10, "offset")
                    #expect(object.toneMode == "ON", "toneMode")
                    #expect(object.toneValue == 76.0, "toneValue")
                    #expect(object.filterLow == 200, "filterLow")
                    #expect(object.filterHigh == 3_000, "filterHigh")
    //                #expect(object.highlight == true, "highlight")
    //                #expect(object.highlightColor == "0x01010101".streamId, "highlightColor")
                    #expect(object.squelchEnabled == false, "squelchEnabled")
                    #expect(object.squelchLevel == 19, "squelchLevel")
                    #expect(object.rttyMark == 3, "rttyMark")
                    #expect(object.rttyShift == 269, "rttyShift")
                    #expect(object.digitalLowerOffset == 3321, "digitalLowerOffset")
                    #expect(object.digitalUpperOffset == 2612, "digitalUpperOffset")

                    if showInfoMessages { Swift.print("***** 2nd \(type) modified parameters verified") }

                    if showInfoMessages { Swift.print("\n***** 2nd \(type) removed") }

                    radio!.memories[secondId]!.remove()
                    sleep(2)

                    if radio!.memories.count == 0 {

                      if showInfoMessages { Swift.print("***** 2nd \(type) removal confirmed\n") }

                    } else {
                      Issue.record("----->>>>> 2nd \(type) removal FAILED <<<<<-----/n")
                    }
                  } else {
                    Issue.record("----->>>>> 2nd \(type) NOT found <<<<<-----/n")
                  }
                } else {
                  Issue.record("----->>>>> 2nd \(type) NOT added <<<<<-----/n")
                }
              } else {
                Issue.record("----->>>>> 1st \(type) removal FAILED <<<<<-----")
              }
            } else {
              Issue.record("----->>>>> 1st \(type) NOT found <<<<<-----/n")
            }
          } else {
            Issue.record("----->>>>> 1st \(type) NOT added <<<<<-----/n")
          }
        } else {
          Issue.record("----->>>>> Existing \(type)(s) removal FAILED <<<<<-----/n")
        }
        disconnect()
      }

      // ------------------------------------------------------------------------------
      // MARK: - Meter

        private let meterStatus =
            "1.src=COD-#1.num=1#1.nam=MICPEAK#1.low=-150.0#1.hi=20.0#1.desc=Signal strength of MIC output in"
                + " CODEC#1.unit=dBFS#1.fps=40#"

      @Test func meterParse() {
        let type = "Meter"

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if showInfoMessages { Swift.print("\n***** \(type) requested") }

        Meter.parseStatus(radio!, meterStatus.keyValuesArray(), true)

        if let object = radio!.meters["1".objectId!] {

          if showInfoMessages { Swift.print("***** \(type) added\n") }

          #expect(object.source == "cod-", "source")
          #expect(object.name == "micpeak", "name")
          #expect(object.low == -150.0, "low")
          #expect(object.high == 20.0, "high")
          #expect(object.desc == "Signal strength of MIC output in CODEC", "desc")
          #expect(object.units == "dbfs", "units")
          #expect(object.fps == 40, "fps")

          if showInfoMessages { Swift.print("***** \(type) Parameters verified\n") }

        } else {
          Issue.record("----->>>>> Meter NOT added <<<<<-----")
        }
        disconnect()
      }

      // ------------------------------------------------------------------------------
      // MARK: - NetCwStream

      // swiftlint:disable:next cyclomatic_complexity - Hardware setup and teardown.
      @Test func netCwStream() {
        let type = "NetCwStream"
        var existingObjects = false

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.netCwStream.isActive {
          existingObjects = true
          if showInfoMessages { Swift.print("\n***** Existing \(type) removed") }

          // remove it
          radio!.netCwStream.remove()
          sleep(2)
        }
        if radio!.netCwStream.isActive == false {

          if showInfoMessages && existingObjects { Swift.print("***** Existing \(type)(s) removal confirmed") }

          if showInfoMessages { Swift.print("\n***** \(type) requested") }

          // ask for new
          radio!.requestNetCwStream()
          sleep(2)

          // verify added
          if radio!.netCwStream.isActive {

            if showInfoMessages { Swift.print("***** \(type) added\n") }

            if radio!.netCwStream.id != 0 {

              if showInfoMessages { Swift.print("***** \(type) removed") }

              radio!.netCwStream.remove()
              sleep(2)

              if radio!.netCwStream.isActive == false {

                if showInfoMessages { Swift.print("***** \(type) removal confirmed\n") }

              } else {
                Issue.record("----->>>>> \(type) removal FAILED <<<<<-----")
              }
            } else {
              Issue.record("----->>>>> \(type) StreamId invalid <<<<<-----")
            }
          } else {
            Issue.record("----->>>>> \(type) NOT added <<<<<-----")
          }
        } else {
          Issue.record("----->>>>> Existing \(type) removal FAILED <<<<<-----")
        }
        disconnect()
      }

      // ------------------------------------------------------------------------------
      // MARK: - Panadapter

      func removeAllPanadapters(radio: Radio) {

        // find the Panadapters
        for (_, panadapter) in radio.panadapters {
          // remove any Slices on this panadapter
    //      for (_, slice) in radio.slices where slice.panadapterId == panadapter.id {
    //        slice.remove()
    //        sleep(2)
    //      }
          // remove the Panadapter (which removes the Waterfall)
          panadapter.remove()
          sleep(2)
        }
        sleep(2)
        if radio.panadapters.count != 0 {

          radio.panadapters.forEach { Swift.print("Remaining Panadapter id = \($0.value.id.hex)") }

          Issue.record("----->>>>> Panadapter object(s) NOT removed <<<<<-----")
        }
        if radio.slices.count != 0 { Issue.record("----->>>>> Slice object(s) removal FAILED <<<<<-----") }
      }

        private let panadapterStatus =
            "pan 0x40000001 wnb=0 wnb_level=92 wnb_updating=0 band_zoom=0 segment_zoom=0 x_pixels=50 y_pixels=100"
                + " center=14.100000 bandwidth=0.200000 min_dbm=-125.00 max_dbm=-40.00 fps=25 average=23"
                + " weighted_average=0 rfgain=50 rxant=ANT1 wide=0 loopa=0 loopb=1 band=20 daxiq=0 daxiq_rate=0"
                + " capacity=16 available=16 waterfall=42000000 min_bw=0.004920 max_bw=14.745601 xvtr= pre="
                + " ant_list=ANT1,ANT2,RX_A,XVTR"

      @Test func panadapterParse() {
        let type = "Panadapter"
        let id = panadapterStatus.components(separatedBy: " ")[1].streamId!

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift", "Waterfall.swift"]))
        guard radio != nil else { return }

        if showInfoMessages { Swift.print("\n***** \(type) added") }

        Panadapter.parseStatus(radio!, panadapterStatus.keyValuesArray(), true)

        if let panadapter = radio!.panadapters[id] {

          #expect(panadapter.wnbLevel == 92)
          #expect(panadapter.wnbUpdating == false)
          #expect(panadapter.bandZoomEnabled == false)
          #expect(panadapter.segmentZoomEnabled == false)
          #expect(panadapter.xPixels == 0)
          #expect(panadapter.yPixels == 0)
          #expect(panadapter.center == 14_100_000)
          #expect(panadapter.bandwidth == 200_000)
          #expect(panadapter.minDbm == -125.00)
          #expect(panadapter.maxDbm == -40.00)
          #expect(panadapter.fps == 25)
          #expect(panadapter.average == 23)
          #expect(panadapter.weightedAverageEnabled == false)
          #expect(panadapter.rfGain == 50)
          #expect(panadapter.rxAnt == "ANT1")
          #expect(panadapter.wide == false)
          #expect(panadapter.loopAEnabled == false)
          #expect(panadapter.loopBEnabled == true)
          #expect(panadapter.band == "20")
          #expect(panadapter.daxIqChannel == 0)
          #expect(panadapter.waterfallId == "0x42000000".streamId!)
          #expect(panadapter.minBw == 4_920)
          #expect(panadapter.maxBw == 14_745_601)
          #expect(panadapter.antList == ["ANT1", "ANT2", "RX_A", "XVTR"])

          if showInfoMessages { Swift.print("***** \(type) Parameters verified\n") }

        } else {
          Issue.record("----->>>>> \(type) NOT added <<<<<-----\n")
        }
        disconnect()
      }

      // swiftlint:disable:next cyclomatic_complexity function_body_length - Hardware setup and teardown.
      @Test func panadapter() {
        let type = "Panadapter"
        var clientHandle: Handle = 0
        var existingObjects = false

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift", "Waterfall.swift"]))
        guard radio != nil else { disconnect() ; return }

        if radio!.panadapters.count > 0 {
          existingObjects = true
          if showInfoMessages { Swift.print("\n***** Existing \(type) object(s) removed") }

          // remove all
          radio!.panadapters.forEach( {$0.value.remove() })
          sleep(2)
        }
        if radio!.panadapters.count == 0 {

          if showInfoMessages && existingObjects { Swift.print("***** Existing \(type)(s) removal confirmed\n") }

          if showInfoMessages { Swift.print("\n***** Request 1st \(type)") }

          radio!.requestPanadapter()
          sleep(2)
          // verify added
          if radio!.panadapters.count == 1 {
            if let object = radio!.panadapters.first?.value {

              if showInfoMessages { Swift.print("***** 1st \(type) added\n") }

              let firstId = object.id

              if radio!.version.isNewApi { clientHandle = object.clientHandle }
              let wnbLevel = object.wnbLevel
              let bandZoomEnabled = object.bandZoomEnabled
              let segmentZoomEnabled = object.segmentZoomEnabled
              let xPixels = object.xPixels
              let yPixels = object.yPixels
              let center = object.center
              let bandwidth = object.bandwidth
              let minDbm = object.minDbm
              let maxDbm = object.maxDbm
              let fps = object.fps
              let average = object.average
              let weightedAverageEnabled = object.weightedAverageEnabled
              let rfGain = object.rfGain
              let rxAnt = object.rxAnt
              let wide = object.wide
              let loopAEnabled = object.loopAEnabled
              let loopBEnabled = object.loopBEnabled
              let band = object.band
              let daxIqChannel = object.daxIqChannel
              let waterfallId = object.waterfallId
              let minBw = object.minBw
              let maxBw = object.maxBw
              let antList = object.antList

              if showInfoMessages { Swift.print("***** 1st \(type) parameters saved") }

              if showInfoMessages { Swift.print("\n***** Remove 1st \(type)") }

              radio!.panadapters[firstId]!.remove()
              sleep(2)
              if radio!.panadapters.count == 0 {

                if showInfoMessages { Swift.print("***** 1st \(type) removal confirmed\n") }

                if showInfoMessages { Swift.print("\n***** Request 2nd \(type)") }

                // ask for new
                radio!.requestPanadapter()
                sleep(2)
                // verify added
                if radio!.panadapters.count == 1 {

                  if showInfoMessages { Swift.print("***** 2nd \(type) added\n") }

                  if let object = radio!.panadapters.first?.value {

                                    if radio!.version.isNewApi {
                                        #expect(object.clientHandle == clientHandle, "clientHandle")
                                    }

                    #expect(object.wnbLevel == wnbLevel, "wnbLevel")
                    #expect(object.bandZoomEnabled == bandZoomEnabled, "bandZoomEnabled")
                    #expect(object.segmentZoomEnabled == segmentZoomEnabled, "segmentZoomEnabled")
                    #expect(object.xPixels == xPixels, "xPixels")
                    #expect(object.yPixels == yPixels, "yPixels")
                    #expect(object.center == center, "center")
                    #expect(object.bandwidth == bandwidth, "bandwidth")
                    #expect(object.minDbm == minDbm, "minDbm")
                    #expect(object.maxDbm == maxDbm, "maxDbm")
                    #expect(object.fps == fps, "fps")
                    #expect(object.average == average, "average")
                                    #expect(object.weightedAverageEnabled == weightedAverageEnabled,
                                        "weightedAverageEnabled")
                    #expect(object.rfGain == rfGain, "rfGain")
                    #expect(object.rxAnt == rxAnt, "rxAnt")
                    #expect(object.wide == wide, "wide")
                    #expect(object.loopAEnabled == loopAEnabled, "loopAEnabled")
                    #expect(object.loopBEnabled == loopBEnabled, "loopBEnabled")
                    #expect(object.band == band, "band")
                    #expect(object.daxIqChannel == daxIqChannel, "daxIqChannel")
                    #expect(object.waterfallId == waterfallId, "waterfallId")
                    #expect(object.minBw == minBw, "minBw")
                    #expect(object.maxBw == maxBw, "maxBw")
                    #expect(object.antList == antList, "antList")

                    if showInfoMessages { Swift.print("***** 2nd \(type) parameters verified") }

                    let secondId = object.id

                    object.wnbLevel = wnbLevel+1
                    object.bandZoomEnabled = !bandZoomEnabled
                    object.segmentZoomEnabled = !segmentZoomEnabled
                    object.xPixels = 250
                    object.yPixels = 125
                    object.center = 15_250_000
                    object.bandwidth = 200_000
                    object.minDbm = -150
                    object.maxDbm = 20
                    object.fps = 10
                    object.average = average + 5
                    object.weightedAverageEnabled = !weightedAverageEnabled
                    object.rfGain = 10
                    object.rxAnt = "ANT2"
                    object.loopAEnabled = !loopAEnabled
                    object.loopBEnabled = !loopBEnabled
                    object.band = "WWV2"
                    object.daxIqChannel = daxIqChannel+1

                    if showInfoMessages { Swift.print("***** 2nd \(type) parameters modified") }

                                    if radio!.version.isNewApi {
                                        #expect(object.clientHandle == clientHandle, "clientHandle")
                                    }
                    #expect(object.wnbLevel == wnbLevel + 1, "wnbLevel")
                    #expect(object.bandZoomEnabled == !bandZoomEnabled, "bandZoomEnabled")
                    #expect(object.segmentZoomEnabled == !segmentZoomEnabled, "segmentZoomEnabled")
                    #expect(object.xPixels == 250, "xPixels")
                    #expect(object.yPixels == 125, "yPixels")
                    #expect(object.center == 15_250_000, "center")
                    #expect(object.bandwidth == 200_000, "bandwidth")
                    #expect(object.minDbm == -150, "minDbm")
                    #expect(object.maxDbm == 20, "maxDbm")
                    #expect(object.fps == 10, "fps")
                    #expect(object.average == average + 5, "average")
                                    #expect(object.weightedAverageEnabled == !weightedAverageEnabled,
                                        "weightedAverageEnabled")
                    #expect(object.rfGain == 10, "rfGain")
                    #expect(object.rxAnt == "ANT2", "rxAnt")
                    #expect(object.wide == wide, "wide")
                    #expect(object.loopAEnabled == !loopAEnabled, "loopAEnabled")
                    #expect(object.loopBEnabled == !loopBEnabled, "loopBEnabled")
                    #expect(object.band == "WWV2", "band")
                    #expect(object.daxIqChannel == daxIqChannel+1, "daxIqChannel")
                    #expect(object.waterfallId == waterfallId, "waterfallId")
                    #expect(object.minBw == minBw, "minBw")
                    #expect(object.maxBw == maxBw, "maxBw")
                    #expect(object.antList == antList, "antList")

                    if showInfoMessages { Swift.print("***** 2nd \(type) modified parameters verified") }

                    if showInfoMessages { Swift.print("\n***** 2nd \(type) removed") }

                    radio!.panadapters[secondId]!.remove()
                    sleep(2)
                    if radio!.panadapters[secondId] == nil {

                      if showInfoMessages { Swift.print("***** 2nd \(type) removal confirmed\n") }

                    }
                  } else {
                    Issue.record("----->>>>> 2nd \(type) NOT found <<<<<-----")
                  }
                } else {
                  Issue.record("----->>>>> 2nd \(type) NOT added <<<<<-----")
                }
              } else {
                Issue.record("----->>>>> 1st \(type) removal FAILED <<<<<-----")
              }
            } else {
              Issue.record("----->>>>> 1st \(type) NOT added <<<<<-----")
            }
          } else {
            Issue.record("----->>>>> 1st \(type) request FAILED <<<<<-----\n")
          }
        } else {
          Issue.record("----->>>>> Existing \(type)(s) removal FAILED <<<<<-----")

                Swift.print(
                    "\nRemaining pan:       count = \(radio!.panadapters.count), 1st id ="
                        + " \(radio!.panadapters.first?.key.hex ?? "nil")"
                )
                Swift.print(
                    "Remaining waterfall: count = \(radio!.waterfalls.count), 1st id ="
                        + " \(radio!.waterfalls.first?.key.hex ?? "nil")\n"
                )
        }
        disconnect()
      }

      // ------------------------------------------------------------------------------
      // MARK: - Slice

        private var sliceStatus =
            "1 mode=USB filter_lo=100 filter_hi=2800 agc_mode=med agc_threshold=65 agc_off_level=10 qsk=1 step=100"
                + " step_list=1,10,50,100,500,1000,2000,3000 anf=1 anf_level=33 nr=0 nr_level=25 nb=1 nb_level=50"
                + " wnb=0 wnb_level=42 apf=1 apf_level=76 squelch=1 squelch_level=22 in_use=1 rf_frequency=15.000"
      @Test mutating func sliceParse() {
        let type = "Slice"

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isNewApi { sliceStatus += " client_handle=\(Api.sharedInstance.connectionHandle!.toHex())" }

        let id = sliceStatus.keyValuesArray()[0].key.objectId!

        if showInfoMessages { Swift.print("\n***** \(type) requested") }

        Slice.parseStatus(radio!, sliceStatus.keyValuesArray(), true)
        sleep(2)

        if let object = radio!.slices[id] {

          if showInfoMessages { Swift.print("***** \(type) added\n") }

                if radio!.version.isNewApi {
                    #expect(object.clientHandle == Api.sharedInstance.connectionHandle, "clientHandle")
                }
          #expect(object.mode == "USB", "mode")
          #expect(object.filterLow == 100, "filterLow")
          #expect(object.filterHigh == 2_800, "filterHigh")
          #expect(object.agcMode == "med", "agcMode")
          #expect(object.agcThreshold == 65, "agcThreshold")
          #expect(object.agcOffLevel == 10, "agcOffLevel")
          #expect(object.qskEnabled == true, "qskEnabled")
          #expect(object.step == 100, "step")
          #expect(object.stepList == "1,10,50,100,500,1000,2000,3000", "stepList")
          #expect(object.anfEnabled == true, "anfEnabled")
          #expect(object.anfLevel == 33, "anfLevel")
          #expect(object.nrEnabled == false, "nrEnabled")
          #expect(object.nrLevel == 25, "nrLevel")
          #expect(object.nbEnabled == true, "nbEnabled")
          #expect(object.nbLevel == 50, "nbLevel")
          #expect(object.wnbEnabled == false, "wnbEnabled")
          #expect(object.wnbLevel == 42, "wnbLevel")
          #expect(object.apfEnabled == true, "apfEnabled")
          #expect(object.apfLevel == 76, "apfLevel")
          #expect(object.squelchEnabled == true, "squelchEnabled")
          #expect(object.squelchLevel == 22, "squelchLevel")

          if showInfoMessages { Swift.print("***** \(type) Parameters verified\n") }

        } else {
          Issue.record("----->>>>> \(type) NOT added <<<<<-----")
        }
        disconnect()
      }

      // swiftlint:disable:next cyclomatic_complexity function_body_length - Hardware setup and teardown.
      @Test func slice() {
        let type = "Slice"
        var existingObjects = false
        let sliceFrequency = 14_140_000

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.slices.count > 0 {
          existingObjects = true
          if showInfoMessages { Swift.print("\n***** Existing \(type) object(s) removed") }

          // remove all
          radio!.slices.forEach( {$0.value.remove() })
          sleep(2)
        }
        if radio!.slices.count == 0 {

          if showInfoMessages && existingObjects { Swift.print("***** Existing \(type)(s) removal confirmed\n") }

          if showInfoMessages { Swift.print("***** 1st \(type) requested") }

          // get new
          radio!.requestSlice(mode: "USB", frequency: sliceFrequency, rxAntenna: "ANT2")
          sleep(2)

          // verify added
          if radio!.slices.count == 1 {

            if let object = radio!.slices.first?.value {

              if showInfoMessages { Swift.print("***** 1st \(type) added\n") }

              let frequency = object.frequency
              let rxAnt = object.rxAnt
              let mode = object.mode

              let active = object.active
              let agcMode = object.agcMode
              let agcOffLevel = object.agcOffLevel
              let agcThreshold = object.agcThreshold
              let anfEnabled = object.anfEnabled

              let anfLevel = object.anfLevel
              let apfEnabled = object.apfEnabled
              let apfLevel = object.apfLevel
              let audioGain = object.audioGain

              let audioMute = object.audioMute
              let audioPan = object.audioPan
              let autoPan = object.autoPan
              let daxChannel = object.daxChannel

              let daxClients = object.daxClients
              let daxTxEnabled = object.daxTxEnabled
              let detached = object.detached
              let dfmPreDeEmphasisEnabled = object.dfmPreDeEmphasisEnabled
              let digitalLowerOffset = object.digitalLowerOffset

              let digitalUpperOffset = object.digitalUpperOffset
              let diversityChild = object.diversityChild
              let diversityEnabled = object.diversityEnabled
              let diversityIndex = object.diversityIndex      // this looks like 0x5000000d, which is invalid Slice rcvr
              let diversityParent = object.diversityParent

              let filterHigh = object.filterHigh
              let filterLow = object.filterLow
              let fmDeviation = object.fmDeviation
              let fmRepeaterOffset = object.fmRepeaterOffset
              let fmToneBurstEnabled = object.fmToneBurstEnabled

              let fmToneFreq = object.fmToneFreq
              let fmToneMode = object.fmToneMode
              let locked = object.locked
              let loopAEnabled = object.loopAEnabled
              let loopBEnabled = object.loopBEnabled

              let modeList = object.modeList
              let nbEnabled = object.nbEnabled
              let nbLevel = object.nbLevel
              let nrEnabled = object.nrEnabled
              let nrLevel = object.nrLevel

              let nr2 = object.nr2
              let owner = object.owner
              let playbackEnabled = object.playbackEnabled
              let postDemodBypassEnabled = object.postDemodBypassEnabled

              let postDemodHigh = object.postDemodHigh
              let postDemodLow = object.postDemodLow
              let qskEnabled = object.qskEnabled
              let recordEnabled = object.recordEnabled
              let recordLength = object.recordLength

              let repeaterOffsetDirection = object.repeaterOffsetDirection
              let rfGain = object.rfGain
              let ritEnabled = object.ritEnabled
              let ritOffset = object.ritOffset
              let rttyMark = object.rttyMark

              let rttyShift = object.rttyShift
              let rxAntList = object.rxAntList
              let sliceLetter = object.sliceLetter
              let step = object.step
              let squelchEnabled = object.squelchEnabled

              let squelchLevel = object.squelchLevel
              let stepList = object.stepList
              let txAnt = object.txAnt
              let txAntList = object.txAntList
              let txEnabled = object.txEnabled

              let txOffsetFreq = object.txOffsetFreq
              let wide = object.wide
              let wnbEnabled = object.wnbEnabled
              let wnbLevel = object.wnbLevel
              let xitEnabled = object.xitEnabled
              let xitOffset = object.xitOffset

              if showInfoMessages { Swift.print("***** 1st \(type) parameters saved") }

              if showInfoMessages { Swift.print("\n***** 1st \(type) removed") }

              object.remove()
              sleep(2)
              if radio!.slices.count == 0 {

                if showInfoMessages { Swift.print("***** 1st \(type) removal confirmed\n") }

                if showInfoMessages { Swift.print("***** 2nd \(type) requested") }

                // get new
                radio!.requestSlice(mode: "USB", frequency: sliceFrequency, rxAntenna: "ANT2")
                sleep(2)
                // verify added
                if radio!.slices.count == 1 {

                  if let object = radio!.slices.first?.value {

                    if showInfoMessages { Swift.print("***** 2nd \(type) added\n") }

                    #expect(object.frequency == frequency, "Frequency")
                    #expect(object.rxAnt == rxAnt, "RxAntenna")
                    #expect(object.mode == mode, "Mode")

                    #expect(object.active == active, "Active")
                    #expect(object.agcMode == agcMode, "AgcMode")
                    #expect(object.agcOffLevel == agcOffLevel, "AgcOffLevel")
                    #expect(object.agcThreshold == agcThreshold, "AgcThreshold")
                    #expect(object.anfEnabled == anfEnabled, "AnfEnabled")

                    #expect(object.anfLevel == anfLevel, "AnfLevel")
                    #expect(object.apfEnabled == apfEnabled, "ApfEnabled")
                    #expect(object.apfLevel == apfLevel, "ApfLevel")
                    #expect(object.audioGain == audioGain, "AudioGain")

                    #expect(object.audioMute == audioMute, "AudioMute")
                    #expect(object.audioPan == audioPan, "AudioPan")
                    #expect(object.autoPan == autoPan, "AutoPan")
                    #expect(object.daxChannel == daxChannel, "DaxChannel")

                    #expect(object.daxClients == daxClients, "DaxClients")
                    #expect(object.daxTxEnabled == daxTxEnabled, "DaxTxEnabled")
                    #expect(object.detached == detached, "Detached")
                                    #expect(object.dfmPreDeEmphasisEnabled == dfmPreDeEmphasisEnabled,
                                        "DfmPreDeEmphasisEnabled")
                    #expect(object.digitalLowerOffset == digitalLowerOffset, "DigitalLowerOffset")

                    #expect(object.digitalUpperOffset == digitalUpperOffset, "DigitalUpperOffset")
                    #expect(object.diversityChild == diversityChild, "DiversityChild")
                    #expect(object.diversityEnabled == diversityEnabled, "DiversityEnabled")
                    #expect(object.diversityIndex == diversityIndex, "DiversityIndex")    // this looks like 0x5000000d, which is invalid Slice rcvr
                    #expect(object.diversityParent == diversityParent, "DiversityParent")

                    #expect(object.filterHigh == filterHigh, "FilterHigh")
                    #expect(object.filterLow == filterLow, "FilterLow")
                    #expect(object.fmDeviation == fmDeviation, "FmDeviation")
                    #expect(object.fmRepeaterOffset == fmRepeaterOffset, "FmRepeaterOffset")
                    #expect(object.fmToneBurstEnabled == fmToneBurstEnabled, "FmToneBurstEnabled")

                    #expect(object.fmToneFreq == fmToneFreq, "FmToneFreq")
                    #expect(object.fmToneMode == fmToneMode, "FmToneMode")
                    #expect(object.locked == locked, "Locked")
                    #expect(object.loopAEnabled == loopAEnabled, "LoopAEnabled")
                    #expect(object.loopBEnabled == loopBEnabled, "LoopBEnabled")

                    #expect(object.modeList == modeList, "modeList")
                    #expect(object.nbEnabled == nbEnabled, "NbEnabled")
                    #expect(object.nbLevel == nbLevel, "NbLevel")
                    #expect(object.nrEnabled == nrEnabled, "NrEnabled")
                    #expect(object.nrLevel == nrLevel, "NrLevel")

                    #expect(object.nr2 == nr2, "Nr2")
                    #expect(object.owner == owner, "Owner")
                    #expect(object.playbackEnabled == playbackEnabled, "PlaybackEnabled")
                                    #expect(object.postDemodBypassEnabled == postDemodBypassEnabled,
                                        "PostDemodBypassEnabled")

                    #expect(object.postDemodHigh == postDemodHigh, "PostDemodHigh")
                    #expect(object.postDemodLow == postDemodLow, "PostDemodLow")
                    #expect(object.qskEnabled == qskEnabled, "QskEnabled")
                    #expect(object.recordEnabled == recordEnabled, "RecordEnabled")
                    #expect(object.recordLength == recordLength, "RecordLength")

                                    #expect(object.repeaterOffsetDirection == repeaterOffsetDirection,
                                        "RepeaterOffsetDirection")
                    #expect(object.rfGain == rfGain, "RfGain")
                    #expect(object.ritEnabled == ritEnabled, "RitEnabled")
                    #expect(object.ritOffset == ritOffset, "RitOffset")
                    #expect(object.rttyMark == rttyMark, "RttyMark")

                    #expect(object.rttyShift == rttyShift, "RttyShift")
                    #expect(object.rxAntList == rxAntList, "RxAntList")
                                    if radio!.version.isNewApi {
                                        #expect(object.sliceLetter == sliceLetter, "SliceLetter")
                                    }
                    #expect(object.step == step, "Step")
                    #expect(object.squelchEnabled == squelchEnabled, "SquelchEnabled")

                    #expect(object.squelchLevel == squelchLevel, "SquelchLevel")
                    #expect(object.stepList == stepList, "StepList")
                    #expect(object.txAnt == txAnt, "TxAnt")
                    #expect(object.txAntList == txAntList, "TxAntList")
                    #expect(object.txEnabled == txEnabled, "TxEnabled")

                    #expect(object.txOffsetFreq == txOffsetFreq, "TxOffsetFreq")
                    #expect(object.wide == wide, "Wide")
                    #expect(object.wnbEnabled == wnbEnabled, "WnbEnabled")
                    #expect(object.wnbLevel == wnbLevel, "WnbLevel")
                    #expect(object.xitEnabled == xitEnabled, "XitEnabled")
                    #expect(object.xitOffset == xitOffset, "XitOffset")

                    if showInfoMessages { Swift.print("***** 2nd \(type) parameters verified\n") }

                    object.frequency = sliceFrequency + 10_000
                    object.rxAnt = "ANT2"
                    object.mode = "CWU"

                    object.active = false
                    object.agcMode = Slice.AgcMode.fast.rawValue
                    object.agcOffLevel = 20
                    object.agcThreshold = 65
                    object.anfEnabled = true

                    object.anfLevel = 10
                    object.apfEnabled = true
                    object.apfLevel = 30
                    object.audioGain = 40

                    object.audioMute = true
                    object.audioPan = 20
                    object.autoPan = true
                    object.daxChannel = 1

                    object.daxClients = 1
                    object.daxTxEnabled = true
                    object.detached = true
                    object.dfmPreDeEmphasisEnabled = true
                    object.digitalLowerOffset = 3320

                    object.digitalUpperOffset = 2611
                    object.diversityChild = true
                    object.diversityEnabled = true
    //                object.diversityIndex = 1
                    object.diversityParent = true

                    object.filterHigh = 3911
                    object.filterLow = 2111
                    object.fmDeviation = 4999
                    object.fmRepeaterOffset = 100.0
                    object.fmToneBurstEnabled = true

                    object.fmToneFreq = 78.1
                    object.fmToneMode = "CTSS"
                    object.locked = true
                    object.loopAEnabled = true
                    object.loopBEnabled = true

                    object.modeList = ["RTTY", "LSB", "USB", "AM", "CW", "DIGL", "DIGU", "SAM", "FM", "NFM", "DFM"]
                    object.nbEnabled = true
                    object.nbLevel = 35
                    object.nrEnabled = true
                    object.nrLevel = 10

                    object.nr2 = 5
                    object.owner = 1
                    object.playbackEnabled = true
                    object.postDemodBypassEnabled = true

                    object.postDemodHigh = 4411
                    object.postDemodLow = 212
                    object.qskEnabled = true
                    object.recordEnabled = true
                    object.recordLength = 10.9

                    object.repeaterOffsetDirection = Slice.Offset.up.rawValue.uppercased()
                    object.rfGain = 4
                    object.ritEnabled = true
                    object.ritOffset = 20
                    object.rttyMark = 5

                    object.rttyShift = 281
                    object.rxAntList = ["XVTR", "ANT1", "ANT2", "RX_A"]
                    object.step = 213
                    object.squelchEnabled = false

                    object.squelchLevel = 19
                    object.stepList = "3000,1,10,50,100,500,1000,2000"
                    object.txAnt = "ANT2"
                    object.txAntList = ["XVTR", "ANT1", "ANT2"]
                    object.txEnabled = false

                    object.txOffsetFreq = 5.0
                    object.wide = false
                    object.wnbEnabled = true
                    object.wnbLevel = 2
                    object.xitEnabled = true
                    object.xitOffset = 7

                    if showInfoMessages { Swift.print("\n***** 2nd \(type) parameters modified") }

                    #expect(object.frequency == sliceFrequency + 10_000, "Frequency")
                    #expect(object.rxAnt == "ANT2", "RxAntenna")
                    #expect(object.mode == "CWU", "Mode")

                    #expect(object.active == false, "Active")
                    #expect(object.agcMode == Slice.AgcMode.fast.rawValue, "AgcMode")
                    #expect(object.agcOffLevel == 20, "AgcOffLevel")
                    #expect(object.agcThreshold == 65, "AgcThreshold")
                    #expect(object.anfEnabled == true, "AnfEnabled")

                    #expect(object.anfLevel == 10, "AnfLevel")
                    #expect(object.apfEnabled == true, "ApfEnabled")
                    #expect(object.apfLevel == 30, "ApfLevel")
                    #expect(object.audioGain == 40, "AudioGain")

                    #expect(object.audioMute == true, "AudioMute")
                    #expect(object.audioPan == 20, "AudioPan")
                    #expect(object.autoPan == true, "AutoPan")
                    #expect(object.daxChannel == 1, "DaxChannel")

                    #expect(object.daxClients == 1, "DaxClients")
                    #expect(object.daxTxEnabled == true, "DaxTxEnabled")
                    #expect(object.detached == true, "Detached")
                    #expect(object.dfmPreDeEmphasisEnabled == true, "DfmPreDeEmphasisEnabled")
                    #expect(object.digitalLowerOffset == 3320, "DigitalLowerOffset")

                    #expect(object.digitalUpperOffset == 2611, "DigitalUpperOffset")
                    #expect(object.diversityChild == false, "DiversityChild")
                    #expect(object.diversityEnabled == true, "DiversityEnabled")
                    #expect(object.diversityIndex == diversityIndex, "DiversityIndex")  // this looks like 0x5000000d, which is invalid Slice rcvr
                    #expect(object.diversityParent == false, "DiversityParent")

                    #expect(object.filterHigh == 3911, "FilterHigh")
                    #expect(object.filterLow == 2111, "FilterLow")
                    #expect(object.fmDeviation == 4999, "FmDeviation")
                    #expect(object.fmRepeaterOffset == 100.0, "FmRepeaterOffset")
                    #expect(object.fmToneBurstEnabled == true, "FmToneBurstEnabled")

                    #expect(object.fmToneFreq == 78.1, "FmToneFreq")
                    #expect(object.fmToneMode == "CTSS", "FmToneMode")
                    #expect(object.locked == true, "Locked")
                    #expect(object.loopAEnabled == true, "LoopAEnabled")
                    #expect(object.loopBEnabled == true, "LoopBEnabled")

                                    #expect(object.modeList == ["RTTY", "LSB", "USB", "AM", "CW", "DIGL", "DIGU", "SAM", "FM", "NFM", "DFM"],
                                        "ModeList")
                    #expect(object.nbEnabled == true, "NbEnabled")
                    #expect(object.nbLevel == 35, "NbLevel")
                    #expect(object.nrEnabled == true, "NrEnabled")
                    #expect(object.nrLevel == 10, "NrLevel")

                    #expect(object.nr2 == 5, "Nr2")
                    #expect(object.owner == 1, "Owner")
                    #expect(object.playbackEnabled == true, "PlaybackEnabled")
                    #expect(object.postDemodBypassEnabled == true, "PostDemodBypassEnabled")

                    #expect(object.postDemodHigh == 4411, "PostDemodHigh")
                    #expect(object.postDemodLow == 212, "PostDemodLow")
                    #expect(object.qskEnabled == true, "QskEnabled")
                    #expect(object.recordEnabled == true, "RecordEnabled")
                    #expect(object.recordLength == 10.9, "RecordLength")

                                    #expect(object.repeaterOffsetDirection == Slice.Offset.up.rawValue.uppercased(),
                                        "RepeaterOffsetDirection")
                    #expect(object.rfGain == 4, "RfGain")
                    #expect(object.ritEnabled == true, "RitEnabled")
                    #expect(object.ritOffset == 20, "RitOffset")
                    #expect(object.rttyMark == 5, "RttyMark")

                    #expect(object.rttyShift == 281, "RttyShift")
                    #expect(object.rxAntList == ["XVTR", "ANT1", "ANT2", "RX_A"], "RxAntList")
                    //                #expect(object.sliceLetter == "A", "SliceLetter")
                    #expect(object.step == 213, "Step")
                    #expect(object.squelchEnabled == false, "SquelchEnabled")

                    #expect(object.squelchLevel == 19, "SquelchLevel")
                    #expect(object.stepList == "3000,1,10,50,100,500,1000,2000", "StepList")
                    #expect(object.txAnt == "ANT2", "TxAnt")
                    #expect(object.txAntList == ["XVTR", "ANT1", "ANT2"], "TxAntList")
                    #expect(object.txEnabled == false, "TxEnabled")

                    #expect(object.txOffsetFreq == 5.0, "TxOffsetFreq")
                    #expect(object.wide == false, "Wide")
                    #expect(object.wnbEnabled == true, "WnbEnabled")
                    #expect(object.wnbLevel == 2, "WnbLevel")
                    #expect(object.xitEnabled == true, "XitEnabled")
                    #expect(object.xitOffset == 7, "XitOffset")

                    if showInfoMessages { Swift.print("***** 2nd \(type) modified parameters verified") }

                    let id = object.id

                    if showInfoMessages { Swift.print("\n***** 2nd \(type) removed") }

                    radio!.slices[id]!.remove()
                    sleep(2)
                    if radio!.slices[id] == nil {

                      if showInfoMessages { Swift.print("***** 2nd \(type) removal confirmed\n") }

                    } else {
                      Issue.record("----->>>>> 2nd \(type) NOT removed <<<<<-----")
                    }
                  } else {
                    Issue.record("----->>>>> 2nd \(type) NOT found <<<<<-----")
                  }
                } else {
                  Issue.record("----->>>>> 2nd \(type) NOT added <<<<<-----")
                }
              } else {
                Issue.record("----->>>>> 1st \(type) NOT removed <<<<<-----")
              }
            } else {
              Issue.record("----->>>>> 1st \(type) NOT found <<<<<-----")
            }
          } else {
            Issue.record("----->>>>> 1st \(type) NOT added <<<<<-----")
          }
        } else {
          Issue.record("----->>>>> Existing \(type)(s) removal FAILED <<<<<-----")
        }
        disconnect()
      }

      // ------------------------------------------------------------------------------
      // MARK: - Tnf

      private var tnfStatus = "1 freq=14.16 depth=2 width=0.000100 permanent=1"
      @Test func tnfParse() {
        let type = "Tnf"

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        let id: ObjectId = tnfStatus.keyValuesArray()[0].key.objectId!

        if showInfoMessages { Swift.print("\n***** \(type) requested") }

        Tnf.parseStatus(radio!, tnfStatus.keyValuesArray(), true)

        if let tnf = radio!.tnfs[id] {

          if showInfoMessages { Swift.print("***** \(type) added\n") }

          #expect(tnf.depth == 2, "Depth")
          #expect(tnf.frequency == 14_160_000, "Frequency")
          #expect(tnf.permanent == true, "Permanent")
          #expect(tnf.width == 100, "Width")

          if showInfoMessages { Swift.print("***** \(type) parameters verified\n") }

          if showInfoMessages { Swift.print("***** \(type) object removed") }

          radio!.tnfs[id]!.remove()
          if radio!.tnfs[id] == nil {

          if showInfoMessages { Swift.print("***** \(type) object removal confirmed\n") }

          } else {
            Issue.record("----->>>>> 2nd \(type) object removal FAILED <<<<<-----")
          }
        } else {
          Issue.record("----->>>>> \(type) NOT added <<<<<-----")
        }
        disconnect()
      }

      // swiftlint:disable:next cyclomatic_complexity function_body_length - Hardware setup and teardown.
      @Test func tnf() {
        let type = "Tnf"
        var existingObjects = false
        let tnfFrequency = 14_130_000

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.tnfs.count > 0 {
          existingObjects = true
          if showInfoMessages { Swift.print("\n***** Existing \(type) object(s) removed") }

          // remove all
          radio!.tnfs.forEach( {$0.value.remove() })
          sleep(2)
        }
        if radio!.tnfs.count == 0 {

          if showInfoMessages && existingObjects { Swift.print("***** Existing \(type) object(s) removal confirmed\n") }

          if showInfoMessages { Swift.print("\n***** 1st \(type) object requested") }

          // get new
          radio!.requestTnf(at: tnfFrequency)
          sleep(2)

          // verify added
          if radio!.tnfs.count == 1 {
            if let object = radio!.tnfs.first?.value {

              if showInfoMessages { Swift.print("***** 1st \(type) object added\n") }

              let firstId = object.id

              let depth = object.depth
              let frequency = object.frequency
              let permanent = object.permanent
              let width = object.width

              if showInfoMessages { Swift.print("***** 1st \(type) object parameters saved") }

              if showInfoMessages { Swift.print("***** 1st \(type) object removed") }

              radio!.tnfs[firstId]!.remove()

              if radio!.tnfs.count == 0 {

                if showInfoMessages { Swift.print("***** 1st \(type) object removal confirmed") }

                if showInfoMessages { Swift.print("\n***** 2nd \(type) object requested") }

                // ask for new
                radio!.requestTnf(at: tnfFrequency)
                sleep(2)
                // verify added
                if radio!.tnfs.count == 1 {
                  if let object = radio!.tnfs.first?.value {

                    if showInfoMessages { Swift.print("***** 2nd \(type) object added\n") }

                    let secondId = object.id

                    #expect(object.depth == depth, "Depth")
                    #expect(object.frequency == frequency, "Frequency")
                    #expect(object.permanent == permanent, "Permanent")
                    #expect(object.width == width, "Width")

                    if showInfoMessages { Swift.print("***** 2nd \(type) object parameters verified") }

                    object.depth = Tnf.Depth.veryDeep.rawValue
                    object.frequency = tnfFrequency + 10_000
                    object.permanent = !permanent
                    object.width = Tnf.kWidthMax

                    if showInfoMessages { Swift.print("***** 2nd \(type) object parameters modified") }

                    #expect(object.depth == Tnf.Depth.veryDeep.rawValue, "Depth")
                    #expect(object.frequency == tnfFrequency + 10_000, "Frequency")
                    #expect(object.permanent == !permanent, "Permanent")
                    #expect(object.width == Tnf.kWidthMax, "Width")

                    if showInfoMessages { Swift.print("***** 2nd \(type) object modified parameters verified\n") }

                    if showInfoMessages { Swift.print("***** 2nd \(type) object removed") }

                    sleep(2)

                    radio!.tnfs[secondId]!.remove()

                    sleep(2)

                    if radio!.tnfs.count == 0 {

                      if showInfoMessages { Swift.print("***** 2nd \(type) object removal confirmed\n") }

                    } else {
                      Issue.record("----->>>>> 2nd \(type) object removal FAILED <<<<<-----")
                    }
                  } else {
                    Issue.record("----->>>>> 2nd \(type) object NOT found <<<<<-----")
                  }
                } else {
                  Issue.record("----->>>>> 2nd \(type) object NOT added <<<<<-----")
                }
              } else {
                Issue.record("----->>>>> 1st \(type) object removal FAILED <<<<<-----")
              }
            } else {
              Issue.record("----->>>>> 1st \(type) object NOT found <<<<<-----")
            }
          } else {
            Issue.record("----->>>>> 1st \(type) object NOT added <<<<<-----")
          }
        } else {
          Issue.record("----->>>>> Existing \(type) object(s) removal FAILED <<<<<-----")
        }
        disconnect()
      }

      // ------------------------------------------------------------------------------
      // MARK: - Transmit

        private var transmitProperties_1 =
            "tx_rf_power_changes_allowed=1 tune=0 show_tx_in_waterfall=0 mon_available=1 max_power_level=100"
      @Test func transmit_1() {
        let type = "Transmit"

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isOldApi {

          radio!.transmit.parseProperties(radio!, transmitProperties_1.keyValuesArray())

          if showInfoMessages { Swift.print("\n***** \(type) object found") }

          #expect(radio!.transmit.txRfPowerChanges == true, "txRfPowerChanges")
          #expect(radio!.transmit.tune == false, "tune")
          #expect(radio!.transmit.txInWaterfallEnabled == false, "txInWaterfallEnabled")
          #expect(radio!.transmit.txMonitorAvailable == true, "txMonitorAvailable")
          #expect(radio!.transmit.maxPowerLevel == 100, "maxPowerLevel")

          if showInfoMessages { Swift.print("***** \(type) object parameters verified\n") }

        } else if radio!.version.isNewApi {

          radio!.transmit.parseProperties(radio!, transmitProperties_1.keyValuesArray())

          if showInfoMessages { Swift.print("\n***** \(type)  object found") }

          #expect(radio!.transmit.txRfPowerChanges == true, "txRfPowerChanges")
          #expect(radio!.transmit.tune == false, "tune")
          #expect(radio!.transmit.txInWaterfallEnabled == false, "txInWaterfallEnabled")
          #expect(radio!.transmit.txMonitorAvailable == true, "txMonitorAvailable")
          #expect(radio!.transmit.maxPowerLevel == 100, "maxPowerLevel")

          if showInfoMessages { Swift.print("***** \(type)  object parameters verified\n") }

        }
        disconnect()
      }

      private let transmitProperties_2 = "am_carrier_level=35 compander=1 compander_level=50 break_in_delay=10 break_in=0"
      @Test func transmit_2() {
        let type = "Transmit"

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isOldApi {

          radio!.transmit.parseProperties(radio!, transmitProperties_2.keyValuesArray())

          if showInfoMessages { Swift.print("\n***** \(type) object found") }

          #expect(radio!.transmit.carrierLevel == 35, "carrierLevel")
          #expect(radio!.transmit.companderEnabled == true, "companderEnabled")
          #expect(radio!.transmit.companderLevel == 50, "companderLevel")
          #expect(radio!.transmit.cwBreakInDelay == 10, "cwBreakInDelay")
          #expect(radio!.transmit.cwBreakInEnabled == false, "cwBreakInEnabled")

          if showInfoMessages { Swift.print("***** \(type) object parameters verified\n") }

        } else if radio!.version.isNewApi {

          radio!.transmit.parseProperties(radio!, transmitProperties_2.keyValuesArray())

          if showInfoMessages { Swift.print("\n***** \(type) object found") }

          #expect(radio!.transmit.carrierLevel == 35, "carrierLevel")
          #expect(radio!.transmit.companderEnabled == true, "companderEnabled")
          #expect(radio!.transmit.companderLevel == 50, "companderLevel")
          #expect(radio!.transmit.cwBreakInDelay == 10, "cwBreakInDelay")
          #expect(radio!.transmit.cwBreakInEnabled == false, "cwBreakInEnabled")

          if showInfoMessages { Swift.print("***** \(type) object parameters verified\n") }

        }
        disconnect()
      }

        private let transmitProperties_3 =
            "freq=14.100000 rfpower=100 tunepower=10 tx_slice_mode=USB hwalc_enabled=0 inhibit=0 dax=0 sb_monitor=0"
                + " mon_gain_sb=75 mon_pan_sb=50 met_in_rx=0 am_carrier_level=100 mic_selection=MIC mic_level=40"
                + " mic_boost=1 mic_bias=0 mic_acc=0 compander=1 compander_level=70 vox_enable=0 vox_level=50"
                + " vox_delay=72 speech_processor_enable=1 speech_processor_level=0 lo=100 hi=2900"
                + " tx_filter_changes_allowed=1 tx_antenna=ANT1 pitch=600 speed=30 iambic=1 iambic_mode=1"
                + " swap_paddles=0 break_in=1 break_in_delay=41 cwl_enabled=0 sidetone=1 mon_gain_cw=80 mon_pan_cw=50"
                + " synccwx=1"

      // swiftlint:disable:next function_body_length - Hardware setup and teardown.
      @Test func transmit_3() {
        let type = "Transmit"

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isV1 || radio!.version.isV2 {

          radio!.transmit.parseProperties(radio!, transmitProperties_3.keyValuesArray())

          if showInfoMessages { Swift.print("\n***** \(type) object found") }

          #expect(radio!.transmit.carrierLevel == 100, "carrierLevel")
          #expect(radio!.transmit.companderEnabled == true, "companderEnabled")
          #expect(radio!.transmit.companderLevel == 70, "companderLevel")
          #expect(radio!.transmit.cwIambicEnabled == true, "cwIambicEnabled")
          #expect(radio!.transmit.cwIambicMode == 1, "cwIambicMode")
          #expect(radio!.transmit.cwPitch == 600, "cwPitch")
          #expect(radio!.transmit.cwSpeed == 30, "cwSpeed")
          #expect(radio!.transmit.cwSwapPaddles == false, "cwSwapPaddles")
          #expect(radio!.transmit.cwBreakInDelay == 41, "cwBreakInDelay")
          #expect(radio!.transmit.cwBreakInEnabled == true, "cwBreakInEnabled")
          #expect(radio!.transmit.cwlEnabled == false, "cwlEnabled")
          #expect(radio!.transmit.cwSidetoneEnabled == true, "cwSidetoneEnabled")
          #expect(radio!.transmit.cwSyncCwxEnabled == true, "cwSyncCwxEnabled")
          #expect(radio!.transmit.daxEnabled == false, "daxEnabled")
          #expect(radio!.transmit.frequency == 14_100_000, "frequency")
          #expect(radio!.transmit.hwAlcEnabled == false, "hwAlcEnabled")
          #expect(radio!.transmit.inhibit == false, "inhibit")
          #expect(radio!.transmit.metInRxEnabled == false, "metInRxEnabled")
          #expect(radio!.transmit.micAccEnabled == false, "micAccEnabled")
          #expect(radio!.transmit.micBiasEnabled == false, "micBiasEnabled")
          #expect(radio!.transmit.micBoostEnabled == true, "micBoostEnabled")
          #expect(radio!.transmit.micLevel == 40, "micLevel")
          #expect(radio!.transmit.micSelection == "MIC", "micSelection")
          #expect(radio!.transmit.rfPower == 100, "rfPower")
          #expect(radio!.transmit.speechProcessorEnabled == true, "speechProcessorEnabled")
          #expect(radio!.transmit.speechProcessorLevel == 0, "speechProcessorLevel")
          #expect(radio!.transmit.tunePower == 10, "tunePower")
          #expect(radio!.transmit.txAntenna == "ANT1", "txAntenna")
          #expect(radio!.transmit.txFilterChanges == true, "txFilterChanges")
          #expect(radio!.transmit.txFilterHigh == 2_900, "txFilterHigh")
          #expect(radio!.transmit.txFilterLow == 100, "txFilterLow")
          #expect(radio!.transmit.txMonitorEnabled == false, "txMonitorEnabled")
          #expect(radio!.transmit.txMonitorGainCw == 80, "txMonitorGainCw")
          #expect(radio!.transmit.txMonitorGainSb == 75, "txMonitorGainSb")
          #expect(radio!.transmit.txMonitorPanCw == 50, "txMonitorPanCw")
          #expect(radio!.transmit.txSliceMode == "USB", "txSliceMode")
          #expect(radio!.transmit.voxDelay == 72, "voxDelay")
          #expect(radio!.transmit.voxEnabled == false, "voxEnabled")
          #expect(radio!.transmit.voxLevel == 50, "voxLevel")

          if showInfoMessages { Swift.print("***** \(type) object parameters verified\n") }

        } else if radio!.version.isNewApi {

          radio!.transmit.parseProperties(radio!, transmitProperties_3.keyValuesArray())

          if showInfoMessages { Swift.print("\n***** \(type) object found") }

          #expect(radio!.transmit.carrierLevel == 100, "carrierLevel")
          #expect(radio!.transmit.companderEnabled == true, "companderEnabled")
          #expect(radio!.transmit.companderLevel == 70, "companderLevel")
          #expect(radio!.transmit.cwIambicEnabled == true, "cwIambicEnabled")
          #expect(radio!.transmit.cwIambicMode == 1, "cwIambicMode")
          #expect(radio!.transmit.cwPitch == 600, "cwPitch")
          #expect(radio!.transmit.cwSpeed == 30, "cwSpeed")
          #expect(radio!.transmit.cwSwapPaddles == false, "cwSwapPaddles")
          #expect(radio!.transmit.cwBreakInDelay == 41, "cwBreakInDelay")
          #expect(radio!.transmit.cwBreakInEnabled == true, "cwBreakInEnabled")
          #expect(radio!.transmit.cwlEnabled == false, "cwlEnabled")
          #expect(radio!.transmit.cwSidetoneEnabled == true, "cwSidetoneEnabled")
          #expect(radio!.transmit.cwSyncCwxEnabled == true, "cwSyncCwxEnabled")
          #expect(radio!.transmit.daxEnabled == false, "daxEnabled")
          #expect(radio!.transmit.frequency == 14_100_000, "frequency")
          #expect(radio!.transmit.hwAlcEnabled == false, "hwAlcEnabled")
          #expect(radio!.transmit.inhibit == false, "inhibit")
          #expect(radio!.transmit.metInRxEnabled == false, "metInRxEnabled")
          #expect(radio!.transmit.micAccEnabled == false, "micAccEnabled")
          #expect(radio!.transmit.micBiasEnabled == false, "micBiasEnabled")
          #expect(radio!.transmit.micBoostEnabled == true, "micBoostEnabled")
          #expect(radio!.transmit.micLevel == 40, "micLevel")
          #expect(radio!.transmit.micSelection == "MIC", "micSelection")
          #expect(radio!.transmit.rfPower == 100, "rfPower")
          #expect(radio!.transmit.speechProcessorEnabled == true, "speechProcessorEnabled")
          #expect(radio!.transmit.speechProcessorLevel == 0, "speechProcessorLevel")
          #expect(radio!.transmit.tunePower == 10, "tunePower")
          #expect(radio!.transmit.txAntenna == "ANT1", "txAntenna")
          #expect(radio!.transmit.txFilterChanges == true, "txFilterChanges")
          #expect(radio!.transmit.txFilterHigh == 2_900, "txFilterHigh")
          #expect(radio!.transmit.txFilterLow == 100, "txFilterLow")
          #expect(radio!.transmit.txMonitorEnabled == false, "txMonitorEnabled")
          #expect(radio!.transmit.txMonitorGainCw == 80, "txMonitorGainCw")
          #expect(radio!.transmit.txMonitorGainSb == 75, "txMonitorGainSb")
          #expect(radio!.transmit.txMonitorPanCw == 50, "txMonitorPanCw")
          #expect(radio!.transmit.txSliceMode == "USB", "txSliceMode")
          #expect(radio!.transmit.voxDelay == 72, "voxDelay")
          #expect(radio!.transmit.voxEnabled == false, "voxEnabled")
          #expect(radio!.transmit.voxLevel == 50, "voxLevel")

          if showInfoMessages { Swift.print("***** \(type) object parameters verified\n") }

        }
        disconnect()
      }

      // ------------------------------------------------------------------------------
      // MARK: - UsbCable

      @Test func usbCableParse() {
        let type = "UsbCable"

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        Issue.record("----->>>>> \(type) test NOT implemented <<<<<-----")

        disconnect()
      }

      @Test func usbCable() {
        let type = "UsbCable"

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        Issue.record("----->>>>> \(type) test NOT implemented <<<<<-----")

        disconnect()
      }

      // ------------------------------------------------------------------------------
      // MARK: - Waterfall

        private var waterfallStatus =
            "waterfall 0x42000004 x_pixels=50 center=14.100000 bandwidth=0.200000 band_zoom=0 segment_zoom=0"
                + " line_duration=100 rfgain=0 rxant=ANT1 wide=0 loopa=0 loopb=0 band=20 daxiq=0 daxiq_rate=0"
                + " capacity=16 available=16 panadapter=40000000 color_gain=50 auto_black=1 black_level=20"
                + " gradient_index=1 xvtr="

      func removeAllWaterfalls(radio: Radio) {

        for (_, panadapter) in radio.panadapters {
          for (_, slice) in radio.slices where slice.panadapterId == panadapter.id {
            slice.remove()
          }
          panadapter.remove()
        }
        sleep(2)
        if radio.panadapters.count != 0 { Issue.record("----->>>>> Waterfall(s) NOT removed *****") }
        if radio.slices.count != 0 { Issue.record("----->>>>> Slice(s) NOT removed *****") }
      }

      @Test func waterfallParse() {
        let type = "Waterfall"
        var existingObjects = false

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift", "Panadapter.swift"]))
        guard radio != nil else { return }

        if radio!.waterfalls.count > 0 {
          existingObjects = true
          if showInfoMessages { Swift.print("\n***** Existing \(type) object(s) removed") }

          // remove all
          radio!.panadapters.forEach( {$0.value.remove() })
          sleep(2)
        }
        let id: StreamId = waterfallStatus.keyValuesArray()[1].key.streamId!

        if showInfoMessages && existingObjects { Swift.print("***** Existing \(type) object(s) removed") }

        if showInfoMessages { Swift.print("\n***** \(type) requested") }

        Waterfall.parseStatus(radio!, waterfallStatus.keyValuesArray(), true)

        if let waterfallObject = radio!.waterfalls[id] {

          if showInfoMessages { Swift.print("***** \(type) added\n") }

          #expect(waterfallObject.autoBlackEnabled == true, "AutoBlackEnabled")
          #expect(waterfallObject.blackLevel == 20, "BlackLevel")
          #expect(waterfallObject.colorGain == 50, "ColorGain")
          #expect(waterfallObject.gradientIndex == 1, "GradientIndex")
          #expect(waterfallObject.lineDuration == 100, "LineDuration")
          #expect(waterfallObject.panadapterId == "0x40000000".streamId, "Panadapter Id")

          if showInfoMessages { Swift.print("***** \(type) parameters verified\n") }

        } else {
          Issue.record("----->>>>> \(type) NOT added <<<<<-----")
        }
        disconnect()
      }

      // swiftlint:disable:next cyclomatic_complexity function_body_length - Hardware setup and teardown.
      @Test func waterfall() {
        let type = "Waterfall"
        var existingObjects = false

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift", "Panadapter.swift"]))
        guard radio != nil else { return }

        if radio!.waterfalls.count > 0 {
          existingObjects = true
          if showInfoMessages { Swift.print("\n***** Existing \(type) object(s) removed") }

          // remove all
          radio!.panadapters.forEach( {$0.value.remove() })
          sleep(2)
        }
        if radio!.panadapters.count == 0 {

          if showInfoMessages && existingObjects { Swift.print("***** Existing \(type)(s) removal confirmed") }

          if showInfoMessages { Swift.print("\n***** Request 1st \(type)") }

          radio!.requestPanadapter()
          sleep(2)
          // verify added
          if radio!.waterfalls.count == 1 {
            if let object = radio!.waterfalls.first?.value {

              if showInfoMessages { Swift.print("***** 1st \(type) created\n") }

              let firstId = object.id

              let autoBlackEnabled = object.autoBlackEnabled
              let blackLevel = object.blackLevel
              let colorGain = object.colorGain
              let gradientIndex = object.gradientIndex
              let lineDuration = object.lineDuration
              let panadapterId = object.panadapterId

              if showInfoMessages { Swift.print("***** 1st \(type) parameters saved") }

                        if showInfoMessages {
                            Swift.print(
                                "\n***** Remove 1st \(type): pan id = \(radio!.waterfalls[firstId]!.panadapterId.hex)")
                        }

              radio!.panadapters[radio!.waterfalls[firstId]!.panadapterId]!.remove()
              sleep(2)
              if radio!.panadapters.count == 0 {

                if showInfoMessages { Swift.print("***** 1st \(type) removal confirmed\n") }

                if showInfoMessages { Swift.print("\n***** Request 2nd \(type)") }

                // ask for new
                radio!.requestPanadapter()
                sleep(2)
                // verify added
                if radio!.waterfalls.count == 1 {

                  if showInfoMessages { Swift.print("***** 2nd \(type) creation confirmed\n") }

                  if let object = radio!.waterfalls.first?.value {

                    #expect(object.autoBlackEnabled == autoBlackEnabled, "AutoBlackEnabled")
                    #expect(object.blackLevel == blackLevel, "BlackLevel")
                    #expect(object.colorGain == colorGain, "ColorGain")
                    #expect(object.gradientIndex == gradientIndex, "GradientIndex")
                    #expect(object.lineDuration == lineDuration, "LineDuration")
                    #expect(object.panadapterId == panadapterId, "Panadapter Id")

                    if showInfoMessages { Swift.print("\n***** 2nd \(type) parameters verified") }

                    let secondId = object.id

                    object.autoBlackEnabled = !autoBlackEnabled
                    object.blackLevel = blackLevel + 10
                    object.colorGain = colorGain + 20
                    object.gradientIndex = gradientIndex + 1
                    object.lineDuration = lineDuration - 10

                    if showInfoMessages { Swift.print("***** 2nd \(type) parameters modified") }

                    #expect(object.autoBlackEnabled == !autoBlackEnabled, "AutoBlackEnabled")
                    #expect(object.blackLevel == blackLevel + 10, "BlackLevel")
                    #expect(object.colorGain == colorGain + 20, "ColorGain")
                    #expect(object.gradientIndex == gradientIndex + 1, "GradientIndex")
                    #expect(object.lineDuration == lineDuration - 10, "LineDuration")
                    #expect(object.panadapterId == panadapterId, "Panadapter Id")

                    if showInfoMessages { Swift.print("***** 2nd \(type) modified parameters verified") }

                    if showInfoMessages { Swift.print("\n***** 2nd \(type) removed") }

                    radio!.panadapters[radio!.waterfalls[secondId]!.panadapterId]!.remove()
                    sleep(2)
                    if radio!.panadapters[secondId] == nil {

                      if showInfoMessages { Swift.print("***** 2nd \(type) removal confirmed\n") }

                    }
                  } else {
                    Issue.record("----->>>>> 2nd \(type) NOT found <<<<<-----")
                  }
                } else {
                  Issue.record("----->>>>> 2nd \(type) NOT created <<<<<-----")
                }
              } else {
                Issue.record("----->>>>> 1st \(type) NOT removed <<<<<-----")
              }
            } else {
              Issue.record("----->>>>> 1st \(type) NOT created <<<<<-----")
            }
          } else {
            Issue.record("----->>>>> Existing PANADAPTER(s) & \(type)(s) NOT removed <<<<<-----")
          }
        }

            Swift.print(
                "\nRemaining pan:       count = \(radio!.panadapters.count), 1st id ="
                    + " \(radio!.panadapters.first?.key.hex ?? "nil")"
            )
            Swift.print(
                "Remaining waterfall: count = \(radio!.waterfalls.count), 1st id ="
                    + " \(radio!.waterfalls.first?.key.hex ?? "nil")\n"
            )

        disconnect()
      }

      // ------------------------------------------------------------------------------
      // MARK: - Xvtr

        private var xvtrStatus =
            "0 name=220 rf_freq=220 if_freq=28 lo_error=0 max_power=10 rx_gain=0 order=0 rx_only=1 is_valid=1"
                + " preferred=1 two_meter_int=0"
        private var xvtrStatusLongName =
            "0 name=12345678 rf_freq=220 if_freq=28 lo_error=0 max_power=10 rx_gain=0 order=0 rx_only=1 is_valid=1"
                + " preferred=1 two_meter_int=0"

      @Test func xvtrParse() {

        Swift.print("\n-------------------- \(#function) --------------------\n")

        xvtrCheck(status: xvtrStatus, expectedName: "220")
      }

      @Test func xvtrName() {

        Swift.print("\n-------------------- \(#function) --------------------\n")

        // check that name is limited to 4 characters
        xvtrCheck(status: xvtrStatusLongName, expectedName: "1234")
      }

      func xvtrCheck(status: String, expectedName: String) {
        let type = "Xvtr"
        var existingObjects = false

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        let id: XvtrId = status.keyValuesArray()[0].key.objectId!

        if radio!.xvtrs.count > 0 {
          existingObjects = true
          if showInfoMessages { Swift.print("\n***** Existing \(type) object(s) removed") }

          // remove all
          radio!.xvtrs.forEach( {$0.value.remove() })
          sleep(2)
        }

        if showInfoMessages && existingObjects { Swift.print("\n***** Existing \(type) object(s) removal confirmed") }

        if showInfoMessages { Swift.print("\n***** \(type) requested") }

        Xvtr.parseStatus(radio!, status.keyValuesArray(), true)

        if let xvtrObject = radio!.xvtrs[id] {

          if showInfoMessages { Swift.print("***** \(type) added\n") }

          #expect(xvtrObject.ifFrequency == 28_000_000, "IfFrequency")
          #expect(xvtrObject.isValid == true, "IsValid")
          #expect(xvtrObject.loError == 0, "LoError")
          #expect(xvtrObject.name == expectedName, "Name")
          #expect(xvtrObject.maxPower == 10, "MaxPower")
          #expect(xvtrObject.order == 0, "Order")
          #expect(xvtrObject.preferred == true, "Preferred")
          #expect(xvtrObject.rfFrequency == 220_000_000, "RfFrequency")
          #expect(xvtrObject.rxGain == 0, "RxGain")
          #expect(xvtrObject.rxOnly == true, "RxOnly")

          if showInfoMessages { Swift.print("***** \(type) parameters verified") }

          // The expected twoMeterInt value is unspecified.
          //          #expect(xvtrObject.twoMeterInt == 0)

        } else {
          Issue.record("----->>>>> \(type) NOT added <<<<<-----")
        }
        disconnect()
      }

      // swiftlint:disable:next cyclomatic_complexity function_body_length - Hardware setup and teardown.
      @Test func xvtr() {
        let type = "Xvtr"
        var existingObjects = false

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.xvtrs.count > 0 {
          existingObjects = true
          if showInfoMessages { Swift.print("\n***** Existing \(type) object(s) removed") }

          // remove all
          radio!.xvtrs.forEach( {$0.value.remove() })
          sleep(2)
        }
        if radio!.xvtrs.count == 0 {

          if showInfoMessages && existingObjects { Swift.print("***** Existing \(type)(s) removed") }

          if showInfoMessages { Swift.print("\n***** 1st \(type) requested") }

          // ask for new
          radio!.requestXvtr()
          sleep(2)
          // verify added
          if radio!.xvtrs.count == 1 {
            if let object = radio!.xvtrs["0".objectId!] {

              if showInfoMessages { Swift.print("***** 1st \(type) added\n") }

              let firstId = object.id

              let isValid = object.isValid
              let preferred = object.preferred

              let ifFrequency = object.ifFrequency
              let loError = object.loError
              let name = object.name
              let maxPower = object.maxPower
              let order = object.order
              let rfFrequency = object.rfFrequency
              let rxGain = object.rxGain
              let rxOnly = object.rxOnly

              if showInfoMessages { Swift.print("***** 1st \(type) parameters saved") }

              radio!.xvtrs[firstId]!.remove()
              sleep(2)
              if radio!.xvtrs.count == 0 {

                if showInfoMessages { Swift.print("\n***** 2nd \(type) requested") }

               // ask for new
                radio!.requestXvtr()
                sleep(2)

                // verify added
                if radio!.xvtrs.count == 1 {
                  if let object = radio!.xvtrs.first?.value {

                    if showInfoMessages { Swift.print("***** 2nd \(type) added\n") }

                    let secondId = object.id

                    #expect(object.isValid == isValid, "isValid")
                    #expect(object.preferred == preferred, "Preferred")

                    #expect(object.ifFrequency == ifFrequency, "IfFrequency")
                    #expect(object.loError == loError, "LoError")
                    #expect(object.name == name, "Name")
                    #expect(object.maxPower == maxPower, "MaxPower")
                    #expect(object.order == order, "Order")
                    #expect(object.rfFrequency == rfFrequency, "RfFrequency")
                    #expect(object.rxGain == rxGain, "RxGain")
                    #expect(object.rxOnly == rxOnly, "RxOnly")

                    if showInfoMessages { Swift.print("***** 2nd \(type) parameters verified\n") }

                    object.ifFrequency = ifFrequency + 1_000_000
                    object.loError = loError + 10
                    object.name = "x" + name
                    object.maxPower = maxPower * 2
                    object.order = order
                    object.rfFrequency = rfFrequency + 10_000_000
                    object.rxGain = rxGain + 5
                    object.rxOnly = !rxOnly

                    if showInfoMessages { Swift.print("***** 2nd \(type) parameters modified") }

                    #expect(object.isValid == false, "isValid")
                    #expect(object.preferred == false, "Preferred")

                    #expect(object.ifFrequency == ifFrequency + 1_000_000, "IfFrequency")
                    #expect(object.loError == loError + 10, "LoError")
                    #expect(object.name == "x" + name, "Name")
                    #expect(object.maxPower == maxPower * 2, "MaxPower")
                    #expect(object.order == order, "Order")
                    #expect(object.rfFrequency == rfFrequency + 10_000_000, "RfFrequency")
                    #expect(object.rxGain == rxGain + 5, "RxGain")
                    #expect(object.rxOnly == !rxOnly, "RxOnly")

                    // The expected twoMeterInt value is unspecified.
                    //          #expect(xvtrObject.twoMeterInt == 0)

                    if showInfoMessages { Swift.print("***** 2nd \(type) modified parameters verified") }

                    if showInfoMessages { Swift.print("\n***** 2nd \(type) removed") }

                    radio!.xvtrs[secondId]!.remove()
                    sleep(2)
                    if radio!.xvtrs[secondId] == nil {

                      if showInfoMessages { Swift.print("***** 2nd \(type) removal confirmed\n") }

                    }
                  } else {
                    Issue.record("----->>>>> 2nd \(type) NOT found <<<<<-----")
                  }
                } else {
                  Issue.record("----->>>>> 2nd \(type) NOT added <<<<<-----")
                }
              } else {
                Issue.record("----->>>>> 1st \(type) NOT removed <<<<<-----")
              }
            } else {
              Issue.record("----->>>>> 1st \(type) NOT added <<<<<-----")
            }
          } else {
            Issue.record("----->>>>> Existing XVTR(s) removal FAILED <<<<<-----")
          }
        }
        disconnect()
      }

      @Test func interlockExport() {
        let type = "Interlock"

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        do {
          let json = try radio?.interlock.export()
          Swift.print(json!)

        } catch {
          print(error.localizedDescription)
          Issue.record("----->>>>> Interlock export FAILED <<<<<-----")
        }
        disconnect()
      }

      @Test func interlockImport() {
        let type = "Interlock"

        Swift.print("\n-------------------- \(#function) --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        let json =
        """
        {
          "_accTxDelay" : 10,
          "_accTxEnabled" : true,
          "_accTxReqEnabled" : false,
          "_accTxReqPolarity" : true,
          "_rcaTxReqEnabled" : false,
          "_rcaTxReqPolarity" : true,
          "_timeout" : 20,
          "_txAllowed" : true,
          "_txDelay" : 30,
          "_tx1Delay" : 40,
          "_tx1Enabled" : false,
          "_tx2Delay" : 50,
          "_tx2Enabled" : true,
          "_tx3Delay" : 60,
          "_tx3Enabled" : false
        }
        """
        do {
          try radio!.interlock.restore(from: json)

          #expect(radio!.interlock.accTxDelay == 10, "accTxDelay")
          #expect(radio!.interlock.accTxEnabled == true, "accTxEnabled")
          #expect(radio!.interlock.accTxReqEnabled == false, "accTxReqEnabled")
          #expect(radio!.interlock.accTxReqPolarity == true, "accTxReqPolarity")
          #expect(radio!.interlock.rcaTxReqEnabled == false, "rcaTxReqEnabled")
          #expect(radio!.interlock.rcaTxReqPolarity == true, "rcaTxReqPolarity")
          #expect(radio!.interlock.timeout == 20, "timeout")
          #expect(radio!.interlock.txAllowed == true, "txAllowed")
          #expect(radio!.interlock.txDelay == 30, "txDelay")
          #expect(radio!.interlock.tx1Delay == 40, "tx1Delay")
          #expect(radio!.interlock.tx1Enabled == false, "tx1Enabled")
          #expect(radio!.interlock.tx2Delay == 50, "tx2Delay")
          #expect(radio!.interlock.tx2Enabled == true, "tx2Enabled")
          #expect(radio!.interlock.tx3Delay == 60, "tx3Delay")
          #expect(radio!.interlock.tx3Enabled == false, "tx3Enabled")

        } catch {
          print(error.localizedDescription)
          Issue.record("----->>>>> Interlock import FAILED <<<<<-----")
        }
        disconnect()
      }

    //  @Test func transmitExport() {
    //    let type = "Transmit"
    //
    //    Swift.print("\n-------------------- \(#function) --------------------\n")
    //
    //    let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
    //    guard radio != nil else { return }
    //
    //    do {
    //      let json = try radio?.transmit.export()
    //      Swift.print(json!)
    //
    //    } catch {
    //      print(error.localizedDescription)
    //      Issue.record("----->>>>> Transmit export FAILED <<<<<-----")
    //    }
    //    disconnect()
    //  }

    //  @Test func transmitImport() {
    //    let type = "Transmit"
    //
    //    Swift.print("\n-------------------- \(#function) --------------------\n")
    //
    //    let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
    //    guard radio != nil else { return }
    //
    //    let json =
    //    """
    //    {
    //      "_hwAlcEnabled" : true,
    //      "_tunePower" : 6,
    //      "_rfPower" : 87
    //    }
    //    """
    //    do {
    //      try radio!.transmit.restore(from: json)
    //
    //      #expect(radio!.transmit.hwAlcEnabled == true, "hwAlcEnabled")
    //      #expect(radio!.transmit.tunePower == 6, "tunePower")
    //      #expect(radio!.transmit.rfPower == 87, "rfPower")
    //
    //    } catch {
    //      print(error.localizedDescription)
    //      Issue.record("----->>>>> Transmit import FAILED <<<<<-----")
    //    }
    //    disconnect()
    //  }

      //  static var allTests = [
      //    ("testApi", testApi),
      //    ("testLog", testLog),
      //    ("testDiscovery", testDiscovery),
      //    ("testRadio", testRadio),
      //
      //    ("testEqualizerRx", testEqualizerRx),
      //    ("testEqualizerTx", testEqualizerTx),
      //    ("testPanadapter", testPanadapter),
      //    ("testTnf", testTnf),
      //    ("testWaterfall", testWaterfall),
      //    ("testXvtr1", testXvtr1),
      //    ("testXvtr2", testXvtr2)
      //  ]
    }
    // swiftlint:disable:this file_length - Keep the existing ObjectTests implementation together.
}
