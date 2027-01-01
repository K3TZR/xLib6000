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
        private let output: AVAudioPCMBuffer?
        private var converter: AVAudioConverter?
        private let packet: AVAudioCompressedBuffer?
        private let makeConverter: (AVAudioFormat, AVAudioFormat) -> AVAudioConverter?
        private let log = Logger(subsystem: "xLib6000", category: "Opus")

        init(_ description: AudioStreamBasicDescription, _ ring: RingBuffer,
             makeConverter: @escaping (AVAudioFormat, AVAudioFormat) -> AVAudioConverter? = {
                 AVAudioConverter(from: $0, to: $1)
             }) {
            self.ring = ring
            self.makeConverter = makeConverter
            var description = description
            var opus = AudioStreamBasicDescription()
            opus.mFormatID = kAudioFormatOpus
            opus.mSampleRate = RxAudioOutput.sampleRate
            opus.mChannelsPerFrame = UInt32(RxAudioOutput.channelCount)
            opus.mFramesPerPacket = UInt32(RxAudioOutput.frameCountOpus)
            output = AVAudioFormat(streamDescription: &description).flatMap {
                AVAudioPCMBuffer(pcmFormat: $0, frameCapacity: opus.mFramesPerPacket)
            }
            packet = AVAudioFormat(streamDescription: &opus).map {
                AVAudioCompressedBuffer(format: $0, packetCapacity: 1, maximumPacketSize: 1275)
            }
            reset()
        }

        func reset() {
            if let converter {
                converter.reset()
            } else if let packet, let output {
                // Retry on playback restart, never on every incoming packet.
                converter = makeConverter(packet.format, output.format)
                if converter == nil {
                    log.error("Opus decoder unavailable. Substituting silence for compressed audio.")
                }
            } else {
                log.error("Unable to configure Opus audio buffers")
            }
        }

        func process(_ payload: [UInt8]) {
            guard let output else { return }
            guard payload.count <= 1275 else {
                log.error("Invalid Opus packet size")
                return
            }
            // Keep the playback timeline intact for erasures and unavailable codecs.
            guard !payload.isEmpty, let converter, let packet else {
                output.frameLength = output.frameCapacity
                for buffer in UnsafeMutableAudioBufferListPointer(output.mutableAudioBufferList) {
                    if let data = buffer.mData { memset(data, 0, Int(buffer.mDataByteSize)) }
                }
                ring.enque(output.mutableAudioBufferList, output.frameLength)
                return
            }
            guard payload.count <= packet.byteCapacity, let descriptions = packet.packetDescriptions else {
                log.error("Insufficient Opus packet capacity or missing packet description")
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
