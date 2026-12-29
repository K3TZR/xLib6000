//
//  RxAudioOutput.swift
//  xLib6000/Audio/RxAudioOutput
//
//  Created by Douglas Adams on 11/29/23.
//  Copyright © 2023 Douglas Adams. All rights reserved.
//

import AVFoundation
import Foundation


//  Both decoders write non-interleaved Float32 samples to the same ring buffer.
//  DATA FLOW (Opus compressed)
//
//  Audio Processor  ->  OpusProcessor ->  Ring Buffer   ->  Output device
//
//                   [UInt8]           [Float]           [Float]        set by hardware
//
//                   opus              pcmFloat32        pcmFloat32
//                   24_000            24_000            24_000
//                   2 channels        2 channels        2 channels

//  DATA FLOW (Non compressed)
//
//  Audio Processor  ->  PcmProcessor  ->  Ring Buffer   ->  -> Output device
//
//                   [Float]           [Float]           [Float]        set by hardware
//
//                   pcmFloat32        pcmFloat32        pcmFloat32
//                   24_000            24_000            24_000
//                   2 channels        2 channels        2 channels
//                   interleaved       non-interleaved   non-interleaved

public actor RxAudioOutput {
    public static let sampleRate: Double = 24_000
    public static let frameCountOpus = 240
    public static let frameCountPcm = 128
    public static let channelCount = 2

    public private(set) var active = false
    public var streamId: UInt32?

    private let engine = AVAudioEngine()
    private let ring: RingBuffer
    private let opus: OpusProcessor.Decoder
    private let pcm: PcmProcessor.Decoder
    private let format: AVAudioFormat
    private var source: AVAudioSourceNode?

    public init(_ streamId: UInt32) {
        self.streamId = streamId
        guard let format = AVAudioFormat(standardFormatWithSampleRate: Self.sampleRate,
                                         channels: AVAudioChannelCount(Self.channelCount)) else {
            preconditionFailure("Invalid receive audio format")
        }
        self.format = format
        let description = format.streamDescription.pointee
        let ring = RingBuffer(description)
        self.ring = ring
        opus = OpusProcessor.Decoder(description, ring)
        pcm = PcmProcessor.Decoder(description, ring)
    }

    // Construct outside actor isolation. The render thread only accesses the ring.
    private static func makeSource(_ ring: RingBuffer) -> AVAudioSourceNode {
        AVAudioSourceNode { _, _, count, buffers in
            ring.deque(buffers, count)
            return noErr
        }
    }

    public func start() throws {
        guard !engine.isRunning else { return }
        active = false
        ring.clear()
        opus.reset()
        if source == nil {
            let node = Self.makeSource(ring)
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            source = node
        }
        try engine.start()
        active = true
    }

    public func stop() {
        active = false
        engine.stop()
        ring.clear()
    }

    // One synchronous decode per actor call, with no suspension between packets.
    // Stream adapters should submit packets sequentially in arrival order.
    public func audioProcessor(_ payloadData: [UInt8], _ isCompressed: Bool = true,
                               reducedBandwidth: Bool = false) {
        guard active else { return }
        if isCompressed {
            opus.process(payloadData)
        } else {
            pcm.process(payloadData, reducedBandwidth: reducedBandwidth)
        }
    }
}
