//
//  OpusProcessor.swift
//  xLib6000/Audio/OpusProcessor
//
//
//  Created by Douglas Adams on 5/16/24.
//

import AVFoundation
import OSLog

public actor OpusProcessor {
    private let decoder: Decoder

    public init(_ format: AudioStreamBasicDescription, _ ring: RingBuffer) {
        decoder = Decoder(format, ring)
    }

    public func process(_ payload: [UInt8]) {
        decoder.process(payload)
    }

    // Owned exclusively by one processor or receive-output actor.
    final class Decoder {
        private let ring: RingBuffer
        private let output: AVAudioPCMBuffer
        private let converter: AVAudioConverter
        private let packet: AVAudioCompressedBuffer
        private let log = Logger(subsystem: "xLib6000", category: "Opus")

        init(_ description: AudioStreamBasicDescription, _ ring: RingBuffer) {
            self.ring = ring
            var description = description
            var opus = AudioStreamBasicDescription()
            opus.mFormatID = kAudioFormatOpus
            opus.mSampleRate = RxAudioOutput.sampleRate
            opus.mChannelsPerFrame = UInt32(RxAudioOutput.channelCount)
            opus.mFramesPerPacket = UInt32(RxAudioOutput.frameCountOpus)
            guard let input = AVAudioFormat(streamDescription: &opus),
                  let format = AVAudioFormat(streamDescription: &description),
                  let output = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: opus.mFramesPerPacket),
                  let converter = AVAudioConverter(from: input, to: format) else {
                preconditionFailure("Invalid Opus decoder configuration")
            }
            self.converter = converter
            self.output = output
            packet = AVAudioCompressedBuffer(format: input, packetCapacity: 1, maximumPacketSize: 1275)
        }

        func reset() {
            converter.reset()
        }

        func process(_ payload: [UInt8]) {
            guard payload.count <= 1275, payload.count <= packet.byteCapacity,
                let descriptions = packet.packetDescriptions
            else {
                log.error("Invalid Opus packet size or missing packet description")
                return
            }
            // A missing radio packet still occupies one 10 ms playback interval.
            if payload.isEmpty {
                output.frameLength = output.frameCapacity
                for buffer in UnsafeMutableAudioBufferListPointer(output.mutableAudioBufferList) {
                    if let data = buffer.mData { memset(data, 0, Int(buffer.mDataByteSize)) }
                }
                ring.enque(output.mutableAudioBufferList, output.frameLength)
                return
            }
            payload.withUnsafeBytes { bytes in
                if let data = bytes.baseAddress { memcpy(packet.data, data, bytes.count) }
            }
            packet.byteLength = UInt32(payload.count)
            packet.packetCount = 1
            descriptions[0] = AudioStreamPacketDescription(mStartOffset: 0, mVariableFramesInPacket: 0,
                                                           mDataByteSize: packet.byteLength)
            output.frameLength = 0
            var error: NSError?
            var supplied = false
            let status = converter.convert(to: output, error: &error) { [packet] _, inputStatus in
                guard !supplied else {
                    inputStatus.pointee = .noDataNow
                    return nil
                }
                supplied = true
                inputStatus.pointee = .haveData
                return packet
            }
            guard error == nil, status == .haveData || status == .inputRanDry else {
                log.error("Opus conversion failed: \(error?.localizedDescription ?? "unexpected converter status")")
                reset()
                return
            }
            if output.frameLength > 0 {
                ring.enque(output.mutableAudioBufferList, output.frameLength)
            }
        }
    }
}
