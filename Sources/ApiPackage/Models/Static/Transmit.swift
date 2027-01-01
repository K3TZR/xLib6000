//
//  Transmit.swift
//  xLib6000
//
//  Created by Douglas Adams on 8/16/17.
//  Copyright © 2017 Douglas Adams. All rights reserved.
//

import Foundation

// extension Transmit : Encodable {
//
//  enum CodingKeys : String, CodingKey {
//    case _hwAlcEnabled
//    case _tunePower
//    case _rfPower
//
//  }
//
//  public func encode(to encoder: Encoder) throws {
//    var container = encoder.container(keyedBy: CodingKeys.self)
//    try container.encode(_hwAlcEnabled, forKey: ._hwAlcEnabled)
//    try container.encode(_tunePower, forKey: ._tunePower)
//    try container.encode(_rfPower, forKey: ._rfPower)
//
//  }
// }

// swiftlint:disable type_body_length - Keep existing members together for private storage access.
/// Transmit Class implementation
///
///      creates a Transmit instance to be used by a Client to support the
///      processing of the Transmit-related activities. Transmit objects are added,
///      removed and updated by the incoming TCP messages.
///
public final class Transmit: NSObject, StaticModel {
// swiftlint:enable type_body_length

    // MARK: - Public properties

    @objc dynamic public var tuneMode: String { storage[\.tuneMode] }
    @objc dynamic public var pttMicOverride: Bool { storage[\.pttMicOverride] }
    @objc dynamic public var maxInternalPaPower: Int { storage[\.maxInternalPaPower] }

    @objc dynamic public var carrierLevel: Int {
        get { storage[\.carrierLevel] }
        set {
            storage.update(self, \.carrierLevel, \.carrierLevel, newValue) { transmitCmd("am_carrier", newValue) }
        }
    }

    @objc dynamic public var companderEnabled: Bool {
        get { storage[\.companderEnabled] }
        set {
            storage.update(self, \.companderEnabled, \.companderEnabled, newValue) {
                transmitCmd(.companderEnabled, newValue.as1or0)
            }
        }
    }

    @objc dynamic public var companderLevel: Int {
        get { storage[\.companderLevel] }
        set {
            storage.update(self, \.companderLevel, \.companderLevel, newValue) {
                transmitCmd(.companderLevel, newValue)
            }
        }
    }

    @objc dynamic public var cwBreakInDelay: Int {
        get { storage[\.cwBreakInDelay] }
        set {
            storage.update(self, \.cwBreakInDelay, \.cwBreakInDelay, newValue) { cwCmd(.cwBreakInDelay, newValue) }
        }
    }

    @objc dynamic public var cwBreakInEnabled: Bool {
        get { storage[\.cwBreakInEnabled] }
        set {
            storage.update(self, \.cwBreakInEnabled, \.cwBreakInEnabled, newValue) {
                cwCmd(.cwBreakInEnabled, newValue.as1or0)
            }
        }
    }

    @objc dynamic public var cwIambicEnabled: Bool {
        get { storage[\.cwIambicEnabled] }
        set {
            storage.update(self, \.cwIambicEnabled, \.cwIambicEnabled, newValue) {
                cwCmd(.cwIambicEnabled, newValue.as1or0)
            }
        }
    }

    @objc dynamic public var cwIambicMode: Int {
        get { storage[\.cwIambicMode] }
        set {
            storage.update(self, \.cwIambicMode, \.cwIambicMode, newValue) { cwCmd("mode", newValue) }
        }
    }

    @objc dynamic public var cwlEnabled: Bool {
        get { storage[\.cwlEnabled] }
        set {
            storage.update(self, \.cwlEnabled, \.cwlEnabled, newValue) { cwCmd(.cwlEnabled, newValue.as1or0) }
        }
    }

    @objc dynamic public var cwPitch: Int {
        get { storage[\.cwPitch] }
        set {
            storage.update(self, \.cwPitch, \.cwPitch, newValue) { cwCmd(.cwPitch, newValue) }
        }
    }

