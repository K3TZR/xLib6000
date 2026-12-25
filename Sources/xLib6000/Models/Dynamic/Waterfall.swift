//
//  Waterfall.swift
//  xLib6000
//
//  Created by Douglas Adams on 5/31/15.
//  Copyright (c) 2015 Douglas Adams, K3TZR
//

import Foundation
import CoreGraphics

public typealias WaterfallStreamId = StreamId

/// Waterfall Class implementation
///
///       creates a Waterfall instance to be used by a Client to support the
///       processing of a Waterfall. Waterfall objects are added / removed by the
///       incoming TCP messages. Waterfall objects periodically receive Waterfall
///       data in a UDP stream. They are collected in the waterfalls collection
///       on the Radio object.
///

public final class Waterfall : NSObject, DynamicModelWithStream {

    // ----------------------------------------------------------------------------
    // MARK: - Public properties
    
    public let id : WaterfallStreamId

    public var isStreaming : Bool {
        get { storage[\.isStreaming] }
        set { storage.modify { $0.isStreaming = newValue } }
    }
    public var delegate : StreamHandler? {
        get { storage.withWriter { _delegate } }
        set { storage.withWriter { _delegate = newValue } }
    }
    @objc dynamic public var autoBlackEnabled: Bool {
        get { _autoBlackEnabled }
        set { storage.update(self, \.autoBlackEnabled, \.autoBlackEnabled, newValue) { waterfallCmd( .autoBlackEnabled, newValue.as1or0) } }
    }
    @objc dynamic public var autoBlackLevel: UInt32 {
        return _autoBlackLevel }
    @objc dynamic public var blackLevel: Int {
        get { _blackLevel }
        set { storage.update(self, \.blackLevel, \.blackLevel, newValue) { waterfallCmd( .blackLevel, newValue) } }
    }
    @objc dynamic public var clientHandle: Handle { _clientHandle }
    @objc dynamic public var colorGain: Int {
        get { _colorGain }
        set { storage.update(self, \.colorGain, \.colorGain, newValue) { waterfallCmd( .colorGain, newValue) } }
    }
    @objc dynamic public var gradientIndex: Int {
        get { _gradientIndex }
        set { storage.update(self, \.gradientIndex, \.gradientIndex, newValue) { waterfallCmd( .gradientIndex, newValue) } }
    }
    @objc dynamic public var lineDuration: Int {
        get { _lineDuration }
        set { storage.update(self, \.lineDuration, \.lineDuration, newValue) { waterfallCmd( .lineDuration, newValue) } }
    }
    @objc dynamic public var panadapterId: PanadapterStreamId { _panadapterId }


    private var packetFrame = -1

    // ----------------------------------------------------------------------------
    // MARK: - Internal properties
    
    var _autoBlackEnabled: Bool {
        get { storage[\.autoBlackEnabled] }
        set { storage.update(self, \.autoBlackEnabled, \.autoBlackEnabled, newValue) }
    }
    var _autoBlackLevel: UInt32 {
        get { storage[\.autoBlackLevel] }
        set { storage.update(self, \.autoBlackLevel, \.autoBlackLevel, newValue) }
    }
    var _blackLevel: Int {
        get { storage[\.blackLevel] }
        set { storage.update(self, \.blackLevel, \.blackLevel, newValue) }
    }
    var _clientHandle: Handle {          // (V3 only)
        get { storage[\.clientHandle] }
        set { storage.update(self, \.clientHandle, \.clientHandle, newValue) }
    }
    var _colorGain: Int {
        get { storage[\.colorGain] }
        set { storage.update(self, \.colorGain, \.colorGain, newValue) }
    }
    var _gradientIndex: Int {
        get { storage[\.gradientIndex] }
        set { storage.update(self, \.gradientIndex, \.gradientIndex, newValue) }
    }
    var _lineDuration: Int {
        get { storage[\.lineDuration] }
        set { storage.update(self, \.lineDuration, \.lineDuration, newValue) }
    }
    var _panadapterId: PanadapterStreamId {
        get { storage[\.panadapterId] }
        set { storage.update(self, \.panadapterId, \.panadapterId, newValue) }
    }
    
    enum Token : String {
        case clientHandle         = "client_handle"   // New Api only

