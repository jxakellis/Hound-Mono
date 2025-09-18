//
//  ConnectivityQueueManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/17/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import Foundation
import XCTest

private final class ConnectivityQueueCancellableStub: ConnectivityQueueCancellable {
    private(set) var cancelCallCount = 0
    var onCancel: (() -> Void)?

    var isCancelled: Bool { cancelCallCount > 0 }

    func cancel() {
        guard isCancelled == false else { return }
        cancelCallCount += 1
        onCancel?()
    }
}

private final class ConnectivityQueueDispatcherStub: ConnectivityQueueDispatching {

    struct ScheduledTask {
        let deadline: DispatchTime
        let work: () -> Void
        let token: ConnectivityQueueCancellableStub
    }

    private(set) var asyncCallCount = 0
    private(set) var asyncAfterCallCount = 0
    private var enqueuedWork: [() -> Void] = []
    private(set) var scheduledTasks: [ScheduledTask] = []

    func async(_ work: @escaping () -> Void) {
        asyncCallCount += 1
        enqueuedWork.append(work)
    }

    func asyncAfter(deadline: DispatchTime, execute work: @escaping () -> Void) -> ConnectivityQueueCancellable {
        asyncAfterCallCount += 1
        let token = ConnectivityQueueCancellableStub()
        let identifier = ObjectIdentifier(token)
        token.onCancel = { [weak self] in
            self?.scheduledTasks.removeAll { ObjectIdentifier($0.token) == identifier }
        }
        scheduledTasks.append(ScheduledTask(deadline: deadline, work: work, token: token))
        return token
    }

    var hasPendingWork: Bool { enqueuedWork.isEmpty == false }

    var scheduledTaskTokens: [ConnectivityQueueCancellableStub] {
        scheduledTasks.map(\.token)
    }

    @discardableResult
    func runNext() -> Bool {
        guard enqueuedWork.isEmpty == false else { return false }
        let work = enqueuedWork.removeFirst()
        work()
        return true
    }

    func runAll() {
        while runNext() {}
    }

    func fireScheduledWork(at index: Int = 0) {
        guard scheduledTasks.indices.contains(index) else { return }
        let task = scheduledTasks.remove(at: index)
        guard task.token.isCancelled == false else { return }
        task.work()
    }
}

private final class ConnectivityStatusObservationStub: ConnectivityStatusObservation {
    private(set) var invalidateCallCount = 0
    var onInvalidate: (() -> Void)?

    func invalidate() {
        guard invalidateCallCount == 0 else { return }
        invalidateCallCount += 1
        onInvalidate?()
    }
}

private final class ConnectivityManagerStub: ConnectivityManaging {
    private(set) var connectivityStatus: ConnectivityStatus
    private(set) var observeCallCount = 0
    private(set) var invalidateCallCount = 0
    private var handler: (() -> Void)?
    private var observation: ConnectivityStatusObservationStub?

    init(status: ConnectivityStatus) {
        connectivityStatus = status
    }

    var isObserving: Bool { observation != nil }

    func observeConnectivityStatus(_ handler: @escaping () -> Void) -> ConnectivityStatusObservation {
        observeCallCount += 1
        self.handler = handler

        let observation = ConnectivityStatusObservationStub()
        observation.onInvalidate = { [weak self, weak observation] in
            guard let self else { return }
            self.invalidateCallCount += 1
            if let observation, self.observation === observation {
                self.observation = nil
            }
            self.handler = nil
        }

        self.observation = observation
        return observation
    }

    func updateStatus(_ status: ConnectivityStatus) {
        connectivityStatus = status
        handler?()
    }
}

private final class ConnectivityDateProviderStub: ConnectivityDateProviding {
    var now: Date

    init(now: Date = Date()) {
        self.now = now
    }
}

final class ConnectivityQueueManagerTests: XCTestCase {

    private enum LocalConstant {
        static let timeout: TimeInterval = 5
    }