    @objc dynamic public var cwSidetoneEnabled: Bool {
        get { storage[\.cwSidetoneEnabled] }
        set {
            storage.update(self, \.cwSidetoneEnabled, \.cwSidetoneEnabled, newValue) {
                cwCmd(.cwSidetoneEnabled, newValue.as1or0)
            }
        }
    }

    @objc dynamic public var cwSpeed: Int {
        get { storage[\.cwSpeed] }
        set {
            storage.update(self, \.cwSpeed, \.cwSpeed, newValue) { cwCmd("wpm", newValue) }
        }
    }

    @objc dynamic public var cwSwapPaddles: Bool {
        get { storage[\.cwSwapPaddles] }
        set {
            storage.update(self, \.cwSwapPaddles, \.cwSwapPaddles, newValue) { cwCmd("swap", newValue.as1or0) }
        }
    }

    @objc dynamic public var cwSyncCwxEnabled: Bool {
        get { storage[\.cwSyncCwxEnabled] }
        set {
            storage.update(self, \.cwSyncCwxEnabled, \.cwSyncCwxEnabled, newValue) {
                cwCmd(.cwSyncCwxEnabled, newValue.as1or0)
            }
        }
    }

    @objc dynamic public var daxEnabled: Bool {
        get { storage[\.daxEnabled] }
        set {
            storage.update(self, \.daxEnabled, \.daxEnabled, newValue) { transmitCmd(.daxEnabled, newValue.as1or0) }
        }
    }

    @objc dynamic public var frequency: Hz {
        get { storage[\.frequency] }
        set {
            storage.update(self, \.frequency, \.frequency, newValue)
        }
    }

    @objc dynamic public var hwAlcEnabled: Bool {
        get { storage[\.hwAlcEnabled] }
        set {
            storage.update(self, \.hwAlcEnabled, \.hwAlcEnabled, newValue) {
                transmitCmd(.hwAlcEnabled, newValue.as1or0)
            }
        }
    }

    @objc dynamic public var inhibit: Bool {
        get { storage[\.inhibit] }
        set {
            storage.update(self, \.inhibit, \.inhibit, newValue) { transmitCmd(.inhibit, newValue.as1or0) }
        }
    }

    @objc dynamic public var maxPowerLevel: Int {
        get { storage[\.maxPowerLevel] }
        set {
            storage.update(self, \.maxPowerLevel, \.maxPowerLevel, newValue) { transmitCmd(.maxPowerLevel, newValue) }
        }
    }

    @objc dynamic public var metInRxEnabled: Bool {
        get { storage[\.metInRxEnabled] }
        set {
            storage.update(self, \.metInRxEnabled, \.metInRxEnabled, newValue) {
                transmitCmd(.metInRxEnabled, newValue.as1or0)
            }
        }
    }

    @objc dynamic public var micAccEnabled: Bool {
        get { storage[\.micAccEnabled] }
        set {
            storage.update(self, \.micAccEnabled, \.micAccEnabled, newValue) { micCmd("acc", newValue.asOnOff) }
        }
    }

    @objc dynamic public var micBiasEnabled: Bool {
        get { storage[\.micBiasEnabled] }
        set {
            storage.update(self, \.micBiasEnabled, \.micBiasEnabled, newValue) { micCmd("bias", newValue.asOnOff) }
        }
    }

    @objc dynamic public var micBoostEnabled: Bool {
        get { storage[\.micBoostEnabled] }
        set {
            storage.update(self, \.micBoostEnabled, \.micBoostEnabled, newValue) { micCmd("boost", newValue.asOnOff) }
        }
    }

    @objc dynamic public var micLevel: Int {
        get { storage[\.micLevel] }
        set {
            storage.update(self, \.micLevel, \.micLevel, newValue) { transmitCmd("miclevel", newValue) }
        }
    }

    @objc dynamic public var micSelection: String {
        get { storage[\.micSelection] }
        set {
            storage.update(self, \.micSelection, \.micSelection, newValue) { micCmd("input", newValue) }
        }
    }

    @objc dynamic public var rawIqEnabled: Bool { storage[\.rawIqEnabled] }
    @objc dynamic public var rfPower: Int {
        get { storage[\.rfPower] }
        set {
            storage.update(self, \.rfPower, \.rfPower, newValue) { transmitCmd(.rfPower, newValue) }
        }
    }

