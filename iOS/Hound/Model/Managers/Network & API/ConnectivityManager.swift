//
//  ConnectivityManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/17/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
import Network

enum ConnectivityPathStatus {
    case satisfied
    case unsatisfied
    case requiresConnection
    case unknown
}

extension ConnectivityPathStatus {
    init(status: NWPath.Status) {
        switch status {
        case .satisfied:
            self = .satisfied
        case .unsatisfied:
            self = .unsatisfied
        case .requiresConnection:
            self = .requiresConnection
        @unknown default:
            self = .unknown
        }
    }
}

@objc enum ConnectivityStatus: Int {
    case notDetermined
    case connected
    case notConnected
}

protocol ConnectivityPathMonitoring: AnyObject {
    func setPathUpdateHandler(_ handler: @escaping @Sendable (ConnectivityPathStatus) -> Void)
    func start(queue: DispatchQueue)
}

final class ConnectivityPathMonitor: ConnectivityPathMonitoring {
    private let monitor: NWPathMonitor
    
    init(monitor: NWPathMonitor = NWPathMonitor()) {
        self.monitor = monitor
    }
    
    func setPathUpdateHandler(_ handler: @escaping @Sendable (ConnectivityPathStatus) -> Void) {
        monitor.pathUpdateHandler = { handler(ConnectivityPathStatus(status: $0.status)) }
    }
    
    func start(queue: DispatchQueue) {
        monitor.start(queue: queue)
    }
}

protocol ConnectivityStatusObservation: AnyObject {
    func invalidate()
}

final class ConnectivityStatusObservationWrapper: ConnectivityStatusObservation {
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
        monitorQueue: DispatchQueue(label: ConnectivityManager.LocalConstant.monitorQueueLabel, qos: .userInitiated)
    )
}

final class ConnectivityManager: NSObject, HoundManagerProtocol {
    
    enum LocalConstant {
        static let monitorQueueLabel = "com.hound.network-manager.monitor"
    }
    
    // MARK: - HoundManagerProtocol
    
    func initialize() {
        guard didInitialize == false else {
            HoundLogger.Network.connectivity.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true
    }
    
    @objc static let shared = ConnectivityManager()
    
    private let pathMonitor: ConnectivityPathMonitoring
    private let monitorQueue: DispatchQueue

    private var didInitialize = false
    
    @objc private(set) dynamic var connectivityStatus: ConnectivityStatus = .notDetermined
    
    override private init() {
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
        pathMonitor.setPathUpdateHandler { [weak self] status in
            self?.handlePathStatus(status)
        }
        pathMonitor.start(queue: monitorQueue)
    }

    private func handlePathStatus(_ status: ConnectivityPathStatus) {
        let newStatus: ConnectivityStatus
        switch status {
        case .satisfied:
            newStatus = .connected
        case .unsatisfied, .requiresConnection, .unknown:
            newStatus = .notConnected
        }
        let previousStatus = connectivityStatus
        guard previousStatus != newStatus else {
            return
        }
        connectivityStatus = newStatus
        HoundLogger.Network.connectivity.debug(
            "ConnectivityManager.handlePathStatus: Connectivity changed from \(previousStatus) to \(newStatus)"
        )
    }
}
