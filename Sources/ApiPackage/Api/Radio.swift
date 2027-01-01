//
//  Radio.swift
//  xLib6000
//
//  Created by Douglas Adams on 8/15/15.
//  Copyright © 2015 Douglas Adams & Mario Illgen. All rights reserved.
//

import Foundation

// swiftlint:disable type_body_length - Keep existing members together for private storage access.
//// Radio Class implementation
///
///      as the object analog to the Radio (hardware), manages the use of all of
///      the other model objects
///
public final class Radio: NSObject, StaticModel, ApiDelegate {
// swiftlint:enable type_body_length

    // --------------------------------------------------------------------------------
    // Aliases

    public typealias AntennaPort              = String
    public typealias FilterMode               = String
    public typealias MicrophonePort           = String
    public typealias RfGainValue              = String

    // MARK: - Public properties

    // Object Collections
    @LockedValue public var amplifiers: [AmplifierId: Amplifier] = [:]
    @LockedValue public var audioStreams: [AudioStreamId: AudioStream] = [:]
    @LockedValue public var bandSettings: [BandId: BandSetting] = [:]
    @LockedValue public var daxIqStreams: [DaxIqStreamId: DaxIqStream] = [:]
    @LockedValue public var daxMicAudioStreams: [DaxMicStreamId: DaxMicAudioStream] = [:]
    @LockedValue public var daxRxAudioStreams: [DaxRxStreamId: DaxRxAudioStream] = [:]
    @LockedValue public var daxTxAudioStreams: [DaxTxStreamId: DaxTxAudioStream] = [:]
    @LockedValue public var equalizers: [Equalizer.EqType: Equalizer] = [:]
    @LockedValue public var iqStreams: [DaxIqStreamId: IqStream] = [:]
    @LockedValue public var memories: [MemoryId: Memory] = [:]
    @LockedValue public var meters: [MeterId: Meter] = [:]
    @LockedValue public var micAudioStreams: [DaxMicStreamId: MicAudioStream] = [:]
    @LockedValue public var opusAudioStreams: [OpusStreamId: OpusAudioStream] = [:]
    @LockedValue public var panadapters: [PanadapterStreamId: Panadapter] = [:]
    @LockedValue public var profiles: [ProfileId: Profile] = [:]
    @LockedValue public var remoteRxAudioStreams: [RemoteRxStreamId: RemoteRxAudioStream] = [:]
    @LockedValue public var remoteTxAudioStreams: [RemoteTxStreamId: RemoteTxAudioStream] = [:]
    @LockedValue public var replyHandlers: [SequenceNumber: ReplyTuple] = [:]
    @LockedValue public var slices: [SliceId: Slice] = [:]
    @LockedValue public var tnfs: [TnfId: Tnf] = [:]
    @LockedValue public var txAudioStreams: [TxStreamId: TxAudioStream] = [:]
    @LockedValue public var usbCables: [UsbCableId: UsbCable] = [:]
    @LockedValue public var waterfalls: [WaterfallStreamId: Waterfall] = [:]
    @LockedValue public var xvtrs: [XvtrId: Xvtr] = [:]

    // Static models
    @objc dynamic public private(set) var atu: Atu!
    @objc dynamic public private(set) var cwx: Cwx!
    @objc dynamic public private(set) var gps: Gps!
    @objc dynamic public private(set) var interlock: Interlock!
    @objc dynamic public private(set) var transmit: Transmit!
    @objc dynamic public private(set) var wan: Wan!
    @objc dynamic public private(set) var waveform: Waveform!

    @objc dynamic public private(set) var antennaList: [AntennaPort] {
        get { storage[\.antennaList] }
        set { storage.update(self, \.antennaList, \.antennaList, newValue) }
    }
    @objc dynamic public private(set) var micList: [MicrophonePort] {
        get { storage[\.micList] }
        set { storage.update(self, \.micList, \.micList, newValue) }
    }
    @objc dynamic public private(set) var rfGainList: [RfGainValue] {
        get { storage[\.rfGainList] }
        set { storage.update(self, \.rfGainList, \.rfGainList, newValue) }
    }
    @objc dynamic public private(set) var sliceList: [SliceId] {
        get { storage[\.sliceList] }
        set { storage.update(self, \.sliceList, \.sliceList, newValue) }
    }

    @objc dynamic public private(set) var netCwStream: NetCwStream!

    // Read-only radio status, static network settings, and capabilities
    @objc dynamic public var alpha: Bool { storage[\.alpha] }
    @objc dynamic public var lowLatencyDigitalModes: Bool { storage[\.lowLatencyDigitalModes] }
    @objc dynamic public var mfEnable: Bool { storage[\.mfEnable] }
    @objc dynamic public var autoSave: Bool { storage[\.autoSave] }
    @objc dynamic public var externalPaAllowed: Bool { storage[\.externalPaAllowed] }
    @objc dynamic public var debugFakePaOvertemp: Bool { storage[\.debugFakePaOvertemp] }
    @objc dynamic public var debugFakePaSwrFault: Bool { storage[\.debugFakePaSwrFault] }
    @objc dynamic public var staticDns: String { storage[\.staticDns] }
    @objc dynamic public var toneBurst1750: Bool { storage[\.toneBurst1750] }
    @objc dynamic public var diversityAllowed: Bool { storage[\.diversityAllowed] }
    @objc dynamic public var iaruRegion: Int { storage[\.iaruRegion] }
    @objc dynamic public var cwDecodeAvailable: Bool { storage[\.cwDecodeAvailable] }