    @objc dynamic public var speechProcessorEnabled: Bool {
        get { storage[\.speechProcessorEnabled] }
        set {
            storage.update(self, \.speechProcessorEnabled, \.speechProcessorEnabled, newValue) {
                transmitCmd(.speechProcessorEnabled, newValue.as1or0)
            }
        }
    }

    @objc dynamic public var speechProcessorLevel: Int {
        get { storage[\.speechProcessorLevel] }
        set {
            storage.update(self, \.speechProcessorLevel, \.speechProcessorLevel, newValue) {
                transmitCmd(.speechProcessorLevel, newValue)
            }
        }
    }

    @objc dynamic public var tune: Bool {
        get { storage[\.tune] }
        set {
            storage.update(self, \.tune, \.tune, newValue) { tuneCmd(.tune, newValue.as1or0) }
        }
    }

    @objc dynamic public var tunePower: Int {
        get { storage[\.tunePower] }
        set {
            storage.update(self, \.tunePower, \.tunePower, newValue) { transmitCmd(.tunePower, newValue) }
        }
    }

    @objc dynamic public var txAntenna: String {
        get { storage[\.txAntenna] }
        set {
            storage.update(self, \.txAntenna, \.txAntenna, newValue) { transmitCmd(.txAntenna, newValue) }
        }
    }

    @objc dynamic public var txFilterChanges: Bool { storage[\.txFilterChanges] }
    @objc dynamic public var txFilterHigh: Int {
        get { storage[\.txFilterHigh] }
        set {
            storage.withWriter {
                let value = txFilterHighLimits(txFilterLow, newValue)
                storage.update(self, \.txFilterHigh, \.txFilterHigh, value) { transmitCmd("filter_high", value) }
            }
        }
    }

    @objc dynamic public var txFilterLow: Int {
        get { storage[\.txFilterLow] }
        set {
            storage.withWriter {
                let value = txFilterLowLimits(newValue, txFilterHigh)
                storage.update(self, \.txFilterLow, \.txFilterLow, value) { transmitCmd("filter_low", value) }
            }
        }
    }

    @objc dynamic public var txInWaterfallEnabled: Bool {
        get { storage[\.txInWaterfallEnabled] }
        set {
            storage.update(self, \.txInWaterfallEnabled, \.txInWaterfallEnabled, newValue) {
                transmitCmd(.txInWaterfallEnabled, newValue.as1or0)
            }
        }
    }

    @objc dynamic public var txMonitorAvailable: Bool { storage[\.txMonitorAvailable] }
    @objc dynamic public var txMonitorEnabled: Bool {
        get { storage[\.txMonitorEnabled] }
        set {
            storage.update(self, \.txMonitorEnabled, \.txMonitorEnabled, newValue) {
                transmitCmd("mon", newValue.as1or0)
            }
        }
    }

    @objc dynamic public var txMonitorGainCw: Int {
        get { storage[\.txMonitorGainCw] }
        set {
            storage.update(self, \.txMonitorGainCw, \.txMonitorGainCw, newValue) {
                transmitCmd(.txMonitorGainCw, newValue)
            }
        }
    }

    @objc dynamic public var txMonitorGainSb: Int {
        get { storage[\.txMonitorGainSb] }
        set {
            storage.update(self, \.txMonitorGainSb, \.txMonitorGainSb, newValue) {
                transmitCmd(.txMonitorGainSb, newValue)
            }
        }
    }

    @objc dynamic public var txMonitorPanCw: Int {
        get { storage[\.txMonitorPanCw] }
        set {
            storage.update(self, \.txMonitorPanCw, \.txMonitorPanCw, newValue) {
                transmitCmd(.txMonitorPanCw, newValue)
            }
        }
    }

    @objc dynamic public var txMonitorPanSb: Int {
        get { storage[\.txMonitorPanSb] }
        set {
            storage.update(self, \.txMonitorPanSb, \.txMonitorPanSb, newValue) {
                transmitCmd(.txMonitorPanSb, newValue)
            }
        }
    }

