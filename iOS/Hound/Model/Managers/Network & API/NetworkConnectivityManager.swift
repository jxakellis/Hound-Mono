//
//  NetworkConnectivityManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/9/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation
import Network

final class NetworkConnectivityManager: NSObject, HoundManagerProtocol {

    enum Constant {
        static let monitorQueueLabel = "com.hound.network-manager.monitor"
    }

    // MARK: - HoundManagerProtocol

    func initialize() {}

    @objc static let shared = NetworkConnectivityManager()

    private let monitorQueue = DispatchQueue(label: Constant.monitorQueueLabel, qos: .userInitiated)
    private let monitor: NWPathMonitor

    @objc private(set) dynamic var isConnected: Bool = false
    /// True once NWPathMonitor has provided at least one status update
    @objc private(set) dynamic var hasDeterminedConnectivity: Bool = false

    override private init() {
        monitor = NWPathMonitor()
        super.init()
        isConnected = monitor.currentPath.status == .satisfied
        monitor.pathUpdateHandler = { [unowned self] path in
            // NetworkConnectivityManager is a long-lived singleton; capture unowned to avoid retain cycle
            hasDeterminedConnectivity = true
            isConnected = path.status == .satisfied
        }
        monitor.start(queue: monitorQueue)
    }
}
