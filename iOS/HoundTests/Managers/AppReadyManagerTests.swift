//
//  AppReadyManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import Foundation
import UIKit
import XCTest

private final class AppReadyDispatchQueueStub: AppReadyDispatching {
    private(set) var enqueued: [() -> Void] = []
    
    func async(_ work: @escaping () -> Void) {
        enqueued.append(work)
    }
    
    func executeNext() {
        guard enqueued.isEmpty == false else { return }
        let work = enqueued.removeFirst()
        work()
    }
    
    func executeAll() {
        while enqueued.isEmpty == false {
            executeNext()
        }
    }
}

private final class AppReadyApplicationStub: AppReadyApplicationHandling {
    struct BackgroundTask {
        let name: String?
        let identifier: UIBackgroundTaskIdentifier
        let expirationHandler: (@Sendable () -> Void)?
    }
    
    var applicationState: UIApplication.State
    
    private(set) var beginBackgroundTaskCallCount = 0
    private(set) var endBackgroundTaskCallCount = 0
    private(set) var beganBackgroundTasks: [BackgroundTask] = []
    private(set) var endedBackgroundTaskIdentifiers: [UIBackgroundTaskIdentifier] = []
    
    var shouldReturnInvalidIdentifier = false
    private var nextIdentifierValue: Int = 1
    
    init(applicationState: UIApplication.State) {
        self.applicationState = applicationState
    }
    
    func beginBackgroundTask(
        withName taskName: String?,
        expirationHandler handler: (@Sendable () -> Void)?
    ) -> UIBackgroundTaskIdentifier {
        beginBackgroundTaskCallCount += 1
        let identifier: UIBackgroundTaskIdentifier
        if shouldReturnInvalidIdentifier {
            identifier = .invalid
        }
        else {
            identifier = UIBackgroundTaskIdentifier(rawValue: nextIdentifierValue)
            nextIdentifierValue += 1
        }
        let backgroundTask = BackgroundTask(name: taskName, identifier: identifier, expirationHandler: handler)
        beganBackgroundTasks.append(backgroundTask)
        return identifier
    }
    
    func endBackgroundTask(_ identifier: UIBackgroundTaskIdentifier) {
        endBackgroundTaskCallCount += 1
        endedBackgroundTaskIdentifiers.append(identifier)
    }
}

private final class AppReadyNetworkObservationStub: AppReadyNetworkObservation {
    private(set) var invalidateCallCount = 0
    private let onInvalidate: () -> Void
    
    init(onInvalidate: @escaping () -> Void) {
        self.onInvalidate = onInvalidate
    }
    
    func invalidate() {
        invalidateCallCount += 1
        onInvalidate()
    }
}

private final class AppReadyNetworkConnectivityManagerStub: AppReadyNetworkManaging {
    struct ObservationCounts {
        var connectivityInvalidations = 0
        var determinationInvalidations = 0
    }
    
    var isConnected: Bool
    var hasDeterminedConnectivity: Bool
    
    private(set) var observeIsConnectedCallCount = 0
    private(set) var observeHasDeterminedConnectivityCallCount = 0
    private(set) var observationCounts = ObservationCounts()
    
    private var connectivityObservers: [UUID: () -> Void] = [:]
    private var determinationObservers: [UUID: () -> Void] = [:]
    
    init(isConnected: Bool, hasDeterminedConnectivity: Bool) {
        self.isConnected = isConnected
        self.hasDeterminedConnectivity = hasDeterminedConnectivity
    }
    
    func observeIsConnected(_ handler: @escaping () -> Void) -> AppReadyNetworkObservation {
        observeIsConnectedCallCount += 1
        let identifier = UUID()
        connectivityObservers[identifier] = handler
        return AppReadyNetworkObservationStub { [weak self] in
            guard let self else { return }
            observationCounts.connectivityInvalidations += 1
            connectivityObservers.removeValue(forKey: identifier)
        }
    }
    