    @objc dynamic public var txRfPowerChanges: Bool { storage[\.txRfPowerChanges] }
    @objc dynamic public var txSliceMode: String {
        get { storage[\.txSliceMode] }
        set {
            storage.update(self, \.txSliceMode, \.txSliceMode, newValue) { transmitCmd(.txSliceMode, newValue) }
        }
    }

    @objc dynamic public var voxEnabled: Bool {
        get { storage[\.voxEnabled] }
        set {
            storage.update(self, \.voxEnabled, \.voxEnabled, newValue) { transmitCmd(.voxEnabled, newValue.as1or0) }
        }
    }

    @objc dynamic public var voxDelay: Int {
        get { storage[\.voxDelay] }
        set {
            storage.update(self, \.voxDelay, \.voxDelay, newValue) { transmitCmd(.voxDelay, newValue) }
        }
    }

    @objc dynamic public var voxLevel: Int {
        get { storage[\.voxLevel] }
        set {
            storage.update(self, \.voxLevel, \.voxLevel, newValue) { transmitCmd(.voxLevel, newValue) }
        }
    }

    // MARK: - Internal properties

    var _hwAlcEnabled: Bool {
        get { storage[\.hwAlcEnabled] }
        set { storage.update(self, \.hwAlcEnabled, \.hwAlcEnabled, newValue) }
    }
    var _rfPower: Int {
        get { storage[\.rfPower] }
        set { storage.update(self, \.rfPower, \.rfPower, newValue) }
    }
    var _tunePower: Int {
        get { storage[\.tunePower] }
        set { storage.update(self, \.tunePower, \.tunePower, newValue) }
    }

    enum Token: String {
        case tuneMode = "tune_mode"
        case pttMicOverride = "ptt_mic_override"
        case maxInternalPaPower = "max_internal_pa_power"
        case amCarrierLevel           = "am_carrier_level"              // "am_carrier"
        case companderEnabled         = "compander"
        case companderLevel           = "compander_level"
        case cwBreakInDelay           = "break_in_delay"
        case cwBreakInEnabled         = "break_in"
        case cwIambicEnabled          = "iambic"
        case cwIambicMode             = "iambic_mode"                   // "mode"
        case cwlEnabled               = "cwl_enabled"
        case cwPitch                  = "pitch"
        case cwSidetoneEnabled        = "sidetone"
        case cwSpeed                  = "speed"                         // "wpm"
        case cwSwapPaddles            = "swap_paddles"                  // "swap"
        case cwSyncCwxEnabled         = "synccwx"
        case daxEnabled               = "dax"
        case frequency                = "freq"
        case hwAlcEnabled             = "hwalc_enabled"
        case inhibit
        case maxPowerLevel            = "max_power_level"
        case metInRxEnabled           = "met_in_rx"
        case micAccEnabled            = "mic_acc"                       // "acc"
        case micBoostEnabled          = "mic_boost"                     // "boost"
        case micBiasEnabled           = "mic_bias"                      // "bias"
        case micLevel                 = "mic_level"                     // "miclevel"
        case micSelection             = "mic_selection"                 // "input"
        case rawIqEnabled             = "raw_iq_enable"
        case rfPower                  = "rfpower"
        case speechProcessorEnabled   = "speech_processor_enable"
        case speechProcessorLevel     = "speech_processor_level"
        case tune
        case tunePower                = "tunepower"
        case txAntenna                = "tx_antenna"
        case txFilterChanges          = "tx_filter_changes_allowed"
        case txFilterHigh             = "hi"                            // "filter_high"
        case txFilterLow              = "lo"                            // "filter_low"
        case txInWaterfallEnabled     = "show_tx_in_waterfall"
        case txMonitorAvailable       = "mon_available"
        case txMonitorEnabled         = "sb_monitor"                    // "mon"
        case txMonitorGainCw          = "mon_gain_cw"
        case txMonitorGainSb          = "mon_gain_sb"
        case txMonitorPanCw           = "mon_pan_cw"
        case txMonitorPanSb           = "mon_pan_sb"
        case txRfPowerChanges         = "tx_rf_power_changes_allowed"
        case txSliceMode              = "tx_slice_mode"
        case voxEnabled               = "vox_enable"
        case voxDelay                 = "vox_delay"
        case voxLevel                 = "vox_level"
    }

