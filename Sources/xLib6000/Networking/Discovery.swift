//
//  Discovery.swift
//
//  Created by Douglas Adams on 5/13/15
//  Copyright © 2018 Douglas Adams & Mario Illgen. All rights reserved.
//

import Foundation
import Synchronization

public typealias GuiClientId = String

/// Discovery implementation
///
///      listens for the udp broadcasts announcing the presence of a Flex-6000
///      Radio, reports changes to the list of available radios
///
public final class Discovery: NSObject, Sendable {
    
    // ----------------------------------------------------------------------------
    // MARK: - Static properties
    
    // GCD Queues
    static let udpQ                           = DispatchQueue(label: "Discovery" + ".udpQ")
    
    // ----------------------------------------------------------------------------
    // MARK: - Public properties
    
    private let _discoveryPackets = LockedValue(wrappedValue: [DiscoveryPacket]())
    public var discoveryPackets: [DiscoveryPacket] {
        get { _discoveryPackets.wrappedValue }
        set { _discoveryPackets.wrappedValue = newValue }
        _modify { yield &_discoveryPackets.wrappedValue }
    }

    // ----------------------------------------------------------------------------
    // MARK: - Private properties
    
    // Keep the socket and timer private to their owner. Only the port
    // number crosses the lock boundary.
    private struct Resources {
        let socket: UdpSocket
        let timer: DispatchSourceTimer
    }

    private let resources = Mutex<Resources?>(nil)
    private let paused = Mutex(false)

    var localPort: UInt16? { resources.withLock { $0?.socket.localPort } }

    // ----------------------------------------------------------------------------
    // MARK: - Singleton
    
    private static let sharedStorage = LockedValue(wrappedValue: Discovery())

    public static var sharedInstance: Discovery {
        get { sharedStorage.wrappedValue }
        set { sharedStorage.wrappedValue = newValue }
    }
    