    private func makeManager(
        status: ConnectivityStatus = .notDetermined,
        dispatcher: ConnectivityQueueDispatcherStub = ConnectivityQueueDispatcherStub(),
        dateProvider: ConnectivityDateProviderStub = ConnectivityDateProviderStub()
    ) -> (
        manager: ConnectivityQueueManager,
        connectivityManager: ConnectivityManagerStub,
        dispatcher: ConnectivityQueueDispatcherStub,
        dateProvider: ConnectivityDateProviderStub
    ) {
        let connectivityManager = ConnectivityManagerStub(status: status)
        let manager = ConnectivityQueueManager(
            dependencies: ConnectivityQueueManagerDependencies(
                connectivityManager: connectivityManager,
                dispatcher: dispatcher,
                dateProvider: dateProvider
            )
        )
        return (manager, connectivityManager, dispatcher, dateProvider)
    }

    func testWaitForNoneExecutesImmediately() {
        let (manager, connectivityManager, dispatcher, _) = makeManager(status: .notDetermined)

        var callCount = 0
        manager.enqueue(connectivityBehavior: .waitForNone) {
            callCount += 1
        }

        XCTAssertEqual(callCount, 1)
        XCTAssertEqual(dispatcher.asyncCallCount, 0)
        XCTAssertEqual(dispatcher.asyncAfterCallCount, 0)
        XCTAssertEqual(connectivityManager.observeCallCount, 0)
    }

    func testImmediateExecutionWhenStatusAlreadySatisfied() {
        let (manager, connectivityManager, dispatcher, _) = makeManager(status: .connected)

        var callCount = 0
        manager.enqueue(connectivityBehavior: .waitForConnected) {
            callCount += 1
        }

        XCTAssertEqual(callCount, 1)
        XCTAssertEqual(dispatcher.asyncCallCount, 0)
        XCTAssertEqual(connectivityManager.observeCallCount, 0)
    }

    func testImmediateExecutionWhenStatusAlreadyNotConnected() {
        let (manager, connectivityManager, dispatcher, _) = makeManager(status: .notConnected)

        var callCount = 0
        manager.enqueue(connectivityBehavior: .waitForNotConnected) {
            callCount += 1
        }

        XCTAssertEqual(callCount, 1)
        XCTAssertEqual(dispatcher.asyncCallCount, 0)
        XCTAssertEqual(connectivityManager.observeCallCount, 0)
    }

    func testQueuedTaskExecutesWhenConnectivityBecomesAvailable() {
        let dispatcher = ConnectivityQueueDispatcherStub()
        let (manager, connectivityManager, _, _) = makeManager(status: .notConnected, dispatcher: dispatcher)

        var callCount = 0
        manager.enqueue(connectivityBehavior: .waitForConnected) {
            callCount += 1
        }

        XCTAssertEqual(callCount, 0)
        XCTAssertEqual(dispatcher.asyncCallCount, 1)

        dispatcher.runAll()
        XCTAssertEqual(callCount, 0)
        XCTAssertEqual(connectivityManager.observeCallCount, 1)
        XCTAssertTrue(connectivityManager.isObserving)

        connectivityManager.updateStatus(.connected)
        XCTAssertEqual(dispatcher.asyncCallCount, 2)

        dispatcher.runAll()
        XCTAssertEqual(callCount, 1)
        XCTAssertEqual(connectivityManager.invalidateCallCount, 1)
        XCTAssertFalse(connectivityManager.isObserving)
    }

    func testQueuedTaskExecutesWhenConnectivityBecomesUnavailable() {
        let dispatcher = ConnectivityQueueDispatcherStub()
        let (manager, connectivityManager, _, _) = makeManager(status: .connected, dispatcher: dispatcher)

        var callCount = 0
        manager.enqueue(connectivityBehavior: .waitForNotConnected) {
            callCount += 1
        }

        XCTAssertEqual(callCount, 0)
        XCTAssertEqual(dispatcher.asyncCallCount, 1)

        dispatcher.runAll()
        XCTAssertEqual(connectivityManager.observeCallCount, 1)
        XCTAssertTrue(connectivityManager.isObserving)

        connectivityManager.updateStatus(.notConnected)
        XCTAssertEqual(dispatcher.asyncCallCount, 2)

        dispatcher.runAll()
        XCTAssertEqual(callCount, 1)
        XCTAssertEqual(connectivityManager.invalidateCallCount, 1)
        XCTAssertFalse(connectivityManager.isObserving)
    }

