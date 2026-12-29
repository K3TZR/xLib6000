//
//  PcmProcessor.swift
//  xLib6000/Audio/PcmProcessor
//
//
//  Created by Douglas Adams on 5/16/24.
//

import AVFoundation
import OSLog

public actor PcmProcessor {
    private let decoder: Decoder

    public init(_ format: AudioStreamBasicDescription, _ ring: RingBuffer) {
        decoder = Decoder(format, ring)
    }

    public func process(_ payload: [UInt8], reducedBandwidth: Bool = false) {
        decoder.process(payload, reducedBandwidth: reducedBandwidth)
    }

    // Owned exclusively by one processor or receive-output actor.
    final class Decoder {
        private let ring: RingBuffer
        private let output: AVAudioPCMBuffer
        init(_ description: AudioStreamBasicDescription, _ ring: RingBuffer) {
            self.ring = ring
            var description = description
            guard let format = AVAudioFormat(streamDescription: &description),
                  let output = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 256) else {
                preconditionFailure("Invalid PCM format")
            }
            self.output = output
        }

        func process(_ payload: [UInt8], reducedBandwidth: Bool) {
            let stride = reducedBandwidth ? 2 : 8
            let frames = payload.count / stride
            guard output.format.channelCount == 2, !output.format.isInterleaved,
                  frames > 0, frames <= output.frameCapacity, payload.count % stride == 0,
                  let channels = output.floatChannelData else { return }
            output.frameLength = AVAudioFrameCount(frames)
            payload.withUnsafeBytes { bytes in
                for index in 0..<frames {
                    let offset = index * stride
                    if reducedBandwidth {
                        let sample = bytes.loadUnaligned(fromByteOffset: offset, as: Int16.self)
                        let value = Float(Int16(bigEndian: sample)) / Float(Int16.max)
                        channels[0][index] = value
                        channels[1][index] = value
                    } else {
                        for channel in 0..<2 {
                            let bits = bytes.loadUnaligned(fromByteOffset: offset + channel * 4, as: UInt32.self)
                            channels[channel][index] = Float(bitPattern: UInt32(bigEndian: bits))
                        }
                    }
                }
            }
            ring.enque(output.mutableAudioBufferList, output.frameLength)
        }
    }
}