    func observeHasDeterminedConnectivity(_ handler: @escaping () -> Void) -> AppReadyNetworkObservation {
        observeHasDeterminedConnectivityCallCount += 1
        let identifier = UUID()
        determinationObservers[identifier] = handler
        return AppReadyNetworkObservationStub { [weak self] in
            guard let self else { return }
            observationCounts.determinationInvalidations += 1
            determinationObservers.removeValue(forKey: identifier)
        }
    }
    
    func notifyConnectivityChange() {
        for observer in connectivityObservers.values {
            observer()
        }
    }
    
    func notifyDeterminationChange() {
        for observer in determinationObservers.values {
            observer()
        }
    }
}

private final class AppReadyNotificationCenterStub: AppReadyNotificationObserving {
    private struct ObserverRecord {
        weak var observer: AnyObject?
        let selector: Selector
        let name: NSNotification.Name?
    }
    
    private(set) var addObserverCallCount = 0
    private(set) var removeObserverCallCount = 0
    
    private var observers: [ObserverRecord] = []
    
    func addObserver(_ observer: Any, selector aSelector: Selector, name aName: NSNotification.Name?, object anObject: Any?) {
        addObserverCallCount += 1
        guard let observerObject = observer as AnyObject? else { return }
        observers.append(ObserverRecord(observer: observerObject, selector: aSelector, name: aName))
    }
    
    func removeObserver(_ observer: Any, name aName: NSNotification.Name?, object anObject: Any?) {
        removeObserverCallCount += 1
        guard let observerObject = observer as AnyObject? else { return }
        observers.removeAll { record in
            record.observer === observerObject && record.name == aName
        }
    }
    
    func post(name: NSNotification.Name) {
        observers = observers.filter { $0.observer != nil }
        for record in observers where record.name == nil || record.name == name {
            _ = record.observer?.perform(record.selector)
        }
    }
}

private struct AppReadyTestHarness {
    let queue: AppReadyDispatchQueueStub
    let application: AppReadyApplicationStub
    let network: AppReadyNetworkConnectivityManagerStub
    let notificationCenter: AppReadyNotificationCenterStub
    let manager: AppReadyManager
    
    init(
        applicationState: UIApplication.State = .active,
        isConnected: Bool = true,
        hasDeterminedConnectivity: Bool = true
    ) {
        queue = AppReadyDispatchQueueStub()
        application = AppReadyApplicationStub(applicationState: applicationState)
        network = AppReadyNetworkConnectivityManagerStub(isConnected: isConnected, hasDeterminedConnectivity: hasDeterminedConnectivity)
        notificationCenter = AppReadyNotificationCenterStub()
        let dependencies = AppReadyManagerDependencies(
            application: application,
            networkConnectivityManager: network,
            notificationCenter: notificationCenter,
            mainQueue: queue
        )
        manager = AppReadyManager(dependencies: dependencies)
    }
}

private extension AppReadyManager {
    func perform(
        appReadyBehavior: AppReadyBehavior = .requireAppActive,
        connectivityBehavior: AppReadyConnectivityBehavior = .waitForActiveConnection,
        _ task: @escaping () -> Void
    ) {
        performOnceDeterminedConnectivity(
            appReadyBehavior: appReadyBehavior,
            connectivityBehavior: connectivityBehavior,
            task
        )
    }
}