    // MARK: - Private properties

    private let _log                          = LogProxy.sharedInstance.libMessage
    private let _radio: Radio

    // ------------------------------------------------------------------------------
    // MARK: - Initialization

    /// Initialize Transmit
    /// - Parameters:
    ///   - radio:        the Radio instance
    ///
    public init(radio: Radio) {
        _radio = radio
        super.init()
    }

    // ------------------------------------------------------------------------------
    // MARK: - Instance methods

    // format:
    // tx_rf_power_changes_allowed=1 tune=0 show_tx_in_waterfall=0 mon_available=1 max_power_level=100transmit
    //    tx_rf_power_changes_allowed=1 tune=0 show_tx_in_waterfall=0 mon_available=1 max_power_level=100
    //      OR
    // freq=14.100000 rfpower=100 tunepower=10 tx_slice_mode=USB hwalc_enabled=0 inhibit=0 dax=0 sb_monitor=0
    //    mon_gain_sb=75 mon_pan_sb=50 met_in_rx=0 am_carrier_level=100 mic_selection=MIC mic_level=40 mic_boost=1
    //    mic_bias=0 mic_acc=0 compander=1 compander_level=70 vox_enable=0 vox_level=50 vox_delay=2075607040
    //    speech_processor_enable=1 speech_processor_level=0 lo=100 hi=2900 tx_filter_changes_allowed=1
    //    tx_antenna=ANT1 pitch=600 speed=30 iambic=1 iambic_mode=1 swap_paddles=0 break_in=1 break_in_delay=41
    //    cwl_enabled=0 sidetone=1 mon_gain_cw=80 mon_pan_cw=50 synccwx=1transmit freq=14.100000 rfpower=100
    //    tunepower=10 tx_slice_mode=USB hwalc_enabled=0 inhibit=0 dax=0 sb_monitor=0 mon_gain_sb=75 mon_pan_sb=50
    //    met_in_rx=0 am_carrier_level=100 mic_selection=MIC mic_level=40 mic_boost=1 mic_bias=0 mic_acc=0 compander=1
    //    compander_level=70 vox_enable=0 vox_level=50 vox_delay=2075607040 speech_processor_enable=1
    //    speech_processor_level=0 lo=100 hi=2900 tx_filter_changes_allowed=1 tx_antenna=ANT1 pitch=600 speed=30
    //    iambic=1 iambic_mode=1 swap_paddles=0 break_in=1 break_in_delay=41 cwl_enabled=0 sidetone=1 mon_gain_cw=80
    //    mon_pan_cw=50 synccwx=1