    // Shadowed properties that send commands
    @objc dynamic public var apfEnabled: Bool {
        get { _apfEnabled }
        set { storage.update(self, \.apfEnabled, \.apfEnabled, newValue) { apfCmd( .mode, newValue.as1or0) } }
    }
    @objc dynamic public var apfQFactor: Int {
        get { _apfQFactor }
        set { storage.update(self, \.apfQFactor, \.apfQFactor, newValue) { apfCmd( .qFactor, newValue) } }
    }
    @objc dynamic public var apfGain: Int {
        get { _apfGain }
        set { storage.update(self, \.apfGain, \.apfGain, newValue) { apfCmd( .gain, newValue) } }
    }
    // Changing backlight updates local storage only.
    @objc dynamic public var backlight: Int {
        get { _backlight }
        set { storage.update(self, \.backlight, \.backlight, newValue) }
    }
    @objc dynamic public var bandPersistenceEnabled: Bool {
        get { _bandPersistenceEnabled }
        set {
            storage.update(self, \.bandPersistenceEnabled, \.bandPersistenceEnabled, newValue) {
                radioSetCmd(.bandPersistenceEnabled, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var binauralRxEnabled: Bool {
        get { _binauralRxEnabled }
        set {
            storage.update(self, \.binauralRxEnabled, \.binauralRxEnabled, newValue) {
                radioSetCmd(.binauralRxEnabled, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var boundClientId: String? {
        get { _boundClientId }
        set {
            storage.update(self, \.boundClientId, \.boundClientId, newValue) {
                if let newValue { bindGuiClient(newValue) }
            }
        }
    }
    @objc dynamic public var calFreq: Hz {
        get { _calFreq }
        set { storage.update(self, \.calFreq, \.calFreq, newValue) { radioSetCmd( .calFreq, newValue.hzToMhz) } }
    }
    @objc dynamic public var callsign: String {
        get { _callsign }
        set { storage.update(self, \.callsign, \.callsign, newValue) { radioCmd( .callsign, newValue) } }
    }
    @objc dynamic public var enforcePrivateIpEnabled: Bool {
        get { _enforcePrivateIpEnabled }
        set {
            storage.update(self, \.enforcePrivateIpEnabled, \.enforcePrivateIpEnabled, newValue) {
                radioSetCmd(.enforcePrivateIpEnabled, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var filterCwAutoEnabled: Bool {
        get { _filterCwAutoEnabled }
        set {
            storage.update(self, \.filterCwAutoEnabled, \.filterCwAutoEnabled, newValue) {
                radioFilterCmd(.cw, .autoLevel, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var filterDigitalAutoEnabled: Bool {
        get { _filterDigitalAutoEnabled }
        set {
            storage.update(self, \.filterDigitalAutoEnabled, \.filterDigitalAutoEnabled, newValue) {
                radioFilterCmd(.digital, .autoLevel, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var filterVoiceAutoEnabled: Bool {
        get { _filterVoiceAutoEnabled }
        set {
            storage.update(self, \.filterVoiceAutoEnabled, \.filterVoiceAutoEnabled, newValue) {
                radioFilterCmd(.voice, .autoLevel, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var filterCwLevel: Int {
        get { _filterCwLevel }
        set {
            storage.update(self, \.filterCwLevel, \.filterCwLevel, newValue) {
                radioFilterCmd(.cw, .level, newValue)
            }
        }
    }
    @objc dynamic public var filterDigitalLevel: Int {
        get { _filterDigitalLevel }
        set {
            storage.update(self, \.filterDigitalLevel, \.filterDigitalLevel, newValue) {
                radioFilterCmd(.digital, .level, newValue)
            }
        }
    }
    @objc dynamic public var filterVoiceLevel: Int {
        get { _filterVoiceLevel }
        set {
            storage.update(self, \.filterVoiceLevel, \.filterVoiceLevel, newValue) {
                radioFilterCmd(.voice, .level, newValue)
            }
        }
    }
    @objc dynamic public var freqErrorPpb: Int {
        get { _freqErrorPpb }
        set { storage.update(self, \.freqErrorPpb, \.freqErrorPpb, newValue) { radioSetCmd( .freqErrorPpb, newValue) } }
    }
    @objc dynamic public var frontSpeakerMute: Bool {
        get { _frontSpeakerMute }
        set {
            storage.update(self, \.frontSpeakerMute, \.frontSpeakerMute, newValue) {
                radioSetCmd(.frontSpeakerMute, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var fullDuplexEnabled: Bool {
        get { _fullDuplexEnabled }
        set {
            storage.update(self, \.fullDuplexEnabled, \.fullDuplexEnabled, newValue) {
                radioSetCmd(.fullDuplexEnabled, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var headphoneGain: Int {
        get { _headphoneGain }
        set {
            storage.update(self, \.headphoneGain, \.headphoneGain, newValue) {
                mixerCmd("headphone gain", newValue)
            }
        }
    }
    @objc dynamic public var headphoneMute: Bool {
        get { _headphoneMute }
        set {
            storage.update(self, \.headphoneMute, \.headphoneMute, newValue) {
                mixerCmd("headphone mute", newValue.as1or0)
            }
        }
    }
    @objc dynamic public var lineoutGain: Int {
        get { _lineoutGain }
        set { storage.update(self, \.lineoutGain, \.lineoutGain, newValue) { mixerCmd( "lineout gain", newValue) } }
    }
    @objc dynamic public var lineoutMute: Bool {
        get { _lineoutMute }
        set {
            storage.update(self, \.lineoutMute, \.lineoutMute, newValue) {
                mixerCmd("lineout mute", newValue.as1or0)
            }
        }
    }
    @objc dynamic public var localPtt: Bool {
        get { _localPtt }
        set { if _localPtt != newValue { }}}          // Writes are ignored.
    @objc dynamic public var mox: Bool {
        get { _mox }
        set { storage.update(self, \.mox, \.mox, newValue) { xmitCmd( newValue.as1or0) } }
    }
    @objc dynamic public var muteLocalAudio: Bool {
        get { _muteLocalAudio }
        set {
            storage.update(self, \.muteLocalAudio, \.muteLocalAudio, newValue) {
                radioSetCmd("mute_local_audio", newValue.as1or0)
            }
        }
    }
    @objc dynamic public var nickname: String {
        get { _nickname }
        set { storage.update(self, \.nickname, \.nickname, newValue) { radioCmd("name", newValue) } }
    }
    @objc dynamic public var oscillator: String {
        get { _oscillator }
        set { if _oscillator != newValue {  }}}       // Writes are ignored.
    @objc dynamic public var program: String {
        get { _program }
        set { if _program != newValue {  }}}        // Writes are ignored.
    @objc dynamic public var radioScreenSaver: String {
        get { _radioScreenSaver }
        set {
            storage.update(self, \.radioScreenSaver, \.radioScreenSaver, newValue) {
                radioCmd("screensaver", newValue)
            }
        }
    }
    @objc dynamic public var remoteOnEnabled: Bool {
        get { _remoteOnEnabled }
        set {
            storage.update(self, \.remoteOnEnabled, \.remoteOnEnabled, newValue) {
                radioSetCmd(.remoteOnEnabled, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var rttyMark: Int {
        get { _rttyMark }
        set { storage.update(self, \.rttyMark, \.rttyMark, newValue) { radioSetCmd( .rttyMark, newValue) } }
    }
    @objc dynamic public var snapTuneEnabled: Bool {
        get { _snapTuneEnabled }
        set {
            storage.update(self, \.snapTuneEnabled, \.snapTuneEnabled, newValue) {
                radioSetCmd(.snapTuneEnabled, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var startCalibration: Bool {
        get { _startCalibration }
        set {
            storage.update(self, \.startCalibration, \.startCalibration, newValue) {
                if newValue { radioCmd("pll_start", "") }
            }
        }
    }
    @objc dynamic public var staticGateway: String {
        get { _staticGateway }
        set { storage.update(self, \.staticGateway, \.staticGateway, newValue) }
    }
    @objc dynamic public var staticIp: String {
        get { _staticIp }
        set { storage.update(self, \.staticIp, \.staticIp, newValue) }
    }
    @objc dynamic public var staticNetmask: String {
        get { _staticNetmask }
        set { storage.update(self, \.staticNetmask, \.staticNetmask, newValue) }
    }
    @objc dynamic public var station: String {
        get { _station }
        set { if _station != newValue {  }}}       // Writes are ignored.
    @objc dynamic public var tnfsEnabled: Bool {
        get { _tnfsEnabled }
        set {
            storage.update(self, \.tnfsEnabled, \.tnfsEnabled, newValue) {
                radioSetCmd(.tnfsEnabled, newValue.asTrueFalse)
            }
        }
    }

    @objc dynamic public var atuPresent: Bool { _atuPresent }
    @objc dynamic public var availablePanadapters: Int { _availablePanadapters }
    @objc dynamic public var availableSlices: Int { _availableSlices }
    @objc dynamic public var chassisSerial: String { _chassisSerial }
    @objc dynamic public var clientIp: String { _clientIp }
    @objc dynamic public var daxIqAvailable: Int { _daxIqAvailable }
    @objc dynamic public var daxIqCapacity: Int { _daxIqCapacity }
    @objc dynamic public var extPresent: Bool { _extPresent }
    @objc dynamic public var fpgaMbVersion: String { _fpgaMbVersion }
    @objc dynamic public var gateway: String { _gateway }
    @objc dynamic public var gpsPresent: Bool { _gpsPresent }
    @objc dynamic public var gpsdoPresent: Bool { _gpsdoPresent }
    @objc dynamic public var ipAddress: String { _ipAddress }
    @objc dynamic public var location: String { _location }
    @objc dynamic public var locked: Bool { _locked }
    @objc dynamic public var macAddress: String { _macAddress }
    @objc dynamic public var netmask: String { _netmask }
    @objc dynamic public var numberOfScus: Int { _numberOfScus }
    @objc dynamic public var numberOfSlices: Int { _numberOfSlices }
    @objc dynamic public var numberOfTx: Int { _numberOfTx }
    @objc dynamic public var picDecpuVersion: String { _picDecpuVersion }
    @objc dynamic public var psocMbPa100Version: String { _psocMbPa100Version }
    @objc dynamic public var psocMbtrxVersion: String { _psocMbtrxVersion }
    @objc dynamic public var radioModel: String { _radioModel }
    @objc dynamic public var radioOptions: String { _radioOptions }
    @objc dynamic public var region: String { _region }
    @objc dynamic public var serialNumber: String { packet.serialNumber }
    @objc dynamic public var setting: String { _setting }
    @objc dynamic public var smartSdrMB: String { _smartSdrMB }
    @objc dynamic public var state: String { _state }
    @objc dynamic public var softwareVersion: String { _softwareVersion }
    @objc dynamic public var tcxoPresent: Bool { _tcxoPresent }

    @LockedValue public var packet: DiscoveryPacket
    public               let version: Version
    @LockedValue public private(set)  var sliceErrors          = [String]()  // milliHz
    @LockedValue public private(set)  var uptime               = 0
    @LockedValue public private(set)  var radioType: RadioType? = .flex6700

    public enum RadioType: String, Sendable {
        case flex6300   = "flex-6300"
        case flex6400   = "flex-6400"
        case flex6400m  = "flex-6400m"
        case flex6500   = "flex-6500"
        case flex6600   = "flex-6600"
        case flex6600m  = "flex-6600m"
        case flex6700   = "flex-6700"
    }

    public struct FilterSpec: Sendable {
        var filterHigh: Int
        var filterLow: Int
        var label: String
        var mode: String
        var txFilterHigh: Int
        var txFilterLow: Int
    }
    public struct TxFilter: Sendable {
        var high     = 0
        var low      = 0
    }

    // MARK: - Internal properties

    var _apfEnabled: Bool {
        get { storage[\.apfEnabled] }
        set { storage.update(self, \.apfEnabled, \.apfEnabled, newValue) }
    }
    var _apfQFactor: Int {
        get { storage[\.apfQFactor] }
        set { storage.update(self, \.apfQFactor, \.apfQFactor, newValue) }
    }
    var _apfGain: Int {
        get { storage[\.apfGain] }
        set { storage.update(self, \.apfGain, \.apfGain, newValue) }
    }
    var _availablePanadapters: Int {
        get { storage[\.availablePanadapters] }
        set { storage.update(self, \.availablePanadapters, \.availablePanadapters, newValue) }
    }
    var _availableSlices: Int {
        get { storage[\.availableSlices] }
        set { storage.update(self, \.availableSlices, \.availableSlices, newValue) }
    }
    var _backlight: Int {
        get { storage[\.backlight] }
        set { storage.update(self, \.backlight, \.backlight, newValue) }
    }
    var _bandPersistenceEnabled: Bool {
        get { storage[\.bandPersistenceEnabled] }
        set { storage.update(self, \.bandPersistenceEnabled, \.bandPersistenceEnabled, newValue) }
    }
    var _binauralRxEnabled: Bool {
        get { storage[\.binauralRxEnabled] }
        set { storage.update(self, \.binauralRxEnabled, \.binauralRxEnabled, newValue) }
    }
    var _boundClientId: String? {                          // (V3 only)
        get { storage[\.boundClientId] }
        set { storage.update(self, \.boundClientId, \.boundClientId, newValue) }
    }
    var _calFreq: Int {
        get { storage[\.calFreq] }
        set { storage.update(self, \.calFreq, \.calFreq, newValue) }
    }
    var _callsign: String {
        get { storage[\.callsign] }
        set { storage.update(self, \.callsign, \.callsign, newValue) }
    }
    var _chassisSerial: String {
        get { storage[\.chassisSerial] }
        set { storage.update(self, \.chassisSerial, \.chassisSerial, newValue) }
    }
    var _clientIp: String {
        get { storage[\.clientIp] }
        set { storage.update(self, \.clientIp, \.clientIp, newValue) }
    }
    var _daxIqAvailable: Int {
        get { storage[\.daxIqAvailable] }
        set { storage.update(self, \.daxIqAvailable, \.daxIqAvailable, newValue) }
    }
    var _daxIqCapacity: Int {
        get { storage[\.daxIqCapacity] }
        set { storage.update(self, \.daxIqCapacity, \.daxIqCapacity, newValue) }
    }
    var _enforcePrivateIpEnabled: Bool {
        get { storage[\.enforcePrivateIpEnabled] }
        set { storage.update(self, \.enforcePrivateIpEnabled, \.enforcePrivateIpEnabled, newValue) }
    }
    var _extPresent: Bool {
        get { storage[\.extPresent] }
        set { storage.update(self, \.extPresent, \.extPresent, newValue) }
    }
    var _filterCwAutoEnabled: Bool {
        get { storage[\.filterCwAutoEnabled] }
        set { storage.update(self, \.filterCwAutoEnabled, \.filterCwAutoEnabled, newValue) }
    }
    var _filterDigitalAutoEnabled: Bool {
        get { storage[\.filterDigitalAutoEnabled] }
        set { storage.update(self, \.filterDigitalAutoEnabled, \.filterDigitalAutoEnabled, newValue) }
    }
    var _filterVoiceAutoEnabled: Bool {
        get { storage[\.filterVoiceAutoEnabled] }
        set { storage.update(self, \.filterVoiceAutoEnabled, \.filterVoiceAutoEnabled, newValue) }
    }
    var _filterCwLevel: Int {
        get { storage[\.filterCwLevel] }
        set { storage.update(self, \.filterCwLevel, \.filterCwLevel, newValue) }
    }
    var _filterDigitalLevel: Int {
        get { storage[\.filterDigitalLevel] }
        set { storage.update(self, \.filterDigitalLevel, \.filterDigitalLevel, newValue) }
    }
    var _filterVoiceLevel: Int {
        get { storage[\.filterVoiceLevel] }
        set { storage.update(self, \.filterVoiceLevel, \.filterVoiceLevel, newValue) }
    }
    var _fpgaMbVersion: String {
        get { storage[\.fpgaMbVersion] }
        set { storage.update(self, \.fpgaMbVersion, \.fpgaMbVersion, newValue) }
    }
    var _freqErrorPpb: Int {
        get { storage[\.freqErrorPpb] }
        set { storage.update(self, \.freqErrorPpb, \.freqErrorPpb, newValue) }
    }
    var _frontSpeakerMute: Bool {
        get { storage[\.frontSpeakerMute] }
        set { storage.update(self, \.frontSpeakerMute, \.frontSpeakerMute, newValue) }
    }
    var _fullDuplexEnabled: Bool {
        get { storage[\.fullDuplexEnabled] }
        set { storage.update(self, \.fullDuplexEnabled, \.fullDuplexEnabled, newValue) }
    }
    var _gateway: String {
        get { storage[\.gateway] }
        set { storage.update(self, \.gateway, \.gateway, newValue) }
    }
    var _gpsdoPresent: Bool {
        get { storage[\.gpsdoPresent] }
        set { storage.update(self, \.gpsdoPresent, \.gpsdoPresent, newValue) }
    }
    var _headphoneGain: Int {
        get { storage[\.headphoneGain] }
        set { storage.update(self, \.headphoneGain, \.headphoneGain, newValue) }
    }
    var _headphoneMute: Bool {
        get { storage[\.headphoneMute] }
        set { storage.update(self, \.headphoneMute, \.headphoneMute, newValue) }
    }
    var _ipAddress: String {
        get { storage[\.ipAddress] }
        set { storage.update(self, \.ipAddress, \.ipAddress, newValue) }
    }
    var _location: String {
        get { storage[\.location] }
        set { storage.update(self, \.location, \.location, newValue) }
    }
    var _macAddress: String {
        get { storage[\.macAddress] }
        set { storage.update(self, \.macAddress, \.macAddress, newValue) }
    }
    var _lineoutGain: Int {
        get { storage[\.lineoutGain] }
        set { storage.update(self, \.lineoutGain, \.lineoutGain, newValue) }
    }
    var _lineoutMute: Bool {
        get { storage[\.lineoutMute] }
        set { storage.update(self, \.lineoutMute, \.lineoutMute, newValue) }
    }
    var _localPtt: Bool {              // (V3 only)
        get { storage[\.localPtt] }
        set { storage.update(self, \.localPtt, \.localPtt, newValue) }
    }
    var _locked: Bool {
        get { storage[\.locked] }
        set { storage.update(self, \.locked, \.locked, newValue) }
    }
    var _mox: Bool {
        get { storage[\.mox] }
        set { storage.update(self, \.mox, \.mox, newValue) }
    }
    var _muteLocalAudio: Bool {
        get { storage[\.muteLocalAudio] }
        set { storage.update(self, \.muteLocalAudio, \.muteLocalAudio, newValue) }
    }
    var _netmask: String {
        get { storage[\.netmask] }
        set { storage.update(self, \.netmask, \.netmask, newValue) }
    }
    var _nickname: String {
        get { storage[\.nickname] }
        set { storage.update(self, \.nickname, \.nickname, newValue) }
    }
    var _numberOfScus: Int {
        get { storage[\.numberOfScus] }
        set { storage.update(self, \.numberOfScus, \.numberOfScus, newValue) }
    }
    var _numberOfSlices: Int {
        get { storage[\.numberOfSlices] }
        set { storage.update(self, \.numberOfSlices, \.numberOfSlices, newValue) }
    }
    var _numberOfTx: Int {
        get { storage[\.numberOfTx] }
        set { storage.update(self, \.numberOfTx, \.numberOfTx, newValue) }
    }
    var _oscillator: String {
        get { storage[\.oscillator] }
        set { storage.update(self, \.oscillator, \.oscillator, newValue) }
    }
    var _picDecpuVersion: String {
        get { storage[\.picDecpuVersion] }
        set { storage.update(self, \.picDecpuVersion, \.picDecpuVersion, newValue) }
    }
    var _program: String {
        get { storage[\.program] }
        set { storage.update(self, \.program, \.program, newValue) }
    }
    var _psocMbPa100Version: String {
        get { storage[\.psocMbPa100Version] }
        set { storage.update(self, \.psocMbPa100Version, \.psocMbPa100Version, newValue) }
    }
    var _psocMbtrxVersion: String {
        get { storage[\.psocMbtrxVersion] }
        set { storage.update(self, \.psocMbtrxVersion, \.psocMbtrxVersion, newValue) }
    }
    var _radioModel: String {
        get { storage[\.radioModel] }
        set { storage.update(self, \.radioModel, \.radioModel, newValue) }
    }
    var _radioOptions: String {
        get { storage[\.radioOptions] }
        set { storage.update(self, \.radioOptions, \.radioOptions, newValue) }
    }
    var _radioScreenSaver: String {
        get { storage[\.radioScreenSaver] }
        set { storage.update(self, \.radioScreenSaver, \.radioScreenSaver, newValue) }
    }
    var _region: String {
        get { storage[\.region] }
        set { storage.update(self, \.region, \.region, newValue) }
    }
    var _remoteOnEnabled: Bool {
        get { storage[\.remoteOnEnabled] }
        set { storage.update(self, \.remoteOnEnabled, \.remoteOnEnabled, newValue) }
    }
    var _rttyMark: Int {
        get { storage[\.rttyMark] }
        set { storage.update(self, \.rttyMark, \.rttyMark, newValue) }
    }
    var _setting: String {
        get { storage[\.setting] }
        set { storage.update(self, \.setting, \.setting, newValue) }
    }
    var _smartSdrMB: String {
        get { storage[\.smartSdrMB] }
        set { storage.update(self, \.smartSdrMB, \.smartSdrMB, newValue) }
    }
    var _snapTuneEnabled: Bool {
        get { storage[\.snapTuneEnabled] }
        set { storage.update(self, \.snapTuneEnabled, \.snapTuneEnabled, newValue) }
    }
    var _softwareVersion: String {
        get { storage[\.softwareVersion] }
        set { storage.update(self, \.softwareVersion, \.softwareVersion, newValue) }
    }
    var _startCalibration: Bool {
        get { storage[\.startCalibration] }
        set { storage.update(self, \.startCalibration, \.startCalibration, newValue) }
    }
    var _state: String {
        get { storage[\.state] }
        set { storage.update(self, \.state, \.state, newValue) }
    }
    var _staticGateway: String {
        get { storage[\.staticGateway] }
        set { storage.update(self, \.staticGateway, \.staticGateway, newValue) }
    }
    var _staticIp: String {
        get { storage[\.staticIp] }
        set { storage.update(self, \.staticIp, \.staticIp, newValue) }
    }
    var _staticNetmask: String {
        get { storage[\.staticNetmask] }
        set { storage.update(self, \.staticNetmask, \.staticNetmask, newValue) }
    }
    var _station: String {           // (V3 only)
        get { storage[\.station] }
        set { storage.update(self, \.station, \.station, newValue) }
    }
    var _tcxoPresent: Bool {
        get { storage[\.tcxoPresent] }
        set { storage.update(self, \.tcxoPresent, \.tcxoPresent, newValue) }
    }
    var _tnfsEnabled: Bool {
        get { storage[\.tnfsEnabled] }
        set { storage.update(self, \.tnfsEnabled, \.tnfsEnabled, newValue) }
    }

    enum ClientToken: String {
        case host
        case id                       = "client_id"
        case ip
        case localPttEnabled          = "local_ptt"
        case program
        case station
    }
    enum DisplayToken: String {
        case panadapter               = "pan"
        case waterfall
    }
    enum EqApfToken: String {
        case gain
        case mode
        case qFactor
    }
    enum InfoToken: String {
        case toneBurst1750 = "1750_tone_burst"
        case diversityAllowed = "diversity_allowed"
        case iaruRegion = "iaru_region"
        case cwDecodeAvailable = "cw_decode_available"
        case atuPresent               = "atu_present"
        case callsign
        case chassisSerial            = "chassis_serial"
        case gateway
        case gps
        case ipAddress                = "ip"
        case location
        case macAddress               = "mac"
        case model
        case netmask
        case name
        case numberOfScus             = "num_scu"
        case numberOfSlices           = "num_slice"
        case numberOfTx               = "num_tx"
        case options
        case region
        case screensaver
        case softwareVersion          = "software_ver"
    }
    enum RadioToken: String {
        case alpha
        case lowLatencyDigitalModes = "low_latency_digital_modes"
        case mfEnable = "mf_enable"
        case autoSave = "auto_save"
        case externalPaAllowed = "external_pa_allowed"
        case debugFakePaOvertemp = "debug_fake_pa_overtemp"
        case debugFakePaSwrFault = "debug_fake_pa_swr_fault"
        case backlight
        case bandPersistenceEnabled   = "band_persistence_enabled"
        case binauralRxEnabled        = "binaural_rx"
        case calFreq                  = "cal_freq"
        case callsign
        case daxIqAvailable           = "daxiq_available"
        case daxIqCapacity            = "daxiq_capacity"
        case enforcePrivateIpEnabled  = "enforce_private_ip_connections"
        case freqErrorPpb             = "freq_error_ppb"
        case frontSpeakerMute         = "front_speaker_mute"
        case fullDuplexEnabled        = "full_duplex_enabled"
        case headphoneGain            = "headphone_gain"
        case headphoneMute            = "headphone_mute"
        case lineoutGain              = "lineout_gain"
        case lineoutMute              = "lineout_mute"
        case muteLocalAudio           = "mute_local_audio_when_remote"
        case nickname
        case panadapters
        case pllDone                  = "pll_done"
        case remoteOnEnabled          = "remote_on_enabled"
        case rttyMark                 = "rtty_mark_default"
        case slices
        case snapTuneEnabled          = "snap_tune_enabled"
        case tnfsEnabled              = "tnf_enabled"
    }
    enum RadioTokenCategory: String {
        case filterSharpness  = "filter_sharpness"
        case staticNetParams  = "static_net_params"
        case oscillator
    }
    enum RadioFilterSharpness: String {
        case cw
        case digital
        case voice
        case autoLevel        = "auto_level"
        case level
    }
    enum RadioStaticNet: String {
        case staticDns = "dns"
        case gateway
        case ip
        case netmask
    }
    enum RadioOscillator: String {
        case extPresent       = "ext_present"
        case gpsdoPresent     = "gpsdo_present"
        case locked
        case setting
        case state
        case tcxoPresent      = "tcxo_present"
    }
    enum StatusToken: String {
        case amplifier
        case audioStream      = "audio_stream"  // (pre V3 only)
        case atu
        case client
        case cwx
        case daxiq      // obsolete token, included to prevent log messages
        case display
        case eq
        case file
        case gps
        case interlock
        case memory
        case meter
        case micAudioStream   = "mic_audio_stream"  // (pre V3 only)
        case mixer
        case opusStream       = "opus_stream"
        case profile
        case radio
        case slice
        case stream
        case tnf
        case transmit
        case turf
        case txAudioStream    = "tx_audio_stream"  // (pre V3 only)
        case usbCable         = "usb_cable"
        case wan
        case waveform
        case xvtr
    }
    enum VersionToken: String {
        case fpgaMb           = "fpga-mb"
        case psocMbPa100      = "psoc-mbpa100"
        case psocMbTrx        = "psoc-mbtrx"
        case smartSdrMB       = "smartsdr-mb"
        case picDecpu         = "pic-decpu"
    }
    enum ClientTokenV3Connection: String {
        case clientId         = "client_id"
        case localPttEnabled  = "local_ptt"
        case program
        case station
    }
    enum ClientTokenV3Disconnection: String {
        case duplicateClientId     = "duplicate_client_id"
        case forced
        case wanValidationFailed   = "wan_validation_failed"
    }
    enum StreamTypeNew: String {
        case daxIq            = "dax_iq"
        case daxMic           = "dax_mic"
        case daxRx            = "dax_rx"
        case daxTx            = "dax_tx"
        case remoteRx         = "remote_audio_rx"
        case remoteTx         = "remote_audio_tx"
    }
    enum StreamTypeOld: String {
        case audio
        case iq               = "daxiq"
        case micAudio
        case txAudio
    }

    // MARK: - Private properties

    private struct Storage {
        var alpha = false
        var lowLatencyDigitalModes = false
        var mfEnable = false
        var autoSave = false
        var externalPaAllowed = false
        var debugFakePaOvertemp = false
        var debugFakePaSwrFault = false
        var staticDns = ""
        var toneBurst1750 = false
        var diversityAllowed = false
        var iaruRegion = 0
        var cwDecodeAvailable = false
        var apfEnabled = false
        var apfGain = 0
        var apfQFactor = 0
        var availablePanadapters = 0
        var availableSlices = 0
        var backlight = 0
        var bandPersistenceEnabled = false
        var binauralRxEnabled = false
        var boundClientId: String?
        var calFreq = 0
        var callsign = ""
        var chassisSerial = ""
        var clientIp = ""
        var daxIqAvailable = 0
        var daxIqCapacity = 0
        var enforcePrivateIpEnabled = false
        var extPresent = false
        var filterCwAutoEnabled = false
        var filterCwLevel = 0
        var filterDigitalAutoEnabled = false
        var filterDigitalLevel = 0
        var filterVoiceAutoEnabled = false
        var filterVoiceLevel = 0
        var fpgaMbVersion = ""
        var freqErrorPpb = 0
        var frontSpeakerMute = false
        var fullDuplexEnabled = false
        var gateway = ""
        var gpsdoPresent = false
        var headphoneGain = 0
        var headphoneMute = false
        var ipAddress = ""
        var lineoutGain = 0
        var lineoutMute = false
        var localPtt = false
        var location = ""
        var locked = false
        var macAddress = ""
        var mox = false
        var muteLocalAudio = false
        var netmask = ""
        var nickname = ""
        var numberOfScus = 0
        var numberOfSlices = 0
        var numberOfTx = 0
        var oscillator = ""
        var picDecpuVersion = ""
        var program = ""
        var psocMbPa100Version = ""
        var psocMbtrxVersion = ""
        var radioModel = ""
        var radioOptions = ""
        var radioScreenSaver = ""
        var region = ""
        var remoteOnEnabled = false
        var rttyMark = 0
        var setting = ""
        var smartSdrMB = ""
        var snapTuneEnabled = false
        var softwareVersion = ""
        var startCalibration = false
        var state = ""
        var staticGateway = ""
        var staticIp = ""
        var staticNetmask = ""
        var station = ""
        var tcxoPresent = false
        var tnfsEnabled = false
        var antennaList = [AntennaPort]()
        var micList = [MicrophonePort]()
        var rfGainList = [RfGainValue]()
        var sliceList = [SliceId]()
        var atuPresent = false
        var gpsPresent = false
        var clientInitialized = false
        var radioInitialized = false
    }

    private let storage = ModelStorage(Storage())

    public override static func automaticallyNotifiesObservers(forKey key: String) -> Bool {
        switch key {
        case "alpha", "lowLatencyDigitalModes", "mfEnable", "autoSave": return false
        case "externalPaAllowed", "debugFakePaOvertemp", "debugFakePaSwrFault", "staticDns": return false
        case "toneBurst1750", "diversityAllowed", "iaruRegion", "cwDecodeAvailable": return false
        case "apfEnabled", "apfQFactor", "apfGain", "availablePanadapters", "availableSlices": return false
        case "backlight", "bandPersistenceEnabled", "binauralRxEnabled", "boundClientId", "calFreq": return false
        case "callsign", "chassisSerial", "clientIp", "daxIqAvailable", "daxIqCapacity": return false
        case "enforcePrivateIpEnabled", "extPresent", "filterCwAutoEnabled", "filterDigitalAutoEnabled",
            "filterVoiceAutoEnabled":
            return false
        case "filterCwLevel", "filterDigitalLevel", "filterVoiceLevel", "fpgaMbVersion", "freqErrorPpb": return false
        case "frontSpeakerMute", "fullDuplexEnabled", "gateway", "gpsdoPresent", "headphoneGain": return false
        case "headphoneMute", "ipAddress", "location", "macAddress", "lineoutGain": return false
        case "lineoutMute", "localPtt", "locked", "mox", "muteLocalAudio": return false
        case "netmask", "nickname", "numberOfScus", "numberOfSlices", "numberOfTx": return false
        case "oscillator", "picDecpuVersion", "program", "psocMbPa100Version", "psocMbtrxVersion": return false
        case "radioModel", "radioOptions", "radioScreenSaver", "region", "remoteOnEnabled": return false
        case "rttyMark", "setting", "smartSdrMB", "snapTuneEnabled", "softwareVersion": return false
        case "startCalibration", "state", "staticGateway", "staticIp", "staticNetmask": return false
        case "station", "tcxoPresent", "tnfsEnabled", "antennaList", "micList": return false
        case "rfGainList", "sliceList", "atuPresent", "gpsPresent": return false
        default: return super.automaticallyNotifiesObservers(forKey: key)
        }
    }

    private let _api: Api
    private let sendTCP: (String, Bool, (UInt) -> Void) -> Void
    private let sendUDP: (Data) -> Void
    private var _atuPresent: Bool {
        get { storage[\.atuPresent] }
        set { storage.update(self, \.atuPresent, \.atuPresent, newValue) }
    }
    private var _gpsPresent: Bool {
        get { storage[\.gpsPresent] }
        set { storage.update(self, \.gpsPresent, \.gpsPresent, newValue) }
    }
    @LockedValue private var _hardwareVersion: String?
    private let _log                          = LogProxy.sharedInstance.libMessage
    private let _streamQ                      = DispatchQueue(label: Api.kName + ".streamQ", qos: .userInteractive)

    // MARK: - Initialization

    /// Initialize a Radio Class
    ///
    /// - Parameters:
    ///   - api:        an Api instance
    ///
    public convenience init(_ packet: DiscoveryPacket, api: Api) {
        self.init(packet, api: api) { command, diagnostic, register in
            api.tcp.send(command, diagnostic: diagnostic, register: register)
        }
        api.delegate = self
    }

    // An isolated transport can exercise command and reply handling without taking over the API delegate.
    init(_ packet: DiscoveryPacket, api: Api, sendUDP: ((Data) -> Void)? = nil,
         sendTCP: @escaping (String, Bool, (UInt) -> Void) -> Void) {
        self.sendUDP = sendUDP ?? { api.udp.sendData($0) }
        self.sendTCP = sendTCP

        self.packet = packet
        _api = api
        version = Version(packet.firmwareVersion)
        super.init()

        radioType = RadioType(rawValue: packet.model.lowercased())
        if radioType == nil { _log("Radio, unknown model: \(packet.model)", .warning, #function, #file, #line) }

        // initialize the static models (only one of each is ever created)
        atu = Atu(radio: self)
        cwx = Cwx(radio: self)
        gps = Gps(radio: self)
        interlock = Interlock(radio: self)
        netCwStream = NetCwStream(radio: self)
        transmit = Transmit(radio: self)
        wan = Wan(radio: self)
        waveform = Waveform(radio: self)

        // initialize Equalizers (use the newer "sc" type)
        equalizers[.rxsc] = Equalizer(radio: self, id: Equalizer.EqType.rxsc.rawValue)
        equalizers[.txsc] = Equalizer(radio: self, id: Equalizer.EqType.txsc.rawValue)
    }

    // MARK: - Public methods

    /// Send a TCP Command
    /// - Parameters:
    ///   - command:        a command String
    ///   - flag:           normal / diagnostic
    ///   - callback:       reply handler (if any)
    ///
    public func sendCommand(_ command: String, diagnostic flag: Bool = false, replyTo callback: ReplyHandler? = nil) {

        sendTCP(command, flag) { sequence in
            addReplyHandler(sequence, replyTuple: (replyTo: callback, command: command))
        }
    }
    /// Send Vita UDP data
    /// - Parameter data:   the contents as Data
    ///
    public func sendVita(_ data: Data?) {

        // if data present
        if let dataToSend = data {

            // send it (no validity checks are performed)
            sendUDP(dataToSend)
        }
    }
    // swiftlint:disable function_body_length - Preserve removal and notification ordering.
    /// Remove all Radio objects
    ///
    public func removeAllObjects() {
    // swiftlint:enable function_body_length

        // ----- remove all objects -----
        //      NOTE: order is important

        // notify all observers, then remove
        // All firmware versions use the same cleanup sequence.
        audioStreams.forEach( { NC.post(.audioStreamWillBeRemoved, object: $0.value as Any?) })
        audioStreams.removeAll()

        daxRxAudioStreams.forEach( { NC.post(.daxRxAudioStreamWillBeRemoved, object: $0.value as Any?) })
        daxRxAudioStreams.removeAll()

        iqStreams.forEach( { NC.post(.iqStreamWillBeRemoved, object: $0.value as Any?) })
        iqStreams.removeAll()

        daxIqStreams.forEach( { NC.post(.daxIqStreamWillBeRemoved, object: $0.value as Any?) })
        daxIqStreams.removeAll()

        micAudioStreams.forEach( {NC.post(.micAudioStreamWillBeRemoved, object: $0.value as Any?)})
        micAudioStreams.removeAll()

        daxMicAudioStreams.forEach( {NC.post(.daxMicAudioStreamWillBeRemoved, object: $0.value as Any?)})
        daxMicAudioStreams.removeAll()

        txAudioStreams.forEach( { NC.post(.txAudioStreamWillBeRemoved, object: $0.value as Any?) })
        txAudioStreams.removeAll()

        daxTxAudioStreams.forEach( { NC.post(.daxTxAudioStreamWillBeRemoved, object: $0.value as Any?) })
        daxTxAudioStreams.removeAll()

        opusAudioStreams.forEach( { NC.post(.opusAudioStreamWillBeRemoved, object: $0.value as Any?) })
        opusAudioStreams.removeAll()

        remoteRxAudioStreams.forEach( { NC.post(.remoteRxAudioStreamWillBeRemoved, object: $0.value as Any?) })
        remoteRxAudioStreams.removeAll()

        remoteTxAudioStreams.forEach( { NC.post(.remoteTxAudioStreamWillBeRemoved, object: $0.value as Any?) })
        remoteTxAudioStreams.removeAll()

        amplifiers.forEach { NC.post(.amplifierWillBeRemoved, object: $0.value) }
        amplifiers.removeAll()

        bandSettings.forEach { NC.post(.bandSettingWillBeRemoved, object: $0.value) }
        bandSettings.removeAll()

        tnfs.forEach( { NC.post(.tnfWillBeRemoved, object: $0.value as Any?) })
        tnfs.removeAll()

        slices.forEach( { NC.post(.sliceWillBeRemoved, object: $0.value as Any?) })
        slices.removeAll()

        panadapters.forEach( {

            let waterfallId = $0.value.waterfallId
            let waterfall = waterfalls[waterfallId]

            // notify all observers
            NC.post(.panadapterWillBeRemoved, object: $0.value as Any?)

            NC.post(.waterfallWillBeRemoved, object: waterfall as Any?)
        })
        panadapters.removeAll()
        waterfalls.removeAll()

        profiles.forEach( {
            NC.post(.profileWillBeRemoved, object: $0.value.list as Any?)
            $0.value._list.removeAll()
        })

        equalizers.removeAll()
        memories.removeAll()
        meters.removeAll()
        replyHandlers.removeAll()
        usbCables.removeAll()
        xvtrs.removeAll()

        nickname = ""
        _smartSdrMB = ""
        _psocMbtrxVersion = ""
        _psocMbPa100Version = ""
        _fpgaMbVersion = ""

        // clear lists
        antennaList.removeAll()
        micList.removeAll()
        rfGainList.removeAll()
        sliceList.removeAll()

        storage.modify { $0.clientInitialized = false }
    }

    // MARK: - Internal methods

    /// Change the MOX property when an Interlock state change occurs
    ///
    /// - Parameter state:            a new Interloack state
    ///
    func interlockStateChange(_ state: String) {
        let currentMox = _mox

        // if PTT_REQUESTED or TRANSMITTING
        if state == Interlock.State.pttRequested.rawValue || state == Interlock.State.transmitting.rawValue {
            // and mox not on, turn it on
            if currentMox == false { _mox = true }

            // if READY or UNKEY_REQUESTED
        } else if state == Interlock.State.ready.rawValue || state == Interlock.State.unKeyRequested.rawValue {
            // and mox is on, turn it off
            if currentMox == true { _mox = false  }
        }
    }

    // MARK: - Private methods

    private func parseV3Connection(properties: KeyValuesArray, handle: Handle) {
        var clientId = ""
        var program = ""
        var station = ""
        var isLocalPtt = false

        // parse remaining properties
        for property in properties.dropFirst(2) {

            // check for unknown Keys
            guard let token = ClientTokenV3Connection(rawValue: property.key) else {
                // log it and ignore this Key
                _log(
                    "Radio, unknown client token: \(property.key) = \(property.value)", .warning, #function, #file,
                    #line)
                continue
            }
            // Known keys, in alphabetical order
            switch token {

            case .clientId:         clientId = property.value
            case .localPttEnabled:  isLocalPtt = property.value.bValue
            case .program:          program = property.value.trimmingCharacters(in: .whitespaces)
            case .station:
                station = property.value.replacingOccurrences(of: "\u{007f}", with: "").trimmingCharacters(
                    in: .whitespaces)
            }
        }
        let packet = self.packet
        let client = GuiClient(handle: handle, station: station, program: program, clientId: clientId,
                               isLocalPtt: isLocalPtt, isThisClient: handle == _api.connectionHandle)
        guard let result = Discovery.sharedInstance.updateClient(client, in: packet) else { return }
        if result.added {
            _log(
                "Radio, guiClient added: \(handle.hex), \(station), \(program), \(clientId), Packet ="
                    + " \(packet.connectionString)",
                .info, #function, #file, #line)
            NC.post(.guiClientHasBeenAdded, object: result.client)
        }
        guiClientWasEdited(handle, result.client, packet)
    }

    private func guiClientWasEdited(_ handle: Handle, _ client: GuiClient, _ packet: DiscoveryPacket) {
        // log & notify if all essential properties are present
        if client.handle != 0 && client.clientId != nil && client.program != "" && client.station != "" {
            _log(
                "Radio,     guiClient updated: \(client.handle.hex), \(client.station), \(client.program),"
                    + " \(client.clientId!), Packet = \(packet.connectionString)",
                .info, #function, #file, #line)
            NC.post(.guiClientHasBeenUpdated, object: client as Any?)
        }
    }

    private func parseV3Disconnection(properties: KeyValuesArray, handle: Handle) {
        var duplicateClientId = false
        var forced = false
        var wanValidationFailed = false

        // parse remaining properties
        for property in properties.dropFirst(2) {

            // check for unknown Keys
            guard let token = ClientTokenV3Disconnection(rawValue: property.key) else {
                // log it and ignore this Key
                _log(
                    "Radio, unknown client disconnection token: \(property.key) = \(property.value)", .warning,
                    #function, #file, #line)
                continue
            }
            // Known keys, in alphabetical order
            switch token {

            case .duplicateClientId:
                duplicateClientId = property.value.bValue

            case .forced:
                forced = property.value.bValue

            case .wanValidationFailed:
                wanValidationFailed = property.value.bValue
            }
        }
        // is it me?
        if handle == _api.connectionHandle && (duplicateClientId || forced || wanValidationFailed) {

            var reason = ""
            if duplicateClientId {
                reason = "Duplicate ClientId"
            } else if forced {
                reason = "Forced"
            } else if wanValidationFailed {
                reason = "Wan validation failed"
            }

            _api.updateState(to: .clientDisconnected)
            NC.post(.clientDidDisconnect, object: reason as Any?)
        }
    }
    /// Parse a Message.
    ///   format: <messageNumber>|<messageText>
    ///
    ///   executed on the parseQ
    ///
    /// - Parameters:
    ///   - commandSuffix:      a Command Suffix
    ///
    private func parseMessage(_ commandSuffix: String) {
        // separate it into its components
        let components = commandSuffix.components(separatedBy: "|")

        // ignore incorrectly formatted messages
        if components.count < 2 {
            _log("Radio, incomplete message: c\(commandSuffix)", .warning, #function, #file, #line)
            return
        }
        let msgText = components[1]

        // log it
        _log("Radio, message: \(msgText)", flexErrorLevel(errorCode: components[0]), #function, #file, #line)

        // Reported errors do not trigger recovery here.
    }
    /// Parse a Reply
    ///   format: <sequenceNumber>|<hexResponse>|<message>[|<debugOutput>]
    ///
    ///   executed on the parseQ
    ///
    /// - Parameters:
    ///   - commandSuffix:      a Reply Suffix
    ///
    private func parseReply(_ replySuffix: String) {
        // separate it into its components
        let components = replySuffix.components(separatedBy: "|")

        // ignore incorrectly formatted replies
        guard components.count >= 2, let sequence = UInt(components[0]), !components[1].isEmpty else {
            _log("Radio, incomplete reply: r\(replySuffix)", .warning, #function, #file, #line)
            return
        }
        // is there an Object expecting to be notified?
        if let replyTuple = replyHandlers.removeValue(forKey: sequence) {

            // YES, an Object is waiting for this reply, send the Command to the Handler on that Object

            let command = replyTuple.command
            // was a Handler specified?
            if let handler = replyTuple.replyTo {

                // YES, call the Handler
                handler(
                    command, sequence, components[1],
                    (components.count >= 3) ? components[2] : "")

            } else {

                // send it to the default reply handler
                defaultReplyHandler(
                    replyTuple.command, sequenceNumber: sequence, responseValue: components[1],
                    reply: (components.count >= 3) ? components[2] : "")
            }

        } else {

            // no Object is waiting for this reply, log it if it is a non-zero Reply (i.e a possible error)
            if components[1] != Api.kNoError {
                _log(
                    "Radio, unhandled non-zero reply: c\(components[0]), r\(replySuffix),"
                        + " \(flexErrorString(errorCode: components[1]))",
                    .warning, #function, #file, #line)
            }
        }
    }
    // swiftlint:disable function_body_length - Keep the protocol fields and dispatch paths together.
    /// Parse a Status
    ///   format: <apiHandle>|<message>, where <message> is of the form: <msgType> <otherMessageComponents>
    ///
    ///   executed on the parseQ
    ///
    /// - Parameters:
    ///   - commandSuffix:      a Command Suffix
    ///
    private func parseStatus(_ commandSuffix: String) {
    // swiftlint:enable function_body_length
        // separate it into its components ( [0] = <apiHandle>, [1] = <remainder> )
        let components = commandSuffix.components(separatedBy: "|")

        // ignore incorrectly formatted status
        guard components.count > 1 else {
            _log("Radio, incomplete status: c\(commandSuffix)", .warning, #function, #file, #line)
            return
        }
        // find the space & get the msgType
        guard let spaceIndex = components[1].firstIndex(of: " ") else { return }
        let msgType = String(components[1][..<spaceIndex])

        // everything past the msgType is in the remainder
        let remainderIndex = components[1].index(after: spaceIndex)
        let remainder = String(components[1][remainderIndex...])
        guard !remainder.trimmingCharacters(in: .whitespaces).isEmpty else { return }

        // Check for unknown Message Types
        guard let token = StatusToken(rawValue: msgType)  else {
            // log it and ignore the message
            _log("Radio, unknown status token: \(msgType)", .warning, #function, #file, #line)
            return
        }
        // Known Message Types, in alphabetical order
        switch token {

        case .amplifier:      Amplifier.parseStatus(self, remainder.keyValuesArray(), !remainder.contains(Api.kRemoved))
        case .audioStream:
            AudioStream.parseStatus(self, remainder.keyValuesArray(), !remainder.contains(Api.kNotInUse))
        case .atu:            atu.parseProperties(self, remainder.keyValuesArray() )
        case .client:         parseClient(self, remainder.keyValuesArray(), !remainder.contains(Api.kDisconnected))
        case .cwx:            cwx.parseProperties(self, remainder.fix().keyValuesArray() )
        case .daxiq:          break  // no longer in use
        case .display:        parseDisplay(self, remainder.keyValuesArray(), !remainder.contains(Api.kRemoved))
        case .eq:             Equalizer.parseStatus(self, remainder.keyValuesArray())
        case .file: _log("Radio, unprocessed \(msgType) message: \(remainder)", .warning, #function, #file, #line)
        case .gps:            gps.parseProperties(self, remainder.keyValuesArray(delimiter: "#") )
        case .interlock:      parseInterlock(self, remainder.keyValuesArray(), !remainder.contains(Api.kRemoved))
        case .memory:         Memory.parseStatus(self, remainder.keyValuesArray(), !remainder.contains(Api.kRemoved))
        case .meter:
            Meter.parseStatus(self, remainder.keyValuesArray(delimiter: "#"), !remainder.contains(Api.kRemoved))
        case .micAudioStream:
            MicAudioStream.parseStatus(self, remainder.keyValuesArray(), !remainder.contains(Api.kNotInUse))
        case .mixer: _log("Radio, unprocessed \(msgType) message: \(remainder)", .warning, #function, #file, #line)
        case .opusStream:     OpusAudioStream.parseStatus(self, remainder.keyValuesArray())
        case .profile:        Profile.parseStatus(self, remainder.keyValuesArray(delimiter: "="))
        case .radio:          parseProperties(self, remainder.keyValuesArray())
        case .slice:
            xLib6000.Slice.parseStatus(self, remainder.keyValuesArray(), !remainder.contains(Api.kNotInUse))
        case .stream:         parseStream(self, remainder)
        case .tnf:            Tnf.parseStatus(self, remainder.keyValuesArray(), !remainder.contains(Api.kRemoved))
        case .transmit:       parseTransmit(self, remainder.keyValuesArray(), !remainder.contains(Api.kRemoved))
        case .turf: _log("Radio, unprocessed \(msgType) message: \(remainder)", .warning, #function, #file, #line)
        case .txAudioStream:
            TxAudioStream.parseStatus(self, remainder.keyValuesArray(), !remainder.contains(Api.kRemoved))
        case .usbCable:       UsbCable.parseStatus(self, remainder.keyValuesArray())
        case .wan:            wan.parseProperties(self, remainder.keyValuesArray())
        case .waveform:       waveform.parseProperties(self, remainder.keyValuesArray())
        case .xvtr:           Xvtr.parseStatus(self, remainder.keyValuesArray(), !remainder.contains(Api.kNotInUse))
        }
        if version.isNewApi {
            // check if we received a status message for our handle to see if our client is connected now
            if components[0].handle == _api.connectionHandle, storage.markInitialized(\.clientInitialized) {

                // set the API state to finish the UDP initialization
                _api.updateState(to: .clientConnected(radio: self))
            }
        }
    }
    /// Parse a Client status message
    ///   Format: client <handle> connected
    ///   Format: client <handle> disconnected <forced=1/0>
    ///
    ///   executed on the parseQ
    ///
    /// - Parameters:
    ///   - keyValues:      a KeyValuesArray
    ///   - radio:          the current Radio class
    ///   - queue:          a parse Queue for the object
    ///   - inUse:          false = "to be deleted"
    ///
    private func parseClient(_ radio: Radio, _ properties: KeyValuesArray, _ inUse: Bool = true) {
        // is there a valid handle"
        if let handle = properties[0].key.handle {

            if version.isNewApi {

                switch properties[1].key {

                case Api.kConnected:
                    parseV3Connection(properties: properties, handle: handle)
                case Api.kDisconnected:
                    parseV3Disconnection(properties: properties, handle: handle)
                default:
                    break
                }

            } else {
                // guard that the message has my API Handle
                guard _api.connectionHandle! == handle else { return }

                // pre V3
                // is it In Use?
                if inUse {

                    // YES, Finish the UDP initialization & set the API state
                    _api.updateState(to: .clientConnected(radio: radio))

                } else {
                    // pre V3 API
                    if properties[2].key == "forced" {
                        // NO, Disconnected
                        _log("Radio, disconnect: forced = \(properties[2].value)", .info, #function, #file, #line)

                        NC.post(.clientDidDisconnect, object: handle as Any?)
                    }
                }
            }
        }
    }
    /// Parse a Display status message
    ///   Format:
    ///
    ///   executed on the parseQ
    ///
    /// - Parameters:
    ///   - keyValues:      a KeyValuesArray
    ///   - radio:          the current Radio class
    ///   - queue:          a parse Queue for the object
    ///   - inUse:          false = "to be deleted"
    ///
    private func parseDisplay(_ radio: Radio, _ keyValues: KeyValuesArray, _ inUse: Bool = true) {
        switch keyValues[0].key {

        case DisplayToken.panadapter.rawValue:  Panadapter.parseStatus(radio, keyValues, inUse)
        case DisplayToken.waterfall.rawValue:   Waterfall.parseStatus(radio, keyValues, inUse)

        default:  _log("Radio, unknown display type: \(keyValues[0].key)", .warning, #function, #file, #line)
        }
    }
    // swiftlint:disable cyclomatic_complexity - Keep the protocol fields and dispatch paths together.
    /// Parse a Stream status message
    ///
    ///   executed on the parseQ
    ///
    /// - Parameters:
    ///   - keyValues:      a KeyValuesArray
    ///   - radio:          the current Radio class
    ///   - queue:          a parse Queue for the object
    ///   - inUse:          false = "to be deleted"
    ///
    private func parseStream(_ radio: Radio, _ remainder: String) {
    // swiftlint:enable cyclomatic_complexity
        let properties = remainder.keyValuesArray()

        // is the 1st KeyValue a StreamId?
        if let id = properties.first?.key.streamId {

            // YES, is it a removal?
            if radio.version.isNewApi && remainder.contains(Api.kRemoved) {

                // New Api removal, find the stream & remove it
                if daxIqStreams[id] != nil { DaxIqStream.parseStatus(self, properties, false)           ; return }
                if daxMicAudioStreams[id] != nil { DaxMicAudioStream.parseStatus(self, properties, false)     ; return }
                if daxRxAudioStreams[id] != nil { DaxRxAudioStream.parseStatus(self, properties, false)      ; return }
                if daxTxAudioStreams[id] != nil { DaxTxAudioStream.parseStatus(self, properties, false)      ; return }
                if remoteRxAudioStreams[id] != nil {
                    RemoteRxAudioStream.parseStatus(self, properties, false); return
                }
                if remoteTxAudioStreams[id] != nil {
                    RemoteTxAudioStream.parseStatus(self, properties, false); return
                }
                return

            } else if radio.version.isOldApi && remainder.contains(Api.kNotInUse) {

                // Old Api removal, find the stream & remove it
                if audioStreams[id] != nil { AudioStream.parseStatus(self, properties, false)           ; return }
                if txAudioStreams[id] != nil { TxAudioStream.parseStatus(self, properties, false)         ; return }
                if micAudioStreams[id] != nil { MicAudioStream.parseStatus(self, properties, false)        ; return }
                if iqStreams[id] != nil { IqStream.parseStatus(self, properties, false)              ; return }
                return

            } else {
                // NOT a removal
                guard properties.count > 1 else { return }

                // What version of the Api?
                if radio.version.isNewApi {

                    // New Api, check for unknown Keys
                    guard let token = StreamTypeNew(rawValue: properties[1].value) else {
                        // log it and ignore the Key
                        _log("Radio, unknown Stream type: \(properties[1].value)", .warning, #function, #file, #line)
                        return
                    }
                    switch token {

                    case .daxIq:      DaxIqStream.parseStatus(radio, properties)
                    case .daxMic:     DaxMicAudioStream.parseStatus(radio, properties)
                    case .daxRx:      DaxRxAudioStream.parseStatus(radio, properties)
                    case .daxTx:      DaxTxAudioStream.parseStatus(radio, properties)
                    case .remoteRx:   RemoteRxAudioStream.parseStatus(radio, properties)
                    case .remoteTx:   RemoteTxAudioStream.parseStatus(radio, properties)
                    }
                } else if radio.version.isOldApi {

                    // Old Api, check for unknown Keys
                    guard let token = StreamTypeOld(rawValue: properties[1].key) else {
                        // log it and ignore the Key
                        _log("Radio, unknown Stream type: \(properties[1].key)", .warning, #function, #file, #line)
                        return
                    }
                    switch token {

                    case .audio:      break   // handled by audioStream
                    case .iq:         IqStream.parseStatus(radio, properties)
                    case .micAudio:   break   // handled by micAudioStream
                    case .txAudio:    break   // handled by txAudioStream
                    }
                }
            }
        }
    }
    /// Parse an Interlock status message
    ///
    ///   executed on the parseQ
    ///
    /// - Parameters:
    ///   - radio:          the current Radio class
    ///   - properties:     a KeyValuesArray
    ///   - inUse:          false = "to be deleted"
    ///
    private func parseInterlock(_ radio: Radio, _ properties: KeyValuesArray, _ inUse: Bool = true) {
        // is it a Band Setting?
        if properties[0].key == "band" {
            // YES, drop the "band", pass it to BandSetting
            BandSetting.parseStatus(self, Array(properties.dropFirst()), inUse )

        } else {
            // NO, pass it to Interlock
            interlock.parseProperties(self, properties)
        }
    }
    /// Parse a Transmit status message
    ///
    ///   executed on the parseQ
    ///
    /// - Parameters:
    ///   - radio:          the current Radio class
    ///   - properties:     a KeyValuesArray
    ///   - inUse:          false = "to be deleted"
    ///
    private func parseTransmit(_ radio: Radio, _ properties: KeyValuesArray, _ inUse: Bool = true) {
        // is it a Band Setting?
        if properties[0].key == "band" {
            // YES, drop the "band", pass it to BandSetting
            BandSetting.parseStatus(self, Array(properties.dropFirst()), inUse )

        } else {
            // NO, pass it to Transmit
            transmit.parseProperties(self, properties)
        }
    }
    /// Parse the Reply to an Info command, reply format: <key=value> <key=value> ...<key=value>
    ///
    ///   executed on the parseQ
    ///
    /// - Parameters:
    ///   - properties:          a KeyValuesArray
    ///
    private func parseInfoReply(_ properties: KeyValuesArray) {
        // process each key/value pair, <key=value>
        for property in properties {
            // check for unknown Keys
            guard let token = InfoToken(rawValue: property.key) else {
                // log it and ignore the Key
                _log(
                    "Radio, unknown info token: \(property.key) = \(property.value)", .warning, #function, #file,
                    #line)
                continue
            }
            // Known keys, in alphabetical order
            switch token {

            case .toneBurst1750: storage.update(self, \.toneBurst1750, \.toneBurst1750, property.value.bValue)
            case .diversityAllowed: storage.update(self, \.diversityAllowed, \.diversityAllowed, property.value.bValue)
            case .iaruRegion: storage.update(self, \.iaruRegion, \.iaruRegion, property.value.iValue)
            case .cwDecodeAvailable:
                storage.update(self, \.cwDecodeAvailable, \.cwDecodeAvailable, property.value.bValue)
            case .atuPresent:       _atuPresent = property.value.bValue
            case .callsign:         _callsign = property.value
            case .chassisSerial:    _chassisSerial = property.value
            case .gateway:          _gateway = property.value
            case .gps:              _gpsPresent = (property.value != "Not Present")
            case .ipAddress:        _ipAddress = property.value
            case .location:         _location = property.value
            case .macAddress:       _macAddress = property.value
            case .model:            _radioModel = property.value
            case .netmask:          _netmask = property.value
            case .name:             _nickname = property.value
            case .numberOfScus:     _numberOfScus = property.value.iValue
            case .numberOfSlices:   _numberOfSlices = property.value.iValue
            case .numberOfTx:       _numberOfTx = property.value.iValue
            case .options:          _radioOptions = property.value
            case .region:           _region = property.value
            case .screensaver:      _radioScreenSaver = property.value
            case .softwareVersion:  _softwareVersion = property.value
            }
        }
    }
    /// Parse the Reply to a Client Gui command, reply format: <key=value> <key=value> ...<key=value>
    ///
    ///   executed on the parseQ
    ///
    /// - Parameters:
    ///   - keyValues:          a KeyValuesArray
    ///
    private func parseGuiReply(_ properties: KeyValuesArray) {
        // only v3 returns a Client Id
        for property in properties {
            // save the returned ID
            _boundClientId = property.key
            break
        }
    }
    /// Parse the Reply to a Client Ip command, reply format: <key=value> <key=value> ...<key=value>
    ///
    ///   executed on the parseQ
    ///
    /// - Parameters:
    ///   - keyValues:          a KeyValuesArray
    ///
    private func parseIpReply(_ keyValues: KeyValuesArray) {
        // save the returned ip address
        _clientIp = keyValues[0].key

    }
    /// Parse the Reply to a Version command, reply format: <key=value>#<key=value>#...<key=value>
    ///
    ///   executed on the parseQ
    ///
    /// - Parameters:
    ///   - keyValues:          a KeyValuesArray
    ///
    private func parseVersionReply(_ properties: KeyValuesArray) {
        // process each key/value pair, <key=value>
        for property in properties {

            // check for unknown Keys
            guard let token = VersionToken(rawValue: property.key) else {
                // log it and ignore the Key
                _log(
                    "Radio, unknown version token: \(property.key) = \(property.value)", .warning, #function,
                    #file, #line)
                continue
            }
            // Known tokens, in alphabetical order
            switch token {

            case .smartSdrMB:   _smartSdrMB = property.value
            case .picDecpu:     _picDecpuVersion = property.value
            case .psocMbTrx:    _psocMbtrxVersion = property.value
            case .psocMbPa100:  _psocMbPa100Version = property.value
            case .fpgaMb:       _fpgaMbVersion = property.value
            }
        }
    }
    /// Parse a Filter Properties status message
    ///
    ///   PropertiesParser protocol method, executes on the parseQ
    ///
    /// - Parameters:
    ///   - properties:      a KeyValuesArray
    ///
    private func parseFilterProperties(_ properties: KeyValuesArray) {
        var cw = false
        var digital = false
        var voice = false

        // process each key/value pair, <key=value>
        for property in properties {
            // Check for Unknown Keys
            guard let token = RadioFilterSharpness(rawValue: property.key.lowercased())  else {
                // log it and ignore the Key
                _log(
                    "Radio, unknown filter token: \(property.key) = \(property.value)", .warning, #function, #file,
                    #line)
                continue
            }
            // Known tokens, in alphabetical order
            switch token {

            case .cw:       cw = true
            case .digital:  digital = true
            case .voice:    voice = true

            case .autoLevel:
                if cw { _filterCwAutoEnabled = property.value.bValue ; cw = false }
                if digital { _filterDigitalAutoEnabled = property.value.bValue ; digital = false }
                if voice { _filterVoiceAutoEnabled = property.value.bValue ; voice = false }
            case .level:
                if cw { _filterCwLevel = property.value.iValue }
                if digital { _filterDigitalLevel = property.value.iValue  }
                if voice { _filterVoiceLevel = property.value.iValue }
            }
        }
    }
    /// Parse a Static Net Properties status message
    ///
    ///   PropertiesParser protocol method, executes on the parseQ
    ///
    /// - Parameters:
    ///   - properties:      a KeyValuesArray
    ///
    private func parseStaticNetProperties(_ properties: KeyValuesArray) {
        // process each key/value pair, <key=value>
        for property in properties {
            // Check for Unknown Keys
            guard let token = RadioStaticNet(rawValue: property.key)  else {
                // log it and ignore the Key
                _log(
                    "Radio, unknown static token: \(property.key) = \(property.value)", .warning, #function, #file,
                    #line)
                continue
            }
            // Known tokens, in alphabetical order
            switch token {

            case .staticDns: storage.update(self, \.staticDns, \.staticDns, property.value)
            case .gateway:  _staticGateway = property.value
            case .ip:       _staticIp = property.value
            case .netmask:  _staticNetmask = property.value
            }
        }
    }
    /// Parse an Oscillator Properties status message
    ///
    ///   PropertiesParser protocol method, executes on the parseQ
    ///
    /// - Parameters:
    ///   - properties:      a KeyValuesArray
    ///
    private func parseOscillatorProperties(_ properties: KeyValuesArray) {
        // process each key/value pair, <key=value>
        for property in properties {
            // Check for Unknown Keys
            guard let token = RadioOscillator(rawValue: property.key)  else {
                // log it and ignore the Key
                _log(
                    "Radio, unknown oscillator token: \(property.key) = \(property.value)", .warning, #function,
                    #file, #line)
                continue
            }
            // Known tokens, in alphabetical order
            switch token {

            case .extPresent:   _extPresent = property.value.bValue
            case .gpsdoPresent: _gpsdoPresent = property.value.bValue
            case .locked:       _locked = property.value.bValue
            case .setting:      _setting = property.value
            case .state:        _state = property.value
            case .tcxoPresent:  _tcxoPresent = property.value.bValue
            }
        }
    }

    // --------------------------------------------------------------------------------
    // MARK: - StaticModel Protocol methods

    // swiftlint:disable function_body_length - Keep the protocol fields and dispatch paths together.
    /// Parse a Radio status message
    ///   Format: <key=value> <key=value> ...<key=value>
    ///
    ///   PropertiesParser protocol method, executes on the parseQ
    ///
    /// - Parameters:
    ///   - properties:      a KeyValuesArray
    ///
    func parseProperties(_ radio: Radio, _ properties: KeyValuesArray) {
    // swiftlint:enable function_body_length

        // Dual-SCU operation on the 6700 is unverified.

        // separate by category
        if let category = RadioTokenCategory(rawValue: properties[0].key) {
            // drop the first property
            let adjustedProperties = Array(properties[1...])

            switch category {

            case .filterSharpness:  parseFilterProperties( adjustedProperties )
            case .staticNetParams:  parseStaticNetProperties( adjustedProperties )
            case .oscillator:       parseOscillatorProperties( adjustedProperties )
            }

        } else {
            // process each key/value pair, <key=value>
            for property in properties {
                // Check for Unknown Keys
                guard let token = RadioToken(rawValue: property.key)  else {
                    // log it and ignore the Key
                    _log("Radio, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
                    continue
                }
                // Known tokens, in alphabetical order
                switch token {

                case .alpha: storage.update(self, \.alpha, \.alpha, property.value.bValue)
                case .lowLatencyDigitalModes:
                    storage.update(self, \.lowLatencyDigitalModes, \.lowLatencyDigitalModes, property.value.bValue)
                case .mfEnable: storage.update(self, \.mfEnable, \.mfEnable, property.value.bValue)
                case .autoSave: storage.update(self, \.autoSave, \.autoSave, property.value.bValue)
                case .externalPaAllowed:
                    storage.update(self, \.externalPaAllowed, \.externalPaAllowed, property.value.bValue)
                case .debugFakePaOvertemp:
                    storage.update(self, \.debugFakePaOvertemp, \.debugFakePaOvertemp, property.value.bValue)
                case .debugFakePaSwrFault:
                    storage.update(self, \.debugFakePaSwrFault, \.debugFakePaSwrFault, property.value.bValue)
                case .backlight:                _backlight = property.value.iValue
                case .bandPersistenceEnabled:   _bandPersistenceEnabled = property.value.bValue
                case .binauralRxEnabled:        _binauralRxEnabled = property.value.bValue
                case .calFreq:                  _calFreq = property.value.mhzToHz
                case .callsign:                 _callsign = property.value
                case .daxIqAvailable:           _daxIqAvailable = property.value.iValue
                case .daxIqCapacity:            _daxIqCapacity = property.value.iValue
                case .enforcePrivateIpEnabled:  _enforcePrivateIpEnabled = property.value.bValue
                case .freqErrorPpb:             _freqErrorPpb = property.value.iValue
                case .fullDuplexEnabled:        _fullDuplexEnabled = property.value.bValue
                case .frontSpeakerMute:         _frontSpeakerMute = property.value.bValue
                case .headphoneGain:            _headphoneGain = property.value.iValue
                case .headphoneMute:            _headphoneMute = property.value.bValue
                case .lineoutGain:              _lineoutGain = property.value.iValue
                case .lineoutMute:              _lineoutMute = property.value.bValue
                case .muteLocalAudio:           _muteLocalAudio = property.value.bValue
                case .nickname:                 _nickname = property.value
                case .panadapters:              _availablePanadapters = property.value.iValue
                case .pllDone:                  _startCalibration = property.value.bValue
                case .remoteOnEnabled:          _remoteOnEnabled = property.value.bValue
                case .rttyMark:                 _rttyMark = property.value.iValue
                case .slices:                   _availableSlices = property.value.iValue
                case .snapTuneEnabled:          _snapTuneEnabled = property.value.bValue
                case .tnfsEnabled:              _tnfsEnabled = property.value.bValue
                }
            }
        }
        // is the Radio initialized?
        if storage.markInitialized(\.radioInitialized) {

            // notify all observers
            NC.post(.radioHasBeenAdded, object: self as Any?)
        }
    }

    // MARK: - Api delegate methods

    /// Parse inbound Tcp messages
    ///
    ///   executes on the parseQ
    ///
    /// - Parameter msg:        the Message String
    ///
    public func receivedMessage(_ msg: String) {
        // get all except the first character
        let suffix = String(msg.dropFirst())

        // switch on the first character
        guard let prefix = msg.first else { return }
        switch prefix {

        case "H", "h":  _api.connectionHandle = suffix.handle
        case "M", "m":  parseMessage(suffix)
        case "R", "r":  parseReply(suffix)
        case "S", "s":  parseStatus(suffix)
        case "V", "v":  _hardwareVersion = suffix
        default:        _log("Radio, unexpected message: \(msg)", .warning, #function, #file, #line)
        }
    }
    /// Process outbound Tcp messages
    ///
    /// - Parameter msg:    the Message text
    ///
    public func sentMessage(_ text: String) {
        // unused in xLib6000
    }
    /// Add a Reply Handler for a specific Sequence/Command
    ///
    ///   executes on the parseQ
    ///
    /// - Parameters:
    ///   - sequenceId:     sequence number of the Command
    ///   - replyTuple:     a Reply Tuple
    ///
    public func addReplyHandler(_ seqNumber: UInt, replyTuple: ReplyTuple) {
        // add the handler
        replyHandlers[seqNumber] = replyTuple
    }
    /// Process the Reply to a command, reply format: <value>,<value>,...<value>
    ///
    ///   executes on the parseQ
    ///
    /// - Parameters:
    ///   - command:        the original command
    ///   - seqNum:         the Sequence Number of the original command
    ///   - responseValue:  the response value
    ///   - reply:          the reply
    ///
    public func defaultReplyHandler(
        _ command: String, sequenceNumber: SequenceNumber, responseValue: String, reply: String
    ) {
        guard responseValue == Api.kNoError else {

            // ignore non-zero reply from "client program" command
            if !command.hasPrefix("client program ") {
                // Anything other than 0 is an error, log it and ignore the Reply
                let errorLevel = flexErrorLevel(errorCode: responseValue)
                _log(
                    "Radio, reply to c\(sequenceNumber), \(command): non-zero reply \(responseValue),"
                        + " \(flexErrorString(errorCode: responseValue))",
                    errorLevel, #function, #file, #line)

                // Disabled due to firmware bugs in v2.4.9.

                //        switch errorLevel {
                //
                //        case "Error", "Fatal error", "Unknown error":
                //          DispatchQueue.main.sync {
                //            let alert = NSAlert()
                //            alert.messageText = "\(errorLevel) on command\nc\(seqNum)|\(command)"
                //            alert.informativeText = "\(responseValue) \n\(flexErrorString(errorCode: responseValue))
                //    \n\nAPPLICATION WILL BE TERMINATED"
                //            alert.alertStyle = .critical
                //            alert.addButton(withTitle: "Ok")
                //
                //            let _ = alert.runModal()
                //
                //            // terminate App
                //            NSApp.terminate(self)
                //          }
                //
                //        default:
                //          break
                //        }
            }
            return
        }

        // which command?
        switch command {

        case "client gui":    parseGuiReply( reply.keyValuesArray() )         // (V3 only)
        case "client ip":     parseIpReply( reply.keyValuesArray() )
        case "info":
            parseInfoReply((reply.replacingOccurrences(of: "\"", with: "")).keyValuesArray(delimiter: ","))
        case "ant list":      antennaList = reply.valuesArray( delimiter: "," )
        case "mic list":      micList = reply.valuesArray(  delimiter: "," )
        case "slice list":    sliceList = reply.valuesArray().compactMap {$0.objectId}
        case "radio uptime":  uptime = Int(reply) ?? 0
        case "version":       parseVersionReply( reply.keyValuesArray(delimiter: "#") )
        default:
            if command.hasPrefix("display pan " + "create") {
                // ignore, Panadapter & Waterfall will be created when Status reply is seen
                break

            } else if command.hasPrefix("tnf " + "r") {
                // parse the reply
                let components = command.components(separatedBy: " ")

                if let tnfId = components[2].objectId {
                    // if it's valid and the Tnf has not been removed
                    if components.count == 3 {
                        // notify all observers
                        NC.post(.tnfWillBeRemoved, object: tnfs[tnfId] as Any?)

                        // remove the Tnf
                        tnfs[tnfId] = nil
                    }
                }
            } else if command.hasPrefix("slice " + "get_error") {
                sliceErrors = reply.valuesArray( delimiter: "," )

                // Slice errors are recorded without further processing.
            } else if command.hasPrefix("stream create ") { break }
        }
    }
    // swiftlint:disable cyclomatic_complexity - Keep the protocol fields and dispatch paths together.
    /// Process received UDP Vita packets
    ///
    ///   arrives on the udpReceiveQ, calls targets on the streamQ
    ///
    /// - Parameter vitaPacket:       a Vita packet
    ///
    public func vitaParser(_ vitaPacket: Vita) {
    // swiftlint:enable cyclomatic_complexity
        // embedded func for Stream handling & Logging
        func procesStream(_ object: DynamicModelWithStream, _ name: String) {
            object.vitaProcessor(vitaPacket)
            if object.isStreaming == false {
                object.isStreaming = true
                // log the start of the stream
                _log("Radio, " + name + " Stream started id = \(object.id.hex)", .info, #function, #file, #line)
            }
        }
        // Pass the stream to the appropriate object (checking for existence of the object first)
        switch vitaPacket.classCode {

        // ----- ALL API Versions -----
        case .meter:
            // Meter - unlike other streams, the Meter stream contains multiple Meters
            //         and must be processed by a class method on the Meter object
            Meter.vitaProcessor(vitaPacket, radio: self)

        case .panadapter:
            if let object = panadapters[vitaPacket.streamId] { procesStream( object, "Panadapter") }

        case .waterfall:
            if let object = waterfalls[vitaPacket.streamId] { procesStream( object, "Waterfall") }

        // ----- New API versions -----
        case .daxAudio where version.isNewApi:
            if let object = daxRxAudioStreams[vitaPacket.streamId] { procesStream( object, "DaxRxAudio") }
            if let object = daxMicAudioStreams[vitaPacket.streamId] { procesStream( object, "DaxMicAudio") }
            if let object = remoteRxAudioStreams[vitaPacket.streamId] { procesStream( object, "RemoteRxAudio") }

        case .daxReducedBw where version.isNewApi:
            if let object = daxRxAudioStreams[vitaPacket.streamId] { procesStream( object, "DaxRxAudio (reduced BW)") }
            if let object = daxMicAudioStreams[vitaPacket.streamId] {
                procesStream(object, "DaxMicAudio (reduced BW)")
            }

        case .opus where version.isNewApi:
            if let object = remoteRxAudioStreams[vitaPacket.streamId] { procesStream( object, "remoteRxAudio (Opus)") }

        case .daxIq24 where version.isNewApi, .daxIq48 where version.isNewApi, .daxIq96 where version.isNewApi,
            .daxIq192 where version.isNewApi:
            if let object = daxIqStreams[vitaPacket.streamId] { procesStream( object, "DaxIq") }

        // ----- Old API versions -----
        case .daxAudio:
            if let object = audioStreams[vitaPacket.streamId] { procesStream( object, "Audio") }
            if let object = micAudioStreams[vitaPacket.streamId] { procesStream( object, "MicAudio") }

        case .daxReducedBw:
            if let object = audioStreams[vitaPacket.streamId] { procesStream( object, "Audio (reduced BW)") }
            if let object = micAudioStreams[vitaPacket.streamId] { procesStream( object, "MicAudio (reduced BW)") }

        case .daxIq24, .daxIq48, .daxIq96, .daxIq192:
            if let object = iqStreams[vitaPacket.streamId] { procesStream(object, "Iq") }

        case .opus:
            if let object = opusAudioStreams[vitaPacket.streamId] { procesStream( object, "Opus") }

        default:
            // log the error
            _log(
                "Radio, unknown Vita class code: \(vitaPacket.classCode.description()) Stream Id ="
                    + " \(vitaPacket.streamId.hex)",
                .error, #function, #file, #line)
        }
    }

    // MARK: - Private methods (send commands)

    /// Set an Apf property on the Radio
    ///
    /// - Parameters:
    ///   - token:      the parse token
    ///   - value:      the new value
    ///
    private func apfCmd( _ token: EqApfToken, _ value: Any) {
        sendCommand("eq apf " + token.rawValue + "=\(value)")
    }
    /// Set a Mixer property on the Radio
    ///
    /// - Parameters:
    ///   - token:      the parse token
    ///   - value:      the new value
    ///
    private func mixerCmd( _ token: String, _ value: Any) {
        sendCommand("mixer " + token + " \(value)")
    }
    /// Set a Radio property on the Radio
    ///
    /// - Parameters:
    ///   - token:      the parse token
    ///   - value:      the new value
    ///
    private func radioSetCmd( _ token: RadioToken, _ value: Any) {
        sendCommand("radio set " + token.rawValue + "=\(value)")
    }
    private func radioSetCmd( _ token: String, _ value: Any) {
        sendCommand("radio set " + token + "=\(value)")
    }
    /// Set a Radio property on the Radio
    ///
    /// - Parameters:
    ///   - token:      the parse token
    ///   - value:      the new value
    ///
    private func radioCmd( _ token: RadioToken, _ value: Any) {
        sendCommand("radio " + token.rawValue + " \(value)")
    }
    private func radioCmd( _ token: String, _ value: Any) {
        sendCommand("radio " + token + " \(value)")
    }
    /// Set a Radio Filter property on the Radio
    ///
    /// - Parameters:
    ///   - token:      the parse token
    ///   - value:      the new value
    ///
    private func radioFilterCmd( _ token1: RadioFilterSharpness, _ token2: RadioFilterSharpness, _ value: Any) {
        sendCommand("radio filter_sharpness" + " " + token1.rawValue + " " + token2.rawValue + "=\(value)")
    }
    /// Set Xmit on the Radio
    ///
    /// - Parameters:
    ///   - token:      the parse token
    ///   - value:      the new value
    ///
    private func xmitCmd(_ value: Any) {
        sendCommand("xmit " + "\(value)")
    }
}
// swiftlint:disable:this file_length - Keep the existing Radio implementation together.