    func testQueuedTaskDoesNotExecuteForNotDeterminedStatus() {
        let dispatcher = ConnectivityQueueDispatcherStub()
        let (manager, connectivityManager, _, _) = makeManager(status: .notConnected, dispatcher: dispatcher)

        var callCount = 0
        manager.enqueue(connectivityBehavior: .waitForConnected) {
            callCount += 1
        }

        dispatcher.runAll()
        connectivityManager.updateStatus(.notDetermined)
        dispatcher.runAll()

        XCTAssertEqual(callCount, 0)
        XCTAssertEqual(connectivityManager.invalidateCallCount, 0)
        XCTAssertTrue(connectivityManager.isObserving)
    }

    func testTimeoutExecutesTaskWhenConnectivityDoesNotChange() {
        let dispatcher = ConnectivityQueueDispatcherStub()
        let (manager, connectivityManager, _, _) = makeManager(status: .notConnected, dispatcher: dispatcher)

        var callCount = 0
        manager.enqueue(connectivityBehavior: .waitForConnected, timeout: LocalConstant.timeout) {
            callCount += 1
        }

        dispatcher.runAll()
        XCTAssertEqual(dispatcher.scheduledTaskTokens.count, 1)

        dispatcher.fireScheduledWork()
        dispatcher.runAll()

        XCTAssertEqual(callCount, 1)
        XCTAssertEqual(connectivityManager.invalidateCallCount, 1)
        XCTAssertTrue(dispatcher.scheduledTaskTokens.isEmpty)
    }

    func testTimeoutIsCancelledWhenTaskExecutesBeforeDeadline() {
        let dispatcher = ConnectivityQueueDispatcherStub()
        let (manager, connectivityManager, _, _) = makeManager(status: .notConnected, dispatcher: dispatcher)

        var callOrder: [Int] = []
        manager.enqueue(connectivityBehavior: .waitForConnected, timeout: LocalConstant.timeout) {
            callOrder.append(1)
        }

        dispatcher.runAll()

        guard let token = dispatcher.scheduledTaskTokens.first else {
            XCTFail("Expected scheduled timeout token")
            return
        }

        connectivityManager.updateStatus(.connected)
        dispatcher.runAll()

        XCTAssertEqual(callOrder, [1])
        XCTAssertEqual(token.cancelCallCount, 1)
        XCTAssertTrue(dispatcher.scheduledTaskTokens.isEmpty)
        XCTAssertEqual(connectivityManager.invalidateCallCount, 1)
    }
    
    func testImmediateExecutionWhenStatusBecomesSatisfiedBeforeQueueProcesses() {
            let dispatcher = ConnectivityQueueDispatcherStub()
            let (manager, connectivityManager, _, _) = makeManager(status: .notConnected, dispatcher: dispatcher)

            var callCount = 0
            manager.enqueue(connectivityBehavior: .waitForConnected) {
                callCount += 1
            }

            connectivityManager.updateStatus(.connected)
            XCTAssertEqual(callCount, 0)

            dispatcher.runAll()

            XCTAssertEqual(callCount, 1)
            XCTAssertEqual(dispatcher.asyncCallCount, 1)
            XCTAssertEqual(dispatcher.asyncAfterCallCount, 0)
            XCTAssertEqual(connectivityManager.observeCallCount, 0)
            XCTAssertTrue(dispatcher.scheduledTaskTokens.isEmpty)
        }

    func testMultipleQueuedTasksExecuteInOrder() {
        let dispatcher = ConnectivityQueueDispatcherStub()
        let (manager, connectivityManager, _, _) = makeManager(status: .notDetermined, dispatcher: dispatcher)

        var executedOrder: [Int] = []
        manager.enqueue(connectivityBehavior: .waitForConnected) {
            executedOrder.append(1)
        }
        manager.enqueue(connectivityBehavior: .waitForConnected) {
            executedOrder.append(2)
        }

        dispatcher.runAll()
        XCTAssertEqual(connectivityManager.observeCallCount, 1)

        connectivityManager.updateStatus(.connected)
        dispatcher.runAll()

        XCTAssertEqual(executedOrder, [1, 2])
        XCTAssertEqual(connectivityManager.invalidateCallCount, 1)
    }