        // on Waterfall
        case autoBlackEnabled     = "auto_black"
        case blackLevel           = "black_level"
        case colorGain            = "color_gain"
        case gradientIndex        = "gradient_index"
        case lineDuration         = "line_duration"

        // unused here
        case available
        case band
        case bandZoomEnabled      = "band_zoom"
        case bandwidth
        case capacity
        case center
        case daxIq                = "daxiq"
        case daxIqChannel         = "daxiq_channel"
        case daxIqRate            = "daxiq_rate"
        case loopA                = "loopa"
        case loopB                = "loopb"
        case panadapterId         = "panadapter"
        case rfGain               = "rfgain"
        case rxAnt                = "rxant"
        case segmentZoomEnabled   = "segment_zoom"
        case wide
        case xPixels              = "x_pixels"
        case xvtr
    }
    private struct PayloadHeader {  // struct to mimic payload layout
        var firstBinFreq: UInt64    // 8 bytes
        var binBandwidth: UInt64    // 8 bytes
        var lineDuration : UInt32   // 4 bytes
        var numberOfBins: UInt16    // 2 bytes
        var height: UInt16          // 2 bytes
        var receivedFrame: UInt32   // 4 bytes
        var autoBlackLevel: UInt32  // 4 bytes
        var totalBins: UInt16       // 2 bytes
        var firstBin: UInt16        // 2 bytes
    }

    // ----------------------------------------------------------------------------
    // MARK: - Private properties

    private struct Storage {
        var initialized = false
        var isStreaming = false
        var autoBlackEnabled = false
        var autoBlackLevel: UInt32 = 0
        var blackLevel = 0
        var clientHandle: Handle = 0
        var colorGain = 0
        var daxIqChannel = 0
        var gradientIndex = 0
        var lineDuration = 0
        var panadapterId: PanadapterStreamId = 0
    }

    private let storage = ModelStorage(Storage())
    // Access non-Sendable references only through storage.withWriter.
    private var _delegate: StreamHandler?
    private let receiveLock = NSRecursiveLock()

