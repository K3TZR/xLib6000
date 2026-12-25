//
//  NetCwStream.swift
//  xLib6000
//
//  Created by Mario Illgen on 02.03.20.
//

import Foundation

public typealias NetCwId = StreamId

/// NetCwStream Class implementation
///
///      creates an NetCwStream instance to be used by a Client to transmit KEY and PTT
///      data to the Radio (originally used for the Maestro)
///
public final class NetCwStream : NSObject {

  // ----------------------------------------------------------------------------
  // MARK: - Public properties
  
  @objc dynamic public private(set) var id: NetCwId {
    get { storage[\.id] }
    set { storage.update(self, \.id, \.id, newValue) }
  }

  @objc dynamic public private(set) var isActive: Bool {
    get { storage[\.isActive] }
    set { storage.update(self, \.isActive, \.isActive, newValue) }
  }

  @objc dynamic public var txCount: Int {
    get { storage[\.txCount] }
    set { storage.update(self, \.txCount, \.txCount, newValue) }
  }

  public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
    switch key {
    case "id", "isActive", "txCount": return false
    default: return super.automaticallyNotifiesObservers(forKey: key)
    }
  }

  private struct Storage {
    var id: NetCwId = 0
    var isActive = false
    var txCount = 0
    var txIndex = -1
    var sequence = 0
  }

  private let storage = ModelStorage(Storage())
  private let _log              = LogProxy.sharedInstance.libMessage
  private let retryQueue          = DispatchQueue(label: Api.kName + ".NetCw.retry", attributes: [.concurrent])
  private let _radio            : Radio
  private func nextIndex() -> Int {
    storage.modify {
      $0.txIndex += 1
      return $0.txIndex
    }
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Initialization
  
  /// Initialize NetCwStream
  ///
  /// - Parameters:
  ///   - radio:        the Radio instance
  ///
  public init(radio: Radio) {
    _radio = radio
    super.init()
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Instance methods
  
  /// Remove a NetCwStream
  ///
  /// - Parameters:
  ///   - callback:           ReplyHandler (optional)
  ///
  public func remove(callback: ReplyHandler? = nil) -> Void {
    _radio.sendCommand("stream remove " + id.hex, replyTo: callback)
    
    // notify all observers
    NC.post(.netCwStreamWillBeRemoved, object: self as Any?)
    
    // NOTE: NetCwStream remove does not receive any Status message to confirm removal

    _log("NetCwStream, removed: id = \(id.hex)", .debug, #function, #file, #line)

    // change its status
    let previousId = storage.withWriter {
      let previousId = id
      isActive = false
      id = 0
      return previousId
    }

    NC.post(.netCwStreamHasBeenRemoved, object: previousId as Any?)
  }
  /// Send the Cw Key command
  /// - Parameters:
  ///   - state:            key state
  ///   - timestamp:        time
  ///   - guiClientHandle:  clientHandle
  ///
  func cwKey(state: Bool, timestamp: String, guiClientHandle: Handle) -> Void {
    let cmd = "cw key " + state.as1or0 + " time=0x" + timestamp + " index=\(nextIndex()) client_handle=" + guiClientHandle.hex
    
    sendVitaCommand(cmd)
    
    retryQueue.async {
      // brute force (as in FlexLib): send UDP VITA command again 3 times every 5 ms
      usleep(5_000)
      self.sendVitaCommand(cmd)
      usleep(5_000)
      self.sendVitaCommand(cmd)
      usleep(5_000)
      self.sendVitaCommand(cmd)
    }
    // send command via TCP also
    _radio.sendCommand(cmd)
  }
  /// <#Description#>Send the Cw PTT command
  /// - Parameters:
  ///   - state:            key state
  ///   - timestamp:        time
  ///   - guiClientHandle:  clientHandle
  ///
  func cwPTT(state: Bool, timestamp: String, guiClientHandle: Handle) -> Void {
    let cmd = "cw ptt " + state.as1or0 + " time=" + timestamp + " index=\(nextIndex()) client_handle=" + guiClientHandle.hex
      
    sendVitaCommand(cmd)
    
    retryQueue.async {
      // brute force (as in FlexLib): send UDP VITA command again 3 times every 5 ms
      usleep(5_000)
      self.sendVitaCommand(cmd)
      usleep(5_000)
      self.sendVitaCommand(cmd)
      usleep(5_000)
      self.sendVitaCommand(cmd)
    }
    // send command via TCP also
    _radio.sendCommand(cmd)
  }
  /// Receive the Reply to a "stream create netcw" command
  /// - Parameters:
  ///   - command:        the command sent
  ///   - seqNumber:      its sequence number
  ///   - responseValue:  the reponse value
  ///   - reply:          the reply value
  ///
  func updateStreamId(_ command: String, _ seqNumber: SequenceNumber, _ responseValue: String, _ reply: String) -> Void {    
    guard responseValue == "0" else {
      _log("NetCwStream, Response value != 0 for: \(command)", .error, #function, #file, #line)
      isActive = false
      return
    }
    if let streamId = reply.streamId {
      storage.withWriter {
        id = streamId
        isActive = true
      }
      
      _log("NetCwStream, added: id = \(id.hex)", .debug, #function, #file, #line)

      // notify all observers
      NC.post(.netCwStreamHasBeenAdded, object: self as Any?)

    } else {
      _log("NetCwStream, Error parsing Stream ID (" + reply + ")", .error, #function, #file, #line)
      isActive = false
    }
  }
  
  // ------------------------------------------------------------------------------
  // MARK: - Private methods
  
  
  /// Send a command as a VITA packet
  /// - Parameters:
  ///   - cmd:          the command to send as string
  ///
  private func sendVitaCommand(_ cmd: String) -> Void {
    let payload = Array(cmd.utf8)
    // Retries can overlap fresh commands. Assign sequence numbers in send order.
    storage.withWriter {
      let vita = Vita(type: .netCW, streamId: id)
      vita.payloadData = payload
      vita.payloadSize = payload.count
      vita.packetSize = payload.count + MemoryLayout<VitaHeader>.size
      vita.sequence = storage.modify {
        let sequence = $0.sequence
        $0.sequence = (sequence + 1) % 16
        return sequence
      }
      if let data = Vita.encodeAsData(vita) { _radio.sendVita(data) }
      txCount += payload.count
    }
  }
}
