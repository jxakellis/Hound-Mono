//
//  AppReadyManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/31/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol AppReadyApplicationHandling: AnyObject {
    var applicationState: UIApplication.State { get }
    func beginBackgroundTask(
        withName taskName: String?,
        expirationHandler handler: (@Sendable () -> Void)?
    ) -> UIBackgroundTaskIdentifier
    func endBackgroundTask(_ identifier: UIBackgroundTaskIdentifier)
}

extension UIApplication: AppReadyApplicationHandling {}

protocol AppReadyNotificationObserving: AnyObject {
    func addObserver(_ observer: Any, selector aSelector: Selector, name aName: NSNotification.Name?, object anObject: Any?)
    func removeObserver(_ observer: Any, name aName: NSNotification.Name?, object anObject: Any?)
}

extension NotificationCenter: AppReadyNotificationObserving {}

protocol AppReadyDispatching {
    func async(_ work: @escaping () -> Void)
}

struct AppReadyMainQueueDispatcher: AppReadyDispatching {
    func async(_ work: @escaping () -> Void) {
        DispatchQueue.main.async(execute: work)
    }
}

protocol AppReadyNetworkObservation: AnyObject {
    func invalidate()
}

private final class AppReadyNetworkObservationWrapper: AppReadyNetworkObservation {
    private var observation: NSKeyValueObservation?

    init(observation: NSKeyValueObservation) {
        self.observation = observation
    }

    func invalidate() {
        observation?.invalidate()
        observation = nil
    }
}

protocol AppReadyNetworkManaging: AnyObject {
    var isConnected: Bool { get }
    var hasDeterminedConnectivity: Bool { get }
    func observeIsConnected(_ handler: @escaping () -> Void) -> AppReadyNetworkObservation
    func observeHasDeterminedConnectivity(_ handler: @escaping () -> Void) -> AppReadyNetworkObservation
}

enum AppReadyBehavior {
    case requireAppActive
    case anyAppState
}

enum AppReadyConnectivityBehavior {
    case proceedWhenOffline
    case waitForActiveConnection
}

private final class AppReadyNetworkConnectivityManagerAdapter: AppReadyNetworkManaging {
    private let networkConnectivityManager: NetworkConnectivityManager

    init(networkConnectivityManager: NetworkConnectivityManager = .shared) {
        self.networkConnectivityManager = networkConnectivityManager
    }

    var isConnected: Bool {
        networkConnectivityManager.isConnected
    }

    var hasDeterminedConnectivity: Bool {
        networkConnectivityManager.hasDeterminedConnectivity
    }

    func observeIsConnected(_ handler: @escaping () -> Void) -> AppReadyNetworkObservation {
        let observation = networkConnectivityManager.observe(\.isConnected, options: [.new]) { _, _ in
            handler()
        }
        return AppReadyNetworkObservationWrapper(observation: observation)
    }

    func observeHasDeterminedConnectivity(_ handler: @escaping () -> Void) -> AppReadyNetworkObservation {
        let observation = networkConnectivityManager.observe(\.hasDeterminedConnectivity, options: [.new]) { _, _ in
            handler()
        }
        return AppReadyNetworkObservationWrapper(observation: observation)
    }
}

struct AppReadyManagerDependencies {
    let application: AppReadyApplicationHandling
    let networkConnectivityManager: AppReadyNetworkManaging
    let notificationCenter: AppReadyNotificationObserving
    let mainQueue: AppReadyDispatching
}

extension AppReadyManagerDependencies {
    static let live = AppReadyManagerDependencies(
        application: UIApplication.shared,
        networkConnectivityManager: AppReadyNetworkConnectivityManagerAdapter(),
        notificationCenter: NotificationCenter.default,
        mainQueue: AppReadyMainQueueDispatcher()
    )
}

final class AppReadyManager: HoundManagerProtocol {
    enum Constant {
        static let backgroundTaskName = "AppReadyTask"
    }

    // MARK: - HoundManagerProtocol

    func initialize() {}

    static let shared = AppReadyManager()

    private let application: AppReadyApplicationHandling
    private let networkConnectivityManager: AppReadyNetworkManaging
    private let notificationCenter: AppReadyNotificationObserving
    private let mainQueue: AppReadyDispatching

    private struct QueuedTask {
        let appReadyBehavior: AppReadyBehavior
        let connectivityBehavior: AppReadyConnectivityBehavior
        let task: () -> Void
    }

