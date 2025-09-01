//
//  NetworkManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/9/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation
import Network

final class NetworkManager: NSObject {
    @objc static let shared = NetworkManager()

    private let queue = DispatchQueue.global()
    private let monitor: NWPathMonitor

    @objc private(set) dynamic var isConnected: Bool = false
    /// True once NWPathMonitor has provided at least one status update
    @objc private(set) dynamic var hasDeterminedConnectivity: Bool = false

    override private init() {
        monitor = NWPathMonitor()
        super.init()
        isConnected = monitor.currentPath.status == .satisfied
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self = self else { return }
            self.hasDeterminedConnectivity = true
            self.isConnected = path.status == .satisfied
        }
        monitor.start(queue: queue)
    }
}
