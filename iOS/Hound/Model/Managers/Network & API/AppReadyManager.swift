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
            execute(task: task, requireActive: requireActive)
        }
    }
    
    private static func isReady(requireActive: Bool) -> Bool {
        if requireActive {
            return UIApplication.shared.applicationState == .active &&
            NetworkManager.shared.hasDeterminedConnectivity &&
            NetworkManager.shared.isConnected
        }
        // For background tasks, only wait until connectivity is determined so requests can
        // proceed
        return NetworkManager.shared.hasDeterminedConnectivity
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
            guard NetworkManager.shared.hasDeterminedConnectivity else { return }
            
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
            executing.forEach { execute(task: $0.task, requireActive: $0.requireActive) }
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
    
    /// Executes a queued task, starting a background task if the app isn't active so
    /// the request has time to finish.
    private static func execute(task: @escaping () -> Void, requireActive: Bool) {
        if requireActive == false && UIApplication.shared.applicationState != .active {
            let backgroundTask: UIBackgroundTaskIdentifier =
            UIApplication.shared.beginBackgroundTask(withName: "AppReadyTask") {
                // Don’t capture the task id; just log. iOS will end it.
                HoundLogger.apiRequest.error("AppReadyManager.execute: Background task expired")
            }
            
            defer {
                if backgroundTask != .invalid {
                    UIApplication.shared.endBackgroundTask(backgroundTask)
                }
            }
            
            task()
        }
        else {
            task()
        }
    }
}