final class AppReadyManagerTests: XCTestCase {
    func testPerformWhenReadyExecutesImmediatelyWhenReady() {
        let harness = AppReadyTestHarness()
        
        var executions = 0
        harness.manager.perform(connectivityBehavior: .waitForActiveConnection) {
            executions += 1
        }
        XCTAssertEqual(executions, 0)
        harness.queue.executeAll()

        XCTAssertEqual(executions, 1)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 0)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 0)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 0)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 0)
    }
    
    func testBackgroundEligibleTaskExecutesImmediatelyWhenReady() {
        let harness = AppReadyTestHarness(
            applicationState: .background,
            isConnected: true,
            hasDeterminedConnectivity: true
        )
        
        var executions = 0
        harness.manager.perform(appReadyBehavior: .anyAppState) {
            executions += 1
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(executions, 1)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 0)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 0)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 0)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.application.beganBackgroundTasks.first?.name, AppReadyManager.Constant.backgroundTaskName)
        XCTAssertEqual(harness.application.endedBackgroundTaskIdentifiers.first, harness.application.beganBackgroundTasks.first?.identifier)
    }
    
    func testBackgroundEligibleTaskDoesNotBeginBackgroundTaskWhenApplicationActive() {
        let harness = AppReadyTestHarness()

        var executions = 0
        harness.manager.perform(appReadyBehavior: .anyAppState) {
            executions += 1
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(executions, 1)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 0)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 0)
    }
    
    func testPerformWhenReadyQueuesUntilNetworkDetermined() {
        let harness = AppReadyTestHarness(
            isConnected: false,
            hasDeterminedConnectivity: false
        )
        
        var executions = 0
        harness.manager.perform(connectivityBehavior: .waitForActiveConnection) {
            executions += 1
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(executions, 0)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 1)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 1)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 1)
        
        harness.network.hasDeterminedConnectivity = true
        harness.network.isConnected = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()
        
        XCTAssertEqual(executions, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
    }

    func testConnectivityDependentTasksProceedOfflineWhenConfiguredToDoSo() {
        let harness = AppReadyTestHarness(
            isConnected: false,
            hasDeterminedConnectivity: true
        )

        var executions = 0
        harness.manager.perform(connectivityBehavior: .proceedWhenOffline) {
            executions += 1
        }
        harness.queue.executeAll()

        XCTAssertEqual(executions, 1)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 0)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 0)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 0)
    }

    func testBackgroundEligibleTasksProceedOfflineWhenConfigured() {
        let harness = AppReadyTestHarness(
            applicationState: .background,
            isConnected: false,
            hasDeterminedConnectivity: true
        )

        var executionCount = 0
        harness.manager.perform(appReadyBehavior: .anyAppState, connectivityBehavior: .proceedWhenOffline) {
            executionCount += 1
        }
        harness.queue.executeAll()

        XCTAssertEqual(executionCount, 1)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 0)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 0)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 0)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.application.beganBackgroundTasks.first?.name, AppReadyManager.Constant.backgroundTaskName)
        XCTAssertEqual(harness.application.endedBackgroundTaskIdentifiers.first, harness.application.beganBackgroundTasks.first?.identifier)
    }
    
    func testPerformWhenReadyWaitsForActiveStateWhenRequired() {
        let harness = AppReadyTestHarness(
            applicationState: .background
        )

        var executions = 0
        harness.manager.perform(connectivityBehavior: .waitForActiveConnection) {
            executions += 1
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(executions, 0)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 1)
        
        harness.application.applicationState = .active
        harness.notificationCenter.post(name: UIApplication.didBecomeActiveNotification)
        harness.queue.executeAll()
        
        XCTAssertEqual(executions, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 0)
    }

    func testDidBecomeActiveNotificationIgnoredUntilConnectivityDetermined() {
        let harness = AppReadyTestHarness(
            applicationState: .background,
            isConnected: true,
            hasDeterminedConnectivity: false
        )

        var executionCount = 0
        harness.manager.perform(connectivityBehavior: .waitForActiveConnection) {
            executionCount += 1
        }
        harness.queue.executeAll()

        XCTAssertEqual(executionCount, 0)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 1)

        harness.application.applicationState = .active
        harness.notificationCenter.post(name: UIApplication.didBecomeActiveNotification)
        harness.queue.executeAll()

        XCTAssertEqual(executionCount, 0)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 0)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 0)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 0)

        harness.network.hasDeterminedConnectivity = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()

        XCTAssertEqual(executionCount, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 0)
    }

    func testBackgroundEligibleTasksExecuteWhileInactive() {
        let harness = AppReadyTestHarness(
            applicationState: .background,
            isConnected: false,
            hasDeterminedConnectivity: false
        )

        var backgroundExecutionCount = 0
        var activeExecutionCount = 0

        harness.manager.perform(appReadyBehavior: .anyAppState) {
            backgroundExecutionCount += 1
        }
        harness.manager.perform(appReadyBehavior: .requireAppActive) {
            activeExecutionCount += 1
        }
        harness.queue.executeAll()

        XCTAssertEqual(backgroundExecutionCount, 0)
        XCTAssertEqual(activeExecutionCount, 0)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 1)

        harness.network.hasDeterminedConnectivity = true
        harness.network.isConnected = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()

        XCTAssertEqual(backgroundExecutionCount, 1)
        XCTAssertEqual(activeExecutionCount, 0)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 0)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 0)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 0)

        harness.application.applicationState = .active
        harness.notificationCenter.post(name: UIApplication.didBecomeActiveNotification)
        harness.queue.executeAll()

        XCTAssertEqual(backgroundExecutionCount, 1)
        XCTAssertEqual(activeExecutionCount, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
    }

    func testBackgroundEligibleTasksRunWhileEarlierRequireActiveTaskWaits() {
        let harness = AppReadyTestHarness(
            applicationState: .background,
            isConnected: false,
            hasDeterminedConnectivity: false
        )

        var backgroundExecutionCount = 0
        var activeExecutionCount = 0

        harness.manager.perform(appReadyBehavior: .requireAppActive) {
            activeExecutionCount += 1
        }
        harness.manager.perform(appReadyBehavior: .anyAppState) {
            backgroundExecutionCount += 1
        }
        harness.queue.executeAll()

        XCTAssertEqual(backgroundExecutionCount, 0)
        XCTAssertEqual(activeExecutionCount, 0)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 1)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 1)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 1)

        harness.network.hasDeterminedConnectivity = true
        harness.network.isConnected = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()

        XCTAssertEqual(backgroundExecutionCount, 1)
        XCTAssertEqual(activeExecutionCount, 0)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 0)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 0)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 0)

        harness.application.applicationState = .active
        harness.notificationCenter.post(name: UIApplication.didBecomeActiveNotification)
        harness.queue.executeAll()

        XCTAssertEqual(backgroundExecutionCount, 1)
        XCTAssertEqual(activeExecutionCount, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 1)
    }
    
    func testBackgroundEligibleTaskExecutesImmediatelyWhenRequirementsMet() {
        let harness = AppReadyTestHarness(
            applicationState: .background,
            isConnected: true,
            hasDeterminedConnectivity: true
        )
        
        var executionCount = 0
        harness.manager.perform(appReadyBehavior: .anyAppState, connectivityBehavior: .waitForActiveConnection) {
            executionCount += 1
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(executionCount, 1)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 0)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 0)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 0)
        XCTAssertEqual(harness.application.beganBackgroundTasks.first?.name, AppReadyManager.Constant.backgroundTaskName)
    }
    
    func testStartObservingSubscribesOnceForMultipleQueuedTasks() {
        let harness = AppReadyTestHarness(
            hasDeterminedConnectivity: false
        )
        
        var executionOrder: [Int] = []
        
        harness.manager.perform(connectivityBehavior: .waitForActiveConnection) {
            executionOrder.append(1)
        }
        harness.queue.executeAll()

        harness.manager.perform(connectivityBehavior: .waitForActiveConnection) {
            executionOrder.append(2)
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 1)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 1)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 1)
        
        harness.network.hasDeterminedConnectivity = true
        harness.network.isConnected = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()
        
        XCTAssertEqual(executionOrder, [1, 2])
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
    }
    
    func testObserversRestartWhenNewTasksRequireWaiting() {
        let harness = AppReadyTestHarness(
            isConnected: false,
            hasDeterminedConnectivity: false
        )
        
        var firstExecutionCount = 0
        harness.manager.perform(connectivityBehavior: .waitForActiveConnection) {
            firstExecutionCount += 1
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(firstExecutionCount, 0)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 1)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 1)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 1)
        
        harness.network.hasDeterminedConnectivity = true
        harness.network.isConnected = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()
        
        XCTAssertEqual(firstExecutionCount, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
        
        var secondExecutionCount = 0
        harness.network.isConnected = false
        harness.manager.perform(connectivityBehavior: .waitForActiveConnection) {
            secondExecutionCount += 1
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(secondExecutionCount, 0)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 2)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 2)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 2)
        
        harness.network.isConnected = true
        harness.network.notifyConnectivityChange()
        harness.queue.executeAll()
        
        XCTAssertEqual(secondExecutionCount, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 2)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 2)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 2)
    }
    
    func testConnectivityChangeExecutesQueuedTasks() {
        let harness = AppReadyTestHarness(
            isConnected: false,
            hasDeterminedConnectivity: true
        )
        
        var executions = 0
        harness.manager.perform(connectivityBehavior: .waitForActiveConnection) {
            executions += 1
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(executions, 0)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 1)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 1)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 1)
        
        harness.network.isConnected = true
        harness.network.notifyConnectivityChange()
        harness.queue.executeAll()
        
        XCTAssertEqual(executions, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
    }
    
    func testConnectivityChangeIgnoredUntilNetworkDetermined() {
        let harness = AppReadyTestHarness(
            isConnected: true,
            hasDeterminedConnectivity: false
        )
        
        var executions = 0
        harness.manager.perform(connectivityBehavior: .waitForActiveConnection) {
            executions += 1
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(executions, 0)
        
        harness.network.notifyConnectivityChange()
        harness.queue.executeAll()
        
        XCTAssertEqual(executions, 0)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 0)
        
        harness.network.hasDeterminedConnectivity = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()
        
        XCTAssertEqual(executions, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
    }
    
    func testBackgroundOnlyTasksCleanUpObserversAfterExecution() {
        let harness = AppReadyTestHarness(
            applicationState: .background,
            isConnected: false,
            hasDeterminedConnectivity: false
        )
        
        var executionCount = 0
        harness.manager.perform(appReadyBehavior: .anyAppState, connectivityBehavior: .waitForActiveConnection) {
            executionCount += 1
        }
        harness.manager.perform(appReadyBehavior: .anyAppState) {
            executionCount += 1
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(executionCount, 0)
        
        harness.network.hasDeterminedConnectivity = true
        harness.network.isConnected = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()
        
        XCTAssertEqual(executionCount, 2)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 2)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 2)
        XCTAssertTrue(harness.application.beganBackgroundTasks.allSatisfy { $0.name == AppReadyManager.Constant.backgroundTaskName })
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
    }
    
    func testBackgroundOnlyTasksWaitForConnectivityBeforeExecuting() {
        let harness = AppReadyTestHarness(
            applicationState: .background,
            isConnected: false,
            hasDeterminedConnectivity: false
        )
        
        var executionCount = 0
        harness.manager.perform(appReadyBehavior: .anyAppState) {
            executionCount += 1
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(executionCount, 0)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 1)
        
        harness.network.hasDeterminedConnectivity = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()
        
        XCTAssertEqual(executionCount, 0)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 0)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 0)
        
        harness.network.isConnected = true
        harness.network.notifyConnectivityChange()
        harness.queue.executeAll()
        
        XCTAssertEqual(executionCount, 1)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
    }
    
    func testTasksWithoutConnectivityRequirementExecuteWhileOffline() {
        let harness = AppReadyTestHarness(
            applicationState: .background,
            isConnected: false,
            hasDeterminedConnectivity: false
        )

        var executionCount = 0
        harness.manager.perform(appReadyBehavior: .requireAppActive, connectivityBehavior: .proceedWhenOffline) {
            executionCount += 1
        }
        harness.queue.executeAll()

        XCTAssertEqual(executionCount, 0)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 1)

        harness.application.applicationState = .active
        harness.network.hasDeterminedConnectivity = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()

        XCTAssertEqual(executionCount, 1)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
    }

    func testRequireActiveTasksProceedingOfflineWaitUntilActive() {
        let harness = AppReadyTestHarness(
            applicationState: .background,
            isConnected: false,
            hasDeterminedConnectivity: false
        )

        var executionCount = 0
        harness.manager.perform(appReadyBehavior: .requireAppActive, connectivityBehavior: .proceedWhenOffline) {
            executionCount += 1
        }
        harness.queue.executeAll()

        XCTAssertEqual(executionCount, 0)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 1)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 1)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 1)

        harness.network.hasDeterminedConnectivity = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()

        XCTAssertEqual(executionCount, 0)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 0)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 0)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 0)

        harness.application.applicationState = .active
        harness.notificationCenter.post(name: UIApplication.didBecomeActiveNotification)
        harness.queue.executeAll()

        XCTAssertEqual(executionCount, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 0)
    }
    
    func testRequireActiveTasksWithMixedConnectivityExecuteInStages() {
        let harness = AppReadyTestHarness(
            applicationState: .background,
            isConnected: false,
            hasDeterminedConnectivity: false
        )

        var offlineExecutions = 0
        var onlineExecutions = 0

        harness.manager.perform(appReadyBehavior: .requireAppActive, connectivityBehavior: .proceedWhenOffline) {
            offlineExecutions += 1
        }
        harness.manager.perform(appReadyBehavior: .requireAppActive, connectivityBehavior: .waitForActiveConnection) {
            onlineExecutions += 1
        }
        harness.queue.executeAll()

        XCTAssertEqual(offlineExecutions, 0)
        XCTAssertEqual(onlineExecutions, 0)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 1)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 1)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 1)

        harness.network.hasDeterminedConnectivity = true
        harness.application.applicationState = .active
        harness.notificationCenter.post(name: UIApplication.didBecomeActiveNotification)
        harness.queue.executeAll()

        XCTAssertEqual(offlineExecutions, 1)
        XCTAssertEqual(onlineExecutions, 0)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 0)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 0)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 0)

        harness.network.isConnected = true
        harness.network.notifyConnectivityChange()
        harness.queue.executeAll()

        XCTAssertEqual(offlineExecutions, 1)
        XCTAssertEqual(onlineExecutions, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
    }

    func testBackgroundTasksWithoutConnectivityRequirementExecuteAfterDeterminationWhileInactive() {
        let harness = AppReadyTestHarness(
            applicationState: .background,
            isConnected: false,
            hasDeterminedConnectivity: false
        )
        
        var executionCount = 0
        harness.manager.perform(appReadyBehavior: .anyAppState, connectivityBehavior: .proceedWhenOffline) {
            executionCount += 1
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(executionCount, 0)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 1)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 1)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 1)
        
        harness.network.hasDeterminedConnectivity = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()
        
        XCTAssertEqual(executionCount, 1)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
        XCTAssertEqual(harness.application.beganBackgroundTasks.first?.name, AppReadyManager.Constant.backgroundTaskName)
    }
    
    func testBackgroundTaskWithInvalidIdentifierDoesNotEndTask() {
        let harness = AppReadyTestHarness(
            applicationState: .background
        )
        harness.application.shouldReturnInvalidIdentifier = true
        
        var executions = 0
        harness.manager.perform(appReadyBehavior: .anyAppState) {
            executions += 1
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(executions, 1)
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 0)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 1)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.application.endedBackgroundTaskIdentifiers.count, 0)
        XCTAssertEqual(harness.application.beganBackgroundTasks.first?.identifier, .invalid)
        XCTAssertEqual(harness.application.beganBackgroundTasks.first?.name, AppReadyManager.Constant.backgroundTaskName)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 0)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 0)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 0)
    }
    
    func testBackgroundEligibleTaskDoesNotBeginBackgroundTaskWhenApplicationBecomesActiveBeforeExecution() {
        let harness = AppReadyTestHarness(
            applicationState: .background,
            isConnected: false,
            hasDeterminedConnectivity: false
        )

        var executionCount = 0
        harness.manager.perform(appReadyBehavior: .anyAppState) {
            executionCount += 1
        }
        harness.queue.executeAll()

        XCTAssertEqual(executionCount, 0)
        harness.application.applicationState = .active
        harness.network.hasDeterminedConnectivity = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()

        XCTAssertEqual(executionCount, 0)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 0)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 0)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 0)

        harness.network.isConnected = true
        harness.network.notifyConnectivityChange()
        harness.queue.executeAll()

        XCTAssertEqual(executionCount, 1)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
    }
    
    func testConnectivityIndependentTasksExecuteBeforeConnectivityDependentTasks() {
        let harness = AppReadyTestHarness(
            isConnected: false,
            hasDeterminedConnectivity: false
        )
        
        var executionOrder: [String] = []
        
        harness.manager.perform(connectivityBehavior: .proceedWhenOffline) {
            executionOrder.append("offline")
        }
        harness.manager.perform(connectivityBehavior: .waitForActiveConnection) {
            executionOrder.append("online")
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(executionOrder, [])
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 1)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 1)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 1)
        
        harness.network.hasDeterminedConnectivity = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()
        
        XCTAssertEqual(executionOrder, ["offline"])
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 0)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 0)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 0)
        
        harness.network.isConnected = true
        harness.network.notifyConnectivityChange()
        harness.queue.executeAll()
        
        XCTAssertEqual(executionOrder, ["offline", "online"])
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 0)
    }
    
    func testObserversRestartAfterQueueDrains() {
        let harness = AppReadyTestHarness(
            applicationState: .background,
            isConnected: false,
            hasDeterminedConnectivity: false
        )
        
        var executions = 0
        harness.manager.perform(connectivityBehavior: .waitForActiveConnection) {
            executions += 1
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 1)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 1)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 1)
        
        harness.application.applicationState = .active
        harness.network.hasDeterminedConnectivity = true
        harness.network.isConnected = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()
        
        XCTAssertEqual(executions, 1)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
        
        harness.application.applicationState = .background
        harness.network.hasDeterminedConnectivity = false
        harness.network.isConnected = false
        
        harness.manager.perform(connectivityBehavior: .waitForActiveConnection) {
            executions += 1
        }
        harness.queue.executeAll()
        
        XCTAssertEqual(harness.notificationCenter.addObserverCallCount, 2)
        XCTAssertEqual(harness.network.observeIsConnectedCallCount, 2)
        XCTAssertEqual(harness.network.observeHasDeterminedConnectivityCallCount, 2)
        
        harness.application.applicationState = .active
        harness.network.hasDeterminedConnectivity = true
        harness.network.isConnected = true
        harness.network.notifyDeterminationChange()
        harness.notificationCenter.post(name: UIApplication.didBecomeActiveNotification)
        harness.queue.executeAll()
        
        XCTAssertEqual(executions, 2)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 2)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 2)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 2)
    }
    
    func testBackgroundEligibleTaskDoesNotBeginBackgroundTaskWhenConnectivityDeterminesWhileAppActive() {
        let harness = AppReadyTestHarness(
            applicationState: .background,
            isConnected: false,
            hasDeterminedConnectivity: false
        )

        var executionCount = 0
        harness.manager.perform(appReadyBehavior: .anyAppState, connectivityBehavior: .waitForActiveConnection) {
            executionCount += 1
        }
        harness.queue.executeAll()

        XCTAssertEqual(executionCount, 0)

        harness.application.applicationState = .active
        harness.network.hasDeterminedConnectivity = true
        harness.network.isConnected = true
        harness.network.notifyDeterminationChange()
        harness.queue.executeAll()

        XCTAssertEqual(executionCount, 1)
        XCTAssertEqual(harness.application.beginBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.application.endBackgroundTaskCallCount, 0)
        XCTAssertEqual(harness.notificationCenter.removeObserverCallCount, 1)
        XCTAssertEqual(harness.network.observationCounts.connectivityInvalidations, 1)
        XCTAssertEqual(harness.network.observationCounts.determinationInvalidations, 1)
    }
}
