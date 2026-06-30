//
//  ReachabilityManager.swift
//  ReelSaver
//
//  Created by Asif Newaz on 18.06.25.
//
import Foundation
import Network

enum RSNetworkStatus {
    case connected
    case disconnected
    case unknown
}


enum RSConnectionType {
    case wifi
    case cellular
    case ethernet
    case other
    case unknown
}


// MARK: - Reachability Manager
class ReachabilityManager {
    
    // MARK: - Properties
    static let shared = ReachabilityManager()
    
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "ReachabilityManager")
    
    private(set) var currentStatus: RSNetworkStatus = .unknown
    private(set) var connectionType: RSConnectionType = .unknown
    
    // MARK: - Computed Properties
    var isConnected: Bool {
        return currentStatus == .connected
    }
    
    var isDisconnected: Bool {
        return currentStatus == .disconnected
    }
    
    var isWiFiConnected: Bool {
        return isConnected && connectionType == .wifi
    }
    
    var isCellularConnected: Bool {
        return isConnected && connectionType == .cellular
    }
    
    // MARK: - Initialization
    private init() {
        setupMonitor()
    }
    
    deinit {
        stopMonitoring()
    }
    
    // MARK: - Public Methods
    
    /// Checks if network is currently available (from cached status)
    /// - Returns: true if connected, false if disconnected or unknown
    /// - Note: This returns cached status. Use checkNetworkAvailability() for immediate check
    func isNetworkAvailable() -> Bool {
        return currentStatus == .connected
    }
    
    /// Immediately checks network availability without relying on cached status
    /// - Returns: true if network is available, false otherwise
    func checkNetworkAvailability() -> Bool {
        let semaphore = DispatchSemaphore(value: 0)
        var isAvailable = false
        
        let monitor = NWPathMonitor()
        let queue = DispatchQueue(label: "NetworkCheck")
        
        monitor.pathUpdateHandler = { path in
            isAvailable = path.status == .satisfied
            semaphore.signal()
        }
        
        monitor.start(queue: queue)
        
        // Wait for result with timeout
        let result = semaphore.wait(timeout: .now() + 0.1)
        monitor.cancel()
        
        // Return false if timeout occurred
        return result == .success ? isAvailable : false
    }
    
    /// Checks if connected via Wi-Fi
    /// - Returns: true if connected via Wi-Fi, false otherwise
    func isWiFiAvailable() -> Bool {
        return currentStatus == .connected && connectionType == .wifi
    }
    
    /// Checks if connected via Cellular
    /// - Returns: true if connected via Cellular, false otherwise
    func isCellularAvailable() -> Bool {
        return currentStatus == .connected && connectionType == .cellular
    }
    
    /// Gets current connection type as string
    /// - Returns: String representation of connection type
    func getConnectionType() -> String {
        return connectionTypeString(connectionType)
    }
    
    func startMonitoring() {
        monitor.start(queue: queue)
    }
    
    func stopMonitoring() {
        monitor.cancel()
    }
    
    // MARK: - Private Methods
    private func setupMonitor() {
        monitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.updateNetworkStatus(path: path)
            }
        }
    }
    
    private func updateNetworkStatus(path: NWPath) {
        // Determine network status
        let newStatus: RSNetworkStatus = path.status == .satisfied ? .connected : .disconnected
        
        // Determine connection type
        let newConnectionType = determineConnectionType(path: path)
        
        // Update properties
        let statusChanged = currentStatus != newStatus
        let connectionTypeChanged = connectionType != newConnectionType
        
        currentStatus = newStatus
        connectionType = newConnectionType
        
        // Log status for debugging (optional)
        if statusChanged || connectionTypeChanged {
            logNetworkStatus()
        }
    }
    
    private func determineConnectionType(path: NWPath) -> RSConnectionType {
        if path.usesInterfaceType(.wifi) {
            return .wifi
        } else if path.usesInterfaceType(.cellular) {
            return .cellular
        } else if path.usesInterfaceType(.wiredEthernet) {
            return .ethernet
        } else if path.usesInterfaceType(.other) {
            return .other
        } else {
            return .unknown
        }
    }
    
    private func logNetworkStatus() {
        let statusString = currentStatus == .connected ? "Connected" : "Disconnected"
        let connectionString = connectionTypeString(connectionType)
        print("🌐 Network Status: \(statusString) via \(connectionString)")
    }
    
    private func connectionTypeString(_ type: RSConnectionType) -> String {
        switch type {
        case .wifi:
            return "Wi-Fi"
        case .cellular:
            return "Cellular"
        case .ethernet:
            return "Ethernet"
        case .other:
            return "Other"
        case .unknown:
            return "Unknown"
        }
    }
}

