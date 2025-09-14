//
//  AppReadyManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/31/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class AppReadyManager: HoundManagerProtocol {

    // MARK: - HoundManagerProtocol

    func initialize() {}

    static let shared = AppReadyManager()

    private init() {}

    private struct QueuedTask {
        let requireActive: Bool
        let task: () -> Void
    }

    private var tasks: [QueuedTask] = []
    private var isObservingAppActive = false
    private var connectivityObservation: NSKeyValueObservation?
    private var determinationObservation: NSKeyValueObservation?

    func performWhenReady(requireActive: Bool = true, _ task: @escaping () -> Void) {
        DispatchQueue.main.async {
            guard self.isReady(requireActive: requireActive) else {
                HoundLogger.apiRequest.warning("AppReadyTaskQueue.performWhenReady: App not ready, queuing task")
                self.tasks.append(QueuedTask(requireActive: requireActive, task: task))
                self.startObserving()
                return
            }
            self.execute(task: task, requireActive: requireActive)
        }
    }

    private func isReady(requireActive: Bool) -> Bool {
        if requireActive {
            return UIApplication.shared.applicationState == .active &&
            NetworkManager.shared.hasDeterminedConnectivity &&
            NetworkManager.shared.isConnected
        }
        return NetworkManager.shared.hasDeterminedConnectivity
    }

    private func startObserving() {
        if isObservingAppActive == false {
            isObservingAppActive = true
            NotificationCenter.default.addObserver(self,
                                                   selector: #selector(handleStateOrConnectivityChange),
                                                   name: UIApplication.didBecomeActiveNotification,
                                                   object: nil)
        }
        if connectivityObservation == nil {
            connectivityObservation = NetworkManager.shared.observe(\.isConnected, options: [.new]) { [weak self] _, _ in
                self?.handleStateOrConnectivityChange()
            }
        }
        if determinationObservation == nil {
            determinationObservation = NetworkManager.shared.observe(\.hasDeterminedConnectivity, options: [.new]) { [weak self] _, _ in
                self?.handleStateOrConnectivityChange()
            }
        }
    }

    @objc private func handleStateOrConnectivityChange() {
        DispatchQueue.main.async {
            guard NetworkManager.shared.hasDeterminedConnectivity else { return }

            var remaining: [QueuedTask] = []
            var executing: [QueuedTask] = []

            for task in self.tasks {
                if task.requireActive && UIApplication.shared.applicationState != .active {
                    remaining.append(task)
                }
                else {
                    executing.append(task)
                }
            }

            guard executing.isEmpty == false else { return }

            HoundLogger.apiRequest.warning("AppReadyTaskQueue.handleStateOrConnectivityChange: App/network ready, executing \(executing.count) tasks immediately")
            executing.forEach { self.execute(task: $0.task, requireActive: $0.requireActive) }
            self.tasks = remaining

            if self.tasks.isEmpty {
                NotificationCenter.default.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
                self.connectivityObservation?.invalidate()
                self.determinationObservation?.invalidate()
                self.connectivityObservation = nil
                self.determinationObservation = nil
                self.isObservingAppActive = false
            }
        }
    }

    private func execute(task: @escaping () -> Void, requireActive: Bool) {
        if requireActive == false && UIApplication.shared.applicationState != .active {
            let backgroundTask: UIBackgroundTaskIdentifier =
                UIApplication.shared.beginBackgroundTask(withName: "AppReadyTask") {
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
