//
//  AppStateQueueManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/16/25.
//

@testable import Hound
import UIKit
import XCTest

private final class AppStateQueueApplicationStub: AppStateQueueApplicationHandling {
    var applicationState: UIApplication.State

    init(applicationState: UIApplication.State) {
        self.applicationState = applicationState
    }
}

private final class AppStateQueueMainQueueStub: AppStateQueueDispatching {
    private(set) var asyncCallCount = 0
    var executesAutomatically = true
    private var enqueuedWork: [() -> Void] = []

    func async(_ work: @escaping () -> Void) {
        asyncCallCount += 1
        if executesAutomatically {
            work()
            return
        }

        enqueuedWork.append(work)
    }

    func runEnqueuedWork() {
        while enqueuedWork.isEmpty == false {
            let work = enqueuedWork.removeFirst()
            work()
        }
    }
}

private final class AppStateQueueNotificationCenterStub: AppStateQueueNotificationObserving {
    struct AddedObserver {
        let observer: AnyObject
        let selector: Selector
        let name: NSNotification.Name?
        let object: Any?
    }

    struct RemovedObserver {
        let observer: AnyObject
        let name: NSNotification.Name?
        let object: Any?
    }

    private(set) var addedObservers: [AddedObserver] = []
    private(set) var removedObservers: [RemovedObserver] = []
    private var activeObservers: [AddedObserver] = []

    func addObserver(
        _ observer: Any,
        selector aSelector: Selector,
        name aName: NSNotification.Name?,
        object anObject: Any?
    ) {
        let observerObject = observer as AnyObject

        let addedObserver = AddedObserver(
            observer: observerObject,
            selector: aSelector,
            name: aName,
            object: anObject
        )
        addedObservers.append(addedObserver)
        activeObservers.append(addedObserver)
    }

    func removeObserver(
        _ observer: Any,
        name aName: NSNotification.Name?,
        object anObject: Any?
    ) {
        let observerObject = observer as AnyObject

        removedObservers.append(
            RemovedObserver(
                observer: observerObject,
                name: aName,
                object: anObject
            )
        )
        activeObservers.removeAll { $0.observer === observerObject }
    }

    func send(name: NSNotification.Name) {
        for observer in activeObservers where observer.name == nil || observer.name == name {
            _ = observer.observer.perform(observer.selector)
        }
    }
}

final class AppStateQueueManagerTests: XCTestCase {

    private func makeManager(
        applicationState: UIApplication.State,
        notificationCenter: AppStateQueueNotificationCenterStub = AppStateQueueNotificationCenterStub(),
        mainQueue: AppStateQueueMainQueueStub = AppStateQueueMainQueueStub()
    ) -> (
        manager: AppStateQueueManager,
        application: AppStateQueueApplicationStub,
        notificationCenter: AppStateQueueNotificationCenterStub,
        mainQueue: AppStateQueueMainQueueStub
    ) {
        let application = AppStateQueueApplicationStub(applicationState: applicationState)
        let dependencies = AppStateQueueManagerDependencies(
            application: application,
            notificationCenter: notificationCenter,
            mainQueue: mainQueue
        )
        let manager = AppStateQueueManager(dependencies: dependencies)
        return (manager, application, notificationCenter, mainQueue)
    }

    func testEnqueueExecutesImmediatelyWhenAppIsReadyForBehavior() {
        let (manager, _, notificationCenter, mainQueue) = makeManager(applicationState: .active)

        var executionCount = 0
        manager.enqueue(behavior: .requireAppActive) {
            executionCount += 1
        }

        XCTAssertEqual(executionCount, 1)
        XCTAssertTrue(notificationCenter.addedObservers.isEmpty)
        XCTAssertEqual(mainQueue.asyncCallCount, 1)
    }

    func testEnqueueAnyAppStateExecutesImmediatelyRegardlessOfApplicationState() {
        let (manager, _, notificationCenter, mainQueue) = makeManager(applicationState: .background)

        var executionCount = 0
        manager.enqueue(behavior: .anyAppState) {
            executionCount += 1
        }

        XCTAssertEqual(executionCount, 1)
        XCTAssertTrue(notificationCenter.addedObservers.isEmpty)
        XCTAssertEqual(notificationCenter.removedObservers.count, 0)
        XCTAssertEqual(mainQueue.asyncCallCount, 1)
    }

    func testEnqueueQueuesTaskUntilApplicationBecomesActive() {
        let (manager, application, notificationCenter, mainQueue) = makeManager(applicationState: .background)

        var executionCount = 0
        manager.enqueue(behavior: .requireAppActive) {
            executionCount += 1
        }

        XCTAssertEqual(executionCount, 0)
        XCTAssertEqual(notificationCenter.addedObservers.count, 1)
        XCTAssertEqual(notificationCenter.addedObservers.first?.name, UIApplication.didBecomeActiveNotification)
        XCTAssertEqual(mainQueue.asyncCallCount, 1)

        application.applicationState = .active
        notificationCenter.send(name: UIApplication.didBecomeActiveNotification)

        XCTAssertEqual(executionCount, 1)
        XCTAssertEqual(mainQueue.asyncCallCount, 2)
        XCTAssertEqual(notificationCenter.removedObservers.count, 1)
    }