    /// Initialize Discovery
    ///
    /// - Parameters:
    ///   - discoveryPort:        port number
    ///   - checkInterval:        how often to check
    ///   - notSeenInterval:      timeout interval
    ///
    init(discoveryPort: UInt16 = 4992, checkInterval: TimeInterval = 1.0, notSeenInterval: TimeInterval = 10.0) {
        super.init()
        
        resources.withLock { current in
            let socket: UdpSocket
            do {
                socket = try UdpSocket(port: discoveryPort, reusePort: true, queue: Discovery.udpQ) { [weak self] result in
                    guard let self, !self.paused.withLock({ $0 }) else { return }
                    switch result {
                    case .success(let datagram):
                        self.receive(datagram.data)
                    case .failure(let error):
                        LogProxy.sharedInstance.libMessage("Discovery, receive error: \(error.localizedDescription)", .error, #function, #file, #line)
                    }
                }
            } catch {
                LogProxy.sharedInstance.libMessage("Discovery, unable to bind port \(discoveryPort): \(error.localizedDescription)", .error, #function, #file, #line)
                fatalError("Discovery, unable to bind port \(discoveryPort): \(error.localizedDescription)")
            }

            // Serialize expiration with incoming announcements so local updates cannot shift removal indices.
            let timer = DispatchSource.makeTimerSource(queue: Discovery.udpQ)
            timer.schedule(deadline: .now(), repeating: checkInterval, leeway: .milliseconds(250))
            timer.setEventHandler { [weak self] in
                guard let self, !self.paused.withLock({ $0 }) else { return }
                let removed = self.removePackets {
                    !$0.isWan && abs($0.lastSeen.timeIntervalSinceNow) > notSeenInterval
                }
                if !removed.isEmpty { self.updateDiscoveredRadios() }
            }
            timer.activate()
            current = Resources(socket: socket, timer: timer)
        }
    }
    
    deinit {
        resources.withLock {
            $0?.timer.cancel()
            $0?.socket.close()
        }
    }
    
    // ----------------------------------------------------------------------------
    // MARK: - Public methods
    
    /// Keep the shared port bound, discarding announcements and skipping expiration while paused.
    public func pause() {
        paused.withLock { $0 = true }
    }

    public func resume() {
        paused.withLock { $0 = false }
    }
    
    public func defaultFound(_ defaultString: String?) -> DiscoveryPacket? {
        let components = defaultString!.split(separator: ".")
        if components.count == 2 {
            let isWan = (components[0] == "wan")
            return discoveryPackets.first(where: { $0.serialNumber == components[1] && $0.isWan == isWan} )
        }
        return nil
    }
    /// force a Notification containing a list of current radios
    ///
    public func updateDiscoveredRadios() {
        
        // send the current list of radios to all observers
        NC.post(.discoveredRadios, object: self.discoveryPackets as Any?)
    }
    /// Remove all SmartLink redios
    ///
    public func removeSmartLinkRadios() {
        _ = removePackets { $0.isWan }
        updateDiscoveredRadios()
    }

    private func removePackets(where shouldRemove: (DiscoveryPacket) -> Bool) -> [DiscoveryPacket] {
        var removed: [DiscoveryPacket] = []
        _discoveryPackets.modify { packets in
            packets.removeAll { packet in
                guard shouldRemove(packet) else { return false }
                removed.append(packet)
                return true
            }
        }
        for packet in removed {
            LogProxy.sharedInstance.libMessage("Discovery, radio removed: \(packet.nickname) v\(packet.firmwareVersion) \(packet.connectionString)", .info, #function, #file, #line)
        }
        return removed
    }

    // ----------------------------------------------------------------------------
    // MARK: - Private methods
    
    /// Parse the csv fields in a Discovery packet
    /// - Parameter packet:       the packet to parse
    ///
    func parseGuiClients( _ packet: DiscoveryPacket) -> [GuiClient] {
        var guiClients = [GuiClient]()
        
        guard packet.guiClientPrograms != "" && packet.guiClientStations != "" && packet.guiClientHandles != "" else { return guiClients }
        
        let programs  = packet.guiClientPrograms.components(separatedBy: ",")
        let stations  = packet.guiClientStations.components(separatedBy: ",")
        let handles   = packet.guiClientHandles.components(separatedBy: ",")
        //    let hosts     = currentPacket.guiClientHosts.components(separatedBy: ",")
        //    let ips       = currentPacket.guiClientIps.components(separatedBy: ",")
        
        guard programs.count == handles.count && stations.count == handles.count else { return guiClients }
        
        for i in 0..<handles.count {
            // valid handle and non-blank station
            if let handle = handles[i].handle, stations[i] != "", programs[i] != "" {
                
                guiClients.append( GuiClient(handle: handle,
                                             station: stations[i],
                                             program: programs[i]))
            }
        }
        return guiClients
    }
    
    // MARK: - UDP reception

    private func receive(_ data: Data) {
        // VITA encoded Discovery packet?
        guard let vita = Vita.decodeFrom(data: data) else { return }
        
        // parse vita to obtain a DiscoveryPacket
        if var packet = Vita.parseDiscovery(vita) {
            // populate the packet's guiClients
            packet.guiClients = parseGuiClients(packet)
            
            processPacket(packet)
        }
    }
    
    func processPacket(_ newPacket: DiscoveryPacket) {
        var added = [GuiClient]()
        var removed = [GuiClient]()
        let isNew = _discoveryPackets.modify { packets in
            guard let index = packets.firstIndex(of: newPacket) else {
                packets.append(newPacket)
                added = newPacket.guiClients
                return true
            }
            packets[index].lastSeen = Date()
            packets[index].guiClientStations = newPacket.guiClientStations
            packets[index].guiClientPrograms = newPacket.guiClientPrograms
            packets[index].guiClientHandles = newPacket.guiClientHandles
            packets[index].status = newPacket.status
            packets[index].licenseIsUnknown = newPacket.licenseIsUnknown
            packets[index].externalPortLink = newPacket.externalPortLink
            packets[index].isSystemModel = newPacket.isSystemModel
            packets[index].turfRegion = newPacket.turfRegion
            packets[index].minSoftwareVersion = newPacket.minSoftwareVersion

            // Keep client metadata learned from TCP for handles still present.
            var clients = packets[index].guiClients
            for client in newPacket.guiClients where !clients.contains(where: { $0.handle == client.handle }) {
                clients.append(client)
                added.append(client)
            }
            clients.removeAll { client in
                guard !newPacket.guiClients.contains(where: { $0.handle == client.handle }) else { return false }
                removed.append(client)
                return true
            }
            packets[index].guiClients = clients
            return false
        }

        for client in added {
            LogProxy.sharedInstance.libMessage("Discovery, guiClient added: \(client.handle.hex), \(client.station), \(newPacket.connectionString)", .info, #function, #file, #line)
            NC.post(.guiClientHasBeenAdded, object: client)
        }
        for client in removed.reversed() {
            LogProxy.sharedInstance.libMessage("Discovery, guiClient removed: \(client.handle.hex), \(client.station), \(newPacket.connectionString)", .info, #function, #file, #line)
            NC.post(.guiClientHasBeenRemoved, object: client)
        }
        if isNew {
            LogProxy.sharedInstance.libMessage("Discovery, radio added: \(newPacket.nickname) v\(newPacket.firmwareVersion) \(newPacket.connectionString)", .info, #function, #file, #line)
            updateDiscoveredRadios()
        }
    }

    func updateClient(_ client: GuiClient, in packet: DiscoveryPacket) -> (client: GuiClient, added: Bool)? {
        _discoveryPackets.modify { packets in
            guard let index = packets.firstIndex(of: packet) else { return nil }
            guard let position = packets[index].guiClients.firstIndex(where: { $0.handle == client.handle }) else {
                packets[index].guiClients.append(client)
                return (client, true)
            }
            var existing = packets[index].guiClients[position]
            if let id = client.clientId, !id.isEmpty { existing.clientId = id }
            if !client.program.isEmpty { existing.program = client.program }
            if !client.station.isEmpty { existing.station = client.station }
            existing.isLocalPtt = client.isLocalPtt
            packets[index].guiClients[position] = existing
            return (existing, false)
        }
    }
}

/// DiscoveryPacket value type
///
///     Equatable by serial number & isWan
///
public struct DiscoveryPacket: Equatable, Hashable, Sendable {
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(serialNumber)
        hasher.combine(isWan)
    }
    
    // ----------------------------------------------------------------------------
    // MARK: - Public properties
    
    public var lastSeen = Date()
    public var availableClients = 0
    public var availablePanadapters = 0
    public var availableSlices = 0
    public var callsign = ""
    public var discoveryVersion = ""
    public var firmwareVersion = ""
    public var fpcMac = ""
    public var guiClients = [GuiClient]()
    public var guiClientHandles = ""
    public var guiClientPrograms = ""
    public var guiClientStations = ""
    public var guiClientHosts = ""
    public var guiClientIps = ""
    public var inUseHost = ""
    public var inUseIp = ""
    public var licensedClients = 0
    public var externalPortLink = 0
    public var isSystemModel = false
    public var turfRegion = ""
    public var minSoftwareVersion = ""
    public var licenseIsUnknown = false
    public var maxLicensedVersion = ""
    public var maxPanadapters = 0
    public var maxSlices = 0
    public var model = ""
    public var nickname = ""
    public var port = -1
    public var publicIp = ""
    public var publicTlsPort = -1
    public var publicUdpPort = -1
    public var publicUpnpTlsPort = -1
    public var publicUpnpUdpPort = -1
    public var radioLicenseId = ""
    public var requiresAdditionalLicense = false
    public var serialNumber = ""
    public var status = ""
    public var upnpSupported = false
    public var wanConnected = false
    public var isPortForwardOn = false
    public var isWan = false
    public var localInterfaceIP = ""
    public var lowBandwidthConnect = false
    public var negotiatedHolePunchPort = -1
    public var requiresHolePunch = false
    public var wanHandle = ""

    public var description : String {
        return """
    Radio Serial:\t\t\(serialNumber)
    Licensed Version:\t\(maxLicensedVersion)
    Radio ID:\t\t\t\(radioLicenseId)
    Radio IP:\t\t\t\(publicIp)
    Radio Firmware:\t\t\(firmwareVersion)
    
    Handles:\t\(guiClientHandles)
    Hosts:\t\(guiClientHosts)
    Ips:\t\t\(guiClientIps)
    Programs:\t\(guiClientPrograms)
    Stations:\t\(guiClientStations)
    """
    }
    
    public var connectionString : String { "\(isWan ? "wan" : "local").\(serialNumber)" }
    
    public static func ==(lhs: DiscoveryPacket, rhs: DiscoveryPacket) -> Bool {
        // same serial number
        return lhs.serialNumber == rhs.serialNumber && lhs.isWan == rhs.isWan
    }
}
