//
//  Panadapter.swift
//  xLib6000
//
//  Created by Douglas Adams on 5/31/15.
//  Copyright (c) 2015 Douglas Adams, K3TZR
//

import Foundation
import CoreGraphics
import simd

public typealias PanadapterStreamId = StreamId

// swiftlint:disable type_body_length - Keep existing members together for private storage access.
/// Panadapter implementation
///
///       creates a Panadapter instance to be used by a Client to support the
///       processing of a Panadapter. Panadapter objects are added / removed by the
///       incoming TCP messages. Panadapter objects periodically receive Panadapter
///       data in a UDP stream. They are collected in the panadapters
///       collection on the Radio object.
///

public final class Panadapter: NSObject, DynamicModelWithStream {
// swiftlint:enable type_body_length

    // MARK: - Static properties

    static let kMaxBins                       = 5120

    // MARK: - Public properties

    public let id: PanadapterStreamId

    public var isStreaming: Bool {
        get { storage[\.isStreaming] }
        set { storage.modify { $0.isStreaming = newValue } }
    }
    public var delegate: StreamHandler? {
        get { storage.withWriter { _delegate } }
        set { storage.withWriter { _delegate = newValue } }
    }
    @objc dynamic public var noiseFloorPosition: Int { storage[\.noiseFloorPosition] }
    @objc dynamic public var noiseFloorPositionEnabled: Bool { storage[\.noiseFloorPositionEnabled] }
    @objc dynamic public var noiseFloorRange: CGFloat { storage[\.noiseFloorRange] }

    @objc dynamic public var average: Int {
        get { _average }
        set { storage.update(self, \.average, \.average, newValue) { panadapterSet( .average, newValue) } }
    }
    @objc dynamic public var band: String {
        get { _band }
        set { storage.update(self, \.band, \.band, newValue) { panadapterSet( .band, newValue) } }
    }

    // The source of autoCenter is undocumented.