    private var tasks: [QueuedTask] = []
    private var isObservingAppActive = false
    private var connectivityObservation: AppReadyNetworkObservation?
    private var determinationObservation: AppReadyNetworkObservation?

    init(dependencies: AppReadyManagerDependencies = .live) {
        application = dependencies.application
        networkConnectivityManager = dependencies.networkConnectivityManager
        notificationCenter = dependencies.notificationCenter
        mainQueue = dependencies.mainQueue
    }

    func performOnceDeterminedConnectivity(
        appReadyBehavior: AppReadyBehavior,
        connectivityBehavior: AppReadyConnectivityBehavior,
        _ task: @escaping () -> Void
    ) {
        mainQueue.async {
            guard self.isReady(
                appReadyBehavior: appReadyBehavior,
                connectivityBehavior: connectivityBehavior
            ) else {
                HoundLogger.apiRequest.warning("AppReadyTaskQueue.performOnceDeterminedConnectivity: Not ready for \(appReadyBehavior) & \(connectivityBehavior), queuing task (current state is: hasDeterminedConnectivity \(self.networkConnectivityManager.hasDeterminedConnectivity) isConnected \(self.networkConnectivityManager.isConnected) applicationState \(self.application.applicationState.description))")
                self.tasks.append(
                    QueuedTask(
                        appReadyBehavior: appReadyBehavior,
                        connectivityBehavior: connectivityBehavior,
                        task: task
                    )
                )
                self.startObserving()
                return
            }
            self.execute(task: task, appReadyBehavior: appReadyBehavior)
        }
    }

    private func isReady(
        appReadyBehavior: AppReadyBehavior,
        connectivityBehavior: AppReadyConnectivityBehavior
    ) -> Bool {
        if networkConnectivityManager.hasDeterminedConnectivity == false {
            return false
        }

        if connectivityBehavior == .waitForActiveConnection && networkConnectivityManager.isConnected == false {
            return false
        }

        if appReadyBehavior == .requireAppActive {
            return application.applicationState == .active
        }

        return true
    }

    private func startObserving() {
        if isObservingAppActive == false {
            isObservingAppActive = true
            notificationCenter.addObserver(self,
                                           selector: #selector(handleStateOrConnectivityChange),
                                           name: UIApplication.didBecomeActiveNotification,
                                           object: nil)
        }
        if connectivityObservation == nil {
            connectivityObservation = networkConnectivityManager.observeIsConnected { [weak self] in
                self?.handleStateOrConnectivityChange()
            }
        }
        if determinationObservation == nil {
            determinationObservation = networkConnectivityManager.observeHasDeterminedConnectivity { [weak self] in
                self?.handleStateOrConnectivityChange()
            }
        }
    }

    @objc private func handleStateOrConnectivityChange() {
        mainQueue.async {
            guard self.networkConnectivityManager.hasDeterminedConnectivity else { return }

            var remaining: [QueuedTask] = []
            var executing: [QueuedTask] = []

            for task in self.tasks {
                if task.connectivityBehavior == .waitForActiveConnection &&
                    self.networkConnectivityManager.isConnected == false {
                    remaining.append(task)
                    continue
                }

                if task.appReadyBehavior == .requireAppActive && self.application.applicationState != .active {
                    remaining.append(task)
                    continue
                }

                executing.append(task)
            }

            guard executing.isEmpty == false else { return }

            HoundLogger.apiRequest.warning("AppReadyTaskQueue.handleStateOrConnectivityChange: App/network ready, executing \(executing.count) tasks immediately")
            executing.forEach { self.execute(task: $0.task, appReadyBehavior: $0.appReadyBehavior) }
            self.tasks = remaining

            if self.tasks.isEmpty {
                self.notificationCenter.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
                self.connectivityObservation?.invalidate()
                self.determinationObservation?.invalidate()
                self.connectivityObservation = nil
                self.determinationObservation = nil
                self.isObservingAppActive = false
            }
        }
    }

    private func execute(task: @escaping () -> Void, appReadyBehavior: AppReadyBehavior) {
        if appReadyBehavior != .requireAppActive && application.applicationState != .active {
            let backgroundTask: UIBackgroundTaskIdentifier =
                application.beginBackgroundTask(withName: Constant.backgroundTaskName) {
                    HoundLogger.apiRequest.error("AppReadyManager.execute: Background task expired")
                }

            defer {
                if backgroundTask != .invalid {
                    application.endBackgroundTask(backgroundTask)
                }
            }

            task()
        }
        else {
            task()
        }
    }
}
