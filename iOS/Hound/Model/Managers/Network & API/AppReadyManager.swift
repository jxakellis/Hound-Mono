//
//  AppReadyManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/31/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class AppReadyManager {
    private static var tasks: [() -> Void] = []
    private static var isObservingAppActive = false
    private static var connectivityObservation: NSKeyValueObservation?
    private static var determinationObservation: NSKeyValueObservation?

    static func performWhenReady(_ task: @escaping () -> Void) {
        // UIApplication.applicationState must be used from main thread only
        DispatchQueue.main.async {
            guard UIApplication.shared.applicationState == .active,
                  NetworkManager.shared.hasDeterminedConnectivity,
                  NetworkManager.shared.isConnected else {
                HoundLogger.apiRequest.warning("AppReadyTaskQueue.performWhenReady: App not ready, queuing task")
                tasks.append(task)
                startObserving()
                return
            }
            task()
        }
    }

    private static func startObserving() {
        if isObservingAppActive == false {
            isObservingAppActive = true
            NotificationCenter.default.addObserver(self, selector: #selector(handleStateOrConnectivityChange), name: UIApplication.didBecomeActiveNotification, object: nil)
        }
        if connectivityObservation == nil {
            connectivityObservation = NetworkManager.shared.observe(\.isConnected, options: [.new]) { _, _ in
                handleStateOrConnectivityChange()
            }
        }
        if determinationObservation == nil {
            determinationObservation = NetworkManager.shared.observe(\.hasDeterminedConnectivity, options: [.new]) { _, _ in
                handleStateOrConnectivityChange()
            }
        }
    }

    @objc private static func handleStateOrConnectivityChange() {
        DispatchQueue.main.async {
            guard UIApplication.shared.applicationState == .active,
                  NetworkManager.shared.hasDeterminedConnectivity,
                  NetworkManager.shared.isConnected else { return }

            HoundLogger.apiRequest.warning("AppReadyTaskQueue.handleStateOrConnectivityChange: App is now active and connected, executing \(tasks.count) tasks immediately")
            let queued = tasks
            tasks.removeAll()
            queued.forEach { $0() }

            NotificationCenter.default.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
            connectivityObservation?.invalidate()
            determinationObservation?.invalidate()
            connectivityObservation = nil
            determinationObservation = nil
            isObservingAppActive = false
        }
    }
}
