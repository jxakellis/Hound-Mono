//
//  AppReadyManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/31/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class AppReadyManager {
    private struct QueuedTask {
        let requireActive: Bool
        let task: () -> Void
    }

    private static var tasks: [QueuedTask] = []
    private static var isObservingAppActive = false
    private static var connectivityObservation: NSKeyValueObservation?
    private static var determinationObservation: NSKeyValueObservation?

    static func performWhenReady(requireActive: Bool = true, _ task: @escaping () -> Void) {
        // UIApplication.applicationState must be used from main thread only
        DispatchQueue.main.async {
            guard isReady(requireActive: requireActive) else {
                HoundLogger.apiRequest.warning("AppReadyTaskQueue.performWhenReady: App not ready, queuing task")
                tasks.append(QueuedTask(requireActive: requireActive, task: task))
                startObserving()
                return
            }
            task()
        }
    }

    private static func isReady(requireActive: Bool) -> Bool {
        if requireActive {
            return UIApplication.shared.applicationState == .active &&
                NetworkManager.shared.hasDeterminedConnectivity &&
                NetworkManager.shared.isConnected
        }
        return NetworkManager.shared.hasDeterminedConnectivity &&
            NetworkManager.shared.isConnected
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
            guard NetworkManager.shared.hasDeterminedConnectivity,
                  NetworkManager.shared.isConnected else { return }

            var remaining: [QueuedTask] = []
            var executing: [QueuedTask] = []

            for task in tasks {
                if task.requireActive && UIApplication.shared.applicationState != .active {
                    remaining.append(task)
                }
                else {
                    executing.append(task)
                }
            }

            guard executing.isEmpty == false else { return }

            HoundLogger.apiRequest.warning("AppReadyTaskQueue.handleStateOrConnectivityChange: App/network ready, executing \(executing.count) tasks immediately")
            executing.forEach { $0.task() }
            tasks = remaining

            if tasks.isEmpty {
                NotificationCenter.default.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
                connectivityObservation?.invalidate()
                determinationObservation?.invalidate()
                connectivityObservation = nil
                determinationObservation = nil
                isObservingAppActive = false
            }
        }
    }
}