    func testTasksExecuteOnlyWhenStatusMatchesBehavior() {
        let dispatcher = ConnectivityQueueDispatcherStub()
        let (manager, connectivityManager, _, _) = makeManager(status: .notDetermined, dispatcher: dispatcher)

        var executedOrder: [ConnectivityQueueBehavior] = []
        manager.enqueue(connectivityBehavior: .waitForConnected) {
            executedOrder.append(.waitForConnected)
        }
        manager.enqueue(connectivityBehavior: .waitForNotConnected) {
            executedOrder.append(.waitForNotConnected)
        }

        dispatcher.runAll()

        connectivityManager.updateStatus(.connected)
        dispatcher.runAll()
        XCTAssertEqual(executedOrder, [.waitForConnected])
        XCTAssertEqual(connectivityManager.invalidateCallCount, 0)

        connectivityManager.updateStatus(.notConnected)
        dispatcher.runAll()
        XCTAssertEqual(executedOrder, [.waitForConnected, .waitForNotConnected])
        XCTAssertEqual(connectivityManager.invalidateCallCount, 1)
    }

    func testQueuedTaskExecutesImmediatelyWhenStatusChangesBeforeProcessing() {
        let dispatcher = ConnectivityQueueDispatcherStub()
        let (manager, connectivityManager, _, _) = makeManager(status: .notConnected, dispatcher: dispatcher)

        var callCount = 0
        manager.enqueue(connectivityBehavior: .waitForConnected) {
            callCount += 1
        }

        connectivityManager.updateStatus(.connected)

        XCTAssertEqual(callCount, 0)
        XCTAssertEqual(dispatcher.asyncCallCount, 1)
        XCTAssertEqual(connectivityManager.observeCallCount, 0)

        dispatcher.runAll()

        XCTAssertEqual(callCount, 1)
        XCTAssertEqual(dispatcher.asyncCallCount, 1)
        XCTAssertEqual(connectivityManager.observeCallCount, 0)
        XCTAssertEqual(connectivityManager.invalidateCallCount, 0)
        XCTAssertTrue(dispatcher.scheduledTaskTokens.isEmpty)
    }

    func testObservationStartsOnceForMultipleEnqueues() {
        let dispatcher = ConnectivityQueueDispatcherStub()
        let (manager, connectivityManager, _, _) = makeManager(status: .notDetermined, dispatcher: dispatcher)

        manager.enqueue(connectivityBehavior: .waitForConnected, timeout: LocalConstant.timeout) {}
        manager.enqueue(connectivityBehavior: .waitForConnected, timeout: LocalConstant.timeout) {}

        dispatcher.runAll()
        XCTAssertEqual(connectivityManager.observeCallCount, 1)
        XCTAssertEqual(dispatcher.scheduledTaskTokens.count, 2)

        connectivityManager.updateStatus(.connected)
        dispatcher.runAll()
        XCTAssertEqual(connectivityManager.invalidateCallCount, 1)
        XCTAssertTrue(dispatcher.scheduledTaskTokens.isEmpty)
    }

    func testTimeoutDoesNotStopObservationWhenOtherTasksRemainQueued() {
        let dispatcher = ConnectivityQueueDispatcherStub()
        let (manager, connectivityManager, _, _) = makeManager(status: .notConnected, dispatcher: dispatcher)

        var executionOrder: [Int] = []
        manager.enqueue(connectivityBehavior: .waitForConnected, timeout: LocalConstant.timeout) {
            executionOrder.append(1)
        }
        manager.enqueue(connectivityBehavior: .waitForConnected, timeout: LocalConstant.timeout) {
            executionOrder.append(2)
        }

        dispatcher.runAll()
        XCTAssertEqual(connectivityManager.observeCallCount, 1)
        XCTAssertEqual(dispatcher.scheduledTaskTokens.count, 2)

        dispatcher.fireScheduledWork(at: 0)
        dispatcher.runAll()

        XCTAssertEqual(executionOrder, [1])
        XCTAssertEqual(connectivityManager.invalidateCallCount, 0)
        XCTAssertEqual(dispatcher.scheduledTaskTokens.count, 1)
        XCTAssertTrue(connectivityManager.isObserving)

        connectivityManager.updateStatus(.connected)
        dispatcher.runAll()

        XCTAssertEqual(executionOrder, [1, 2])
        XCTAssertEqual(connectivityManager.invalidateCallCount, 1)
        XCTAssertFalse(connectivityManager.isObserving)
        XCTAssertTrue(dispatcher.scheduledTaskTokens.isEmpty)
    }
}

