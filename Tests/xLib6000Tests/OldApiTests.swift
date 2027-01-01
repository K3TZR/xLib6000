//
//  OldApiTests.swift
//  xLib6000Tests
//
//  Created by Douglas Adams on 2/15/20.
//

import Foundation
import Testing
@testable import xLib6000

extension RadioTests {
    // swiftlint:disable:next type_body_length - Keep existing members together for private storage access.
    struct OldApiTests {
      let connectAsGui = true
      let requiredVersion = "v1 || v2 OldApi"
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
                    discovery.discoveryPackets[0], program: "v2Tests", isGui: connectAsGui, logState: logState)
            sleep(2)
            Swift.print("***** Connected")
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
      // MARK: - AudioStream

      private var audioStreamStatus = "0x40000009 dax=3 slice=0 ip=10.0.1.107 port=4124"
      @Test func audioStreamParse() {
        let type = "AudioStream"

        Swift.print("\n-------------------- \(#function), " + requiredVersion + " --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isOldApi {

          if showInfoMessages { Swift.print("\n***** \(type) object requested") }

          AudioStream.parseStatus(radio!, Array(audioStreamStatus.keyValuesArray()), true)
          sleep(2)

          if let object = radio!.audioStreams["0x40000009".streamId!] {

            if showInfoMessages { Swift.print("***** \(type) object added\n") }

            #expect(object.id == "0x40000009".streamId!)

            #expect(object.daxChannel == 3, "daxChannel")
            #expect(object.ip == "10.0.1.107", "ip")
            #expect(object.port == 4124, "port")
            #expect(object.slice == radio!.slices["0".objectId!], "slice")

            if showInfoMessages { Swift.print("***** \(type) object parameters verified\n") }

          } else {
            Issue.record("----->>>>> \(type) object NOT added <<<<<-----")
          }

        } else {
          Issue.record("----->>>>> \(#function) skipped, requires \(requiredVersion) <<<<<-----")
        }
        disconnect()
      }

