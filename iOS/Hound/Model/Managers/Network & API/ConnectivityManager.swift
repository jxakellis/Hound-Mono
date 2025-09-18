//
//  ConnectivityManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/17/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
import Network

@objc enum ConnectivityStatus: Int {
    case notDetermined
    case connected
    case notConnected
}

protocol ConnectivityPathMonitoring: AnyObject {
    func setPathUpdateHandler(_ handler: @escaping @Sendable (NWPath) -> Void)
    func start(queue: DispatchQueue)
}

final class ConnectivityPathMonitor: ConnectivityPathMonitoring {
    private let monitor: NWPathMonitor
    
    init(monitor: NWPathMonitor = NWPathMonitor()) {
        self.monitor = monitor
    }
    
    func setPathUpdateHandler(_ handler: @escaping @Sendable (NWPath) -> Void) {
        monitor.pathUpdateHandler = handler
    }
    
    func start(queue: DispatchQueue) {
        monitor.start(queue: queue)
    }
}

protocol ConnectivityStatusObservation: AnyObject {
    func invalidate()
}

private final class ConnectivityStatusObservationWrapper: ConnectivityStatusObservation {
    private var observation: NSKeyValueObservation?
    
    init(observation: NSKeyValueObservation) {
        self.observation = observation
    }
    
    func invalidate() {
        observation?.invalidate()
        observation = nil
    }
}

protocol ConnectivityManaging: AnyObject {
    var connectivityStatus: ConnectivityStatus { get }
    func observeConnectivityStatus(_ handler: @escaping () -> Void) -> ConnectivityStatusObservation
}

struct ConnectivityManagerDependencies {
    let pathMonitor: ConnectivityPathMonitoring
    let monitorQueue: DispatchQueue
}

extension ConnectivityManagerDependencies {
    static let live = ConnectivityManagerDependencies(
        pathMonitor: ConnectivityPathMonitor(),
        monitorQueue: DispatchQueue(label: ConnectivityManager.Constant.monitorQueueLabel, qos: .userInitiated)
    )
}

final class ConnectivityManager: NSObject, HoundManagerProtocol {
    
    enum Constant {
        static let monitorQueueLabel = "com.hound.network-manager.monitor"
    }
    
    // MARK: - HoundManagerProtocol
    
    func initialize() {}
    
    @objc static let shared = ConnectivityManager()
    
    private let pathMonitor: ConnectivityPathMonitoring
    private let monitorQueue: DispatchQueue
    
    @objc private(set) dynamic var connectivityStatus: ConnectivityStatus = .notDetermined
    
    private override init() {
        let dependencies = ConnectivityManagerDependencies.live
        pathMonitor = dependencies.pathMonitor
        monitorQueue = dependencies.monitorQueue
        super.init()
        setUpMonitor()
    }
    
    init(dependencies: ConnectivityManagerDependencies) {
        pathMonitor = dependencies.pathMonitor
        monitorQueue = dependencies.monitorQueue
        super.init()
        setUpMonitor()
    }
    
    private func setUpMonitor() {
        pathMonitor.setPathUpdateHandler { [weak self] path in
            self?.handlePathStatus(path.status)
        }
        pathMonitor.start(queue: monitorQueue)
    }
    
    private func handlePathStatus(_ status: NWPath.Status) {
        let newStatus: ConnectivityStatus
        switch status {
        case .satisfied:
            newStatus = .connected
        case .unsatisfied, .requiresConnection:
            newStatus = .notConnected
        @unknown default:
            newStatus = .notConnected
        }
        connectivityStatus = newStatus
    }
}
