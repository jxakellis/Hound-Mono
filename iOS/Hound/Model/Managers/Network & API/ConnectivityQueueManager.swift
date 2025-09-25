//
//  ConnectivityQueueManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/17/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

extension ConnectivityManager: ConnectivityManaging {
    func observeConnectivityStatus(_ handler: @escaping () -> Void) -> ConnectivityStatusObservation {
        let observation = observe(\.connectivityStatus, options: [.new]) { _, _ in
            handler()
        }
        return ConnectivityStatusObservationWrapper(observation: observation)
    }
}

protocol ConnectivityQueueDispatching {
    func async(_ work: @escaping () -> Void)
    func asyncAfter(deadline: DispatchTime, execute work: @escaping () -> Void) -> ConnectivityQueueCancellable
}

protocol ConnectivityQueueCancellable: AnyObject {
    func cancel()
}

final class ConnectivityQueueCancellation: ConnectivityQueueCancellable {
    private let workItem: DispatchWorkItem
    
    init(workItem: DispatchWorkItem) {
        self.workItem = workItem
    }
    
    func cancel() {
        workItem.cancel()
    }
}

struct ConnectivityQueueDispatcher: ConnectivityQueueDispatching {
    private let queue: DispatchQueue
    
    init(queue: DispatchQueue) {
        self.queue = queue
    }
    
    func async(_ work: @escaping () -> Void) {
        queue.async(execute: work)
    }
    
    func asyncAfter(deadline: DispatchTime, execute work: @escaping () -> Void) -> ConnectivityQueueCancellable {
        let workItem = DispatchWorkItem(block: work)
        queue.asyncAfter(deadline: deadline, execute: workItem)
        return ConnectivityQueueCancellation(workItem: workItem)
    }
}

protocol ConnectivityDateProviding {
    var now: Date { get }
}

struct ConnectivityDateProvider: ConnectivityDateProviding {
    var now: Date { Date() }
}

enum ConnectivityQueueBehavior {
    case waitForNone
    case waitForConnected
    case waitForNotConnected
}

struct ConnectivityQueueManagerDependencies {
    let connectivityManager: ConnectivityManaging
    let dispatcher: ConnectivityQueueDispatching
    let dateProvider: ConnectivityDateProviding
}

extension ConnectivityQueueManagerDependencies {
    static let live = ConnectivityQueueManagerDependencies(
        connectivityManager: ConnectivityManager.shared,
        dispatcher: ConnectivityQueueDispatcher(queue: DispatchQueue(label: ConnectivityQueueManager.LocalConstant.queueLabel, qos: .userInitiated)),
        dateProvider: ConnectivityDateProvider()
    )
}

final class ConnectivityQueueManager: HoundManagerProtocol {
    
    enum LocalConstant {
        static let queueLabel = "com.hound.connectivity-queue-manager.queue"
    }
    
    // MARK: - HoundManagerProtocol
    
    func initialize() {
        guard didInitialize == false else {
            HoundLogger.Network.queue.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true
    }
    
    static let shared = ConnectivityQueueManager()
    
    private final class QueuedTask {
        let identifier = UUID()
        let behavior: ConnectivityQueueBehavior
        let deadline: Date?
        let work: () -> Void
        var timeoutToken: ConnectivityQueueCancellable?
        
        init(behavior: ConnectivityQueueBehavior, deadline: Date?, work: @escaping () -> Void) {
            self.behavior = behavior
            self.deadline = deadline
            self.work = work
        }
        
        func shouldExecute(for status: ConnectivityStatus) -> Bool {
            switch (behavior, status) {
            case (.waitForConnected, .connected),
                (.waitForNotConnected, .notConnected):
                return true
            default:
                return false
            }
        }
    }
    
    private let connectivityManager: ConnectivityManaging
    private let dispatcher: ConnectivityQueueDispatching
    private let dateProvider: ConnectivityDateProviding

    private var didInitialize = false
    
    private var tasks: [QueuedTask] = []
    private var statusObservation: ConnectivityStatusObservation?
    
    init(dependencies: ConnectivityQueueManagerDependencies = .live) {
        connectivityManager = dependencies.connectivityManager
        dispatcher = dependencies.dispatcher
        dateProvider = dependencies.dateProvider
    }
    
    func enqueue(connectivityBehavior: ConnectivityQueueBehavior, timeout: TimeInterval? = nil, _ task: @escaping () -> Void) {
        if connectivityBehavior == .waitForNone {
            task()
            return
        }
        
        let currentStatus = connectivityManager.connectivityStatus
        if shouldExecuteImmediately(behavior: connectivityBehavior, status: currentStatus) {
            task()
            return
        }
        
        dispatcher.async { [weak self] in
            guard let self else { return }
            
            let status = connectivityManager.connectivityStatus
            if shouldExecuteImmediately(behavior: connectivityBehavior, status: status) {
                task()
                return
            }
            
            let deadline = timeout.map { self.dateProvider.now.addingTimeInterval($0) }
            let queuedTask = QueuedTask(behavior: connectivityBehavior, deadline: deadline, work: task)
            tasks.append(queuedTask)

            HoundLogger.Network.queue.debug(
                "ConnectivityQueueManager.enqueue: Waiting for \(connectivityBehavior) (current status: \(status))"
            )
            
            if let timeout {
                let identifier = queuedTask.identifier
                queuedTask.timeoutToken = dispatcher.asyncAfter(deadline: .now() + timeout) { [weak self] in
                    self?.handleTimeout(for: identifier)
                }
            }
            
            startObserving()
        }
    }
    
    private func shouldExecuteImmediately(behavior: ConnectivityQueueBehavior, status: ConnectivityStatus) -> Bool {
        switch behavior {
        case .waitForConnected:
            return status == .connected
        case .waitForNotConnected:
            return status == .notConnected
        case .waitForNone:
            return true
        }
    }
    
    private func handleTimeout(for identifier: UUID) {
        dispatcher.async { [weak self] in
            guard let self else { return }
            guard let index = tasks.firstIndex(where: { $0.identifier == identifier }) else { return }
            let task = tasks.remove(at: index)
            HoundLogger.Network.queue.warning(
                "ConnectivityQueueManager.handleTimeout: Executing timed out task for \(task.behavior)"
            )
            task.timeoutToken = nil
            execute(task: task)
            if tasks.isEmpty {
                stopObserving()
            }
        }
    }
    
    private func startObserving() {
        guard statusObservation == nil else { return }
        statusObservation = connectivityManager.observeConnectivityStatus { [weak self] in
            self?.handleStatusUpdate()
        }
    }
    
    private func stopObserving() {
        statusObservation?.invalidate()
        statusObservation = nil
    }
    
    private func handleStatusUpdate() {
        dispatcher.async { [weak self] in
            guard let self else { return }
            processTasks(for: connectivityManager.connectivityStatus)
        }
    }
    
    private func processTasks(for status: ConnectivityStatus) {
        guard status != .notDetermined else { return }
        
        var index = 0
        while index < tasks.count {
            let task = tasks[index]
            if task.shouldExecute(for: status) {
                tasks.remove(at: index)
                task.timeoutToken?.cancel()
                task.timeoutToken = nil
                execute(task: task)
            }
            else {
                index += 1
            }
        }
        
        if tasks.isEmpty {
            stopObserving()
        }
    }
    
    private func execute(task: QueuedTask) {
        task.work()
    }
}