      // swiftlint:disable:next cyclomatic_complexity function_body_length - Hardware setup and teardown.
      @Test func audioStream() {
        let type = "AudioStream"
        var existingObjects = false

        Swift.print("\n-------------------- \(#function), " + requiredVersion + " --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isOldApi {

          if radio!.audioStreams.count > 0 {
            existingObjects = true
            if showInfoMessages { Swift.print("\n***** Existing \(type) object(s) removed") }

            // remove all
            radio!.audioStreams.forEach( {$0.value.remove() })
            sleep(2)
          }
          if radio!.audioStreams.count == 0 {

            if showInfoMessages && existingObjects { Swift.print("***** Existing \(type) object(s) removal confirmed") }

            if showInfoMessages { Swift.print("\n***** 1st \(type) object requested") }

            // ask for new
            radio!.requestAudioStream( "2")
            sleep(2)
            // verify added
            if radio!.audioStreams.count == 1 {

              if showInfoMessages { Swift.print("***** 1st \(type) object added\n") }

              if let object = radio!.audioStreams.first?.value {

                let firstId = object.id
    //            let clientHandle = object.clientHandle
                let daxChannel = object.daxChannel
                let ip = object.ip
                let port = object.port
                let slice = object.slice

                if showInfoMessages { Swift.print("***** 1st \(type) object parameters saved") }

                if showInfoMessages { Swift.print("\n***** 1st \(type) object removed") }

                // remove it
                radio!.audioStreams[firstId]!.remove()
                sleep(2)
                if radio!.audioStreams.count == 0 {

                  if showInfoMessages { Swift.print("***** 1st \(type) object removal confirmed\n") }

                  if showInfoMessages { Swift.print("***** 2nd \(type) object requested") }

                  // ask for new
                  radio!.requestAudioStream( "2")
                  sleep(2)
                  // verify added
                  if radio!.audioStreams.count == 1 {
                    if let object = radio!.audioStreams.first?.value {

                      if showInfoMessages { Swift.print("***** 2nd \(type) object added\n") }

    //                  #expect(object.clientHandle == clientHandle, "clientHandle")
                      #expect(object.daxChannel == daxChannel, "daxChannel")
                      #expect(object.ip == ip, "ip")
                      #expect(object.port == port, "port")
                      #expect(object.slice == slice, "slice")

                      if showInfoMessages { Swift.print("***** 2nd \(type) object parameters verified") }

                      let secondId = object.id

                      object.daxChannel = 4
                      object.ip = "12.2.3.218"
                      object.port = 4214
                      object.slice = radio!.slices["0".objectId!]

                      if showInfoMessages { Swift.print("\n***** 2nd \(type) object parameters modified") }

    //                  #expect(object.clientHandle == clientHandle, "clientHandle")
                      #expect(object.daxChannel == 4, "daxChannel")
                      #expect(object.ip == "12.2.3.218", "ip")
                      #expect(object.port == 4214, "port")
                      #expect(object.slice == radio!.slices["0".objectId!], "slice")

                      if showInfoMessages { Swift.print("***** 2nd \(type) object modified parameters verified\n") }

                      if showInfoMessages { Swift.print("\n***** 2nd \(type) object removed") }

                      // remove it
                      radio!.audioStreams[secondId]!.remove()
                      sleep(2)
                      if radio!.audioStreams.count == 0 {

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
        } else {
          Issue.record("----->>>>> \(#function) skipped, requires \(requiredVersion) <<<<<-----")
        }
        disconnect()
      }

      // ------------------------------------------------------------------------------
      // MARK: - IqStream

      private var iqStreamStatus_1 = "3 pan=0x0 rate=48000 capacity=16 available=16"
      @Test func iqStreamParse_1() {
        let type = "IqStream"

        Swift.print("\n-------------------- \(#function), " + requiredVersion + " --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isOldApi {

                if showInfoMessages {
                    Swift.print(
                        "\n***** NOTE: 'xLib Added' messages will not be seen since 'ip' is not included in this parse"
                    )
                }

          if showInfoMessages { Swift.print("\n***** \(type) object requested") }

          IqStream.parseStatus(radio!, Array(iqStreamStatus_1.keyValuesArray()), true)
          sleep(2)

          if let object = radio!.iqStreams["3".streamId!] {

            if showInfoMessages { Swift.print("***** \(type) object added\n") }

            #expect(object.id == "3".streamId!)

            #expect(object.available == 16, "available")
            #expect(object.capacity == 16, "capacity")
            #expect(object.pan == "0x0".streamId!, "pan")
            #expect(object.rate == 48_000, "rate")

            if showInfoMessages { Swift.print("***** \(type) object parameters verified\n") }

          } else {
            Issue.record("----->>>>> \(type) object NOT added <<<<<-----")
          }

        } else {
          Issue.record("----->>>>> \(#function) skipped, requires \(requiredVersion) <<<<<-----")
        }
        disconnect()
      }

        private var iqStreamStatus_2 =
            "3 daxiq=4 pan=0x0 rate=48000 ip=10.0.1.100 port=4992 streaming=1 capacity=16 available=16"
      @Test func iqStreamParse_2() {
        let type = "IqStream"

        Swift.print("\n-------------------- \(#function), " + requiredVersion + " --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isOldApi {

          if showInfoMessages { Swift.print("\n***** \(type) object requested") }

          IqStream.parseStatus(radio!, Array(iqStreamStatus_2.keyValuesArray()), true)
          sleep(2)

          if let object = radio!.iqStreams["3".streamId!] {

            if showInfoMessages { Swift.print("***** \(type) object added\n") }

            #expect(object.id == "3".streamId!)

            #expect(object.available == 16, "available")
            #expect(object.capacity == 16, "capacity")
            #expect(object.pan == "0x0".streamId!, "pan")
            #expect(object.rate == 48_000, "rate")
            #expect(object.ip == "10.0.1.100", "ip")
            #expect(object.port == 4992, "port")
            #expect(object.streaming == true, "streaming")

            if showInfoMessages { Swift.print("***** \(type) object parameters verified\n") }

          } else {
            Issue.record("----->>>>> \(type) object NOT added <<<<<-----")
          }

        } else {
          Issue.record("----->>>>> \(#function) skipped, requires \(requiredVersion) <<<<<-----")
        }
        disconnect()
      }

      private var iqStreamStatus_3 = "3 daxiq=4 pan=0x0 daxiq_rate=48000 capacity=16 available=16"
      @Test func iqStreamParse3() {
        let type = "IqStream"

        Swift.print("\n-------------------- \(#function), " + requiredVersion + " --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isOldApi {

                if showInfoMessages {
                    Swift.print(
                        "\n***** NOTE: 'xLib Added' messages will not be seen since 'ip' is not included in this parse"
                    )
                }

          if showInfoMessages { Swift.print("\n***** \(type) object requested") }

          IqStream.parseStatus(radio!, Array(iqStreamStatus_3.keyValuesArray()), true)
          sleep(2)

          if let object = radio!.iqStreams["3".streamId!] {

            if showInfoMessages { Swift.print("***** \(type) object added\n") }

            #expect(object.id == "3".streamId!)

            #expect(object.available == 16, "available")
            #expect(object.capacity == 16, "capacity")
            #expect(object.pan == "0x0".streamId!, "pan")
            #expect(object.rate == 48_000, "rate")

            if showInfoMessages { Swift.print("***** \(type) object parameters verified\n") }

          } else {
            Issue.record("----->>>>> \(type) object NOT added <<<<<-----")
          }

        } else {
          Issue.record("----->>>>> \(#function) skipped, requires \(requiredVersion) <<<<<-----")
        }
        disconnect()
      }

      // swiftlint:disable:next cyclomatic_complexity function_body_length - Hardware setup and teardown.
      @Test func iqStream() {
        let type = "IqStream"
        var existingObjects = false

        Swift.print("\n-------------------- \(#function), " + requiredVersion + " --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isOldApi {

          if radio!.iqStreams.count > 0 {
            existingObjects = true
            if showInfoMessages { Swift.print("\n***** Existing \(type) object(s) removed") }

            // remove all
            radio!.iqStreams.forEach( {$0.value.remove() })
            sleep(2)
          }
          if radio!.iqStreams.count == 0 {

            if showInfoMessages && existingObjects { Swift.print("***** Existing \(type) object(s) removed\n") }

            if showInfoMessages { Swift.print("\n***** 1st \(type) object requested") }

            // get new
            radio!.requestIqStream("3")
            sleep(2)
            // verify added
            if radio!.iqStreams.count == 1 {

              if let object = radio!.iqStreams.first?.value {

                if showInfoMessages { Swift.print("***** 1st \(type) object added\n") }

                let firstId            = object.id

                let available     = object.available
                let capacity      = object.capacity
                let channel       = object.daxIqChannel
                let pan           = object.pan
                let rate          = object.rate

                if showInfoMessages { Swift.print("***** 1st \(type) object parameters saved") }

                if showInfoMessages { Swift.print("\n***** 1st \(type) object removed") }

                // remove it
                radio!.iqStreams[firstId]!.remove()
                sleep(2)

                if radio!.iqStreams.count == 0 {

                  if showInfoMessages { Swift.print("***** 1st \(type) object removal confirmed") }

                  if showInfoMessages { Swift.print("\n***** 2nd \(type) object requested") }

                  // get new
                  radio!.requestIqStream("3")
                  sleep(2)
                  // verify added
                  if radio!.iqStreams.count == 1 {
                    if let object = radio!.iqStreams.first?.value {

                      if showInfoMessages { Swift.print("***** 2nd \(type) object added\n") }

                      let secondId = object.id

                      #expect(object.available == available, "available")
                      #expect(object.capacity == capacity, "capacity")
                      #expect(object.daxIqChannel == channel, "channel")
                      #expect(object.pan == pan, "pan")
                      #expect(object.rate == rate, "rate")

                      if showInfoMessages { Swift.print("***** 2nd \(type) object parameters verified") }

                      object.rate = rate * 2

                      if showInfoMessages { Swift.print("\n***** 2nd \(type) object parameters modified") }

                      #expect(object.available == available, "available")
                      #expect(object.capacity == capacity, "capacity")
                      #expect(object.daxIqChannel == channel, "channel")
                      #expect(object.pan == pan, "pan")
                      #expect(object.rate == rate * 2, "rate")

                      if showInfoMessages { Swift.print("***** 2nd \(type) object modified parameters verified") }

                      if showInfoMessages { Swift.print("\n***** 2nd \(type) object removed") }

                      // remove it
                      radio!.iqStreams[secondId]!.remove()
                      sleep(2)

                      if radio!.iqStreams.count == 0 {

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
            Issue.record("----->>>>> Existing \(type) object(s) NOT removed <<<<<-----")
          }
        } else {
          Issue.record("----->>>>> \(#function) skipped, requires \(requiredVersion) <<<<<-----")
        }
        disconnect()
      }

      // ------------------------------------------------------------------------------
      // MARK: - MicAudioStream

      private var micAudioStreamStatus = "0x04000009 in_use=1 ip=192.168.1.162 port=4991"
      @Test func micAudioStreamParse() {
        let type = "MicAudioStream"

        Swift.print("\n-------------------- \(#function), " + requiredVersion + " --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isOldApi {

          if showInfoMessages { Swift.print("\n***** \(type) object requested") }

          MicAudioStream.parseStatus(radio!, micAudioStreamStatus.keyValuesArray(), true)
          sleep(2)

          if let object = radio!.micAudioStreams["0x04000009".streamId!] {

            if showInfoMessages { Swift.print("***** \(type) object added\n") }

            #expect(object.id == "0x04000009".streamId!)

            #expect(object.ip == "192.168.1.162", "ip")
            #expect(object.port == 4991, "port")

            if showInfoMessages { Swift.print("***** \(type) object Properties verified\n") }

          } else {
            Issue.record("----->>>>> \(type) object NOT added <<<<<-----")
          }

        } else {
          Issue.record("----->>>>> \(#function) skipped, requires \(requiredVersion) <<<<<-----")
        }
        disconnect()
      }

      // swiftlint:disable:next cyclomatic_complexity function_body_length - Hardware setup and teardown.
      @Test func micAudioStream() {
        let type = "MicAudioStream"
        var existingObjects = false

        Swift.print("\n-------------------- \(#function), " + requiredVersion + " --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isOldApi {

          if radio!.micAudioStreams.count > 0 {
            existingObjects = true
            if showInfoMessages { Swift.print("\n***** Existing \(type) object(s) removed") }

            // remove all
            radio!.micAudioStreams.forEach( {$0.value.remove() })
            sleep(2)
          }
          if radio!.micAudioStreams.count == 0 {

            if showInfoMessages && existingObjects { Swift.print("***** Existing \(type) object(s) removed\n") }

            if showInfoMessages { Swift.print("\n***** 1st \(type) object requested") }

            // ask new
            radio!.requestMicAudioStream()
            sleep(2)

            // verify added
            if radio!.micAudioStreams.count == 1 {

              if showInfoMessages { Swift.print("***** 1st \(type) object added\n") }

              if let object = radio!.micAudioStreams.first?.value {

                let firstId = object.id

                let ip = object.ip
                let port = object.port

                if showInfoMessages { Swift.print("***** 1st \(type) object parameters saved") }

                if showInfoMessages { Swift.print("\n***** 1st \(type) object removed") }

                // remove it
                radio!.micAudioStreams[firstId]!.remove()
                sleep(2)

                if radio!.micAudioStreams.count == 0 {

                  if showInfoMessages { Swift.print("***** 1st \(type) object removal confirmed\n") }

                  if showInfoMessages { Swift.print("***** 2nd \(type)object requested") }

                  // ask new
                  radio!.requestMicAudioStream()
                  sleep(2)

                  // verify added
                  if radio!.micAudioStreams.count == 1 {
                    if let object = radio!.micAudioStreams.first?.value {

                      if showInfoMessages { Swift.print("***** 2nd \(type) object added\n") }

                      #expect(object.ip == ip, "ip")
                      #expect(object.port == port, "port")

                      if showInfoMessages { Swift.print("***** 2nd \(type) object parameters verified") }

                      let secondId = object.id

                      object.ip = "12.2.3.218"
                      object.port = 4214

                      if showInfoMessages { Swift.print("\n***** 2nd \(type) object parameters modified") }

                      #expect(object.ip == "12.2.3.218", "ip")
                      #expect(object.port == 4214, "port")

                      if showInfoMessages { Swift.print("***** 2nd \(type) object modified parameters verified") }

                      if showInfoMessages { Swift.print("\n***** 2nd \(type) object removed") }

                      // remove it
                      radio!.micAudioStreams[secondId]!.remove()
                      sleep(2)

                      if radio!.iqStreams.count == 0 {

                        if showInfoMessages { Swift.print("***** 2nd \(type) object removal confirmed\n") }

                      } else {
                        Issue.record("----->>>>> 2nd \(type) object removal FAILED <<<<<-----")
                      }
                    } else {
                      Issue.record("----->>>>> 2nd \(type) object removal FAILED <<<<<-----")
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
        } else {
          Issue.record("----->>>>> \(#function) skipped, requires \(requiredVersion) <<<<<-----")
        }
        disconnect()
      }

      // ------------------------------------------------------------------------------
      // MARK: - TxAudioStream

      private var txAudioStreamStatus = "0x84000000 in_use=1 dax_tx=0 ip=192.168.1.162 port=4991"

      @Test func txAudioStreamParse() {
        let type = "TxAudioStream"

        Swift.print("\n-------------------- \(#function), " + requiredVersion + " --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isOldApi {

          if showInfoMessages { Swift.print("\n***** \(type) object requested") }

            TxAudioStream.parseStatus(radio!, txAudioStreamStatus.keyValuesArray(), true)
            sleep(2)

            if let object = radio!.txAudioStreams["0x84000000".streamId!] {

              if showInfoMessages { Swift.print("***** \(type) object added\n") }

              #expect(object.ip == "192.168.1.162", "ip")
              #expect(object.port == 4991, "port")
              #expect(object.transmit == false, "transmit")

              if showInfoMessages { Swift.print("***** \(type) object Properties verified\n") }

            } else {
              Issue.record("----->>>>> \(type) object NOT added <<<<<-----")
            }
        } else {
          Issue.record("----->>>>> \(#function) skipped, requires \(requiredVersion) <<<<<-----")
        }
        disconnect()
      }

      // swiftlint:disable:next cyclomatic_complexity function_body_length - Hardware setup and teardown.
      @Test func txAudioStream() {
        let type = "TxAudioStream"
        var existingObjects = false

        Swift.print("\n-------------------- \(#function), " + requiredVersion + " --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isOldApi {

          if radio!.iqStreams.count > 0 {
            existingObjects = true
            if showInfoMessages { Swift.print("\n***** Existing \(type) object(s) removed") }

            // remove all
            radio!.iqStreams.forEach( {$0.value.remove() })
            sleep(2)
          }
          if radio!.txAudioStreams.count == 0 {

            if showInfoMessages && existingObjects { Swift.print("***** Existing \(type) object(s) removed\n") }

            if showInfoMessages { Swift.print("\n***** 1st \(type) object requested") }

            // ask for a new AudioStream
            radio!.requestTxAudioStream()
            sleep(2)

            // verify AudioStream added
            if radio!.txAudioStreams.count == 1 {

              if showInfoMessages { Swift.print("***** 1st \(type) object added\n") }

              if let object = radio!.txAudioStreams.first?.value {

                let firstId = object.id

                let transmit = object.transmit
                let ip = object.ip
                let port = object.port

                if showInfoMessages { Swift.print("***** 1st \(type) object parameters saved") }

                if showInfoMessages { Swift.print("\n***** 1st \(type) object removed") }

                // remove it
                radio!.txAudioStreams[firstId]!.remove()
                sleep(2)
                if radio!.txAudioStreams.count == 0 {

                  if showInfoMessages { Swift.print("***** 1st \(type) object removal confirmed\n") }

                  if showInfoMessages { Swift.print("***** 2nd \(type) object requested") }

                  // ask new
                  radio!.requestTxAudioStream()
                  sleep(2)

                  // verify added
                  if radio!.txAudioStreams.count == 1 {

                    if let object = radio!.txAudioStreams.first?.value {

                      if showInfoMessages { Swift.print("***** 2nd \(type) object added\n") }

                      #expect(object.transmit == transmit, "transmit")
                      #expect(object.ip == ip, "ip")
                      #expect(object.port == port, "port")

                      if showInfoMessages { Swift.print("***** 2nd \(type) object parameters verified\n") }

                      // change properties
                      let secondId = object.id

                      object.transmit = false
                      object.ip = "12.2.3.218"
                      object.port = 4214

                      if showInfoMessages { Swift.print("***** 2nd \(type) object parameters modified") }

                      // re-verify properties
                      #expect(object.transmit == false, "transmit")
                      #expect(object.ip == "12.2.3.218", "ip")
                      #expect(object.port == 4214, "port")

                      if showInfoMessages { Swift.print("***** 2nd \(type) object modified parameters verified\n") }

                      if showInfoMessages { Swift.print("***** 2nd \(type) object removed") }

                      // remove it
                      radio!.txAudioStreams[secondId]!.remove()
                      sleep(2)

                      if radio!.iqStreams.count == 0 {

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
        } else {
          Issue.record("----->>>>> \(#function) skipped, requires \(requiredVersion) <<<<<-----")
        }
        disconnect()
      }

      // ------------------------------------------------------------------------------
      // MARK: - Opus

      ///   Format:  <streamId, > <"ip", ip> <"port", port> <"opus_rx_stream_stopped", 1|0>  <"rx_on", 1|0> <"tx_on", 1|0>

      private let opusStatus = "0x50000000 ip=10.0.1.100 port=4993 opus_rx_stream_stopped=0 rx_on=0 tx_on=0"
      @Test func opusAudioStreamParse() {
        let type = "OpusAudioStream"

        Swift.print("\n-------------------- \(#function), " + requiredVersion + " --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isOldApi {

          if showInfoMessages { Swift.print("\n***** \(type) object requested") }

          OpusAudioStream.parseStatus(radio!, Array(opusStatus.keyValuesArray()), true)
          sleep(2)

          if let object = radio!.opusAudioStreams["0x50000000".streamId!] {

            if showInfoMessages { Swift.print("***** \(type) object added\n") }

            #expect(object.id == "0x50000000".streamId!)

            #expect(object.ip == "10.0.1.100", "ip")
            #expect(object.port == 4993, "port")
            #expect(object.rxStopped == false, "rxStopped")
            #expect(object.rxEnabled == false, "rxEnabled")
            #expect(object.txEnabled == false, "txEnabled")

            if showInfoMessages { Swift.print("***** \(type) object parameters verified\n") }

          } else {
            Issue.record("----->>>>> \(type) object NOT added <<<<<-----")
          }

        } else {
          Issue.record("----->>>>> \(#function) skipped, requires \(requiredVersion) <<<<<-----")
        }
        disconnect()
      }

      @Test func opusAudioStream() {
        let type = "OpusAudioStream"

        Swift.print("\n-------------------- \(#function), " + requiredVersion + " --------------------\n")

        let radio = discoverRadio(logState: .limited(to: [type + ".swift"]))
        guard radio != nil else { return }

        if radio!.version.isOldApi {

          // verify added
          if radio!.opusAudioStreams.count == 1 {

            if let object = radio!.opusAudioStreams.first?.value {

              if showInfoMessages { Swift.print("\n***** \(type) object found") }

              let rxStopped = object.rxStopped
              let rxEnabled = object.rxEnabled
              let txEnabled = object.txEnabled

              if showInfoMessages { Swift.print("\n***** \(type) object parameters saved") }

              object.ip = "10.0.1.100"
              object.port = 5_000
              object.rxStopped = !rxStopped
              object.rxEnabled = !rxEnabled
              object.txEnabled = !txEnabled

              if showInfoMessages { Swift.print("\n***** \(type) object parameters modified") }

              #expect(object.ip == "10.0.1.100", "ip")
              #expect(object.port == 5_000, "port")
              #expect(object.rxStopped == !rxStopped, "rxStopped")
              #expect(object.rxEnabled == !rxEnabled, "rxEnabled")
              #expect(object.txEnabled == !txEnabled, "txEnabled")

              if showInfoMessages { Swift.print("***** \(type) object modified parameters verified\n") }

            } else {
              Issue.record("----->>>>> \(type) object NOT found <<<<<-----")
            }
          } else {
            Issue.record("----->>>>> \(type) object does NOT exist <<<<<-----")
          }

        } else {
          Issue.record("----->>>>> \(#function) skipped, requires \(requiredVersion) <<<<<-----")
        }
        disconnect()
      }
    }
    // swiftlint:disable:this file_length - Keep the existing OldApiTests implementation together.
}