    public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
        switch key {
        case "autoBlackEnabled", "autoBlackLevel", "blackLevel", "clientHandle", "colorGain": return false
        case "gradientIndex", "lineDuration", "panadapterId": return false
        default: return super.automaticallyNotifiesObservers(forKey: key)
        }
    }

    private var _frames = [WaterfallFrame]()
    private var index = 0
    private let _log = LogProxy.sharedInstance.libMessage
    private let _numberOfFrames = 10
    private let _radio: Radio

    // ----------------------------------------------------------------------------
    // MARK: - Initialization

    /// Initialize a Waterfall
    ///
    /// - Parameters:
    ///   - radio:        the Radio instance
    ///   - id:           a Waterfall Id
    ///
    public init(radio: Radio, id: WaterfallStreamId) {
        _radio = radio
        self.id = id

        // allocate two dataframes
        for _ in 0..<_numberOfFrames {
            _frames.append(WaterfallFrame(frameSize: 4096))
        }
        super.init()

        isStreaming = false
    }

    // ----------------------------------------------------------------------------
    // MARK: - Class methods

    /// Parse a Waterfall status message
    ///
    ///   StatusParser protocol method, executes on the parseQ
    ///
    /// - Parameters:
    ///   - keyValues:      a KeyValuesArray
    ///   - radio:          the current Radio class
    ///   - queue:          a parse Queue for the object
    ///   - inUse:          false = "to be deleted"
    ///
    class func parseStatus(_ radio: Radio, _ properties: KeyValuesArray, _ inUse: Bool = true) {
        // Format: <"waterfall", ""> <streamId, ""> <"x_pixels", value> <"center", value> <"bandwidth", value> <"line_duration", value>
        //          <"rfgain", value> <"rxant", value> <"wide", 1|0> <"loopa", 1|0> <"loopb", 1|0> <"band", value> <"daxiq", value>
        //          <"daxiq_rate", value> <"capacity", value> <"available", value> <"panadapter", streamId>=40000000 <"color_gain", value>
        //          <"auto_black", 1|0> <"black_level", value> <"gradient_index", value> <"xvtr", value>
        //      OR
        // Format: <"waterfall", ""> <streamId, ""> <"rxant", value> <"loopa", 1|0> <"loopb", 1|0>
        //      OR
        // Format: <"waterfall", ""> <streamId, ""> <"rfgain", value>
        //      OR
        // Format: <"waterfall", ""> <streamId, ""> <"daxiq", value> <"daxiq_rate", value> <"capacity", value> <"available", value>

        // get the Id
        if let id = properties[1].key.streamId {
            // is the object in use?
            if inUse {
                // YES, does it exist?
                if radio.waterfalls[id] == nil {
                    // Create a Waterfall & add it to the Waterfalls collection
                    radio.waterfalls[id] = Waterfall(radio: radio, id: id)
                }
                // pass the key values to the Waterfall for parsing (dropping the Type and Id)
                radio.waterfalls[id]!.parseProperties(radio, Array(properties.dropFirst(2)))

            } else {
                // does it exist?
                if radio.waterfalls[id] != nil {
                    // YES, remove the Panadapter & Waterfall, notify all observers
                    let panadapterId = radio.waterfalls[id]!.panadapterId
                    
                    radio.panadapters[panadapterId] = nil

                    LogProxy.sharedInstance.libMessage("Panadapter, removed: id = \(panadapterId.hex)", .debug, #function, #file, #line)
                    NC.post(.panadapterHasBeenRemoved, object: id as Any?)

                    NC.post(.waterfallWillBeRemoved, object: radio.waterfalls[id] as Any?)
                    
                    radio.waterfalls[id] = nil

                    LogProxy.sharedInstance.libMessage("Waterfall, removed: id = \(id.hex)", .debug, #function, #file, #line)
                    NC.post(.waterfallHasBeenRemoved, object: id as Any?)
                }
            }
        }
    }

    // ----------------------------------------------------------------------------
    // MARK: - Instance methods

    /// Parse Waterfall key/value pairs
    ///
    ///   PropertiesParser protocol method, executes on the parseQ
    ///
    /// - Parameter properties:       a KeyValuesArray
    ///
    func parseProperties(_ radio: Radio, _ properties: KeyValuesArray) {
        // process each key/value pair, <key=value>
        for property in properties {
            // check for unknown Keys
            guard let token = Token(rawValue: property.key) else {
                // log it and ignore the Key
                _log("Waterfall, unknown token: \(property.key) = \(property.value)", .warning, #function, #file, #line)
                continue
            }
            // Known keys, in alphabetical order
            switch token {

            case .autoBlackEnabled: _autoBlackEnabled = property.value.bValue
            case .blackLevel:       _blackLevel = property.value.iValue
            case .clientHandle:     _clientHandle = property.value.handle ?? 0
            case .colorGain:        _colorGain = property.value.iValue
            case .gradientIndex:    _gradientIndex = property.value.iValue
            case .lineDuration:     _lineDuration = property.value.iValue
            case .panadapterId:     _panadapterId = property.value.streamId ?? 0
            case .available, .band, .bandwidth, .bandZoomEnabled, .capacity, .center, .daxIq, .daxIqChannel,
                 .daxIqRate, .loopA, .loopB, .rfGain, .rxAnt, .segmentZoomEnabled, .wide, .xPixels, .xvtr:  break   // ignored here
            }
        }
        // is the waterfall initialized?
        if storage.markInitialized(\.initialized, when: { $0.panadapterId != 0 }) {

            // notify all observers
            _log("Waterfall, added: id = \(id.hex), handle = \(_clientHandle.hex)", .debug, #function, #file, #line)
            NC.post(.waterfallHasBeenAdded, object: self as Any?)
        }
    }

    // ----------------------------------------------------------------------------
    // MARK: - Stream methods

    /// Process the Waterfall Vita struct
    ///
    ///   VitaProcessor protocol method, executes on the streamQ
    ///      The payload of the incoming Vita struct is converted to a WaterfallFrame and
    ///      passed to the Waterfall Stream Handler, called by Radio
    ///
    /// - Parameters:
    ///   - vita:       a Vita struct
    func vitaProcessor(_ vita: Vita) {
        if let frame = assembleFrame(vita) {
            delegate?.streamHandler(frame)
        }
    }

    private func assembleFrame(_ vita: Vita) -> WaterfallFrame? {
        receiveLock.lock()
        defer { receiveLock.unlock() }
        // Bins are just beyond the payload
        let byteOffsetToBins = MemoryLayout<PayloadHeader>.size

        vita.payloadData.withUnsafeBytes { ptr in

            // map the payload to the New Payload struct
            let hdr = ptr.bindMemory(to: PayloadHeader.self)

            // byte swap and convert each payload component
            _frames[index].firstBinFreq = CGFloat(CFSwapInt64BigToHost(hdr[0].firstBinFreq)) / 1.048576E6
            _frames[index].binBandwidth = CGFloat(CFSwapInt64BigToHost(hdr[0].binBandwidth)) / 1.048576E6
            _frames[index].lineDuration = Int( CFSwapInt32BigToHost(hdr[0].lineDuration) )
            _frames[index].binsInThisFrame = Int( CFSwapInt16BigToHost(hdr[0].numberOfBins) )
            _frames[index].height = Int( CFSwapInt16BigToHost(hdr[0].height) )
            _frames[index].receivedFrame = Int( CFSwapInt32BigToHost(hdr[0].receivedFrame) )
            _frames[index].autoBlackLevel = CFSwapInt32BigToHost(hdr[0].autoBlackLevel)
            _frames[index].totalBins = Int( CFSwapInt16BigToHost(hdr[0].totalBins) )
            _frames[index].startingBin = Int( CFSwapInt16BigToHost(hdr[0].firstBin) )
        }

        // validate the packet (could be incomplete at startup)
        if _frames[index].totalBins == 0 { return nil }
        if _frames[index].startingBin + _frames[index].binsInThisFrame > _frames[index].totalBins { return nil }

        // initial frame?
        if packetFrame == -1 { packetFrame = _frames[index].receivedFrame }

        switch (packetFrame, _frames[index].receivedFrame) {

        case (let expected, let received) where received < expected:
            // from a previous group, ignore it
            _log("Waterfall delayed frame(s) ignored: expected = \(expected), received = \(received)", .warning, #function, #file, #line)
            return nil

        case (let expected, let received) where received > expected:
            // from a later group, jump forward
            _log("Waterfall missing frame(s) skipped: expected = \(expected), received = \(received)", .warning, #function, #file, #line)
            packetFrame = received
            fallthrough

        default:
            // received == expected
            vita.payloadData.withUnsafeBytes { ptr in
                // Swap the byte ordering of the data & place it in the bins
                for i in 0..<_frames[index].binsInThisFrame {
                    _frames[index].bins[i+_frames[index].startingBin] = CFSwapInt16BigToHost( ptr.load(fromByteOffset: byteOffsetToBins + (2 * i), as: UInt16.self) )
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

    // ----------------------------------------------------------------------------
    // MARK: - Private methods

    /// Send a command to Set a Waterfall property
    ///
    /// - Parameters:
    ///   - token:      the parse token
    ///   - value:      the new value
    ///
    private func waterfallCmd(_ token: Token, _ value: Any) {
        _radio.sendCommand("display panafall set " + "\(id.hex) " + token.rawValue + "=\(value)")
    }

}

/// Class containing Waterfall Stream data
///
///   populated by the Waterfall vitaHandler
public struct WaterfallFrame {
    // ----------------------------------------------------------------------------
    // MARK: - Public properties

    public var firstBinFreq: CGFloat = 0.0  // Frequency of first Bin (Hz)
    public var binBandwidth: CGFloat = 0.0  // Bandwidth of a single bin (Hz)
    public var lineDuration  = 0            // Duration of this line (ms)
    public var binsInThisFrame = 0          // Number of bins
    public var height = 0                   // Height of frame (pixels)
    public var receivedFrame = 0            // Time code
    public var autoBlackLevel: UInt32 = 0   // Auto black level
    public var totalBins = 0                //
    public var startingBin = 0              //
    public var bins = [UInt16]()            // Array of bin values

    // ----------------------------------------------------------------------------
    // MARK: - Initialization

    /// Initialize a WaterfallFrame
    ///
    /// - Parameter frameSize:    max number of Waterfall samples
    ///
    public init(frameSize: Int) {
        // allocate the bins array
        self.bins = [UInt16](repeating: 0, count: frameSize)
    }
}
