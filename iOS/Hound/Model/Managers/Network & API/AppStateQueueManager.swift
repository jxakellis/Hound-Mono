//
//  AppStateQueueManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/17/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

// MARK: - Dependencies

protocol AppStateQueueApplicationHandling: AnyObject {
    var applicationState: UIApplication.State { get }
}

extension UIApplication: AppStateQueueApplicationHandling {}

protocol AppStateQueueNotificationObserving: AnyObject {
    func addObserver(_ observer: Any, selector aSelector: Selector, name aName: NSNotification.Name?, object anObject: Any?)
    func removeObserver(_ observer: Any, name aName: NSNotification.Name?, object anObject: Any?)
}

extension NotificationCenter: AppStateQueueNotificationObserving {}

protocol AppStateQueueDispatching {
    func async(_ work: @escaping () -> Void)
}

struct AppStateQueueMainQueueDispatcher: AppStateQueueDispatching {
    func async(_ work: @escaping () -> Void) {
        DispatchQueue.main.async(execute: work)
    }
}

enum AppReadyBehavior {
    case requireAppActive
    case anyAppState
}

struct AppStateQueueManagerDependencies {
    let application: AppStateQueueApplicationHandling
    let notificationCenter: AppStateQueueNotificationObserving
    let mainQueue: AppStateQueueDispatching
}

extension AppStateQueueManagerDependencies {
    static let live = AppStateQueueManagerDependencies(
        application: UIApplication.shared,
        notificationCenter: NotificationCenter.default,
        mainQueue: AppStateQueueMainQueueDispatcher()
    )
}

final class AppStateQueueManager: HoundManagerProtocol {
    // MARK: - HoundManagerProtocol

    func initialize() {
        guard didInitialize == false else {
            HoundLogger.Network.queue.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true
    }

    static let shared = AppStateQueueManager()

    private let application: AppStateQueueApplicationHandling
    private let notificationCenter: AppStateQueueNotificationObserving
    private let mainQueue: AppStateQueueDispatching

    private var didInitialize = false

    private struct QueuedTask {
        let behavior: AppReadyBehavior
        let task: () -> Void
    }

    private var tasks: [QueuedTask] = []
    private var isObservingApplicationDidBecomeActive = false

    init(dependencies: AppStateQueueManagerDependencies = .live) {
        application = dependencies.application
        notificationCenter = dependencies.notificationCenter
        mainQueue = dependencies.mainQueue
    }

    func enqueue(behavior: AppReadyBehavior, _ task: @escaping () -> Void) {
        mainQueue.async {
            if self.tasks.isEmpty == false {
                self.tasks.append(
                    QueuedTask(
                        behavior: behavior,
                        task: task
                    )
                )
                self.startObservingApplicationDidBecomeActiveIfNeeded()
                self.flushQueueIfReady()
                return
            }

            guard self.isReady(for: behavior) == false else {
                task()
                return
            }

            HoundLogger.Network.queue.warning(
                "AppStateQueueManager.enqueue: Not ready for \(behavior), queuing task (applicationState \(self.application.applicationState.description))"
            )
            self.tasks.append(
                QueuedTask(
                    behavior: behavior,
                    task: task
                )
            )
            self.startObservingApplicationDidBecomeActiveIfNeeded()
        }
    }

    private func isReady(for behavior: AppReadyBehavior) -> Bool {
        switch behavior {
        case .requireAppActive:
            return application.applicationState == .active
        case .anyAppState:
            return true
        }
    }

    private func startObservingApplicationDidBecomeActiveIfNeeded() {
        guard isObservingApplicationDidBecomeActive == false else { return }

        isObservingApplicationDidBecomeActive = true
        notificationCenter.addObserver(
            self,
            selector: #selector(handleApplicationDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
    }

    private func stopObservingApplicationDidBecomeActive() {
        guard isObservingApplicationDidBecomeActive else { return }

        notificationCenter.removeObserver(
            self,
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        isObservingApplicationDidBecomeActive = false
    }

    @objc private func handleApplicationDidBecomeActive() {
        mainQueue.async {
            self.flushQueueIfReady()
        }
    }

    private func flushQueueIfReady() {
        guard tasks.isEmpty == false else {
            stopObservingApplicationDidBecomeActive()
            return
        }

        var remainingTasks: [QueuedTask] = []
        var readyTasks: [QueuedTask] = []

        for queuedTask in tasks {
            if isReady(for: queuedTask.behavior) {
                readyTasks.append(queuedTask)
            }
            else {
                remainingTasks.append(queuedTask)
            }
        }

        guard readyTasks.isEmpty == false else { return }

        HoundLogger.Network.queue.warning(
            "AppStateQueueManager.flushQueueIfReady: Application ready, executing \(readyTasks.count) tasks"
        )

        tasks = remainingTasks
        readyTasks.forEach { $0.task() }

        if tasks.isEmpty {
            stopObservingApplicationDidBecomeActive()
        }
    }
}
