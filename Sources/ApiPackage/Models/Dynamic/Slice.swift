//
//  xLib6000.Slice.swift
//  xLib6000
//
//  Created by Douglas Adams on 6/2/15.
//  Copyright (c) 2015 Douglas Adams, K3TZR
//

import Foundation

public typealias SliceId  = ObjectId
public typealias Hz       = Int

// swiftlint:disable type_body_length - Keep existing members together for private storage access.
/// Slice Class implementation
///
///      creates a Slice instance to be used by a Client to support the
///      rendering of a Slice. Slice objects are added, removed and
///      updated by the incoming TCP messages. They are collected in the
///      slices collection on the Radio object.
///
public final class Slice: NSObject, DynamicModel {
// swiftlint:enable type_body_length

  // MARK: - Static properties

  static let kMinOffset                     = -99_999      // frequency offset range
  static let kMaxOffset                     = 99_999

  // MARK: - Public properties

  public                let id: SliceId

  @objc dynamic public var chainMode: String { storage[\.chainMode] }
  @objc dynamic public var agcThresholdMode: String { storage[\.agcThresholdMode] }
  @objc dynamic public var daxIqChannel: Int { storage[\.daxIqChannel] }
  @objc dynamic public var nrWindowLength: Int { storage[\.nrWindowLength] }
  @objc dynamic public var nrDelay: Int { storage[\.nrDelay] }
  @objc dynamic public var nrAdaptMode: String { storage[\.nrAdaptMode] }
  @objc dynamic public var nrIsdftMode: String { storage[\.nrIsdftMode] }
  @objc dynamic public var nrlEnabled: Bool { storage[\.nrlEnabled] }
  @objc dynamic public var nrlLevel: Int { storage[\.nrlLevel] }
  @objc dynamic public var nrlFilterSize: Int { storage[\.nrlFilterSize] }
  @objc dynamic public var nrlDelay: Int { storage[\.nrlDelay] }
  @objc dynamic public var nrlLeakageLevel: Int { storage[\.nrlLeakageLevel] }
  @objc dynamic public var nrfEnabled: Bool { storage[\.nrfEnabled] }
  @objc dynamic public var nrfWindowIncrement: Int { storage[\.nrfWindowIncrement] }
  @objc dynamic public var nrfWindowLength: Int { storage[\.nrfWindowLength] }
  @objc dynamic public var anfWindowLength: Int { storage[\.anfWindowLength] }
  @objc dynamic public var anfDelay: Int { storage[\.anfDelay] }
  @objc dynamic public var anfAdaptMode: String { storage[\.anfAdaptMode] }
  @objc dynamic public var anfIsdftMode: String { storage[\.anfIsdftMode] }
  @objc dynamic public var anflEnabled: Bool { storage[\.anflEnabled] }
  @objc dynamic public var anflLevel: Int { storage[\.anflLevel] }
  @objc dynamic public var anflFilterSize: Int { storage[\.anflFilterSize] }
  @objc dynamic public var anflDelay: Int { storage[\.anflDelay] }
  @objc dynamic public var anflLeakageLevel: Int { storage[\.anflLeakageLevel] }
  @objc dynamic public var anftEnabled: Bool { storage[\.anftEnabled] }
  @objc dynamic public var anftMinDb: Int { storage[\.anftMinDb] }
  @objc dynamic public var anftToneDbDiff: Int { storage[\.anftToneDbDiff] }
  @objc dynamic public var rxErrorMHz: Double { storage[\.rxErrorMHz] }
  @objc dynamic public var escEnabled: Bool { storage[\.escEnabled] }
  @objc dynamic public var escGain: Double { storage[\.escGain] }
  @objc dynamic public var escPhaseShift: Double { storage[\.escPhaseShift] }
  @objc dynamic public var maxInternalPaPower: Int { storage[\.maxInternalPaPower] }

