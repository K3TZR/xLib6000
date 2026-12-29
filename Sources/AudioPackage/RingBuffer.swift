//
//  RingBuffer.swift
//  xLib6000/Audio/RingBuffer
//
//
//  Created by Douglas Adams on 5/16/24.
//

import AVFoundation
import Foundation
import os

import CircularBuffer


// Serialize the two decoder actors. The render callback is the sole consumer.
final public class RingBuffer: @unchecked Sendable {
  // ----------------------------------------------------------------------------
  // MARK: - Initialization
  
  public init(_ asbd: AudioStreamBasicDescription) {
    self.asbd = asbd
    buffer.initialize(to: TPCircularBuffer())
    guard _TPCircularBufferInit(buffer, UInt32(RingBuffer.bufferSize), MemoryLayout<TPCircularBuffer>.stride) else {
      fatalError("Unable to allocate audio ring buffer")
    }
  }

  deinit {
    TPCircularBufferCleanup(buffer)
    buffer.deinitialize(count: 1)
    buffer.deallocate()
  }
  
  // ----------------------------------------------------------------------------
  // MARK: - Private Static properties

  private static let bufferCapacity = 20      // number of AudioBufferLists in the Ring buffer
  private static let bufferOverage = 2_048    // allowance for Ring buffer metadata (in Bytes)
  private static let bufferSize = (RxAudioOutput.frameCountOpus * MemoryLayout<Float>.size * RxAudioOutput.channelCount * bufferCapacity) + bufferOverage

  // ----------------------------------------------------------------------------
  // MARK: - Private properties
  
  private let asbd: AudioStreamBasicDescription
  private let buffer = UnsafeMutablePointer<TPCircularBuffer>.allocate(capacity: 1)
  private let producerLock = OSAllocatedUnfairLock()

  // ----------------------------------------------------------------------------
  // MARK: - Public methods
  
  public func deque(_ audioBufferList: UnsafeMutablePointer<AudioBufferList>, _ frameCount: AVAudioFrameCount ) {
    var frames = frameCount
    var format = asbd
    TPCircularBufferDequeueBufferListFrames(buffer, &frames, audioBufferList, nil, &format)
    // The C reader only writes available frames. Silence the unfilled tail.
    guard frames < frameCount else { return }
    let offset = Int(frames) * Int(asbd.mBytesPerFrame)
    let end = Int(frameCount) * Int(asbd.mBytesPerFrame)
    for channel in UnsafeMutableAudioBufferListPointer(audioBufferList) {
      let limit = min(end, Int(channel.mDataByteSize))
      if let data = channel.mData, limit > offset {
        memset(data.advanced(by: offset), 0, limit - offset)
      }
    }
  }
  
  public func enque(_ audioBufferList: UnsafeMutablePointer<AudioBufferList>, _ frameCount: UInt32) {
    producerLock.lock()
    defer { producerLock.unlock() }
    var format = asbd
    TPCircularBufferCopyAudioBufferList(buffer, audioBufferList, nil, frameCount, &format)
  }
  
  public func clear() {
    TPCircularBufferClear(buffer)
  }
  
  public func availableFrames() -> UInt32 {
    producerLock.lock()
    defer { producerLock.unlock() }
    var format = asbd
    return TPCircularBufferGetAvailableSpace(buffer, &format)
  }
}