    // swiftlint:disable function_body_length - Keep the protocol fields and dispatch paths together.
    /// Parse a Transmit status message
    ///   format: <key=value> <key=value> ...<key=value>
    ///
    ///   PropertiesParser protocol method, executes on the parseQ
    ///
    /// - Parameter properties:       a KeyValuesArray
    ///
    func parseProperties(_ radio: Radio, _ properties: KeyValuesArray) {
    // swiftlint:enable function_body_length
        // process each key/value pair, <key=value>
        for property in properties {
            // Check for Unknown Keys
            guard let token = Token(rawValue: property.key)  else {
                // log it and ignore the Key
                _log("Transmit, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
                continue
            }
            // Known tokens, in alphabetical order
            switch token {

            case .tuneMode: storage.update(self, \.tuneMode, \.tuneMode, property.value)
            case .pttMicOverride: storage.update(self, \.pttMicOverride, \.pttMicOverride, property.value.bValue)
            case .maxInternalPaPower:
                storage.update(self, \.maxInternalPaPower, \.maxInternalPaPower, property.value.iValue)
            case .amCarrierLevel:         storage.update(self, \.carrierLevel, \.carrierLevel, property.value.iValue)
            case .companderEnabled:
                storage.update(self, \.companderEnabled, \.companderEnabled, property.value.bValue)
            case .companderLevel: storage.update(self, \.companderLevel, \.companderLevel, property.value.iValue)
            case .cwBreakInEnabled:
                storage.update(self, \.cwBreakInEnabled, \.cwBreakInEnabled, property.value.bValue)
            case .cwBreakInDelay: storage.update(self, \.cwBreakInDelay, \.cwBreakInDelay, property.value.iValue)
            case .cwIambicEnabled:
                storage.update(self, \.cwIambicEnabled, \.cwIambicEnabled, property.value.bValue)
            case .cwIambicMode:           storage.update(self, \.cwIambicMode, \.cwIambicMode, property.value.iValue)
            case .cwlEnabled:             storage.update(self, \.cwlEnabled, \.cwlEnabled, property.value.bValue)
            case .cwPitch:                storage.update(self, \.cwPitch, \.cwPitch, property.value.iValue)
            case .cwSidetoneEnabled:
                storage.update(self, \.cwSidetoneEnabled, \.cwSidetoneEnabled, property.value.bValue)
            case .cwSpeed:                storage.update(self, \.cwSpeed, \.cwSpeed, property.value.iValue)
            case .cwSwapPaddles:          storage.update(self, \.cwSwapPaddles, \.cwSwapPaddles, property.value.bValue)
            case .cwSyncCwxEnabled:
                storage.update(self, \.cwSyncCwxEnabled, \.cwSyncCwxEnabled, property.value.bValue)
            case .daxEnabled:             storage.update(self, \.daxEnabled, \.daxEnabled, property.value.bValue)
            case .frequency:              storage.update(self, \.frequency, \.frequency, property.value.mhzToHz)
            case .hwAlcEnabled:           _hwAlcEnabled = property.value.bValue
            case .inhibit:                storage.update(self, \.inhibit, \.inhibit, property.value.bValue)
            case .maxPowerLevel:          storage.update(self, \.maxPowerLevel, \.maxPowerLevel, property.value.iValue)
            case .metInRxEnabled: storage.update(self, \.metInRxEnabled, \.metInRxEnabled, property.value.bValue)
            case .micAccEnabled:          storage.update(self, \.micAccEnabled, \.micAccEnabled, property.value.bValue)
            case .micBoostEnabled:
                storage.update(self, \.micBoostEnabled, \.micBoostEnabled, property.value.bValue)
            case .micBiasEnabled: storage.update(self, \.micBiasEnabled, \.micBiasEnabled, property.value.bValue)
            case .micLevel:               storage.update(self, \.micLevel, \.micLevel, property.value.iValue)
            case .micSelection:           storage.update(self, \.micSelection, \.micSelection, property.value)
            case .rawIqEnabled:           storage.update(self, \.rawIqEnabled, \.rawIqEnabled, property.value.bValue)
            case .rfPower:                _rfPower = property.value.iValue
            case .speechProcessorEnabled:
                storage.update(self, \.speechProcessorEnabled, \.speechProcessorEnabled, property.value.bValue)
            case .speechProcessorLevel:
                storage.update(self, \.speechProcessorLevel, \.speechProcessorLevel, property.value.iValue)
            case .txAntenna:              storage.update(self, \.txAntenna, \.txAntenna, property.value)
            case .txFilterChanges:
                storage.update(self, \.txFilterChanges, \.txFilterChanges, property.value.bValue)
            case .txFilterHigh:           storage.update(self, \.txFilterHigh, \.txFilterHigh, property.value.iValue)
            case .txFilterLow:            storage.update(self, \.txFilterLow, \.txFilterLow, property.value.iValue)
            case .txInWaterfallEnabled:
                storage.update(self, \.txInWaterfallEnabled, \.txInWaterfallEnabled, property.value.bValue)
            case .txMonitorAvailable:
                storage.update(self, \.txMonitorAvailable, \.txMonitorAvailable, property.value.bValue)
            case .txMonitorEnabled:
                storage.update(self, \.txMonitorEnabled, \.txMonitorEnabled, property.value.bValue)
            case .txMonitorGainCw:
                storage.update(self, \.txMonitorGainCw, \.txMonitorGainCw, property.value.iValue)
            case .txMonitorGainSb:
                storage.update(self, \.txMonitorGainSb, \.txMonitorGainSb, property.value.iValue)
            case .txMonitorPanCw: storage.update(self, \.txMonitorPanCw, \.txMonitorPanCw, property.value.iValue)
            case .txMonitorPanSb: storage.update(self, \.txMonitorPanSb, \.txMonitorPanSb, property.value.iValue)
            case .txRfPowerChanges:
                storage.update(self, \.txRfPowerChanges, \.txRfPowerChanges, property.value.bValue)
            case .txSliceMode:            storage.update(self, \.txSliceMode, \.txSliceMode, property.value)
            case .tune:                   storage.update(self, \.tune, \.tune, property.value.bValue)
            case .tunePower:              _tunePower = property.value.iValue
            case .voxEnabled:             storage.update(self, \.voxEnabled, \.voxEnabled, property.value.bValue)
            case .voxDelay:               storage.update(self, \.voxDelay, \.voxDelay, property.value.iValue)
            case .voxLevel:               storage.update(self, \.voxLevel, \.voxLevel, property.value.iValue)
            }
        }
        // is Transmit initialized?
        if storage.markInitialized(\.initialized) {

            // notify all observers
            NC.post(.transmitHasBeenAdded, object: self as Any?)
        }
    }

    func txFilterHighLimits(_ low: Int, _ high: Int) -> Int {
        let newValue = ( high < low + 50 ? low + 50 : high )
        return newValue > 10_000 ? 10_000 : newValue
    }

    func txFilterLowLimits(_ low: Int, _ high: Int) -> Int {
        let newValue = ( low > high - 50 ? high - 50 : low )
        return newValue < 0 ? 0 : newValue
    }

    // MARK: - Public methods

    // FUTURE:

    // Export model properties as a JSON String
    // - Throws:       encoding errors
    // - Returns:      a JSON encoded String
    //
    //  public func export() throws -> String {
    //    // encode the JSON (may fail & throw)
    //    let encoder = JSONEncoder()
    //    encoder.outputFormatting = .prettyPrinted
    //    return String(data: try encoder.encode(self), encoding: .utf8)!
    //  }
    // Restore model properties from a JSON String
    // - Parameter json:   a JSON encoded String
    // - Throws:           decoding errors
    //
    //  public func restore(from json: String) throws {
    //    // properties to be restored
    //    struct Values : Codable {
    //      var _hwAlcEnabled : Bool
    //      var _tunePower    : Int
    //      var _rfPower      : Int
    //    }
    //    var _values : Values!
    //
    //    // decode the JSON (may fail & throw)
    //    let decoder = JSONDecoder()
    //    _values = try decoder.decode(Values.self, from: json.data(using: .utf8)!)
    //
    //    // restore the properties
    //    let model = Api.sharedInstance.radio!.transmit!
    //    model._hwAlcEnabled = _values._hwAlcEnabled
    //    model._tunePower    = _values._tunePower
    //    model._rfPower      = _values._rfPower
    //  }

    // MARK: - Private methods

    /// Set the Tune property on the Radio
    /// - Parameters:
    ///   - token:      the parse token
    ///   - value:      the new value
    ///
    private func tuneCmd(_ token: Token, _ value: Any) {
        Api.sharedInstance.send("transmit " + token.rawValue + " \(value)")
    }

    /// Set a Transmit property on the Radio
    /// - Parameters:
    ///   - token:      the parse token
    ///   - value:      the new value
    ///
    private func transmitCmd(_ token: Token, _ value: Any) {
        Api.sharedInstance.send("transmit set " + token.rawValue + "=\(value)")
    }

    /// Set a Transmit property on the Radio
    /// - Parameters:
    ///   - token:      a String
    ///   - value:      the new value
    ///
    private func transmitCmd(_ token: String, _ value: Any) {
        // NOTE: commands use this format when the Token received does not match the Token sent
        //      e.g. see EqualizerCommands.swift where "63hz" is received vs "63Hz" must be sent
        Api.sharedInstance.send("transmit set " + token + "=\(value)")
    }

    /// Set a CW property on the Radio
    /// - Parameters:
    ///   - token:      the parse token
    ///   - value:      the new value
    ///
    private func cwCmd(_ token: Token, _ value: Any) {
        Api.sharedInstance.send("cw " + token.rawValue + " \(value)")
    }

    // alternate form for commands that do not use the Token raw value in outgoing messages
    private func cwCmd(_ token: String, _ value: Any) {
        Api.sharedInstance.send("cw " + token + " \(value)")
    }

    /// Set a MIC property on the Radio
    /// - Parameters:
    ///   - token:      the parse token
    ///   - value:      the new value
    ///
    private func micCmd(_ token: Token, _ value: Any) {
        Api.sharedInstance.send("mic " + token.rawValue + " \(value)")
    }

    // alternate form for commands that do not use the Token raw value in outgoing messages
    private func micCmd(_ token: String, _ value: Any) {
        Api.sharedInstance.send("mic " + token + " \(value)")
    }

    // MARK: - Synchronized storage

    private struct Storage {
        var tuneMode = ""
        var pttMicOverride = false
        var maxInternalPaPower = 0
        var carrierLevel = 0
        var companderEnabled = false
        var companderLevel = 0
        var cwBreakInDelay = 0
        var cwBreakInEnabled = false
        var cwIambicEnabled = false
        var cwIambicMode = 0
        var cwlEnabled = false
        var cwPitch = 0
        var cwSidetoneEnabled = false
        var cwSwapPaddles = false
        var cwSyncCwxEnabled = false
        var cwSpeed = 5
        var daxEnabled = false
        var frequency = 0
        var hwAlcEnabled = false
        var inhibit = false
        var maxPowerLevel = 0
        var metInRxEnabled = false
        var micAccEnabled = false
        var micBiasEnabled = false
        var micBoostEnabled = false
        var micLevel = 0
        var micSelection = ""
        var rawIqEnabled = false
        var rfPower = 0
        var speechProcessorEnabled = false
        var speechProcessorLevel = 0
        var txAntenna = ""
        var txFilterChanges = false
        var txFilterHigh = 0
        var txFilterLow = 0
        var txInWaterfallEnabled = false
        var txMonitorAvailable = false
        var txMonitorEnabled = false
        var txMonitorGainCw = 0
        var txMonitorGainSb = 0
        var txMonitorPanCw = 0
        var txMonitorPanSb = 0
        var txRfPowerChanges = false
        var txSliceMode = ""
        var tune = false
        var tunePower = 0
        var voxDelay = 0
        var voxEnabled = false
        var voxLevel = 0
        var initialized = false
    }

    private let storage = ModelStorage(Storage())

    public override static func automaticallyNotifiesObservers(forKey key: String) -> Bool {
        switch key {
        case "tuneMode", "pttMicOverride", "maxInternalPaPower": return false
        case "carrierLevel", "companderEnabled", "companderLevel", "cwBreakInDelay":
            return false
        case "cwBreakInEnabled", "cwIambicEnabled", "cwIambicMode", "cwlEnabled":
            return false
        case "cwPitch", "cwSidetoneEnabled", "cwSwapPaddles", "cwSyncCwxEnabled":
            return false
        case "cwSpeed", "daxEnabled", "frequency", "hwAlcEnabled":
            return false
        case "inhibit", "maxPowerLevel", "metInRxEnabled", "micAccEnabled":
            return false
        case "micBiasEnabled", "micBoostEnabled", "micLevel", "micSelection":
            return false
        case "rawIqEnabled", "rfPower", "speechProcessorEnabled", "speechProcessorLevel":
            return false
        case "txAntenna", "txFilterChanges", "txFilterHigh", "txFilterLow":
            return false
        case "txInWaterfallEnabled", "txMonitorAvailable", "txMonitorEnabled", "txMonitorGainCw":
            return false
        case "txMonitorGainSb", "txMonitorPanCw", "txMonitorPanSb", "txRfPowerChanges":
            return false
        case "txSliceMode", "tune", "tunePower", "voxDelay":
            return false
        case "voxEnabled", "voxLevel":
            return false
        default:
            return super.automaticallyNotifiesObservers(forKey: key)
        }
    }
}
// swiftlint:disable:this file_length - Keep the existing Transmit implementation together.