  @objc dynamic public var active: Bool {
    get { _active }
    set { storage.update(self, \.active, \.active, newValue) { sliceCmd( .active, newValue.as1or0) } }
  }
  @objc dynamic public var agcMode: String {
    get { _agcMode }
    set { storage.update(self, \.agcMode, \.agcMode, newValue) { sliceCmd( .agcMode, newValue) } }
  }
  @objc dynamic public var agcOffLevel: Int {
    get { _agcOffLevel }
    set { storage.update(self, \.agcOffLevel, \.agcOffLevel, newValue) { sliceCmd( .agcOffLevel, newValue) } }
  }
  @objc dynamic public var agcThreshold: Int {
    get { _agcThreshold }
    set { storage.update(self, \.agcThreshold, \.agcThreshold, newValue) { sliceCmd( .agcThreshold, newValue) } }
  }
  @objc dynamic public var anfEnabled: Bool {
    get { _anfEnabled }
    set { storage.update(self, \.anfEnabled, \.anfEnabled, newValue) { sliceCmd( .anfEnabled, newValue.as1or0) } }
  }
  @objc dynamic public var anfLevel: Int {
    get { _anfLevel }
    set { storage.update(self, \.anfLevel, \.anfLevel, newValue) { sliceCmd( .anfLevel, newValue) } }
  }
  @objc dynamic public var apfEnabled: Bool {
    get { _apfEnabled }
    set { storage.update(self, \.apfEnabled, \.apfEnabled, newValue) { sliceCmd( .apfEnabled, newValue.as1or0) } }
  }
  @objc dynamic public var apfLevel: Int {
    get { _apfLevel }
    set { storage.update(self, \.apfLevel, \.apfLevel, newValue) { sliceCmd( .apfLevel, newValue) } }
  }
  @objc dynamic public var audioGain: Int {
    get { _audioGain }
    set { storage.update(self, \.audioGain, \.audioGain, newValue) { audioGainCmd(newValue) } }
  }
  @objc dynamic public var audioMute: Bool {
    get { _audioMute }
    set { storage.update(self, \.audioMute, \.audioMute, newValue) { audioMuteCmd(newValue) } }
  }
  @objc dynamic public var audioPan: Int {
    get { _audioPan }
    set { storage.update(self, \.audioPan, \.audioPan, newValue) { audioPanCmd(newValue) } }
  }
  @objc dynamic public var daxChannel: Int {
    get { _daxChannel }
    set { storage.update(self, \.daxChannel, \.daxChannel, newValue) { sliceCmd(.daxChannel, newValue) } }
  }
  @objc dynamic public var dfmPreDeEmphasisEnabled: Bool {
    get { _dfmPreDeEmphasisEnabled }
        set {
            storage.update(self, \.dfmPreDeEmphasisEnabled, \.dfmPreDeEmphasisEnabled, newValue) {
                sliceCmd(.dfmPreDeEmphasisEnabled, newValue.as1or0)
            }
        }
  }
  @objc dynamic public var digitalLowerOffset: Int {
    get { _digitalLowerOffset }
        set {
            storage.update(self, \.digitalLowerOffset, \.digitalLowerOffset, newValue) {
                sliceCmd(.digitalLowerOffset, newValue)
            }
        }
  }
  @objc dynamic public var digitalUpperOffset: Int {
    get { _digitalUpperOffset }
        set {
            storage.update(self, \.digitalUpperOffset, \.digitalUpperOffset, newValue) {
                sliceCmd(.digitalUpperOffset, newValue)
            }
        }
  }
  @objc dynamic public var diversityEnabled: Bool {
    get { _diversityEnabled }
        set {
            storage.update(self, \.diversityEnabled, \.diversityEnabled, newValue) {
                sliceCmd(.diversityEnabled, newValue.as1or0)
            }
        }
  }
  @objc dynamic public var filterHigh: Int {
    get { _filterHigh }
    set {
      storage.withWriter {
        let value = filterHighLimits(newValue)
        storage.update(self, \.filterHigh, \.filterHigh, value) { filterCmd(low: _filterLow, high: value) }
      }
    }
  }
  @objc dynamic public var filterLow: Int {
    get { _filterLow }
    set {
      storage.withWriter {
        let value = filterLowLimits(newValue)
        storage.update(self, \.filterLow, \.filterLow, value) { filterCmd(low: value, high: _filterHigh) }
      }
    }
  }
  @objc dynamic public var fmDeviation: Int {
    get { _fmDeviation }
    set { storage.update(self, \.fmDeviation, \.fmDeviation, newValue) { sliceCmd(.fmDeviation, newValue) } }
  }
  @objc dynamic public var fmRepeaterOffset: Float {
    get { _fmRepeaterOffset }
        set {
            storage.update(self, \.fmRepeaterOffset, \.fmRepeaterOffset, newValue) {
                sliceCmd(.fmRepeaterOffset, newValue)
            }
        }
  }
  @objc dynamic public var fmToneBurstEnabled: Bool {
    get { _fmToneBurstEnabled }
        set {
            storage.update(self, \.fmToneBurstEnabled, \.fmToneBurstEnabled, newValue) {
                sliceCmd(.fmToneBurstEnabled, newValue.as1or0)
            }
        }
  }
  @objc dynamic public var fmToneFreq: Float {
    get { _fmToneFreq }
    set { storage.update(self, \.fmToneFreq, \.fmToneFreq, newValue) { sliceCmd( .fmToneFreq, newValue) } }
  }
  @objc dynamic public var fmToneMode: String {
    get { _fmToneMode }
    set { storage.update(self, \.fmToneMode, \.fmToneMode, newValue) { sliceCmd( .fmToneMode, newValue) } }
  }
  @objc dynamic public var frequency: Hz {
    get { _frequency }
    set {
      storage.withWriter {
        guard !_locked else { return }
        storage.update(self, \.frequency, \.frequency, newValue) { sliceTuneCmd(newValue.hzToMhz) }
      }
    }
  }
  @objc dynamic public var locked: Bool {
    get { _locked }
    set { storage.update(self, \.locked, \.locked, newValue) { sliceLock( newValue == true ? "lock" : "unlock") } }
  }
  @objc dynamic public var loopAEnabled: Bool {
    get { _loopAEnabled }
    set { storage.update(self, \.loopAEnabled, \.loopAEnabled, newValue) { sliceCmd( .loopAEnabled, newValue.as1or0) } }
  }
  @objc dynamic public var loopBEnabled: Bool {
    get { _loopBEnabled }
    set { storage.update(self, \.loopBEnabled, \.loopBEnabled, newValue) { sliceCmd( .loopBEnabled, newValue.as1or0) } }
  }
  @objc dynamic public var mode: String {
    get { _mode }
    set { storage.update(self, \.mode, \.mode, newValue) { sliceCmd( .mode, newValue) } }
  }
  @objc dynamic public var nbEnabled: Bool {
    get { _nbEnabled }
    set { storage.update(self, \.nbEnabled, \.nbEnabled, newValue) { sliceCmd( .nbEnabled, newValue.as1or0) } }
  }
  @objc dynamic public var nbLevel: Int {
    get { _nbLevel }
    set { storage.update(self, \.nbLevel, \.nbLevel, newValue) { sliceCmd( .nbLevel, newValue) } }
  }
  @objc dynamic public var nrEnabled: Bool {
    get { _nrEnabled }
    set { storage.update(self, \.nrEnabled, \.nrEnabled, newValue) { sliceCmd( .nrEnabled, newValue.as1or0) } }
  }
  @objc dynamic public var nrLevel: Int {
    get { _nrLevel }
    set { storage.update(self, \.nrLevel, \.nrLevel, newValue) { sliceCmd( .nrLevel, newValue) } }
  }
  @objc dynamic public var playbackEnabled: Bool {
    get { _playbackEnabled }
        set {
            storage.update(self, \.playbackEnabled, \.playbackEnabled, newValue) {
                sliceCmd(.playbackEnabled, newValue.as1or0)
            }
        }
  }
  @objc dynamic public var recordEnabled: Bool {
    get { _recordEnabled }
        set {
            storage.update(self, \.recordEnabled, \.recordEnabled, newValue) {
                sliceCmd(.recordEnabled, newValue.as1or0)
            }
        }
  }
  @objc dynamic public var repeaterOffsetDirection: String {
    get { _repeaterOffsetDirection }
        set {
            storage.update(self, \.repeaterOffsetDirection, \.repeaterOffsetDirection, newValue) {
                sliceCmd(.repeaterOffsetDirection, newValue)
            }
        }
  }
  @objc dynamic public var rfGain: Int {
    get { _rfGain }
    set { storage.update(self, \.rfGain, \.rfGain, newValue) { sliceCmd( .rfGain, newValue) } }
  }
  @objc dynamic public var ritEnabled: Bool {
    get { _ritEnabled }
    set { storage.update(self, \.ritEnabled, \.ritEnabled, newValue) { sliceCmd( .ritEnabled, newValue.as1or0) } }
  }
  @objc dynamic public var ritOffset: Int {
    get { _ritOffset }
    set { storage.update(self, \.ritOffset, \.ritOffset, newValue) { sliceCmd( .ritOffset, newValue) } }
  }
  @objc dynamic public var rttyMark: Int {
    get { _rttyMark }
    set { storage.update(self, \.rttyMark, \.rttyMark, newValue) { sliceCmd( .rttyMark, newValue) } }
  }
  @objc dynamic public var rttyShift: Int {
    get { _rttyShift }
    set { storage.update(self, \.rttyShift, \.rttyShift, newValue) { sliceCmd( .rttyShift, newValue) } }
  }
  @objc dynamic public var rxAnt: Radio.AntennaPort {
    get { _rxAnt }
    set { storage.update(self, \.rxAnt, \.rxAnt, newValue) { sliceCmd( .rxAnt, newValue) } }
  }
  @objc dynamic public var sampleRate: Int {
    get { _sampleRate }
    set { storage.update(self, \.sampleRate, \.sampleRate, newValue) { sliceCmd( .sampleRate, newValue) } }
  }
  @objc dynamic public var step: Int {
    get { _step }
    set { storage.update(self, \.step, \.step, newValue) { sliceCmd( .step, newValue) } }
  }
  @objc dynamic public var stepList: String {
    get { _stepList }
    set { storage.update(self, \.stepList, \.stepList, newValue) { sliceCmd( .stepList, newValue) } }
  }
  @objc dynamic public var squelchEnabled: Bool {
    get { _squelchEnabled }
        set {
            storage.update(self, \.squelchEnabled, \.squelchEnabled, newValue) {
                sliceCmd(.squelchEnabled, newValue.as1or0)
            }
        }
  }
  @objc dynamic public var squelchLevel: Int {
    get { _squelchLevel }
    set { storage.update(self, \.squelchLevel, \.squelchLevel, newValue) { sliceCmd( .squelchLevel, newValue) } }
  }
  @objc dynamic public var txAnt: String {
    get { _txAnt }
    set { storage.update(self, \.txAnt, \.txAnt, newValue) { sliceCmd( .txAnt, newValue) } }
  }
  @objc dynamic public var txEnabled: Bool {
    get { _txEnabled }
    set {
      storage.update(self, \.txEnabled, \.txEnabled, newValue) {
        _log("Slice, \(sliceLetter ?? "") TX enabled: id = \(id)", .debug, #function, #file, #line)
        sliceCmd( .txEnabled, newValue.as1or0)
      }
    }
  }
  @objc dynamic public var txOffsetFreq: Float {
    get { _txOffsetFreq }
    set { storage.update(self, \.txOffsetFreq, \.txOffsetFreq, newValue) { sliceCmd( .txOffsetFreq, newValue) } }
  }
  @objc dynamic public var wnbEnabled: Bool {
    get { _wnbEnabled }
    set { storage.update(self, \.wnbEnabled, \.wnbEnabled, newValue) { sliceCmd( .wnbEnabled, newValue.as1or0) } }
  }
  @objc dynamic public var wnbLevel: Int {
    get { _wnbLevel }
    set { storage.update(self, \.wnbLevel, \.wnbLevel, newValue) { sliceCmd(.wnbLevel, newValue) } }
  }
  @objc dynamic public var xitEnabled: Bool {
    get { _xitEnabled }
    set { storage.update(self, \.xitEnabled, \.xitEnabled, newValue) { sliceCmd( .xitEnabled, newValue.as1or0) } }
  }
  @objc dynamic public var xitOffset: Int {
    get { _xitOffset }
    set { storage.update(self, \.xitOffset, \.xitOffset, newValue) { sliceCmd( .xitOffset, newValue) } }
  }

  @objc dynamic public var autoPan: Bool {
    get { _autoPan }
    set { storage.update(self, \.autoPan, \.autoPan, newValue) }
  }
  @objc dynamic public var daxClients: Int {
    get { _daxClients }
    set { storage.update(self, \.daxClients, \.daxClients, newValue) }
  }
  @objc dynamic public var daxTxEnabled: Bool {
    get { _daxTxEnabled }
    set { storage.update(self, \.daxTxEnabled, \.daxTxEnabled, newValue) }
  }
  @objc dynamic public var detached: Bool {
    get { _detached }
    set { storage.update(self, \.detached, \.detached, newValue) }
  }
  @objc dynamic public var diversityChild: Bool {
    get { _diversityChild }
    set { if _diversityChild != newValue { if _diversityIsAllowed { _diversityChild = newValue } }}}
  @objc dynamic public var diversityIndex: Int {
    get { _diversityIndex }
    set { if _diversityIndex != newValue { if _diversityIsAllowed { _diversityIndex = newValue } }}}
  @objc dynamic public var diversityParent: Bool {
    get { _diversityParent }
    set { if _diversityParent != newValue { if _diversityIsAllowed { _diversityParent = newValue } }}}
  @objc dynamic public var inUse: Bool {
    return _inUse }

  @objc dynamic public var modeList: [String] {
    get { _modeList }
    set { storage.update(self, \.modeList, \.modeList, newValue) }
  }
  @objc dynamic public var nr2: Int {
    get { _nr2 }
    set { storage.update(self, \.nr2, \.nr2, newValue) }
  }
  @objc dynamic public var owner: Int {
    get { _owner }
    set { storage.update(self, \.owner, \.owner, newValue) }
  }
  @objc dynamic public var panadapterId: PanadapterStreamId {
    get { _panadapterId }
    set { storage.update(self, \.panadapterId, \.panadapterId, newValue) }
  }
  @objc dynamic public var postDemodBypassEnabled: Bool {
    get { _postDemodBypassEnabled }
    set { storage.update(self, \.postDemodBypassEnabled, \.postDemodBypassEnabled, newValue) }
  }
  @objc dynamic public var postDemodHigh: Int {
    get { _postDemodHigh }
    set { storage.update(self, \.postDemodHigh, \.postDemodHigh, newValue) }
  }
  @objc dynamic public var postDemodLow: Int {
    get { _postDemodLow }
    set { storage.update(self, \.postDemodLow, \.postDemodLow, newValue) }
  }
  @objc dynamic public var qskEnabled: Bool {
    get { _qskEnabled }
    set { storage.update(self, \.qskEnabled, \.qskEnabled, newValue) }
  }
  @objc dynamic public var recordLength: Float {
    get { _recordLength }
    set { storage.update(self, \.recordLength, \.recordLength, newValue) }
  }
  @objc dynamic public var rxAntList: [Radio.AntennaPort] {
    get { _rxAntList }
    set { _rxAntList = newValue } }

  @objc dynamic public var clientHandle: Handle {
    return _clientHandle }

  @objc dynamic public var sliceLetter: String? {
    return _sliceLetter }

  @objc dynamic public var txAntList: [Radio.AntennaPort] {
    get { _txAntList }
    set { _txAntList = newValue } }

  @objc dynamic public var wide: Bool {
    get { _wide }
    set { _wide = newValue } }

  @objc dynamic public var agcNames: [String] {
    get { storage[\.agcNames] }
    set { storage.update(self, \.agcNames, \.agcNames, newValue) }
  }
  @objc dynamic public  let daxChoices      = Api.kDaxChannels

  public enum Offset: String, Sendable {
    case up
    case down
    case simplex
  }
  public enum AgcMode: String, CaseIterable, Sendable {
    case off
    case slow
    case med
    case fast

    static func names() -> [String] {
      return [AgcMode.off.rawValue, AgcMode.slow.rawValue, AgcMode.med.rawValue, AgcMode.fast.rawValue]
    }
  }

  // MARK: - Internal properties

  var _active: Bool {
    get { storage[\.active] }
    set { storage.update(self, \.active, \.active, newValue) }
  }
  var _agcMode: String {
    get { storage[\.agcMode] }
    set { storage.update(self, \.agcMode, \.agcMode, newValue) }
  }
  var _agcOffLevel: Int {
    get { storage[\.agcOffLevel] }
    set { storage.update(self, \.agcOffLevel, \.agcOffLevel, newValue) }
  }
  var _agcThreshold: Int {
    get { storage[\.agcThreshold] }
    set { storage.update(self, \.agcThreshold, \.agcThreshold, newValue) }
  }
  var _anfEnabled: Bool {
    get { storage[\.anfEnabled] }
    set { storage.update(self, \.anfEnabled, \.anfEnabled, newValue) }
  }
  var _anfLevel: Int {
    get { storage[\.anfLevel] }
    set { storage.update(self, \.anfLevel, \.anfLevel, newValue) }
  }
  var _apfEnabled: Bool {
    get { storage[\.apfEnabled] }
    set { storage.update(self, \.apfEnabled, \.apfEnabled, newValue) }
  }
  var _apfLevel: Int {
    get { storage[\.apfLevel] }
    set { storage.update(self, \.apfLevel, \.apfLevel, newValue) }
  }
  var _audioGain: Int {
    get { storage[\.audioGain] }
    set { storage.update(self, \.audioGain, \.audioGain, newValue) }
  }
  var _audioMute: Bool {
    get { storage[\.audioMute] }
    set { storage.update(self, \.audioMute, \.audioMute, newValue) }
  }
  var _audioPan: Int {
    get { storage[\.audioPan] }
    set { storage.update(self, \.audioPan, \.audioPan, newValue) }
  }
  var _autoPan: Bool {
    get { storage[\.autoPan] }
    set { storage.update(self, \.autoPan, \.autoPan, newValue) }
  }
  var _clientHandle: Handle {
    get { storage[\.clientHandle] }
    set { storage.update(self, \.clientHandle, \.clientHandle, newValue) }
  }
  var _daxChannel: Int {
    get { storage[\.daxChannel] }
    set { storage.update(self, \.daxChannel, \.daxChannel, newValue) }
  }
  var _daxClients: Int {
    get { storage[\.daxClients] }
    set { storage.update(self, \.daxClients, \.daxClients, newValue) }
  }
  var _daxTxEnabled: Bool {
    get { storage[\.daxTxEnabled] }
    set { storage.update(self, \.daxTxEnabled, \.daxTxEnabled, newValue) }
  }
  var _detached: Bool {
    get { storage[\.detached] }
    set { storage.update(self, \.detached, \.detached, newValue) }
  }
  var _dfmPreDeEmphasisEnabled: Bool {
    get { storage[\.dfmPreDeEmphasisEnabled] }
    set { storage.update(self, \.dfmPreDeEmphasisEnabled, \.dfmPreDeEmphasisEnabled, newValue) }
  }
  var _digitalLowerOffset: Int {
    get { storage[\.digitalLowerOffset] }
    set { storage.update(self, \.digitalLowerOffset, \.digitalLowerOffset, newValue) }
  }
  var _digitalUpperOffset: Int {
    get { storage[\.digitalUpperOffset] }
    set { storage.update(self, \.digitalUpperOffset, \.digitalUpperOffset, newValue) }
  }
  var _diversityChild: Bool {
    get { storage[\.diversityChild] }
    set { storage.update(self, \.diversityChild, \.diversityChild, newValue) }
  }
  var _diversityEnabled: Bool {
    get { storage[\.diversityEnabled] }
    set { storage.update(self, \.diversityEnabled, \.diversityEnabled, newValue) }
  }
  var _diversityIndex: Int {
    get { storage[\.diversityIndex] }
    set { storage.update(self, \.diversityIndex, \.diversityIndex, newValue) }
  }
  var _diversityParent: Bool {
    get { storage[\.diversityParent] }
    set { storage.update(self, \.diversityParent, \.diversityParent, newValue) }
  }
  var _filterHigh: Int {
    get { storage[\.filterHigh] }
    set { storage.update(self, \.filterHigh, \.filterHigh, newValue) }
  }
  var _filterLow: Int {
    get { storage[\.filterLow] }
    set { storage.update(self, \.filterLow, \.filterLow, newValue) }
  }
  var _fmDeviation: Int {
    get { storage[\.fmDeviation] }
    set { storage.update(self, \.fmDeviation, \.fmDeviation, newValue) }
  }
  var _fmRepeaterOffset: Float {
    get { storage[\.fmRepeaterOffset] }
    set { storage.update(self, \.fmRepeaterOffset, \.fmRepeaterOffset, newValue) }
  }
  var _fmToneBurstEnabled: Bool {
    get { storage[\.fmToneBurstEnabled] }
    set { storage.update(self, \.fmToneBurstEnabled, \.fmToneBurstEnabled, newValue) }
  }
  var _fmToneFreq: Float {
    get { storage[\.fmToneFreq] }
    set { storage.update(self, \.fmToneFreq, \.fmToneFreq, newValue) }
  }
  var _fmToneMode: String {
    get { storage[\.fmToneMode] }
    set { storage.update(self, \.fmToneMode, \.fmToneMode, newValue) }
  }
  var _frequency: Hz {
    get { storage[\.frequency] }
    set { storage.update(self, \.frequency, \.frequency, newValue) }
  }
  var _inUse: Bool {
    get { storage[\.inUse] }
    set { storage.update(self, \.inUse, \.inUse, newValue) }
  }
  var _locked: Bool {
    get { storage[\.locked] }
    set { storage.update(self, \.locked, \.locked, newValue) }
  }
  var _loopAEnabled: Bool {
    get { storage[\.loopAEnabled] }
    set { storage.update(self, \.loopAEnabled, \.loopAEnabled, newValue) }
  }
  var _loopBEnabled: Bool {
    get { storage[\.loopBEnabled] }
    set { storage.update(self, \.loopBEnabled, \.loopBEnabled, newValue) }
  }
  var _mode: String {
    get { storage[\.mode] }
    set { storage.update(self, \.mode, \.mode, newValue) }
  }
  var _modeList: [String] {
    get { storage[\.modeList] }
    set { storage.update(self, \.modeList, \.modeList, newValue) }
  }
  var _nbEnabled: Bool {
    get { storage[\.nbEnabled] }
    set { storage.update(self, \.nbEnabled, \.nbEnabled, newValue) }
  }
  var _nbLevel: Int {
    get { storage[\.nbLevel] }
    set { storage.update(self, \.nbLevel, \.nbLevel, newValue) }
  }
  var _nrEnabled: Bool {
    get { storage[\.nrEnabled] }
    set { storage.update(self, \.nrEnabled, \.nrEnabled, newValue) }
  }
  var _nrLevel: Int {
    get { storage[\.nrLevel] }
    set { storage.update(self, \.nrLevel, \.nrLevel, newValue) }
  }
  var _nr2: Int {
    get { storage[\.nr2] }
    set { storage.update(self, \.nr2, \.nr2, newValue) }
  }
  var _owner: Int {
    get { storage[\.owner] }
    set { storage.update(self, \.owner, \.owner, newValue) }
  }
  var _panadapterId: PanadapterStreamId {
    get { storage[\.panadapterId] }
    set { storage.update(self, \.panadapterId, \.panadapterId, newValue) }
  }
  var _playbackEnabled: Bool {
    get { storage[\.playbackEnabled] }
    set { storage.update(self, \.playbackEnabled, \.playbackEnabled, newValue) }
  }
  var _postDemodBypassEnabled: Bool {
    get { storage[\.postDemodBypassEnabled] }
    set { storage.update(self, \.postDemodBypassEnabled, \.postDemodBypassEnabled, newValue) }
  }
  var _postDemodHigh: Int {
    get { storage[\.postDemodHigh] }
    set { storage.update(self, \.postDemodHigh, \.postDemodHigh, newValue) }
  }
  var _postDemodLow: Int {
    get { storage[\.postDemodLow] }
    set { storage.update(self, \.postDemodLow, \.postDemodLow, newValue) }
  }
  var _qskEnabled: Bool {
    get { storage[\.qskEnabled] }
    set { storage.update(self, \.qskEnabled, \.qskEnabled, newValue) }
  }
  var _recordEnabled: Bool {
    get { storage[\.recordEnabled] }
    set { storage.update(self, \.recordEnabled, \.recordEnabled, newValue) }
  }
  var _recordLength: Float {
    get { storage[\.recordLength] }
    set { storage.update(self, \.recordLength, \.recordLength, newValue) }
  }
  var _repeaterOffsetDirection: String {
    get { storage[\.repeaterOffsetDirection] }
    set { storage.update(self, \.repeaterOffsetDirection, \.repeaterOffsetDirection, newValue) }
  }
  var _rfGain: Int {
    get { storage[\.rfGain] }
    set { storage.update(self, \.rfGain, \.rfGain, newValue) }
  }
  var _ritEnabled: Bool {
    get { storage[\.ritEnabled] }
    set { storage.update(self, \.ritEnabled, \.ritEnabled, newValue) }
  }
  var _ritOffset: Int {
    get { storage[\.ritOffset] }
    set { storage.update(self, \.ritOffset, \.ritOffset, newValue) }
  }
  var _rttyMark: Int {
    get { storage[\.rttyMark] }
    set { storage.update(self, \.rttyMark, \.rttyMark, newValue) }
  }
  var _rttyShift: Int {
    get { storage[\.rttyShift] }
    set { storage.update(self, \.rttyShift, \.rttyShift, newValue) }
  }
  var _rxAnt: String {
    get { storage[\.rxAnt] }
    set { storage.update(self, \.rxAnt, \.rxAnt, newValue) }
  }
  var _rxAntList: [String] {
    get { storage[\.rxAntList] }
    set { storage.update(self, \.rxAntList, \.rxAntList, newValue) }
  }
  var _sampleRate: Int {
    get { storage[\.sampleRate] }
    set { storage.update(self, \.sampleRate, \.sampleRate, newValue) }
  }
  var _sliceLetter: String? {
    get { storage[\.sliceLetter] }
    set { storage.update(self, \.sliceLetter, \.sliceLetter, newValue) }
  }
  var _step: Int {
    get { storage[\.step] }
    set { storage.update(self, \.step, \.step, newValue) }
  }
  var _squelchEnabled: Bool {
    get { storage[\.squelchEnabled] }
    set { storage.update(self, \.squelchEnabled, \.squelchEnabled, newValue) }
  }
  var _squelchLevel: Int {
    get { storage[\.squelchLevel] }
    set { storage.update(self, \.squelchLevel, \.squelchLevel, newValue) }
  }
  var _stepList: String {
    get { storage[\.stepList] }
    set { storage.update(self, \.stepList, \.stepList, newValue) }
  }
  var _txAnt: String {
    get { storage[\.txAnt] }
    set { storage.update(self, \.txAnt, \.txAnt, newValue) }
  }
  var _txAntList: [String] {
    get { storage[\.txAntList] }
    set { storage.update(self, \.txAntList, \.txAntList, newValue) }
  }
  var _txEnabled: Bool {
    get { storage[\.txEnabled] }
    set { storage.update(self, \.txEnabled, \.txEnabled, newValue) }
  }
  var _txOffsetFreq: Float {
    get { storage[\.txOffsetFreq] }
    set { storage.update(self, \.txOffsetFreq, \.txOffsetFreq, newValue) }
  }
  var _wide: Bool {
    get { storage[\.wide] }
    set { storage.update(self, \.wide, \.wide, newValue) }
  }
  var _wnbEnabled: Bool {
    get { storage[\.wnbEnabled] }
    set { storage.update(self, \.wnbEnabled, \.wnbEnabled, newValue) }
  }
  var _wnbLevel: Int {
    get { storage[\.wnbLevel] }
    set { storage.update(self, \.wnbLevel, \.wnbLevel, newValue) }
  }
  var _xitEnabled: Bool {
    get { storage[\.xitEnabled] }
    set { storage.update(self, \.xitEnabled, \.xitEnabled, newValue) }
  }
  var _xitOffset: Int {
    get { storage[\.xitOffset] }
    set { storage.update(self, \.xitOffset, \.xitOffset, newValue) }
  }

  enum Token: String {
    case chainMode = "chain_mode"
    case agcThresholdMode = "agc_threshold_mode"
    case daxIqChannel = "dax_iq_channel"
    case nrWindowLength = "nr_wlen"
    case nrDelay = "nr_delay"
    case nrAdaptMode = "nr_adapt_mode"
    case nrIsdftMode = "nr_isdft_mode"
    case nrlEnabled = "nrl"
    case nrlLevel = "nrl_level"
    case nrlFilterSize = "nrl_filter_size"
    case nrlDelay = "nrl_delay"
    case nrlLeakageLevel = "nrl_leakage_level"
    case nrfEnabled = "nrf"
    case nrfWindowIncrement = "nrf_winc"
    case nrfWindowLength = "nrf_wlen"
    case anfWindowLength = "anf_wlen"
    case anfDelay = "anf_delay"
    case anfAdaptMode = "anf_adapt_mode"
    case anfIsdftMode = "anf_isdft_mode"
    case anflEnabled = "anfl"
    case anflLevel = "anfl_level"
    case anflFilterSize = "anfl_filter_size"
    case anflDelay = "anfl_delay"
    case anflLeakageLevel = "anfl_leakage_level"
    case anftEnabled = "anft"
    case anftMinDb = "anft_min_db"
    case anftToneDbDiff = "anft_tone_db_diff"
    case rxErrorMHz = "rx_error_mhz"
    case escEnabled = "esc"
    case escGain = "esc_gain"
    case escPhaseShift = "esc_phase_shift"
    case maxInternalPaPower = "max_internal_pa_power"
    case active
    case agcMode                    = "agc_mode"
    case agcOffLevel                = "agc_off_level"
    case agcThreshold               = "agc_threshold"
    case anfEnabled                 = "anf"
    case anfLevel                   = "anf_level"
    case apfEnabled                 = "apf"
    case apfLevel                   = "apf_level"
    case audioGain                  = "audio_gain"
    case audioLevel                 = "audio_level"
    case audioMute                  = "audio_mute"
    case audioPan                   = "audio_pan"
    case clientHandle               = "client_handle"
    case daxChannel                 = "dax"
    case daxClients                 = "dax_clients"
    case daxTxEnabled               = "dax_tx"
    case detached
    case dfmPreDeEmphasisEnabled    = "dfm_pre_de_emphasis"
    case digitalLowerOffset         = "digl_offset"
    case digitalUpperOffset         = "digu_offset"
    case diversityEnabled           = "diversity"
    case diversityChild             = "diversity_child"
    case diversityIndex             = "diversity_index"
    case diversityParent            = "diversity_parent"
    case filterHigh                 = "filter_hi"
    case filterLow                  = "filter_lo"
    case fmDeviation                = "fm_deviation"
    case fmRepeaterOffset           = "fm_repeater_offset_freq"
    case fmToneBurstEnabled         = "fm_tone_burst"
    case fmToneMode                 = "fm_tone_mode"
    case fmToneFreq                 = "fm_tone_value"
    case frequency                  = "rf_frequency"
    case ghost
    case inUse                      = "in_use"
    case locked                     = "lock"
    case loopAEnabled               = "loopa"
    case loopBEnabled               = "loopb"
    case mode
    case modeList                   = "mode_list"
    case nbEnabled                  = "nb"
    case nbLevel                    = "nb_level"
    case nrEnabled                  = "nr"
    case nrLevel                    = "nr_level"
    case nr2
    case owner
    case panadapterId               = "pan"
    case playbackEnabled            = "play"
    case postDemodBypassEnabled     = "post_demod_bypass"
    case postDemodHigh              = "post_demod_high"
    case postDemodLow               = "post_demod_low"
    case qskEnabled                 = "qsk"
    case recordEnabled              = "record"
    case recordTime                 = "record_time"
    case repeaterOffsetDirection    = "repeater_offset_dir"
    case rfGain                     = "rfgain"
    case ritEnabled                 = "rit_on"
    case ritOffset                  = "rit_freq"
    case rttyMark                   = "rtty_mark"
    case rttyShift                  = "rtty_shift"
    case rxAnt                      = "rxant"
    case rxAntList                  = "ant_list"
    case sampleRate                 = "sample_rate"
    case sliceLetter                = "index_letter"
    case squelchEnabled             = "squelch"
    case squelchLevel               = "squelch_level"
    case step
    case stepList                   = "step_list"
    case txEnabled                  = "tx"
    case txAnt                      = "txant"
    case txAntList                  = "tx_ant_list"
    case txOffsetFreq               = "tx_offset_freq"
    case wide
    case wnbEnabled                 = "wnb"
    case wnbLevel                   = "wnb_level"
    case xitEnabled                 = "xit_on"
    case xitOffset                  = "xit_freq"
  }

  // MARK: - Private properties

  private struct Storage {
    var chainMode = ""
    var agcThresholdMode = ""
    var daxIqChannel = 0
    var nrWindowLength = 0
    var nrDelay = 0
    var nrAdaptMode = ""
    var nrIsdftMode = ""
    var nrlEnabled = false
    var nrlLevel = 0
    var nrlFilterSize = 0
    var nrlDelay = 0
    var nrlLeakageLevel = 0
    var nrfEnabled = false
    var nrfWindowIncrement = 0
    var nrfWindowLength = 0
    var anfWindowLength = 0
    var anfDelay = 0
    var anfAdaptMode = ""
    var anfIsdftMode = ""
    var anflEnabled = false
    var anflLevel = 0
    var anflFilterSize = 0
    var anflDelay = 0
    var anflLeakageLevel = 0
    var anftEnabled = false
    var anftMinDb = 0
    var anftToneDbDiff = 0
    var rxErrorMHz = 0.0
    var escEnabled = false
    var escGain = 0.0
    var escPhaseShift = 0.0
    var maxInternalPaPower = 0
    var agcNames = AgcMode.names()
    var initialized = false
    var active = false
    var agcMode = AgcMode.off.rawValue
    var agcOffLevel = 0
    var agcThreshold = 0
    var anfEnabled = false
    var anfLevel = 0
    var apfEnabled = false
    var apfLevel = 0
    var audioGain = 0
    var audioMute = false
    var audioPan = 0
    var autoPan = false
    var clientHandle: Handle = 0
    var daxChannel = 0
    var daxClients = 0
    var daxTxEnabled = false
    var detached = false
    var dfmPreDeEmphasisEnabled = false
    var digitalLowerOffset = 0
    var digitalUpperOffset = 0
    var diversityChild = false
    var diversityEnabled = false
    var diversityIndex = 0
    var diversityParent = false
    var filterHigh = 0
    var filterLow = 0
    var fmDeviation = 0
    var fmRepeaterOffset: Float = 0.0
    var fmToneBurstEnabled = false
    var fmToneFreq: Float = 0.0
    var fmToneMode = ""
    var frequency: Hz = 0
    var inUse = false
    var locked = false
    var loopAEnabled = false
    var loopBEnabled = false
    var mode = "LSB"
    var modeList = [String]()
    var nbEnabled = false
    var nbLevel = 0
    var nrEnabled = false
    var nrLevel = 0
    var nr2 = 0
    var owner = 0
    var panadapterId: PanadapterStreamId = 0
    var playbackEnabled = false
    var postDemodBypassEnabled = false
    var postDemodHigh = 0
    var postDemodLow = 0
    var qskEnabled = false
    var recordEnabled = false
    var recordLength: Float = 0.0
    var repeaterOffsetDirection = Offset.simplex.rawValue
    var rfGain = 0
    var ritEnabled = false
    var ritOffset = 0
    var rttyMark = 0
    var rttyShift = 0
    var rxAnt = ""
    var rxAntList = [String]()
    var sampleRate = 0
    var sliceLetter: String?
    var step = 0
    var squelchEnabled = false
    var squelchLevel = 0
    var stepList = ""
    var txAnt = ""
    var txAntList = [String]()
    var txEnabled = false
    var txOffsetFreq: Float = 0.0
    var wide = false
    var wnbEnabled = false
    var wnbLevel = 0
    var xitEnabled = false
    var xitOffset = 0
  }

  private let storage = ModelStorage(Storage())

  public override static func automaticallyNotifiesObservers(forKey key: String) -> Bool {
    switch key {
    case "chainMode", "agcThresholdMode", "daxIqChannel", "nrWindowLength": return false
    case "nrDelay", "nrAdaptMode", "nrIsdftMode", "nrlEnabled": return false
    case "nrlLevel", "nrlFilterSize", "nrlDelay", "nrlLeakageLevel": return false
    case "nrfEnabled", "nrfWindowIncrement", "nrfWindowLength", "anfWindowLength": return false
    case "anfDelay", "anfAdaptMode", "anfIsdftMode", "anflEnabled": return false
    case "anflLevel", "anflFilterSize", "anflDelay", "anflLeakageLevel": return false
    case "anftEnabled", "anftMinDb", "anftToneDbDiff", "rxErrorMHz": return false
    case "escEnabled", "escGain", "escPhaseShift", "maxInternalPaPower": return false
    case "agcNames", "active", "agcMode", "agcOffLevel", "agcThreshold", "anfEnabled": return false
    case "anfLevel", "apfEnabled", "apfLevel", "audioGain", "audioMute": return false
    case "audioPan", "autoPan", "clientHandle", "daxChannel", "daxClients": return false
    case "daxTxEnabled", "detached", "dfmPreDeEmphasisEnabled", "digitalLowerOffset", "digitalUpperOffset": return false
    case "diversityChild", "diversityEnabled", "diversityIndex", "diversityParent", "filterHigh": return false
    case "filterLow", "fmDeviation", "fmRepeaterOffset", "fmToneBurstEnabled", "fmToneFreq": return false
    case "fmToneMode", "frequency", "inUse", "locked", "loopAEnabled": return false
    case "loopBEnabled", "mode", "modeList", "nbEnabled", "nbLevel": return false
    case "nrEnabled", "nrLevel", "nr2", "owner", "panadapterId": return false
    case "playbackEnabled", "postDemodBypassEnabled", "postDemodHigh", "postDemodLow", "qskEnabled": return false
    case "recordEnabled", "recordLength", "repeaterOffsetDirection", "rfGain", "ritEnabled": return false
    case "ritOffset", "rttyMark", "rttyShift", "rxAnt", "rxAntList": return false
    case "sampleRate", "sliceLetter", "step", "squelchEnabled", "squelchLevel": return false
    case "stepList", "txAnt", "txAntList", "txEnabled", "txOffsetFreq": return false
    case "wide", "wnbEnabled", "wnbLevel", "xitEnabled", "xitOffset": return false
    default: return super.automaticallyNotifiesObservers(forKey: key)
    }
  }

  private var _diversityIsAllowed: Bool { return _radio.radioModel == "FLEX-6700" || _radio.radioModel == "FLEX-6700R" }
  private let _log                  = LogProxy.sharedInstance.libMessage
  private let _radio: Radio

  private let kTuneStepList         = [1, 10, 50, 100, 500, 1_000, 2_000, 3_000]

  // ------------------------------------------------------------------------------
  // MARK: - Class methods

  /// Parse a Slice status message
  ///   Format: <sliceId> <key=value> <key=value> ...<key=value>
  ///
  ///   StatusParser Protocol method, executes on the parseQ
  ///
  /// - Parameters:
  ///   - keyValues:      a KeyValuesArray
  ///   - radio:          the current Radio class
  ///   - queue:          a parse Queue for the object
  ///   - inUse:          false = "to be deleted"
  ///
  static func parseStatus(_ radio: Radio, _ properties: KeyValuesArray, _ inUse: Bool = true) {
    // get the Id
    if let id = properties[0].key.objectId {
      // is the object in use?
      if inUse {
        let model = radio.slices[id] ?? radio.slices.insertIfAbsent(xLib6000.Slice(radio: radio, id: id), forKey: id)
        model.parseProperties(radio, Array(properties.dropFirst(1)) )

      } else {
        // does it exist?
        if let model = radio.slices[id] {
          // YES, remove it, notify observers
          NC.post(.sliceWillBeRemoved, object: model)

          guard radio.slices.remove(model, forKey: id) else { return }

          LogProxy.sharedInstance.libMessage("Slice removed: id = \(id)", .debug, #function, #file, #line)
          NC.post(.sliceHasBeenRemoved, object: id as Any?)
        }
      }
    }
  }

  // MARK: - Initialization

  /// Initialize a Slice
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///   - id:           a Slice Id
  ///
  public init(radio: Radio, id: SliceId) {
    _radio = radio
    self.id = id
    super.init()

    // setup the Step List
    var stepListString = kTuneStepList.reduce("") {start, value in "\(start), \(String(describing: value))" }
    stepListString = String(stepListString.dropLast())
    _stepList = stepListString

    // set filterLow & filterHigh to default values
    setupDefaultFilters(_mode)
  }

  // MARK: - Instance methods

  /// Set the default Filter widths
  ///
  /// - Parameters:
  ///   - mode:       demod mode
  ///
  func setupDefaultFilters(_ mode: String) {
    switch mode.uppercased() {

    case "FM", "NFM":
      _filterLow = -8_000
      _filterHigh = 8_000
    case "CW":
      _filterLow = 450
      _filterHigh = 750
    case "RTTY":
      _filterLow = -285
      _filterHigh = 115
    case "AM", "SAM", "DFM":
      _filterLow = -3_000
      _filterHigh = 3_000
    case "LSB", "DIGL":
      _filterLow = -2_400
      _filterHigh = -300
    case "USB", "DIGU":
      _filterLow = 300
      _filterHigh = 2_400
    case "RAW", "ARQ":
      _filterLow = 300
      _filterHigh = 2_400
    default:
      _filterLow = 300
      _filterHigh = 2_400
    }
  }
  /// Restrict the Filter High value
  ///
  /// - Parameters:
  ///   - value:          the value
  /// - Returns:          adjusted value
  ///
  func filterHighLimits(_ value: Int) -> Int {
    var newValue = (value < filterLow + 10 ? filterLow + 10 : value)

    switch mode.uppercased() {

    case "FM", "NFM":
      _log("Slice, cannot change Filter width in FM mode", .info, #function, #file, #line)
      newValue = value
    case "CW":
      newValue = (newValue > 12_000 - _radio.transmit.cwPitch ? 12_000 - _radio.transmit.cwPitch : newValue)
    case "RTTY":
      newValue = (newValue > rttyMark ? rttyMark : newValue)
      newValue = (newValue < 50 ? 50 : newValue)
    case "AM", "SAM", "DFM":
      newValue = (newValue > 12_000 ? 12_000 : newValue)
      newValue = (newValue < 10 ? 10 : newValue)
    case "LSB", "DIGL":
      newValue = (newValue > 0 ? 0 : newValue)
    case "USB", "DIGU":
      newValue = (newValue > 12_000 ? 12_000 : newValue)
    case "RAW", "ARQ":
      newValue = (newValue > 12_000 ? 12_000 : newValue)
      newValue = (newValue < 50 ? 50 : newValue)
    default:
      newValue = (newValue > 12_000 ? 12_000 : newValue)
      newValue = (newValue < 50 ? 50 : newValue)
    }
    return newValue
  }
  /// Restrict the Filter Low value
  ///
  /// - Parameters:
  ///   - value:          the value
  /// - Returns:          adjusted value
  ///
  func filterLowLimits(_ value: Int) -> Int {
    var newValue = (value > filterHigh - 10 ? filterHigh - 10 : value)

    switch mode.uppercased() {

    case "FM", "NFM":
      _log("Slice, cannot change Filter width in FM mode", .info, #function, #file, #line)
      newValue = value
    case "CW":
      newValue = (newValue < -12_000 - _radio.transmit.cwPitch ? -12_000 - _radio.transmit.cwPitch : newValue)
    case "RTTY":
      newValue = (newValue < -12_000 + rttyMark ? -12_000 + rttyMark : newValue)
      newValue = (newValue > -(50 + rttyShift) ? -(50 + rttyShift) : newValue)
    case "AM", "SAM", "DFM":
      newValue = (newValue < -12_000 ? -12_000 : newValue)
      newValue = (newValue > -10 ? -10 : newValue)
    case "LSB", "DIGL":
      newValue = (newValue < -12_000 ? -12_000 : newValue)
    case "USB", "DIGU":
      newValue = (newValue < 0 ? 0 : newValue)
    case "RAW", "ARQ":
      newValue = (newValue < 0 ? 0 : newValue)
    default:
      newValue = (newValue < 0 ? 0 : newValue)
    }
    return newValue
  }
  // swiftlint:disable function_body_length - Keep the protocol fields and dispatch paths together.
  /// Parse Slice key/value pairs
  ///
  ///   PropertiesParser protocol method, executes on the parseQ
  ///
  /// - Parameter properties:       a KeyValuesArray
  ///
  func parseProperties(_ radio: Radio, _ properties: KeyValuesArray) {
  // swiftlint:enable function_body_length
    // process each key/value pair, <key=value>
    for property in properties {
      // check for unknown Keys
      guard let token = Token(rawValue: property.key) else {
        // log it and ignore the Key
        _log("Slice, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
        continue
      }
      // Known keys, in alphabetical order
      switch token {

      case .chainMode: storage.update(self, \.chainMode, \.chainMode, property.value)
      case .agcThresholdMode: storage.update(self, \.agcThresholdMode, \.agcThresholdMode, property.value)
      case .daxIqChannel: storage.update(self, \.daxIqChannel, \.daxIqChannel, property.value.iValue)
      case .nrWindowLength: storage.update(self, \.nrWindowLength, \.nrWindowLength, property.value.iValue)
      case .nrDelay: storage.update(self, \.nrDelay, \.nrDelay, property.value.iValue)
      case .nrAdaptMode: storage.update(self, \.nrAdaptMode, \.nrAdaptMode, property.value)
      case .nrIsdftMode: storage.update(self, \.nrIsdftMode, \.nrIsdftMode, property.value)
      case .nrlEnabled: storage.update(self, \.nrlEnabled, \.nrlEnabled, property.value.bValue)
      case .nrlLevel: storage.update(self, \.nrlLevel, \.nrlLevel, property.value.iValue)
      case .nrlFilterSize: storage.update(self, \.nrlFilterSize, \.nrlFilterSize, property.value.iValue)
      case .nrlDelay: storage.update(self, \.nrlDelay, \.nrlDelay, property.value.iValue)
      case .nrlLeakageLevel: storage.update(self, \.nrlLeakageLevel, \.nrlLeakageLevel, property.value.iValue)
      case .nrfEnabled: storage.update(self, \.nrfEnabled, \.nrfEnabled, property.value.bValue)
      case .nrfWindowIncrement: storage.update(self, \.nrfWindowIncrement, \.nrfWindowIncrement, property.value.iValue)
      case .nrfWindowLength: storage.update(self, \.nrfWindowLength, \.nrfWindowLength, property.value.iValue)
      case .anfWindowLength: storage.update(self, \.anfWindowLength, \.anfWindowLength, property.value.iValue)
      case .anfDelay: storage.update(self, \.anfDelay, \.anfDelay, property.value.iValue)
      case .anfAdaptMode: storage.update(self, \.anfAdaptMode, \.anfAdaptMode, property.value)
      case .anfIsdftMode: storage.update(self, \.anfIsdftMode, \.anfIsdftMode, property.value)
      case .anflEnabled: storage.update(self, \.anflEnabled, \.anflEnabled, property.value.bValue)
      case .anflLevel: storage.update(self, \.anflLevel, \.anflLevel, property.value.iValue)
      case .anflFilterSize: storage.update(self, \.anflFilterSize, \.anflFilterSize, property.value.iValue)
      case .anflDelay: storage.update(self, \.anflDelay, \.anflDelay, property.value.iValue)
      case .anflLeakageLevel: storage.update(self, \.anflLeakageLevel, \.anflLeakageLevel, property.value.iValue)
      case .anftEnabled: storage.update(self, \.anftEnabled, \.anftEnabled, property.value.bValue)
      case .anftMinDb: storage.update(self, \.anftMinDb, \.anftMinDb, property.value.iValue)
      case .anftToneDbDiff: storage.update(self, \.anftToneDbDiff, \.anftToneDbDiff, property.value.iValue)
      case .rxErrorMHz: storage.update(self, \.rxErrorMHz, \.rxErrorMHz, Double(property.value) ?? 0)
      case .escEnabled: storage.update(self, \.escEnabled, \.escEnabled, property.value.bValue)
      case .escGain: storage.update(self, \.escGain, \.escGain, Double(property.value) ?? 0)
      case .escPhaseShift: storage.update(self, \.escPhaseShift, \.escPhaseShift, Double(property.value) ?? 0)
      case .maxInternalPaPower: storage.update(self, \.maxInternalPaPower, \.maxInternalPaPower, property.value.iValue)
      case .active:                   _active = property.value.bValue
      case .agcMode:                  _agcMode = property.value
      case .agcOffLevel:              _agcOffLevel = property.value.iValue
      case .agcThreshold:             _agcThreshold = property.value.iValue
      case .anfEnabled:               _anfEnabled = property.value.bValue
      case .anfLevel:                 _anfLevel = property.value.iValue
      case .apfEnabled:               _apfEnabled = property.value.bValue
      case .apfLevel:                 _apfLevel = property.value.iValue
      case .audioGain:                _audioGain = property.value.iValue
      case .audioLevel:               _audioGain = property.value.iValue
      case .audioMute:                _audioMute = property.value.bValue
      case .audioPan:                 _audioPan = property.value.iValue
      case .clientHandle:             _clientHandle = property.value.handle ?? 0
      case .daxChannel:
        if _daxChannel != 0 && property.value.iValue == 0 {
          // remove this slice from the AudioStream it was using
          if let audioStream = radio.findAudioStream(with: _daxChannel) { audioStream.slice = nil }
        }
        _daxChannel = property.value.iValue
      case .daxTxEnabled:             _daxTxEnabled = property.value.bValue
      case .detached:                 _detached = property.value.bValue
      case .dfmPreDeEmphasisEnabled:  _dfmPreDeEmphasisEnabled = property.value.bValue
      case .digitalLowerOffset:       _digitalLowerOffset = property.value.iValue
      case .digitalUpperOffset:       _digitalUpperOffset = property.value.iValue
      case .diversityEnabled:         _diversityEnabled = property.value.bValue
      case .diversityChild:           _diversityChild = property.value.bValue
      case .diversityIndex:           _diversityIndex = property.value.iValue

      case .filterHigh:               _filterHigh = property.value.iValue
      case .filterLow:                _filterLow = property.value.iValue
      case .fmDeviation:              _fmDeviation = property.value.iValue
      case .fmRepeaterOffset:         _fmRepeaterOffset = property.value.fValue
      case .fmToneBurstEnabled:       _fmToneBurstEnabled = property.value.bValue
      case .fmToneMode:               _fmToneMode = property.value
      case .fmToneFreq:               _fmToneFreq = property.value.fValue
      case .frequency:                _frequency = property.value.mhzToHz
      case .ghost:
          _log(
              "Slice, unprocessed property: \( property.key).\(property.value)", .warning, #function, #file,
              #line)
      case .inUse:                    _inUse = property.value.bValue
      case .locked:                   _locked = property.value.bValue
      case .loopAEnabled:             _loopAEnabled = property.value.bValue
      case .loopBEnabled:             _loopBEnabled = property.value.bValue
      case .mode:                     _mode = property.value.uppercased()
      case .modeList:                 _modeList = property.value.list
      case .nbEnabled:                _nbEnabled = property.value.bValue
      case .nbLevel:                  _nbLevel = property.value.iValue
      case .nrEnabled:                _nrEnabled = property.value.bValue
      case .nrLevel:                  _nrLevel = property.value.iValue
      case .nr2:                      _nr2 = property.value.iValue
      case .owner:                    _nr2 = property.value.iValue
      case .panadapterId:             _panadapterId = property.value.streamId ?? 0
      case .playbackEnabled:          _playbackEnabled = (property.value == "enabled") || (property.value == "1")
      case .postDemodBypassEnabled:   _postDemodBypassEnabled = property.value.bValue
      case .postDemodLow:             _postDemodLow = property.value.iValue
      case .postDemodHigh:            _postDemodHigh = property.value.iValue
      case .qskEnabled:               _qskEnabled = property.value.bValue
      case .recordEnabled:            _recordEnabled = property.value.bValue
      case .repeaterOffsetDirection:  _repeaterOffsetDirection = property.value
      case .rfGain:                   _rfGain = property.value.iValue
      case .ritOffset:                _ritOffset = property.value.iValue
      case .ritEnabled:               _ritEnabled = property.value.bValue
      case .rttyMark:                 _rttyMark = property.value.iValue
      case .rttyShift:                _rttyShift = property.value.iValue
      case .rxAnt:                    _rxAnt = property.value
      case .rxAntList:                _rxAntList = property.value.list
      case .sampleRate: _sampleRate = property.value.iValue  // Absent from v3.2.15.
      case .sliceLetter:              _sliceLetter = property.value
      case .squelchEnabled:           _squelchEnabled = property.value.bValue
      case .squelchLevel:             _squelchLevel = property.value.iValue
      case .step:                     _step = property.value.iValue
      case .stepList:                 _stepList = property.value
      case .txEnabled:                _txEnabled = property.value.bValue
      case .txAnt:                    _txAnt = property.value
      case .txAntList:                _txAntList = property.value.list
      case .txOffsetFreq:             _txOffsetFreq = property.value.fValue
      case .wide:                     _wide = property.value.bValue
      case .wnbEnabled:               _wnbEnabled = property.value.bValue
      case .wnbLevel:                 _wnbLevel = property.value.iValue
      case .xitOffset:                _xitOffset = property.value.iValue
      case .xitEnabled:               _xitEnabled = property.value.bValue
      case .daxClients, .diversityParent, .recordTime: break // ignored
      }
    }
        if storage.markInitialized(
            \.initialized, when: { $0.inUse == true && $0.panadapterId != 0 && $0.frequency != 0 && $0.mode != "" }
        ) {

      // notify all observers
            _log(
                "Slice, added: id = \(id), frequency = \(_frequency), panadapter = \(_panadapterId.hex)", .debug,
                #function, #file, #line)
      NC.post(.sliceHasBeenAdded, object: self)
    }
  }
  /// Remove this Slice
  ///
  public func remove() {
    _radio.sendCommand("slice remove \(id)")

    // notify all observers
//    NC.post(.sliceWillBeRemoved, object: self as Any?)
  }
  /// Requent the Slice frequency error values
  ///
  /// - Parameters:
  ///   - id:                 Slice Id
  ///   - callback:           ReplyHandler (optional)
  ///
  public func errorRequest(_ id: SliceId, callback: ReplyHandler? = nil) {
    _radio.sendCommand("slice " + "get_error" + " \(id)", replyTo: callback)
  }
  /// Request a list of slice Stream Id's
  ///
  /// - Parameter callback:   ReplyHandler (optional)
  ///
  public func listRequest(callback: ReplyHandler? = nil) {
    _radio.sendCommand("slice " + "list", replyTo: callback)
  }
  public func setRecord(_ value: Bool) {
    _radio.sendCommand("slice set " + "\(id) record=\(value.as1or0)")
  }

  public func setPlay(_ value: Bool) {
    _radio.sendCommand("slice set " + "\(id) play=\(value.as1or0)")
  }
  /// Set a Slice tune property on the Radio
  ///
  /// - Parameters:
  ///   - value:      the new value
  ///
  public func sliceTuneCmd(_ value: Any) {
    _radio.sendCommand("slice tune " + "\(id) \(value) autopan=\(_autoPan.as1or0)")
  }
  /// Set a Slice Lock property on the Radio
  ///
  /// - Parameters:
  ///   - value:      the new value (lock / unlock)
  ///
  public func sliceLock(_ value: String) {
    _radio.sendCommand("slice " + value + " \(id)")
  }

  // MARK: - Private methods

  private func sliceCmd(_ token: Token, _ value: Any) {
    _radio.sendCommand("slice set " + "\(id) " + token.rawValue + "=\(value)")
  }

  private func audioGainCmd(_ value: Int) {
    if _radio.version.isNewApi {
      _radio.sendCommand("slice set " + "\(id) audio_level" + "=\(value)")
    } else {
      _radio.sendCommand("audio client 0 slice " + "\(id) gain \(value)")
    }
  }

  private func audioMuteCmd(_ value: Bool) {
    if _radio.version.isNewApi {
      _radio.sendCommand("slice set " + "\(id) audio_mute=\(value.as1or0)")
    } else {
      _radio.sendCommand("audio client 0 slice " + "\(id) mute \(value.as1or0)")
    }
  }

  private func audioPanCmd(_ value: Int) {
    if _radio.version.isNewApi {
      _radio.sendCommand("slice set " + "\(id) audio_pan=\(value)")
    } else {
      _radio.sendCommand("audio client 0 slice " + "\(id) pan \(value)")
    }
  }

  private func filterCmd(low: Any, high: Any) {
    _radio.sendCommand("filt " + "\(id)" + " \(low)" + " \(high)")
  }

}
// swiftlint:disable:this file_length - Keep the existing Slice implementation together.
