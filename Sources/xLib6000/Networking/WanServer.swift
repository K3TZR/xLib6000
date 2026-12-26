//
//  WanServer.swift
//
//
//  Created by Mario Illgen on 09.02.18.
//  Copyright © 2018 Mario Illgen. All rights reserved.
//

import Foundation
import Synchronization

public typealias IdToken = String

// --------------------------------------------------------------------------------
// MARK: - WanServer Delegate protocol
// --------------------------------------------------------------------------------

public protocol WanServerDelegate : AnyObject {

    /// Received user settings from server
    ///
    func wanSettings(name: String, call: String)

    /// Radio is ready to connect
    ///
    func wanConnectReady(handle: String, serial: String)

    /// Received Wan test results
    ///
    func wanTestResults(_ results: WanTestConnectionResults)
}

// --------------------------------------------------------------------------------
// MARK: - WanServer structures

public struct WanTestConnectionResults: Sendable {

    public var upnpTcpPortWorking         = false
    public var upnpUdpPortWorking         = false
    public var forwardTcpPortWorking      = false
    public var forwardUdpPortWorking      = false
    public var natSupportsHolePunch       = false
    public var radioSerial                = ""

    public func string() -> String {
        return """
    UPnP Ports:
    \tTCP:\t\t\(upnpTcpPortWorking.asPassFail)
    \tUDP:\t\(upnpUdpPortWorking.asPassFail)
    Forwarded Ports:
    \tTCP:\t\t\(forwardTcpPortWorking.asPassFail)
    \tUDP:\t\(forwardUdpPortWorking.asPassFail)
    Hole Punch Supported:\t\(natSupportsHolePunch.asYesNo)
    """
    }
}

///  WanServer Class implementation
///
///      creates a WanServer instance to communicate with the SmartLink server
///      to obtain access to a remote Flexradio
///
public final class WanServer : NSObject, TcpManagerDelegate {

    // ----------------------------------------------------------------------------
    // MARK: - Static properties

    static let socketQ  = DispatchQueue(label: Api.kName + ".WanServer.socketQ")

    // ----------------------------------------------------------------------------
    // MARK: - Public properties

    private let delegateLock = NSLock()
    private weak var weakDelegate: WanServerDelegate?
    public var delegate: WanServerDelegate? {
        get { delegateLock.withLock { weakDelegate } }
        set { delegateLock.withLock { weakDelegate = newValue } }
    }
    @LockedValue public private(set) var smartLinkUserName: String? = nil
    @LockedValue public private(set) var smartLinkUserCall: String? = nil

    @objc dynamic public var isConnected        : Bool    { _isConnected }
    @objc dynamic public var sslClientPublicIp  : String  { _sslClientPublicIp }

    // ----------------------------------------------------------------------------
    // MARK: - Internal properties

    var _isConnected : Bool {
        get { storage[\.isConnected] }
        set { storage.update(self, \.isConnected, \.isConnected, newValue) }
    }
    var _sslClientPublicIp : String {
        get { storage[\.sslClientPublicIp] }
        set { storage.update(self, \.sslClientPublicIp, \.sslClientPublicIp, newValue) }
    }

    // ----------------------------------------------------------------------------
    // MARK: - Private properties

    private struct Storage {
        var isConnected = false
        var sslClientPublicIp = ""
    }

    private let storage = ModelStorage(Storage())