    @objc dynamic public var bandwidth: Hz {
        get { _bandwidth }
        set {
            storage.update(self, \.bandwidth, \.bandwidth, newValue) {
                panadapterSet(.bandwidth, newValue.hzToMhz + " autocenter=1")
            }
        }
    }
    @objc dynamic public var bandZoomEnabled: Bool {
        get { _bandZoomEnabled }
        set {
            storage.update(self, \.bandZoomEnabled, \.bandZoomEnabled, newValue) {
                panadapterSet(.bandZoomEnabled, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var center: Hz {
        get { _center }
        set { storage.update(self, \.center, \.center, newValue) { panadapterSet( .center, newValue.hzToMhz) } }
    }
    @objc dynamic public var daxIqChannel: Int {
        get { _daxIqChannel }
        set {
            storage.update(self, \.daxIqChannel, \.daxIqChannel, newValue) {
                panadapterSet(.daxIqChannel, newValue)
            }
        }
    }
    @objc dynamic public var fillLevel: Int {
        get { _fillLevel }
        set { storage.update(self, \.fillLevel, \.fillLevel, newValue) }
    }
    @objc dynamic public var fps: Int {
        get { _fps }
        set { storage.update(self, \.fps, \.fps, newValue) { panadapterSet( .fps, newValue) } }
    }
    @objc dynamic public var loggerDisplayEnabled: Bool {
        get { _loggerDisplayEnabled }
        set {
            storage.update(self, \.loggerDisplayEnabled, \.loggerDisplayEnabled, newValue) {
                panadapterSet(.n1mmSpectrumEnable, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var loggerDisplayIpAddress: String {
        get { _loggerDisplayIpAddress }
        set {
            storage.update(self, \.loggerDisplayIpAddress, \.loggerDisplayIpAddress, newValue) {
                panadapterSet(.n1mmAddress, newValue)
            }
        }
    }
    @objc dynamic public var loggerDisplayPort: Int {
        get { _loggerDisplayPort }
        set {
            storage.update(self, \.loggerDisplayPort, \.loggerDisplayPort, newValue) {
                panadapterSet(.n1mmPort, newValue)
            }
        }
    }
    @objc dynamic public var loggerDisplayRadioNumber: Int {
        get { _loggerDisplayRadioNumber }
        set {
            storage.update(self, \.loggerDisplayRadioNumber, \.loggerDisplayRadioNumber, newValue) {
                panadapterSet(.n1mmRadio, newValue)
            }
        }
    }
    @objc dynamic public var loopAEnabled: Bool {
        get { _loopAEnabled }
        set {
            storage.update(self, \.loopAEnabled, \.loopAEnabled, newValue) {
                panadapterSet(.loopAEnabled, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var loopBEnabled: Bool {
        get { _loopBEnabled }
        set {
            storage.update(self, \.loopBEnabled, \.loopBEnabled, newValue) {
                panadapterSet(.loopBEnabled, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var maxDbm: CGFloat {
        get { _maxDbm }
        set {
            let value = min(20.0, newValue)
            storage.update(self, \.maxDbm, \.maxDbm, value) { panadapterSet(.maxDbm, value) }
        }
    }
    @objc dynamic public var minDbm: CGFloat {
        get { _minDbm }
        set {
            let value = max(-180.0, newValue)
            storage.update(self, \.minDbm, \.minDbm, value) { panadapterSet(.minDbm, value) }
        }
    }
    @objc dynamic public var rfGain: Int {
        get { _rfGain }
        set { storage.update(self, \.rfGain, \.rfGain, newValue) { panadapterSet( .rfGain, newValue) } }
    }
    @objc dynamic public var rxAnt: String {
        get { _rxAnt }
        set { storage.update(self, \.rxAnt, \.rxAnt, newValue) { panadapterSet( .rxAnt, newValue) } }
    }
    @objc dynamic public var segmentZoomEnabled: Bool {
        get { _segmentZoomEnabled }
        set {
            storage.update(self, \.segmentZoomEnabled, \.segmentZoomEnabled, newValue) {
                panadapterSet(.segmentZoomEnabled, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var weightedAverageEnabled: Bool {
        get { _weightedAverageEnabled }
        set {
            storage.update(self, \.weightedAverageEnabled, \.weightedAverageEnabled, newValue) {
                panadapterSet(.weightedAverageEnabled, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var wnbEnabled: Bool {
        get { _wnbEnabled }
        set {
            storage.update(self, \.wnbEnabled, \.wnbEnabled, newValue) {
                panadapterSet(.wnbEnabled, newValue.as1or0)
            }
        }
    }
    @objc dynamic public var wnbLevel: Int {
        get { _wnbLevel }
        set { storage.update(self, \.wnbLevel, \.wnbLevel, newValue) { panadapterSet( .wnbLevel, newValue) } }
    }
    @objc dynamic public var xPixels: CGFloat {
        get { _xPixels }
        set { storage.update(self, \.xPixels, \.xPixels, newValue) { panadapterSet( "xpixels", newValue) } }
    }
    @objc dynamic public var yPixels: CGFloat {
        get { _yPixels }
        set { storage.update(self, \.yPixels, \.yPixels, newValue) { panadapterSet( "ypixels", newValue) } }
    }
    @objc dynamic public var antList: [String] {
        return _antList }
    @objc dynamic public var clientHandle: Handle {       // (V3 only)
        return _clientHandle }

    @objc dynamic public var maxBw: Hz { _maxBw }
    @objc dynamic public var minBw: Hz { _minBw }
    @objc dynamic public var preamp: String { _preamp }
    @objc dynamic public var rfGainHigh: Int { _rfGainHigh }
    @objc dynamic public var rfGainLow: Int { _rfGainLow }
    @objc dynamic public var rfGainStep: Int { _rfGainStep }
    @objc dynamic public var rfGainValues: String { _rfGainValues }
    @objc dynamic public var waterfallId: UInt32 { _waterfallId }
    @objc dynamic public var wide: Bool { _wide }
    @objc dynamic public var wnbUpdating: Bool { _wnbUpdating }
    @objc dynamic public var xvtrLabel: String { _xvtrLabel }

    private var packetFrame = -1

    @objc dynamic public  let daxIqChoices      = Api.kDaxIqChannels

    // MARK: - Internal properties

    var _antList: [String] {
        get { storage[\.antList] }
        set { storage.update(self, \.antList, \.antList, newValue) }
    }
    var _average: Int {
        get { storage[\.average] }
        set { storage.update(self, \.average, \.average, newValue) }
    }
    var _band: String {
        get { storage[\.band] }
        set { storage.update(self, \.band, \.band, newValue) }
    }
    var _bandwidth: Hz {
        get { storage[\.bandwidth] }
        set { storage.update(self, \.bandwidth, \.bandwidth, newValue) }
    }
    var _bandZoomEnabled: Bool {
        get { storage[\.bandZoomEnabled] }
        set { storage.update(self, \.bandZoomEnabled, \.bandZoomEnabled, newValue) }
    }
    var _center: Hz {
        get { storage[\.center] }
        set { storage.update(self, \.center, \.center, newValue) }
    }
    var _clientHandle: Handle {          // (V3 only)
        get { storage[\.clientHandle] }
        set { storage.update(self, \.clientHandle, \.clientHandle, newValue) }
    }
    var _daxIqChannel: Int {
        get { storage[\.daxIqChannel] }
        set { storage.update(self, \.daxIqChannel, \.daxIqChannel, newValue) }
    }
    var _fillLevel: Int {
        get { storage[\.fillLevel] }
        set { storage.update(self, \.fillLevel, \.fillLevel, newValue) }
    }
    var _fps: Int {
        get { storage[\.fps] }
        set { storage.update(self, \.fps, \.fps, newValue) }
    }
    var _loggerDisplayEnabled: Bool {
        get { storage[\.loggerDisplayEnabled] }
        set { storage.update(self, \.loggerDisplayEnabled, \.loggerDisplayEnabled, newValue) }
    }
    var _loggerDisplayIpAddress: String {
        get { storage[\.loggerDisplayIpAddress] }
        set { storage.update(self, \.loggerDisplayIpAddress, \.loggerDisplayIpAddress, newValue) }
    }
    var _loggerDisplayPort: Int {
        get { storage[\.loggerDisplayPort] }
        set { storage.update(self, \.loggerDisplayPort, \.loggerDisplayPort, newValue) }
    }
    var _loggerDisplayRadioNumber: Int {
        get { storage[\.loggerDisplayRadioNumber] }
        set { storage.update(self, \.loggerDisplayRadioNumber, \.loggerDisplayRadioNumber, newValue) }
    }
    var _loopAEnabled: Bool {
        get { storage[\.loopAEnabled] }
        set { storage.update(self, \.loopAEnabled, \.loopAEnabled, newValue) }
    }
    var _loopBEnabled: Bool {
        get { storage[\.loopBEnabled] }
        set { storage.update(self, \.loopBEnabled, \.loopBEnabled, newValue) }
    }
    var _maxBw: Int {
        get { storage[\.maxBw] }
        set { storage.update(self, \.maxBw, \.maxBw, newValue) }
    }
    var _maxDbm: CGFloat {
        get { storage[\.maxDbm] }
        set { storage.update(self, \.maxDbm, \.maxDbm, newValue) }
    }
    var _minBw: Int {
        get { storage[\.minBw] }
        set { storage.update(self, \.minBw, \.minBw, newValue) }
    }
    var _minDbm: CGFloat {
        get { storage[\.minDbm] }
        set { storage.update(self, \.minDbm, \.minDbm, newValue) }
    }
    var _preamp: String {
        get { storage[\.preamp] }
        set { storage.update(self, \.preamp, \.preamp, newValue) }
    }
    var _rfGain: Int {
        get { storage[\.rfGain] }
        set { storage.update(self, \.rfGain, \.rfGain, newValue) }
    }
    var _rfGainHigh: Int {
        get { storage[\.rfGainHigh] }
        set { storage.update(self, \.rfGainHigh, \.rfGainHigh, newValue) }
    }
    var _rfGainLow: Int {
        get { storage[\.rfGainLow] }
        set { storage.update(self, \.rfGainLow, \.rfGainLow, newValue) }
    }
    var _rfGainStep: Int {
        get { storage[\.rfGainStep] }
        set { storage.update(self, \.rfGainStep, \.rfGainStep, newValue) }
    }
    var _rfGainValues: String {
        get { storage[\.rfGainValues] }
        set { storage.update(self, \.rfGainValues, \.rfGainValues, newValue) }
    }
    var _rxAnt: String {
        get { storage[\.rxAnt] }
        set { storage.update(self, \.rxAnt, \.rxAnt, newValue) }
    }
    var _segmentZoomEnabled: Bool {
        get { storage[\.segmentZoomEnabled] }
        set { storage.update(self, \.segmentZoomEnabled, \.segmentZoomEnabled, newValue) }
    }
    var _waterfallId: WaterfallStreamId {
        get { storage[\.waterfallId] }
        set { storage.update(self, \.waterfallId, \.waterfallId, newValue) }
    }
    var _weightedAverageEnabled: Bool {
        get { storage[\.weightedAverageEnabled] }
        set { storage.update(self, \.weightedAverageEnabled, \.weightedAverageEnabled, newValue) }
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
    var _wnbUpdating: Bool {
        get { storage[\.wnbUpdating] }
        set { storage.update(self, \.wnbUpdating, \.wnbUpdating, newValue) }
    }
    var _xPixels: CGFloat {
        get { storage[\.xPixels] }
        set { storage.update(self, \.xPixels, \.xPixels, newValue) }
    }
    var _xvtrLabel: String {
        get { storage[\.xvtrLabel] }
        set { storage.update(self, \.xvtrLabel, \.xvtrLabel, newValue) }
    }
    var _yPixels: CGFloat {
        get { storage[\.yPixels] }
        set { storage.update(self, \.yPixels, \.yPixels, newValue) }
    }

    enum Token: String {
        case noiseFloorPosition = "noise_floor_position"
        case noiseFloorPositionEnabled = "noise_floor_position_enable"
        case noiseFloorRange = "noise_floor_range"
        // on Panadapter
        case antList                    = "ant_list"
        case average
        case band
        case bandwidth
        case bandZoomEnabled            = "band_zoom"
        case center
        case clientHandle               = "client_handle"
        case daxIq                      = "daxiq"
        case daxIqChannel               = "daxiq_channel"
        case fps
        case loopAEnabled               = "loopa"
        case loopBEnabled               = "loopb"
        case maxBw                      = "max_bw"
        case maxDbm                     = "max_dbm"
        case minBw                      = "min_bw"
        case minDbm                     = "min_dbm"
        case preamp                     = "pre"
        case rfGain                     = "rfgain"
        case rxAnt                      = "rxant"
        case segmentZoomEnabled         = "segment_zoom"
        case waterfallId                = "waterfall"
        case weightedAverageEnabled     = "weighted_average"
        case wide
        case wnbEnabled                 = "wnb"
        case wnbLevel                   = "wnb_level"
        case wnbUpdating                = "wnb_updating"
        case xPixels                    = "x_pixels"                // "xpixels"
        case xvtrLabel                  = "xvtr"
        case yPixels                    = "y_pixels"                // "ypixels"
        // ignored by Panadapter
        case available
        case capacity
        case daxIqRate                  = "daxiq_rate"
        // not sent in status messages
        case n1mmSpectrumEnable         = "n1mm_spectrum_enable"
        case n1mmAddress                = "n1mm_address"
        case n1mmPort                   = "n1mm_port"
        case n1mmRadio                  = "n1mm_radio"
    }
    private struct PayloadHeader {      // struct to mimic payload layout
        var startingBin: UInt16
        var numberOfBins: UInt16
        var binSize: UInt16
        var totalBins: UInt16
        var frameIndex: UInt32
    }

    // MARK: - Private properties

    private struct Storage {
        var noiseFloorPosition = 0
        var noiseFloorPositionEnabled = false
        var noiseFloorRange = CGFloat(0)
        var initialized = false
        var isStreaming = false
        var clientHandle: Handle = 0      // New Api only
        var antList = [String]()
        var autoCenterEnabled = false
        var average = 0
        var band = ""
        var bandwidth: Hz = 0
        var bandZoomEnabled = false
        var center: Hz = 0
        var daxIqChannel = 0
        var fillLevel = 1
        var fps = 0
        var loopAEnabled = false
        var loopBEnabled = false
        var loggerDisplayEnabled = false
        var loggerDisplayIpAddress = ""
        var loggerDisplayPort = 0
        var loggerDisplayRadioNumber = 0
        var maxBw = 0
        var minBw = 0
        var maxDbm: CGFloat = 0.0
        var minDbm: CGFloat = 0.0
        var preamp = ""
        var rfGain = 0
        var rfGainHigh = 0
        var rfGainLow = 0
        var rfGainStep = 0
        var rfGainValues = ""
        var rxAnt = ""
        var segmentZoomEnabled = false
        var waterfallId: WaterfallStreamId = 0
        var weightedAverageEnabled = false
        var wide = false
        var wnbEnabled = false
        var wnbLevel = 0
        var wnbUpdating = false
        var xPixels: CGFloat = 0
        var yPixels: CGFloat = 0
        var xvtrLabel = ""
    }

    private let storage = ModelStorage(Storage())
    // Access non-Sendable references only through storage.withWriter.
    private var _delegate: StreamHandler?
    private let receiveLock = NSRecursiveLock()

    public override static func automaticallyNotifiesObservers(forKey key: String) -> Bool {
        switch key {
        case "noiseFloorPosition", "noiseFloorPositionEnabled", "noiseFloorRange": return false
        case "antList", "average", "band", "bandwidth", "bandZoomEnabled": return false
        case "center", "clientHandle", "daxIqChannel", "fillLevel", "fps": return false
        case "loggerDisplayEnabled", "loggerDisplayIpAddress", "loggerDisplayPort", "loggerDisplayRadioNumber",
            "loopAEnabled":
            return false
        case "loopBEnabled", "maxBw", "maxDbm", "minBw", "minDbm": return false
        case "preamp", "rfGain", "rfGainHigh", "rfGainLow", "rfGainStep": return false
        case "rfGainValues", "rxAnt", "segmentZoomEnabled", "waterfallId", "weightedAverageEnabled": return false
        case "wide", "wnbEnabled", "wnbLevel", "wnbUpdating", "xPixels": return false
        case "xvtrLabel", "yPixels": return false
        default: return super.automaticallyNotifiesObservers(forKey: key)
        }
    }

    private var _frames = [PanadapterFrame]()
    private var index = 0
    private let _log = LogProxy.sharedInstance.libMessage
    private let _numberOfFrames = 6
    private let _radio: Radio

    // ------------------------------------------------------------------------------
    // MARK: - Class methods

    /// Parse a Panadapter status message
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
        // Format: <"pan", ""> <streamId, ""> <"wnb", 1|0> <"wnb_level", value> <"wnb_updating", 1|0> <"x_pixels",
        //    value> <"y_pixels", value>
        //          <"center", value>, <"bandwidth", value> <"min_dbm", value> <"max_dbm", value> <"fps", value>
        //    <"average", value>
        //          <"weighted_average", 1|0> <"rfgain", value> <"rxant", value> <"wide", 1|0> <"loopa", 1|0>
        //    <"loopb", 1|0>
        //          <"band", value> <"daxiq", 1|0> <"daxiq_rate", value> <"capacity", value> <"available", value>
        //    <"waterfall", streamId>
        //          <"min_bw", value> <"max_bw", value> <"xvtr", value> <"pre", value> <"ant_list", value>
        //      OR
        // Format: <"pan", ""> <streamId, ""> <"center", value> <"xvtr", value>
        //      OR
        // Format: <"pan", ""> <streamId, ""> <"rxant", value> <"loopa", 1|0> <"loopb", 1|0> <"ant_list", value>
        //      OR
        // Format: <"pan", ""> <streamId, ""> <"rfgain", value> <"pre", value>
        //
        // Format: <"pan", ""> <streamId, ""> <"wnb", 1|0> <"wnb_level", value> <"wnb_updating", 1|0>
        //      OR
        // Format: <"pan", ""> <streamId, ""> <"daxiq", value> <"daxiq_rate", value> <"capacity", value> <"available",
        //    value>

        // get the Id
        if let id =  properties[1].key.streamId {
            // is the object in use?
            if inUse {
                let model =
                    radio.panadapters[id]
                    ?? radio.panadapters.insertIfAbsent(Panadapter(radio: radio, id: id), forKey: id)
                model.parseProperties(radio, Array(properties.dropFirst(2)) )

            } else {
                // does it exist?
                if radio.panadapters[id] != nil {
                    // YES, notify all observers
                    NC.post(.panadapterWillBeRemoved, object: self as Any?)
                }
            }
        }
    }

    // ------------------------------------------------------------------------------
    // MARK: - Initialization

    /// Initialize a Panadapter
    ///
    /// - Parameters:
    ///   - radio:              the Radio instance
    ///   - id:                 a Panadapter Id
    ///
    init(radio: Radio, id: PanadapterStreamId) {
        self._radio = radio
        self.id = id

        // allocate dataframes
        for _ in 0..<_numberOfFrames {
            _frames.append(PanadapterFrame(frameSize: Panadapter.kMaxBins))
        }
        super.init()
        isStreaming = false
    }

    // MARK: - Instance methods

    /// Process the Reply to an Rf Gain Info command, reply format: <value>,<value>,...<value>
    ///
    /// - Parameters:
    ///   - seqNum:         the Sequence Number of the original command
    ///   - responseValue:  the response value
    ///   - reply:          the reply
    ///
    func rfGainReplyHandler(_ command: String, sequenceNumber: SequenceNumber, responseValue: String, reply: String) {
        // Anything other than 0 is an error
        guard responseValue == Api.kNoError else {
            // log it and ignore the Reply
            _log(
                "Panadapter, non-zero reply: \(command), \(responseValue),"
                    + " \(flexErrorString(errorCode: responseValue))",
                .warning, #function, #file, #line)
            return
        }
        // parse out the values
        let rfGainInfo = reply.valuesArray( delimiter: "," )
        _rfGainLow = rfGainInfo[0].iValue
        _rfGainHigh = rfGainInfo[1].iValue
        _rfGainStep = rfGainInfo[2].iValue
    }

    // swiftlint:disable function_body_length - Keep the protocol fields and dispatch paths together.
    /// Parse Panadapter key/value pairs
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
                _log(
                    "Panadapter, unknown token: \(property.key) = \(property.value)", .warning, #function, #file,
                    #line)
                continue
            }
            // Known keys, in alphabetical order
            switch token {
            case .noiseFloorPosition:
                storage.update(self, \.noiseFloorPosition, \.noiseFloorPosition, property.value.iValue)
            case .noiseFloorPositionEnabled:
                storage.update(
                    self, \.noiseFloorPositionEnabled, \.noiseFloorPositionEnabled, property.value.bValue)
            case .noiseFloorRange: storage.update(self, \.noiseFloorRange, \.noiseFloorRange, property.value.cgValue)
            case .antList:                _antList = property.value.list
            case .average:                _average = property.value.iValue
            case .band:                   _band = property.value
            case .bandwidth:              _bandwidth = property.value.mhzToHz
            case .bandZoomEnabled:        _bandZoomEnabled = property.value.bValue
            case .center:                 _center = property.value.mhzToHz
            case .clientHandle:           _clientHandle = property.value.handle ?? 0
            case .daxIq:                  _daxIqChannel = property.value.iValue
            case .daxIqChannel:           _daxIqChannel = property.value.iValue
            case .fps:                    _fps = property.value.iValue
            case .loopAEnabled:           _loopAEnabled = property.value.bValue
            case .loopBEnabled:           _loopBEnabled = property.value.bValue
            case .maxBw:                  _maxBw = property.value.mhzToHz
            case .maxDbm:                 _maxDbm = property.value.cgValue
            case .minBw:                  _minBw = property.value.mhzToHz
            case .minDbm:                 _minDbm = property.value.cgValue
            case .preamp:                 _preamp = property.value
            case .rfGain:                 _rfGain = property.value.iValue
            case .rxAnt:                  _rxAnt = property.value
            case .segmentZoomEnabled:     _segmentZoomEnabled = property.value.bValue
            case .waterfallId:            _waterfallId = property.value.streamId ?? 0
            case .wide:                   _wide = property.value.bValue
            case .weightedAverageEnabled: _weightedAverageEnabled = property.value.bValue
            case .wnbEnabled:             _wnbEnabled = property.value.bValue
            case .wnbLevel:               _wnbLevel = property.value.iValue
            case .wnbUpdating:            _wnbUpdating = property.value.bValue
            case .xvtrLabel:              _xvtrLabel = property.value
            case .available, .capacity, .daxIqRate, .xPixels, .yPixels:     break // ignored by Panadapter
            case .n1mmSpectrumEnable, .n1mmAddress, .n1mmPort, .n1mmRadio:  break // not sent in status messages
            }
        }
        // is the Panadapter initialized?
        if storage.markInitialized(
            \.initialized, when: { $0.center != 0 && $0.bandwidth != 0 && ($0.minDbm != 0.0 || $0.maxDbm != 0.0) }) {

            // notify all observers
            _log(
                "Panadapter, added: id = \(id.hex) center = \(center.hzToMhz), bandwidth = \(bandwidth.hzToMhz)",
                .debug, #function, #file, #line)
            NC.post(.panadapterHasBeenAdded, object: self as Any?)
        }
    }
    /// Remove this Panafall
    ///
    /// - Parameters:
    ///   - callback:           ReplyHandler (optional)
    ///
    public func remove(callback: ReplyHandler? = nil) {
        _radio.sendCommand("display panafall remove \(id.hex)", replyTo: callback)

        // notify all observers
        //    NC.post(.panadapterWillBeRemoved, object: self as Any?)
    }

struct Previous {
  var startingBin: Int
  var binsInThisFrame: Int
  var binSize: Int
  var totalBins: Int
  var receivedFrame: Int

        init(
            _ startingBin: Int = -1, _ binsInThisFrame: Int = -1, _ binSize: Int = -1, _ totalBins: Int = -1,
            _ receivedFrame: Int = -1
        ) {
    self.startingBin = startingBin
    self.binsInThisFrame = binsInThisFrame
    self.binSize = binSize
    self.totalBins = totalBins
    self.receivedFrame = receivedFrame
  }
}

private var _previous: [Previous] = [
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous(),
  Previous()
]

  /// Process the Panadapter Vita struct
    ///   VitaProcessor protocol method, executes on the streamQ
    ///      The payload of the incoming Vita struct is converted to a PanadapterFrame and
    ///      passed to the Panadapter Stream Handler
    ///
    /// - Parameters:
    ///   - vita:        a Vita struct
    func vitaProcessor(_ vita: Vita) {
        if let frame = assembleFrame(vita) {
            delegate?.streamHandler(frame)
        }
    }

    private func assembleFrame(_ vita: Vita) -> PanadapterFrame? {
        receiveLock.lock()
        defer { receiveLock.unlock() }
        var _byteOffsetToBins = 0

        if isStreaming == false {
            isStreaming = true
            // log the start of the stream
            _log("Panadapter Stream started: \(id.hex)", .info, #function, #file, #line)
        }

        // Bins are just beyond the payload
        _byteOffsetToBins = MemoryLayout<PayloadHeader>.size

        vita.payloadData.withUnsafeBytes { ptr in
            // map the payload to the Payload struct
            let hdr = ptr.bindMemory(to: PayloadHeader.self)

            _frames[index].startingBin = Int(CFSwapInt16BigToHost(hdr[0].startingBin))
            _frames[index].binsInThisFrame = Int(CFSwapInt16BigToHost(hdr[0].numberOfBins))
            _frames[index].binSize = Int(CFSwapInt16BigToHost(hdr[0].binSize))
            _frames[index].totalBins = Int(CFSwapInt16BigToHost(hdr[0].totalBins))
            _frames[index].receivedFrame = Int(CFSwapInt32BigToHost(hdr[0].frameIndex))

//          print(_frames[index].startingBin, _frames[index].binsInThisFrame, _frames[index].totalBins,
//    _frames[index].receivedFrame)

//          for i in 0...18 {
//            _previous[i+1] = _previous[i]
//          }
//          _previous[0] = Previous(_frames[index].startingBin,
//                                  _frames[index].binsInThisFrame ,
//                                  _frames[index].binSize,
//                                  _frames[index].totalBins,
//                                  _frames[index].receivedFrame)
        }

      // print(_frames[index].receivedFrame, _frames[index].startingBin, _frames[index].binsInThisFrame,
      //    _frames[index].totalBins)

      // validate the packet (could be incomplete at startup)
        if _frames[index].totalBins == 0 { return nil }
        if _frames[index].startingBin + _frames[index].binsInThisFrame > _frames[index].totalBins { return nil }

        // initial frame?
        if packetFrame == -1 { packetFrame = _frames[index].receivedFrame }

        switch (packetFrame, _frames[index].receivedFrame) {

        case (let expected, let received) where received < expected:
            // from a previous group, ignore it
            _log(
                "Panadapter, delayed frame(s) ignored: expected = \(expected), received = \(received)", .warning,
                #function, #file, #line)
            return nil
        case (let expected, let received) where received > expected:
            // from a later group, jump forward
            _log(
                "Panadapter, missing frame(s) skipped: expected = \(expected), received = \(received)", .warning,
                #function, #file, #line)
            packetFrame = received
            fallthrough
        default:
            // received == expected
            vita.payloadData.withUnsafeBytes { ptr in
                // Swap the byte ordering of the data & place it in the bins
                for i in 0..<_frames[index].binsInThisFrame {
                    _frames[index].bins[i + _frames[index].startingBin] = CFSwapInt16BigToHost(
                        ptr.load(fromByteOffset: _byteOffsetToBins + (2 * i), as: UInt16.self))
                }
            }
            _frames[index].binsInThisFrame += _frames[index].startingBin
        }
        guard _frames[index].binsInThisFrame == _frames[index].totalBins else { return nil }
        packetFrame += 1
        let frame = _frames[index]
        index = (index + 1) % _numberOfFrames
        return frame
    }

    /// Request Click Tune
    ///
    /// - Parameters:
    ///   - frequency:          Frequency (Hz)
    ///   - callback:           ReplyHandler (optional)
    ///
    public func clickTune(_ frequency: Hz, callback: ReplyHandler? = nil) {
        // The click-tune command is unverified.
        _radio.sendCommand("slice " + "m " + "\(frequency.hzToMhz)" + " pan=\(id.hex)", replyTo: callback)
    }
    /// Request Rf Gain values
    ///
    public func requestRfGainInfo() {
        _radio.sendCommand("display pan " + "rf_gain_info " + "\(id.hex)", replyTo: rfGainReplyHandler)
    }

    // MARK: - Private methods

    /// Set a Panadapter property on the Radio
    ///
    /// - Parameters:
    ///   - token:      the parse token
    ///   - value:      the new value
    ///
    private func panadapterSet(_ token: Token, _ value: Any) {
        _radio.sendCommand("display panafall set " + "\(id.hex) " + token.rawValue + "=\(value)")
    }
    /// Set a Panadapter property on the Radio
    ///
    /// - Parameters:
    ///   - token:      a String
    ///   - value:      the new value
    ///
    private func panadapterSet(_ token: String, _ value: Any) {
        // NOTE: commands use this format when the Token received does not match the Token sent
        //      e.g. see EqualizerCommands.swift where "63hz" is received vs "63Hz" must be sent
        _radio.sendCommand("display panafall set " + "\(id.hex) " + token + "=\(value)")
    }

}

/// Class containing Panadapter Stream data
///   populated by the Panadapter vitaHandler
public struct PanadapterFrame: Sendable {
    // MARK: - Public properties

    public var startingBin       = 0           // Index of first bin
    public var binsInThisFrame   = 0           // Number of bins
    public var binSize           = 0           // Bin size in bytes
    public var totalBins         = 0           // number of bins in the complete frame
    public var receivedFrame     = 0           // Frame number
    public var bins              = [UInt16]()  // Array of bin values

    // MARK: - Initialization

    /// Initialize a PanadapterFrame
    ///
    /// - Parameter frameSize:    max number of Panadapter samples
    public init(frameSize: Int) {
        // allocate the bins array
        self.bins = [UInt16](repeating: 0, count: frameSize)
    }
}
// swiftlint:disable:this file_length - Keep the existing Panadapter implementation together.