    func testQueuedTasksExecuteInOriginalOrderAfterActivation() {
        let (manager, application, notificationCenter, _) = makeManager(applicationState: .inactive)

        var executionOrder: [String] = []
        manager.enqueue(behavior: .requireAppActive) {
            executionOrder.append("first")
        }

        manager.enqueue(behavior: .requireAppActive) {
            executionOrder.append("second")
        }

        XCTAssertTrue(executionOrder.isEmpty)
        XCTAssertEqual(notificationCenter.addedObservers.count, 1)

        application.applicationState = .active
        notificationCenter.send(name: UIApplication.didBecomeActiveNotification)

        XCTAssertEqual(executionOrder, ["first", "second"])
        XCTAssertEqual(notificationCenter.removedObservers.count, 1)
    }

    func testAnyAppStateTaskExecutesEvenWhenOtherTasksAreQueued() {
        let (manager, application, notificationCenter, _) = makeManager(applicationState: .background)

        var executionOrder: [String] = []
        manager.enqueue(behavior: .requireAppActive) {
            executionOrder.append("requiresActive")
        }

        manager.enqueue(behavior: .anyAppState) {
            executionOrder.append("anyState")
        }

        XCTAssertEqual(executionOrder, ["anyState"])
        XCTAssertEqual(notificationCenter.removedObservers.count, 0)

        application.applicationState = .active
        notificationCenter.send(name: UIApplication.didBecomeActiveNotification)

        XCTAssertEqual(executionOrder, ["anyState", "requiresActive"])
        XCTAssertEqual(notificationCenter.removedObservers.count, 1)
    }

    func testEnqueueWhileAppBecomesReadyFlushesExistingQueuedTasks() {
        let (manager, application, notificationCenter, mainQueue) = makeManager(applicationState: .background)

        var executionOrder: [String] = []
        manager.enqueue(behavior: .requireAppActive) {
            executionOrder.append("first")
        }

        application.applicationState = .active

        manager.enqueue(behavior: .requireAppActive) {
            executionOrder.append("second")
        }

        XCTAssertEqual(executionOrder, ["first", "second"])
        XCTAssertEqual(mainQueue.asyncCallCount, 2)
        XCTAssertEqual(notificationCenter.addedObservers.count, 1)
        XCTAssertEqual(notificationCenter.removedObservers.count, 1)
    }
    
    func testEnqueueFlushesQueuedTasksWhenApplicationBecomesReadyBeforeNotification() {
            let (manager, application, notificationCenter, _) = makeManager(applicationState: .background)

            var executionOrder: [String] = []
            manager.enqueue(behavior: .requireAppActive) {
                executionOrder.append("first")
            }

            application.applicationState = .active

            manager.enqueue(behavior: .requireAppActive) {
                executionOrder.append("second")
            }

            XCTAssertEqual(executionOrder, ["first", "second"])
            XCTAssertEqual(notificationCenter.addedObservers.count, 1)
            XCTAssertEqual(notificationCenter.removedObservers.count, 1)
        }

    func testFlushWhileNotReadyKeepsObserverActive() {
        let (manager, application, notificationCenter, mainQueue) = makeManager(applicationState: .inactive)

        var wasExecuted = false
        manager.enqueue(behavior: .requireAppActive) {
            wasExecuted = true
        }

        XCTAssertFalse(wasExecuted)
        XCTAssertEqual(notificationCenter.addedObservers.count, 1)
        XCTAssertEqual(mainQueue.asyncCallCount, 1)

        application.applicationState = .background
        notificationCenter.send(name: UIApplication.didBecomeActiveNotification)

        XCTAssertFalse(wasExecuted)
        XCTAssertEqual(mainQueue.asyncCallCount, 2)
        XCTAssertEqual(notificationCenter.removedObservers.count, 0)
    }

    func testReenqueuingAfterTasksCompleteRestartsApplicationObserver() {
        let (manager, application, notificationCenter, mainQueue) = makeManager(applicationState: .background)

        var executionCount = 0
        manager.enqueue(behavior: .requireAppActive) {
            executionCount += 1
        }

        XCTAssertEqual(notificationCenter.addedObservers.count, 1)
        XCTAssertEqual(notificationCenter.removedObservers.count, 0)
        XCTAssertEqual(mainQueue.asyncCallCount, 1)

        application.applicationState = .active
        notificationCenter.send(name: UIApplication.didBecomeActiveNotification)

        XCTAssertEqual(executionCount, 1)
        XCTAssertEqual(notificationCenter.removedObservers.count, 1)
        XCTAssertEqual(mainQueue.asyncCallCount, 2)

        application.applicationState = .background

        manager.enqueue(behavior: .requireAppActive) {
            executionCount += 1
        }

        XCTAssertEqual(executionCount, 1)
        XCTAssertEqual(notificationCenter.addedObservers.count, 2)
        XCTAssertEqual(notificationCenter.removedObservers.count, 1)
        XCTAssertEqual(mainQueue.asyncCallCount, 3)
    }
    
    func testObserverReAddedWhenNewTaskQueuedAfterQueueEmpties() {
            let (manager, application, notificationCenter, _) = makeManager(applicationState: .background)

            manager.enqueue(behavior: .requireAppActive) {}

            application.applicationState = .active
            notificationCenter.send(name: UIApplication.didBecomeActiveNotification)

            XCTAssertEqual(notificationCenter.addedObservers.count, 1)
            XCTAssertEqual(notificationCenter.removedObservers.count, 1)

            application.applicationState = .background

            var secondTaskExecuted = false
            manager.enqueue(behavior: .requireAppActive) {
                secondTaskExecuted = true
            }

            XCTAssertFalse(secondTaskExecuted)
            XCTAssertEqual(notificationCenter.addedObservers.count, 2)
            XCTAssertEqual(notificationCenter.removedObservers.count, 1)
        }
}