    public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
        switch key {
        case "isConnected", "sslClientPublicIp": return false
        default: return super.automaticallyNotifiesObservers(forKey: key)
        }
    }

    private let _log                  = LogProxy.sharedInstance.libMessage

    private let _api                  = Api.sharedInstance
    private var tcp: TcpManager!
    @LockedValue private var pingTimer: DispatchSourceTimer? = nil
    // A non-nil value reserves the session until its disconnect callback runs.
    private let pingPreference = Mutex<Bool?>(nil)

    private let kHostName             = "smartlink.flexradio.com"
    private let kHostPort             = 443

    private enum Token: String {
        case application
        case radio
        case Received
    }
    private enum ApplicationToken: String {
        case info
        case registrationInvalid        = "registration_invalid"
        case userSettings               = "user_settings"
    }
    private enum ApplicationInfoToken: String {
        case application                                    // dummy
        case info                                           // dummy
        case publicIp                   = "public_ip"
    }
    private enum ApplicationUserSettingsToken: String {
        case application                                    // dummy
        case userSettings               = "user_settings"   // dummy
        case callsign
        case firstName                  = "first_name"
        case lastName                   = "last_name"
    }
    private enum RadioToken: String {
        case connectReady               = "connect_ready"
        case list
        case testConnection             = "test_connection"
    }
    private enum RadioConnectReadyToken: String {
        case radio                                          // dummy
        case connectReady               = "connect_ready"   // dummy
        case handle
        case serial
    }
    private enum RadioTestConnectionResultsToken: String {
        case radio                                          // dummy
        case testConnection             = "test_connection" // dummy
        case forwardTcpPortWorking      = "forward_tcp_port_working"
        case forwardUdpPortWorking      = "forward_udp_port_working"
        case natSupportsHolePunch       = "nat_supports_hole_punch"
        case radioSerial                = "serial"
        case upnpTcpPortWorking         = "upnp_tcp_port_working"
        case upnpUdpPortWorking         = "upnp_udp_port_working"
    }

    // ------------------------------------------------------------------------------
    // MARK: - Initialization

    public init(delegate: WanServerDelegate, timeout: Double = 5.0) {
        super.init()
        self.delegate = delegate
        tcp = TcpManager(tcpReceiveQ: Self.socketQ,
                         tcpSendQ: DispatchQueue(label: Api.kName + ".WanServer.sendQ"),
                         delegate: self, timeout: timeout)
    }

    deinit {
        pingTimer?.cancel()
    }

    // ----------------------------------------------------------------------------
    // MARK: - Public methods

    /// Initiate a connection to the SmartLink server
    /// - Parameters:
    ///   - appName:        application name
    ///   - platform:       platform
    ///   - idToken:        an ID Token
    ///   - ping:           ping enabled
    /// - Returns:          success / failure
    ///
    public func connect(appName: String, platform: String, idToken: IdToken, ping: Bool = true) -> Bool {
        let registration = "application register name=\(appName) platform=\(platform) token=\(idToken)"
        return pingPreference.withLock { preference in
            guard preference == nil,
                  tcp.connectSmartLink(host: kHostName, port: kHostPort, registration: registration) else {
                return false
            }
            preference = ping
            return true
        }
    }

    public func disconnect() {
        tcp.disconnect()
    }

    /// Initiate a connection to a radio
    /// - Parameters:
    ///   - serialNumber:       the serial number of the Radio
    ///   - holePunchPort:      the negotiated Hole Punch port number
    ///
    public func sendConnectMessage(for serialNumber: String, holePunchPort: Int) {
        // insure that the WanServer is connected to SmartLink
        guard _isConnected else {
            _log("WanServer, NOT connected, unable to send Connect Message", .warning, #function, #file, #line)
            return
        }
        // send a command to SmartLink to request a connection to the specified Radio
        tcp.sendSmartLink("application connect serial=\(serialNumber) hole_punch_port=\(holePunchPort)")
    }

    /// Disconnect a Radio
    /// - Parameter serialNumber:         the serial number of the Radio
    ///
    public func sendDisconnectMessage(for serialNumber: String) {
        // insure that the WanServer is connected to SmartLink
        guard _isConnected else {
            _log("WanServer, NOT connected, unable to send Disconnect Message", .warning, #function, #file, #line)
            return
        }
        // send a command to SmartLink to request disconnection from the specified Radio
        tcp.sendSmartLink("application disconnect_users serial=\(serialNumber)")
    }

    /// Disconnect a single Client
    /// - Parameters:
    ///   - serialNumber:         the serial number of the Radio
    ///   - handle:               the handle of the Client
    ///
    public func sendDisconnectClientMessage(for serialNumber: String, handle: Handle) {
        // insure that the WanServer is connected to SmartLink
        guard _isConnected else {
            _log("WanServer, NOT connected, unable to send Disconnect Message", .warning, #function, #file, #line)
            return
        }
        // send a command to SmartLink to request disconnection from the specified Radio
        tcp.sendSmartLink("application disconnect_users serial=\(serialNumber) handle=\(handle.hex)")
    }

    /// Test connection
    /// - Parameter serialNumber:         the serial number of the Radio
    ///
    public func sendTestConnection(for serialNumber: String) {
        // insure that the WanServer is connected to SmartLink
        guard _isConnected else {
            _log("WanServer, NOT connected, unable to send Test message", .warning, #function, #file, #line)
            return
        }
        _log("WanServer, smartLink test initiated to serial number: \(serialNumber)", .debug, #function, #file, #line)

        // send a command to SmartLink to test the connection for the specified Radio
        tcp.sendSmartLink("application test_connection serial=\(serialNumber)")
    }

    // ------------------------------------------------------------------------------
    // MARK: - Private methods

    /// Parse a received WanServer message
    ///   Called on the SmartLink receive queue after a complete line arrives.
    ///
    /// - Parameter text:         the entire message
    ///
    private func parseMsg(_ text: String) {
        let msg = text.trimmingCharacters(in: .whitespacesAndNewlines)

        let properties = msg.keyValuesArray()
        // Every SmartLink reply needs both a category and a subcommand.
        guard properties.count >= 2 else { return }

        // Check for unknown Message Types
        guard let token = Token(rawValue: properties[0].key)  else {
            // log it and ignore the message
            _log("WanServer, message: \(msg)", .warning, #function, #file, #line)
            return
        }
        // which primary message type?
        switch token {

        case .application:        parseApplication(properties)
        case .radio:              parseRadio(properties, msg: msg)
        case .Received:           break   // ignore message on Test connection
        }
    }

    /// Parse a received "application" message
    /// - Parameter properties:        message KeyValue pairs
    ///
    private func parseApplication(_ properties: KeyValuesArray) {
        // Check for unknown property (ignore 0th property)
        guard let token = ApplicationToken(rawValue: properties[1].key)  else {
            // log it and ignore the message
            _log("WanServer, unknown application token: \(properties[1].key)", .warning, #function, #file, #line)
            return
        }
        switch token {

        case .info:                     parseApplicationInfo(properties)
        case .registrationInvalid:      parseRegistrationInvalid(properties)
        case .userSettings:             parseUserSettings(properties)
        }
    }

    /// Parse a received "radio" message
    /// - Parameter msg:        the message (after the primary type)
    ///
    private func parseRadio(_ properties: KeyValuesArray, msg: String) {
        // Check for unknown Message Types (ignore 0th property)
        guard let token = RadioToken(rawValue: properties[1].key)  else {
            // log it and ignore the message
            _log("WanServer, unknown radio token: \(properties[1].key)", .warning, #function, #file, #line)
            return
        }
        // which secondary message type?
        switch token {

        case .connectReady:       parseRadioConnectReady(properties)
        case .list:               parseRadioList(msg.dropFirst(11))
        case .testConnection:     parseTestConnectionResults(properties)
        }
    }

    /// Parse Application properties
    /// - Parameter properties:         a KeyValuesArray
    ///
    private func parseApplicationInfo(_ properties: KeyValuesArray) {
        // process each key/value pair, <key=value>
        for property in properties {
            // Check for Unknown Keys
            guard let token = ApplicationInfoToken(rawValue: property.key)  else {
                // log it and ignore the Key
                _log("WanServer, unknown info token: \(property.key)", .warning, #function, #file, #line)
                continue
            }
            // Known tokens, in alphabetical order
            switch token {

            case .application:    break       // ignored at this level
            case .info:           break       // ignored at this level
            case .publicIp:       _sslClientPublicIp = property.value
            }
        }
    }

    /// Respond to an Invalid registration
    ///
    /// - Parameter msg:                the message text
    ///
    private func parseRegistrationInvalid(_ properties: KeyValuesArray) {
        _log("WanServer, invalid registration: \(properties.count == 3 ? properties[2].key : "")", .warning, #function, #file, #line)
    }

    /// Parse User properties
    /// - Parameter properties:         a KeyValuesArray
    ///
    private func parseUserSettings(_ properties: KeyValuesArray) {
        var callsign = ""
        var firstName = ""
        var lastName = ""

        // process each key/value pair, <key=value>
        for property in properties {
            // Check for Unknown Keys
            guard let token = ApplicationUserSettingsToken(rawValue: property.key)  else {
                // log it and ignore the Key
                _log("WanServer, unknown settings token: \(property.key)", .warning, #function, #file, #line)
                continue
            }
            // Known tokens, in alphabetical order
            switch token {

            case .application:    break       // ignored at this level
            case .userSettings:   break       // ignored at this level
            case .callsign:       callsign = property.value
            case .firstName:      firstName = property.value
            case .lastName:       lastName = property.value
            }
        }
        delegate?.wanSettings(name: firstName + " " + lastName, call: callsign)
    }

    /// Parse Radio properties
    /// - Parameter properties:         a KeyValuesArray
    ///
    private func parseRadioConnectReady(_ properties: KeyValuesArray) {
        var handle = ""
        var serial = ""

        // process each key/value pair, <key=value>
        for property in properties {
            // Check for Unknown Keys
            guard let token = RadioConnectReadyToken(rawValue: property.key)  else {
                // log it and ignore the Key
                _log("WanServer, unknown connect token: \(property.key)", .warning, #function, #file, #line)
                continue
            }
            // Known tokens, in alphabetical order
            switch token {

            case .radio:          break       // ignored at this level
            case .connectReady:   break       // ignored at this level
            case .handle:         handle = property.value
            case .serial:         serial = property.value
            }
        }

        if handle != "" && serial != "" {
            delegate?.wanConnectReady(handle: handle, serial: serial)
        }
    }

    /// Parse a list of Radios
    /// - Parameter msg:        the list
    ///
    private func parseRadioList(_ msg: String.SubSequence) {
        // several radios are possible
        // separate list into its components
        let radioMessages = msg.components(separatedBy: "|")

        var currentPacketList = [DiscoveryPacket]()

        for message in radioMessages where message != "" {
            // create a minimal DiscoveryPacket with now as "lastSeen"
            var packet = DiscoveryPacket()

            var publicTlsPortToUse = -1
            var publicUdpPortToUse = -1
            var isPortForwardOn = false
            var publicTlsPort = -1
            var publicUdpPort = -1
            var publicUpnpTlsPort = -1
            var publicUpnpUdpPort = -1

            let properties = message.keyValuesArray()

            // process each key/value pair, <key=value>
            for property in properties {
                // Check for Unknown Keys
                guard let token = Vita.DiscoveryToken(rawValue: property.key)  else {
                    // log it and ignore the Key
                    _log("WanServer, unknown radio list token: \(property.key)", .warning, #function, #file, #line)
                    continue
                }

                // Known tokens, in alphabetical order
                switch token {

                case .callsign:                   packet.callsign = property.value
                case .guiClientHandles:           packet.guiClientHandles = property.value
                case .guiClientHosts:             packet.guiClientHosts = property.value
                case .guiClientIps:               packet.guiClientIps = property.value
                case .guiClientPrograms:          packet.guiClientPrograms = property.value
                case .guiClientStations:          packet.guiClientStations = property.value
                case .inUseIpSMARTLINK:           packet.inUseIp = property.value
                case .inUseHostSMARTLINK:         packet.inUseHost = property.value
                case .lastSeen:
                    let dateFormatter = DateFormatter()
                    dateFormatter.locale = Locale(identifier: "en_US_POSIX")
                    let timestamp = property.value.uppercased()
                    let hasMeridiem = timestamp.hasSuffix("_AM") || timestamp.hasSuffix("_PM")
                    dateFormatter.dateFormat = hasMeridiem ? "M/d/yyyy_h:mm:ss_a" : "M/d/yyyy_H:mm:ss"

                    guard let date = dateFormatter.date(from: timestamp) else {
                        _log("WanServer, LastSeen date mismatched format: \(property.value)", .error, #function, #file, #line)
                        break
                    }
                    // use date constant here
                    packet.lastSeen = date
                case .externalPortLink:           packet.externalPortLink = property.value.iValue
                case .isSystemModel:              packet.isSystemModel = property.value.bValue
                case .turfRegion:                 packet.turfRegion = property.value
                case .minSoftwareVersion:         packet.minSoftwareVersion = property.value
                case .licenseIsUnknown:           packet.licenseIsUnknown = property.value.bValue
                case .maxLicensedVersion:         packet.maxLicensedVersion = property.value
                case .model:                      packet.model = property.value
                case .nicknameSMARTLINK:          packet.nickname = property.value
                case .publicIpSMARTLINK:          packet.publicIp = property.value
                case .publicTlsPort:              publicTlsPort = property.value.iValue
                case .publicUdpPort:              publicUdpPort = property.value.iValue
                case .publicUpnpTlsPort:          publicUpnpTlsPort = property.value.iValue
                case .publicUpnpUdpPort:          publicUpnpUdpPort = property.value.iValue
                case .requiresAdditionalLicense:  packet.requiresAdditionalLicense = property.value.bValue
                case .radioLicenseId:             packet.radioLicenseId = property.value
                case .serialNumber:               packet.serialNumber = property.value
                case .status:                     packet.status = property.value
                case .upnpSupported:              packet.upnpSupported = property.value.bValue
                case .firmwareVersion:            packet.firmwareVersion = property.value

                // present to suppress log warning, should never occur
                case .discoveryVersion, .fpcMac, .publicIpLOCAL:          break
                case .inUseHostLOCAL,.inUseIpLOCAL, .nicknameLOCAL:       break
                case .licensedClients, .availableClients:                 break
                case .maxPanadapters, .availablePanadapters:              break
                case .maxSlices, .availableSlices, .port, .wanConnected:  break
                }
            }
            // now continue to fill the radio parameters
            // favor using the manually defined forwarded ports if they are defined
            if (publicTlsPort != -1 && publicUdpPort != -1) {
                publicTlsPortToUse = publicTlsPort
                publicUdpPortToUse = publicUdpPort
                isPortForwardOn = true;
            } else if (packet.upnpSupported) {
                publicTlsPortToUse = publicUpnpTlsPort
                publicUdpPortToUse = publicUpnpUdpPort
                isPortForwardOn = false
            }

            if ( !packet.upnpSupported && !isPortForwardOn ) {
                /* This will require extra negotiation that chooses
                 * a port for both sides to try
                 */
                //TODO: We also need to check the NAT for preserve_ports coming from radio here
                // if the NAT DOES NOT preserve ports then we can't do hole punch
                packet.requiresHolePunch = true
            }
            packet.publicTlsPort = publicTlsPortToUse
            packet.publicUdpPort = publicUdpPortToUse
            packet.isPortForwardOn = isPortForwardOn
            packet.localInterfaceIP = tcp.interfaceIpAddress
            currentPacketList.append(packet)
        }
        _log("WanServer, Radio List received", .debug, #function, #file, #line)

        for (i, _) in currentPacketList.enumerated() {
            currentPacketList[i].isWan = true
            // populate it's guiClients
            currentPacketList[i].guiClients = Discovery.sharedInstance.parseGuiClients(currentPacketList[i])
            // pass it to Discovery
            Discovery.sharedInstance.processPacket(currentPacketList[i])
        }
    }

    /// Parse a Test Connection result
    /// - Parameter properties:         a KeyValuesArray
    ///
    private func parseTestConnectionResults(_ properties: KeyValuesArray) {
        var results = WanTestConnectionResults()

        // process each key/value pair, <key=value>
        for property in properties {
            // Check for Unknown Keys
            guard let token = RadioTestConnectionResultsToken(rawValue: property.key)  else {
                // log it and ignore the Key
                _log("WanServer, unknown testConnection token: \(property.key)", .warning, #function, #file, #line)
                continue
            }

            // Known tokens, in alphabetical order
            switch token {

            case .radio:                      break   // ignored at this level
            case .testConnection:             break   // ignored at this level
            case .forwardTcpPortWorking:      results.forwardTcpPortWorking = property.value.tValue
            case .forwardUdpPortWorking:      results.forwardUdpPortWorking = property.value.tValue
            case .natSupportsHolePunch:       results.natSupportsHolePunch = property.value.tValue
            case .radioSerial:                results.radioSerial = property.value
            case .upnpTcpPortWorking:         results.upnpTcpPortWorking = property.value.tValue
            case .upnpUdpPortWorking:         results.upnpUdpPortWorking = property.value.tValue
            }
        }
        _log("WanServer, smartlink test results received", .debug, #function, #file, #line)
        delegate?.wanTestResults(results)
    }

    // MARK: - TcpManagerDelegate

    func didConnect(host: String, port: UInt16) {
        // The transport has completed TLS and queued registration before this callback.
        if pingPreference.withLock({ $0 == true }) {
            let timer = DispatchSource.makeTimerSource(queue: Self.socketQ)
            timer.schedule(deadline: .now() + .seconds(5), repeating: .seconds(10), leeway: .milliseconds(100))
            timer.setEventHandler { [weak self] in self?.tcp.sendSmartLink("ping from client") }
            pingTimer = timer
            timer.activate()
        }
        _isConnected = true
        NC.post(.smartLinkLogon, object: nil)
        tcp.readNext()
    }

    func didReceive(_ text: String) {
        parseMsg(text)
    }

    func didSend(_ text: String) {}

    func didDisconnect(reason: String) {
        pingTimer?.cancel()
        pingTimer = nil
        pingPreference.withLock { $0 = nil }
        _isConnected = false
        _log("WanServer, disconnected: \(reason)", .debug, #function, #file, #line)
    }

}
