//
//  RateLimitManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

private final class DataTaskMainQueueStub: DataTaskMainQueueScheduling {
    struct ScheduledInvocation {
        let delay: TimeInterval
        let block: () -> Void
    }
    
    private var queue: [() -> Void] = []
    private(set) var scheduledInvocations: [ScheduledInvocation] = []
    private var isProcessingQueue = false
    
    func async(_ block: @escaping () -> Void) {
        queue.append(block)
        processQueueIfNeeded()
    }
    
    func async(after delay: TimeInterval, _ block: @escaping () -> Void) {
        scheduledInvocations.append(ScheduledInvocation(delay: delay, block: block))
    }
    
    func runScheduledInvocation(at index: Int = 0) {
        let invocation = scheduledInvocations.remove(at: index)
        async(invocation.block)
    }
    
    private func processQueueIfNeeded() {
        guard isProcessingQueue == false else { return }
        isProcessingQueue = true
        while queue.isEmpty == false {
            let block = queue.removeFirst()
            block()
        }
        isProcessingQueue = false
    }
}

private final class AppReadyHandlerStub: DataTaskAppReadyHandling {
    struct Invocation {
        let appReadyBehavior: AppReadyBehavior
        let connectivityBehavior: AppReadyConnectivityBehavior
    }

    private(set) var performCalls: [Invocation] = []
    private var queuedTasks: [() -> Void] = []
    var isReady: Bool
    private let executionQueue: DataTaskMainQueueScheduling
    
    init(isReady: Bool = true, executionQueue: DataTaskMainQueueScheduling) {
        self.isReady = isReady
        self.executionQueue = executionQueue
    }
    
    func performOnceDeterminedConnectivity(
        appReadyBehavior: AppReadyBehavior,
        connectivityBehavior: AppReadyConnectivityBehavior,
        _ task: @escaping () -> Void
    ) {
        performCalls.append(
            Invocation(
                appReadyBehavior: appReadyBehavior,
                connectivityBehavior: connectivityBehavior
            )
        )
        if isReady {
            executionQueue.async(task)
        }
        else {
            queuedTasks.append(task)
        }
    }
    
    func markReady() {
        isReady = true
        guard queuedTasks.isEmpty == false else { return }
        let tasks = queuedTasks
        queuedTasks.removeAll()
        for task in tasks {
            executionQueue.async(task)
        }
    }
}

private final class DateProviderStub: DataTaskDateProviding {
    var now: Date
    
    init(now: Date) {
        self.now = now
    }
    
    func advance(by interval: TimeInterval) {
        now = now.addingTimeInterval(interval)
    }
}

private final class DataTaskStub: DataTaskPerforming {
    let taskIdentifier: Int
    private var internalState: URLSessionTask.State
    private(set) var resumeCount: Int = 0
    var originalRequest: URLRequest?
    
    init(taskIdentifier: Int, originalRequest: URLRequest? = nil, initialState: URLSessionTask.State = .suspended) {
        self.taskIdentifier = taskIdentifier
        self.originalRequest = originalRequest
        internalState = initialState
    }
    
    var state: URLSessionTask.State { internalState }
    
    func resume() {
        resumeCount += 1
        internalState = .running
    }
    
    func resetToSuspended() {
        internalState = .suspended
    }
}

final class RateLimitManagerTests: XCTestCase {
    private enum TestConstant {
        static let baseDate = Date(timeIntervalSince1970: 1_700_000_000)
        static let evaluationPeriod: TimeInterval = 5.0
        static let timeoutPeriod: TimeInterval = 8.0
        static let requestsPerPeriod = 3
        static let floatingPointTolerance: TimeInterval = 0.0001
    }
    
    private func makeManager(
        configuration: RateLimitManagerConfiguration,
        mainQueue: DataTaskMainQueueStub,
        dateProvider: DateProviderStub,
        appReady: AppReadyHandlerStub
    ) -> RateLimitManager {
        return RateLimitManager(
            dependencies: RateLimitManagerDependencies(
                appReadyHandler: appReady,
                mainQueue: mainQueue,
                dateProvider: dateProvider
            ),
            configuration: configuration
        )
    }
    
    private func makeConfiguration(
        requestsPerTimePeriod: Int = TestConstant.requestsPerPeriod,
        rateLimitEvaluationTimePeriod: TimeInterval = TestConstant.evaluationPeriod,
        rateLimitTimeOutTimePeriod: TimeInterval = TestConstant.timeoutPeriod
    ) -> RateLimitManagerConfiguration {
        return RateLimitManagerConfiguration(
            requestsPerTimePeriod: requestsPerTimePeriod,
            rateLimitEvaluationTimePeriod: rateLimitEvaluationTimePeriod,
            rateLimitTimeOutTimePeriod: rateLimitTimeOutTimePeriod
        )
    }
    
    private func assertAppReadyCallsProceedWhileOffline(
        _ invocations: [AppReadyHandlerStub.Invocation],
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(
            invocations.allSatisfy { invocation in
                invocation.appReadyBehavior == .anyAppState &&
                    invocation.connectivityBehavior == .proceedWhenOffline
            },
            file: file,
            line: line
        )
    }

    private func assertImmediateResumeWithoutScheduling(
        evaluationPeriod: TimeInterval,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let configuration = makeConfiguration(
            requestsPerTimePeriod: 1,
            rateLimitEvaluationTimePeriod: evaluationPeriod
        )
        let manager = makeManager(
            configuration: configuration,
            mainQueue: mainQueue,
            dateProvider: dateProvider,
            appReady: appReady
        )

        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: firstTask)

        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: secondTask)

        XCTAssertEqual(secondTask.resumeCount, 1, file: file, line: line)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty, file: file, line: line)
        XCTAssertTrue(manager.taskQueue.isEmpty, file: file, line: line)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1, file: file, line: line)
        if let lastRequestDate = manager.houndServerRequestDates.last {
            XCTAssertEqual(
                lastRequestDate.timeIntervalSince1970,
                TestConstant.baseDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance,
                file: file,
                line: line
            )
        }
        XCTAssertEqual(appReady.performCalls.count, 4, file: file, line: line)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls, file: file, line: line)
    }
    
    func testEnqueueTaskResumesSuspendedTasksWhenReady() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let configuration = makeConfiguration()
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        let firstTask = DataTaskStub(taskIdentifier: 1)
        let secondTask = DataTaskStub(taskIdentifier: 2)
        
        manager.enqueueTask(dataTask: firstTask)
        dateProvider.advance(by: 1.0)
        manager.enqueueTask(dataTask: secondTask)
        
        XCTAssertEqual(firstTask.resumeCount, 1)
        XCTAssertEqual(secondTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates, [TestConstant.baseDate, TestConstant.baseDate.addingTimeInterval(1.0)])
        
        manager.enqueueTask(dataTask: firstTask)
        XCTAssertEqual(firstTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        
        XCTAssertEqual(appReady.performCalls.count, 4)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testEnqueueTaskWaitsUntilAppReadyBeforeResuming() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(isReady: false, executionQueue: mainQueue)
        let configuration = makeConfiguration()
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: firstTask)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(firstTask.resumeCount, 0)
        
        manager.enqueueTask(dataTask: firstTask)
        XCTAssertEqual(manager.taskQueue.count, 1)
        
        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: secondTask)
        XCTAssertEqual(manager.taskQueue.count, 2)
        XCTAssertEqual(secondTask.resumeCount, 0)
        
        dateProvider.advance(by: 2.0)
        appReady.markReady()
        
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(firstTask.resumeCount, 1)
        XCTAssertEqual(secondTask.resumeCount, 1)
        XCTAssertEqual(manager.houndServerRequestDates.count, 2)
        XCTAssertEqual(appReady.performCalls.count, 4)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testAppReadinessDelayClearsRateLimitWindowBeforeResuming() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let configuration = makeConfiguration(
            requestsPerTimePeriod: 1,
            rateLimitEvaluationTimePeriod: TestConstant.evaluationPeriod
        )
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)

        let initialTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: initialTask)
        
        XCTAssertEqual(initialTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        
        appReady.isReady = false
        
        let initialAdvance: TimeInterval = 1.0
        dateProvider.advance(by: initialAdvance)
        
        let delayedTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: delayedTask)
        
        XCTAssertEqual(delayedTask.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        
        let readinessBuffer: TimeInterval = 1.0
        let readinessDelay = TestConstant.evaluationPeriod + readinessBuffer
        dateProvider.advance(by: readinessDelay)
        
        appReady.markReady()
        
        XCTAssertEqual(initialTask.resumeCount, 1)
        XCTAssertEqual(delayedTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let recordedDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(initialAdvance + readinessDelay)
            XCTAssertEqual(
                recordedDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        
        XCTAssertEqual(appReady.performCalls.count, 4)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }

    func testAppReadyTransitionWhileRateLimitActiveSchedulesDelay() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let configuration = makeConfiguration(
            requestsPerTimePeriod: 1,
            rateLimitEvaluationTimePeriod: TestConstant.evaluationPeriod
        )
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)

        let initialTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: initialTask)

        XCTAssertEqual(initialTask.resumeCount, 1)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let firstRecordedDate = manager.houndServerRequestDates.first {
            XCTAssertEqual(
                firstRecordedDate.timeIntervalSince1970,
                TestConstant.baseDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        XCTAssertEqual(appReady.performCalls.count, 2)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)

        appReady.isReady = false

        let readinessDelay: TimeInterval = 1.0
        let expectedDelay = TestConstant.evaluationPeriod - readinessDelay
        XCTAssertGreaterThan(expectedDelay, 0.0)
        dateProvider.advance(by: readinessDelay)

        let delayedTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: delayedTask)

        XCTAssertEqual(delayedTask.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertTrue(manager.taskQueue.first === delayedTask)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        XCTAssertEqual(appReady.performCalls.count, 3)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)

        appReady.markReady()

        XCTAssertEqual(delayedTask.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)
        XCTAssertEqual(appReady.performCalls.count, 3)
        guard let scheduledInvocation = mainQueue.scheduledInvocations.first else {
            return XCTFail("Expected scheduled invocation to be queued when rate limit still active after app becomes ready")
        }
        XCTAssertEqual(scheduledInvocation.delay, expectedDelay, accuracy: TestConstant.floatingPointTolerance)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)

        dateProvider.advance(by: expectedDelay)
        mainQueue.runScheduledInvocation()

        XCTAssertEqual(delayedTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let recordedDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(readinessDelay + expectedDelay)
            XCTAssertEqual(
                recordedDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        XCTAssertEqual(appReady.performCalls.count, 5)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testAppReadinessDelayShorterThanEvaluationSchedulesRateLimit() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let configuration = makeConfiguration(
            requestsPerTimePeriod: 1,
            rateLimitEvaluationTimePeriod: TestConstant.evaluationPeriod
        )
        let manager = makeManager(
            configuration: configuration,
            mainQueue: mainQueue,
            dateProvider: dateProvider,
            appReady: appReady
        )

        let initialTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: initialTask)

        XCTAssertEqual(initialTask.resumeCount, 1)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)

        appReady.isReady = false

        let readinessDelay: TimeInterval = 1.0
        XCTAssertLessThan(readinessDelay, TestConstant.evaluationPeriod)
        dateProvider.advance(by: readinessDelay)

        let pendingTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: pendingTask)

        XCTAssertEqual(pendingTask.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)

        appReady.markReady()

        let expectedDelay = TestConstant.evaluationPeriod - readinessDelay
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)
        guard let scheduledInvocation = mainQueue.scheduledInvocations.first else {
            return XCTFail("Expected scheduled invocation when app becomes ready while rate limit still active")
        }
        XCTAssertEqual(scheduledInvocation.delay, expectedDelay, accuracy: TestConstant.floatingPointTolerance)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(pendingTask.resumeCount, 0)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)

        dateProvider.advance(by: expectedDelay)
        mainQueue.runScheduledInvocation()

        XCTAssertEqual(pendingTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let recordedDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(TestConstant.evaluationPeriod)
            XCTAssertEqual(
                recordedDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }

        XCTAssertEqual(appReady.performCalls.count, 5)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }

    func testEnqueueTaskRequiresSuspendedStateAndAvoidsDuplicates() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(isReady: false, executionQueue: mainQueue)
        let configuration = makeConfiguration()
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        let suspendedTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: suspendedTask)
        XCTAssertEqual(manager.taskQueue.count, 1)
        
        manager.enqueueTask(dataTask: suspendedTask)
        XCTAssertEqual(manager.taskQueue.count, 1)
        
        let duplicateTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: duplicateTask)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertTrue(manager.taskQueue.first === suspendedTask)
        
        let runningTask = DataTaskStub(taskIdentifier: 2, initialState: .running)
        manager.enqueueTask(dataTask: runningTask)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(runningTask.resumeCount, 0)
        
        appReady.markReady()
        
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(suspendedTask.resumeCount, 1)
        XCTAssertEqual(duplicateTask.resumeCount, 0)
        XCTAssertEqual(runningTask.resumeCount, 0)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testEnqueueTaskIgnoresCancelingAndCompletedStatesUntilSuspended() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let configuration = makeConfiguration()
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        let cancelingTask = DataTaskStub(taskIdentifier: 1, initialState: .canceling)
        manager.enqueueTask(dataTask: cancelingTask)
        
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(cancelingTask.resumeCount, 0)
        XCTAssertTrue(appReady.performCalls.isEmpty)
        
        cancelingTask.resetToSuspended()
        manager.enqueueTask(dataTask: cancelingTask)
        
        XCTAssertEqual(cancelingTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let firstRecordedDate = manager.houndServerRequestDates.first {
            XCTAssertEqual(
                firstRecordedDate.timeIntervalSince1970,
                TestConstant.baseDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        
        let completedTask = DataTaskStub(taskIdentifier: 2, initialState: .completed)
        manager.enqueueTask(dataTask: completedTask)
        
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(completedTask.resumeCount, 0)
        
        dateProvider.advance(by: 1.0)
        completedTask.resetToSuspended()
        manager.enqueueTask(dataTask: completedTask)
        
        XCTAssertEqual(completedTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 2)
        if let firstRecordedDate = manager.houndServerRequestDates.first {
            XCTAssertEqual(
                firstRecordedDate.timeIntervalSince1970,
                TestConstant.baseDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        if let lastRequestDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(1.0)
            XCTAssertEqual(
                lastRequestDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testZeroRequestsPerPeriodResumesTasksImmediately() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let configuration = makeConfiguration(requestsPerTimePeriod: 0)
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: firstTask)
        
        XCTAssertEqual(firstTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(manager.houndServerRequestDates.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        
        dateProvider.advance(by: 1.0)
        
        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: secondTask)
        
        XCTAssertEqual(secondTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(manager.houndServerRequestDates.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testNegativeRequestsPerPeriodResumesTasksImmediately() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let negativeRequestsPerPeriod = -1
        let configuration = makeConfiguration(requestsPerTimePeriod: negativeRequestsPerPeriod)
        let manager = makeManager(
            configuration: configuration,
            mainQueue: mainQueue,
            dateProvider: dateProvider,
            appReady: appReady
        )

        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: firstTask)

        XCTAssertEqual(firstTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(manager.houndServerRequestDates.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)

        dateProvider.advance(by: 1.0)

        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: secondTask)

        XCTAssertEqual(secondTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(manager.houndServerRequestDates.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testCooldownDelayRespectedWhenRequestsPerPeriodZero() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let configuration = makeConfiguration(requestsPerTimePeriod: 0)
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        manager.lastDateRateLimitReceived = TestConstant.baseDate
        
        let task = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: task)
        
        XCTAssertEqual(task.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(appReady.performCalls.count, 1)
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)
        guard let scheduled = mainQueue.scheduledInvocations.first else {
            return XCTFail("Expected scheduled invocation for cooldown delay when rate limit active")
        }
        XCTAssertEqual(scheduled.delay, TestConstant.timeoutPeriod, accuracy: TestConstant.floatingPointTolerance)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
        
        dateProvider.advance(by: TestConstant.timeoutPeriod)
        mainQueue.runScheduledInvocation()
        
        XCTAssertEqual(task.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertTrue(manager.houndServerRequestDates.isEmpty)
        XCTAssertNil(manager.lastDateRateLimitReceived)
        XCTAssertEqual(appReady.performCalls.count, 3)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testZeroEvaluationPeriodAllowsImmediateResumption() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let configuration = makeConfiguration(rateLimitEvaluationTimePeriod: 0.0)
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: firstTask)
        
        XCTAssertEqual(firstTask.resumeCount, 1)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let firstRequestDate = manager.houndServerRequestDates.first {
            XCTAssertEqual(
                firstRequestDate.timeIntervalSince1970,
                TestConstant.baseDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        
        dateProvider.advance(by: 1.0)
        
        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: secondTask)
        
        XCTAssertEqual(secondTask.resumeCount, 1)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let lastRequestDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(1.0)
            XCTAssertEqual(
                lastRequestDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testNegativeEvaluationPeriodAllowsImmediateResumption() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let negativeEvaluationPeriod: TimeInterval = -1.0
        let configuration = makeConfiguration(rateLimitEvaluationTimePeriod: negativeEvaluationPeriod)
        let manager = makeManager(
            configuration: configuration,
            mainQueue: mainQueue,
            dateProvider: dateProvider,
            appReady: appReady
        )

        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: firstTask)

        XCTAssertEqual(firstTask.resumeCount, 1)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let firstRequestDate = manager.houndServerRequestDates.first {
            XCTAssertEqual(
                firstRequestDate.timeIntervalSince1970,
                TestConstant.baseDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)

        dateProvider.advance(by: 1.0)

        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: secondTask)

        XCTAssertEqual(secondTask.resumeCount, 1)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let lastRequestDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(1.0)
            XCTAssertEqual(
                lastRequestDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testImmediateResumeWhenDelayBelowThreshold() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let immediateThreshold = RateLimitManager.Constant.immediateResumeDelayThreshold
        let desiredDelay = immediateThreshold / 2.0
        let evaluationPeriod = desiredDelay * 1.5
        let elapsedInterval = evaluationPeriod - desiredDelay
        let configuration = makeConfiguration(
            requestsPerTimePeriod: 1,
            rateLimitEvaluationTimePeriod: evaluationPeriod
        )
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: firstTask)
        
        dateProvider.advance(by: elapsedInterval)
        
        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: secondTask)
        
        XCTAssertEqual(secondTask.resumeCount, 1)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let lastRequestDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(elapsedInterval)
            XCTAssertEqual(
                lastRequestDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testImmediateResumeWhenDelayEqualsThreshold() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let immediateThreshold = RateLimitManager.Constant.immediateResumeDelayThreshold
        let margin: TimeInterval = 0.05
        let configuration = makeConfiguration(
            requestsPerTimePeriod: 1,
            rateLimitEvaluationTimePeriod: immediateThreshold + margin
        )
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)

        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: firstTask)

        dateProvider.advance(by: margin)

        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: secondTask)

        XCTAssertEqual(secondTask.resumeCount, 1)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let lastRequestDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(margin)
            XCTAssertEqual(
                lastRequestDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }

    func testDelayAtOrWithinToleranceDoesNotScheduleInvocation() {
        let immediateThreshold = RateLimitManager.Constant.immediateResumeDelayThreshold
        let tolerance = RateLimitManager.Constant.delayComparisonTolerance
        let evaluationPeriods = [
            immediateThreshold + (tolerance / 2.0),
            immediateThreshold + tolerance
        ]

        for evaluationPeriod in evaluationPeriods {
            assertImmediateResumeWithoutScheduling(evaluationPeriod: evaluationPeriod)
        }
    }

    func testDelaySlightlyAboveImmediateThresholdSchedulesInvocation() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let immediateThreshold = RateLimitManager.Constant.immediateResumeDelayThreshold
        let tolerance = RateLimitManager.Constant.delayComparisonTolerance
        let additionalDelay = tolerance * 2.0
        let evaluationPeriod = immediateThreshold + additionalDelay
        let configuration = makeConfiguration(
            requestsPerTimePeriod: 1,
            rateLimitEvaluationTimePeriod: evaluationPeriod
        )
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)

        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: firstTask)

        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: secondTask)

        XCTAssertEqual(secondTask.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)
        if let scheduled = mainQueue.scheduledInvocations.first {
            XCTAssertEqual(
                scheduled.delay,
                evaluationPeriod,
                accuracy: TestConstant.floatingPointTolerance
            )
        }

        dateProvider.advance(by: evaluationPeriod)
        mainQueue.runScheduledInvocation()

        XCTAssertEqual(secondTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let lastRequestDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(evaluationPeriod)
            XCTAssertEqual(
                lastRequestDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        XCTAssertEqual(appReady.performCalls.count, 5)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }

    func testScheduledDelayWaitsForAppReadyBeforeResuming() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let configuration = makeConfiguration(
            requestsPerTimePeriod: 1,
            rateLimitEvaluationTimePeriod: TestConstant.evaluationPeriod
        )
        let manager = makeManager(
            configuration: configuration,
            mainQueue: mainQueue,
            dateProvider: dateProvider,
            appReady: appReady
        )

        let immediateTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: immediateTask)

        let delayedTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: delayedTask)

        XCTAssertEqual(delayedTask.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)

        appReady.isReady = false

        let evaluationDelay = TestConstant.evaluationPeriod
        dateProvider.advance(by: evaluationDelay)
        mainQueue.runScheduledInvocation()

        XCTAssertEqual(delayedTask.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(appReady.performCalls.count, 4)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)

        appReady.markReady()

        XCTAssertEqual(delayedTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let recordedDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(evaluationDelay)
            XCTAssertEqual(
                recordedDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }

        XCTAssertEqual(appReady.performCalls.count, 5)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }

    func testDelayDoesNotScheduleMultipleInvocationsWhileWaiting() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let delayInterval: TimeInterval = 4.0
        let configuration = makeConfiguration(
            requestsPerTimePeriod: 1,
            rateLimitEvaluationTimePeriod: delayInterval
        )
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: firstTask)
        XCTAssertEqual(firstTask.resumeCount, 1)
        
        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: secondTask)
        
        XCTAssertEqual(secondTask.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)
        
        let thirdTask = DataTaskStub(taskIdentifier: 3)
        manager.enqueueTask(dataTask: thirdTask)
        
        XCTAssertEqual(manager.taskQueue.count, 2)
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)
        
        guard let scheduled = mainQueue.scheduledInvocations.first else {
            return XCTFail("Expected scheduled invocation to be queued")
        }
        XCTAssertEqual(scheduled.delay, delayInterval, accuracy: TestConstant.floatingPointTolerance)
        
        dateProvider.advance(by: delayInterval)
        mainQueue.runScheduledInvocation()
        
        XCTAssertEqual(secondTask.resumeCount, 1)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)
        
        guard let nextScheduled = mainQueue.scheduledInvocations.first else {
            return XCTFail("Expected second scheduled invocation after processing queued tasks")
        }
        XCTAssertEqual(nextScheduled.delay, delayInterval, accuracy: TestConstant.floatingPointTolerance)
        
        dateProvider.advance(by: delayInterval)
        mainQueue.runScheduledInvocation()
        
        XCTAssertEqual(thirdTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let lastRequestDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(delayInterval * 2.0)
            XCTAssertEqual(
                lastRequestDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testRateLimitReceivedDuringPendingDelaySchedulesCooldown() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let rateLimitPeriod: TimeInterval = 6.0
        let cooldownPeriod: TimeInterval = 4.0
        let preCooldownElapsed: TimeInterval = 2.0
        let configuration = makeConfiguration(
            requestsPerTimePeriod: 2,
            rateLimitEvaluationTimePeriod: rateLimitPeriod,
            rateLimitTimeOutTimePeriod: cooldownPeriod
        )
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        let firstTask = DataTaskStub(taskIdentifier: 0)
        manager.enqueueTask(dataTask: firstTask)
        
        XCTAssertEqual(firstTask.resumeCount, 1)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        
        dateProvider.advance(by: 1.0)
        let secondTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: secondTask)
        
        XCTAssertEqual(secondTask.resumeCount, 1)
        XCTAssertEqual(manager.houndServerRequestDates.count, 2)
        
        let rateLimitedTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: rateLimitedTask)
        
        XCTAssertEqual(rateLimitedTask.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)
        guard let initialInvocation = mainQueue.scheduledInvocations.first else {
            return XCTFail("Expected initial scheduled invocation for rate limit delay")
        }
        let expectedRateLimitDelay = rateLimitPeriod - 1.0
        XCTAssertEqual(initialInvocation.delay, expectedRateLimitDelay, accuracy: TestConstant.floatingPointTolerance)
        
        dateProvider.advance(by: preCooldownElapsed)
        let rateLimitReceivedDate = dateProvider.now
        manager.lastDateRateLimitReceived = rateLimitReceivedDate
        
        dateProvider.advance(by: expectedRateLimitDelay - preCooldownElapsed)
        mainQueue.runScheduledInvocation()
        
        XCTAssertEqual(rateLimitedTask.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertTrue(manager.taskQueue.first === rateLimitedTask)
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)
        guard let cooldownInvocation = mainQueue.scheduledInvocations.first else {
            return XCTFail("Expected cooldown invocation after rate limit received during delay")
        }
        let elapsedSinceRateLimit = expectedRateLimitDelay - preCooldownElapsed
        let expectedRemainingCooldown = cooldownPeriod - elapsedSinceRateLimit
        XCTAssertGreaterThan(expectedRemainingCooldown, 0.0)
        XCTAssertEqual(cooldownInvocation.delay, expectedRemainingCooldown, accuracy: TestConstant.floatingPointTolerance)
        XCTAssertEqual(
            manager.lastDateRateLimitReceived?.timeIntervalSince1970 ?? 0.0,
            rateLimitReceivedDate.timeIntervalSince1970,
            accuracy: TestConstant.floatingPointTolerance
        )
        XCTAssertEqual(manager.houndServerRequestDates.count, 2)
        
        dateProvider.advance(by: expectedRemainingCooldown)
        mainQueue.runScheduledInvocation()
        
        XCTAssertEqual(rateLimitedTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertNil(manager.lastDateRateLimitReceived)
        XCTAssertEqual(manager.houndServerRequestDates.count, 2)
        if let firstRecordedDate = manager.houndServerRequestDates.first {
            let expectedFirstDate = TestConstant.baseDate.addingTimeInterval(1.0)
            XCTAssertEqual(
                firstRecordedDate.timeIntervalSince1970,
                expectedFirstDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        if let lastRecordedDate = manager.houndServerRequestDates.last {
            let expectedLastDate = TestConstant.baseDate.addingTimeInterval(1.0 + expectedRateLimitDelay + expectedRemainingCooldown)
            XCTAssertEqual(
                lastRecordedDate.timeIntervalSince1970,
                expectedLastDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testStartTaskDelaysWhenRequestVolumeExceedsLimit() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let expectedDelay: TimeInterval = 3.0
        let configuration = makeConfiguration(
            requestsPerTimePeriod: 2
        )
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: firstTask)
        XCTAssertEqual(firstTask.resumeCount, 1)
        
        dateProvider.advance(by: 1.0)
        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: secondTask)
        XCTAssertEqual(secondTask.resumeCount, 1)
        
        dateProvider.advance(by: 1.0)
        let thirdTask = DataTaskStub(taskIdentifier: 3)
        manager.enqueueTask(dataTask: thirdTask)
        
        XCTAssertEqual(thirdTask.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertTrue(manager.taskQueue.first === thirdTask)
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)
        
        guard let scheduled = mainQueue.scheduledInvocations.first else {
            return XCTFail("Expected scheduled invocation for rate limit delay")
        }
        XCTAssertEqual(scheduled.delay, expectedDelay, accuracy: TestConstant.floatingPointTolerance)
        XCTAssertEqual(manager.houndServerRequestDates.count, 2)
        
        dateProvider.advance(by: expectedDelay)
        mainQueue.runScheduledInvocation()
        
        XCTAssertEqual(thirdTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(
            manager.houndServerRequestDates,
            [
                TestConstant.baseDate.addingTimeInterval(1.0),
                TestConstant.baseDate.addingTimeInterval(1.0 + 1.0 + expectedDelay)
            ]
        )
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testCooldownExpiryClearsStoredRateLimitDate() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let configuration = makeConfiguration()
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        manager.lastDateRateLimitReceived = TestConstant.baseDate.addingTimeInterval(-(TestConstant.timeoutPeriod + 1.0))
        
        let task = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: task)
        
        XCTAssertEqual(task.resumeCount, 1)
        XCTAssertNil(manager.lastDateRateLimitReceived)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testNegativeCooldownPeriodResumesImmediately() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let negativeCooldown: TimeInterval = -1.0
        let configuration = makeConfiguration(rateLimitTimeOutTimePeriod: negativeCooldown)
        let manager = makeManager(
            configuration: configuration,
            mainQueue: mainQueue,
            dateProvider: dateProvider,
            appReady: appReady
        )

        manager.lastDateRateLimitReceived = TestConstant.baseDate

        let task = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: task)

        XCTAssertEqual(task.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let recordedDate = manager.houndServerRequestDates.last {
            XCTAssertEqual(
                recordedDate.timeIntervalSince1970,
                TestConstant.baseDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        XCTAssertNil(manager.lastDateRateLimitReceived)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testStartTaskDelaysWhenCooldownPeriodActive() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let cooldownOffset: TimeInterval = 4.0
        let configuration = makeConfiguration()
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        manager.lastDateRateLimitReceived = TestConstant.baseDate.addingTimeInterval(-cooldownOffset)
        
        let task = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: task)
        
        XCTAssertEqual(task.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(manager.houndServerRequestDates.count, 0)
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)
        
        guard let scheduled = mainQueue.scheduledInvocations.first else {
            return XCTFail("Expected scheduled invocation for cooldown delay")
        }
        XCTAssertEqual(scheduled.delay, cooldownOffset, accuracy: TestConstant.floatingPointTolerance)
        
        dateProvider.advance(by: cooldownOffset + 1.0)
        mainQueue.runScheduledInvocation()
        
        XCTAssertEqual(task.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertNil(manager.lastDateRateLimitReceived)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testEnqueueWaitsForAppReadyBeforeSchedulingCooldown() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(isReady: false, executionQueue: mainQueue)
        let configuration = makeConfiguration()
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        manager.lastDateRateLimitReceived = TestConstant.baseDate
        
        let task = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: task)
        
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(task.resumeCount, 0)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(appReady.performCalls.count, 1)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
        
        appReady.markReady()
        
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)
        guard let scheduled = mainQueue.scheduledInvocations.first else {
            return XCTFail("Expected scheduled invocation to be queued after app becomes ready")
        }
        XCTAssertEqual(scheduled.delay, TestConstant.timeoutPeriod, accuracy: TestConstant.floatingPointTolerance)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(task.resumeCount, 0)
        XCTAssertEqual(appReady.performCalls.count, 1)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
        
        dateProvider.advance(by: TestConstant.timeoutPeriod)
        mainQueue.runScheduledInvocation()
        
        XCTAssertEqual(task.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let recordedDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(TestConstant.timeoutPeriod)
            XCTAssertEqual(
                recordedDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        XCTAssertNil(manager.lastDateRateLimitReceived)
        XCTAssertEqual(appReady.performCalls.count, 3)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testCooldownExpiresBeforeAppBecomesReadyResumesImmediately() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(isReady: false, executionQueue: mainQueue)
        let configuration = makeConfiguration()
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        manager.lastDateRateLimitReceived = TestConstant.baseDate
        
        let task = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: task)
        
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(task.resumeCount, 0)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(appReady.performCalls.count, 1)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
        
        let readinessBuffer: TimeInterval = 1.0
        let readinessDelay = TestConstant.timeoutPeriod + readinessBuffer
        dateProvider.advance(by: readinessDelay)
        
        appReady.markReady()
        
        XCTAssertEqual(task.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertNil(manager.lastDateRateLimitReceived)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let recordedDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(readinessDelay)
            XCTAssertEqual(
                recordedDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        
        XCTAssertEqual(appReady.performCalls.count, 2)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    func testCooldownRemainingBelowImmediateThresholdDoesNotScheduleDelay() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let configuration = makeConfiguration()
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        manager.lastDateRateLimitReceived = TestConstant.baseDate
        
        let cooldownRemainder = RateLimitManager.Constant.immediateResumeDelayThreshold / 2.0
        let advanceInterval = TestConstant.timeoutPeriod - cooldownRemainder
        dateProvider.advance(by: advanceInterval)
        
        let task = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: task)
        
        XCTAssertEqual(task.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let recordedDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(advanceInterval)
            XCTAssertEqual(
                recordedDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        
        XCTAssertEqual(appReady.performCalls.count, 2)
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
    
    
    func testCooldownDelayFollowedByRateLimitDelayProcessesSequentially() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let cooldownDuration: TimeInterval = 4.0
        let initialElapsed: TimeInterval = 1.0
        let expectedCooldownRemainder = cooldownDuration - initialElapsed
        let expectedRateLimitDelay = TestConstant.evaluationPeriod - cooldownDuration
        let configuration = makeConfiguration(
            requestsPerTimePeriod: 1,
            rateLimitTimeOutTimePeriod: cooldownDuration
        )
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        XCTAssertGreaterThan(expectedCooldownRemainder, 0.0)
        XCTAssertGreaterThan(expectedRateLimitDelay, 0.0)
        
        let initialTask = DataTaskStub(taskIdentifier: 0)
        manager.enqueueTask(dataTask: initialTask)
        
        XCTAssertEqual(initialTask.resumeCount, 1)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        
        manager.lastDateRateLimitReceived = TestConstant.baseDate
        
        dateProvider.advance(by: initialElapsed)
        
        let delayedTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: delayedTask)
        
        XCTAssertEqual(delayedTask.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)
        
        guard let cooldownInvocation = mainQueue.scheduledInvocations.first else {
            return XCTFail("Expected scheduled invocation for cooldown delay")
        }
        XCTAssertEqual(cooldownInvocation.delay, expectedCooldownRemainder, accuracy: TestConstant.floatingPointTolerance)
        
        dateProvider.advance(by: expectedCooldownRemainder)
        mainQueue.runScheduledInvocation()
        
        XCTAssertEqual(delayedTask.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)
        XCTAssertNil(manager.lastDateRateLimitReceived)
        
        guard let rateLimitInvocation = mainQueue.scheduledInvocations.first else {
            return XCTFail("Expected second scheduled invocation after cooldown finishes")
        }
        XCTAssertEqual(rateLimitInvocation.delay, expectedRateLimitDelay, accuracy: TestConstant.floatingPointTolerance)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let storedDate = manager.houndServerRequestDates.first {
            XCTAssertEqual(
                storedDate.timeIntervalSince1970,
                TestConstant.baseDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        
        dateProvider.advance(by: expectedRateLimitDelay)
        mainQueue.runScheduledInvocation()
        
        XCTAssertEqual(delayedTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let lastRequestDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(TestConstant.evaluationPeriod)
            XCTAssertEqual(
                lastRequestDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }

    func testPrunesExpiredRequestDatesRetainsRecentHistory() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let stepInterval: TimeInterval = 2.0
        let configuration = makeConfiguration()
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)

        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: firstTask)

        dateProvider.advance(by: stepInterval)
        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: secondTask)

        dateProvider.advance(by: stepInterval)
        let thirdTask = DataTaskStub(taskIdentifier: 3)
        manager.enqueueTask(dataTask: thirdTask)

        XCTAssertEqual(firstTask.resumeCount, 1)
        XCTAssertEqual(secondTask.resumeCount, 1)
        XCTAssertEqual(thirdTask.resumeCount, 1)
        XCTAssertEqual(manager.houndServerRequestDates.count, 3)

        let pruningAdvance: TimeInterval = 2.0
        dateProvider.advance(by: pruningAdvance)

        let fourthTask = DataTaskStub(taskIdentifier: 4)
        manager.enqueueTask(dataTask: fourthTask)

        XCTAssertEqual(fourthTask.resumeCount, 1)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 3)

        let expectedOffsets: [TimeInterval] = [stepInterval, stepInterval * 2.0, stepInterval * 3.0]
        for (index, expectedOffset) in expectedOffsets.enumerated() {
            guard let recordedDate = manager.houndServerRequestDates[safe: index] else {
                return XCTFail("Expected request history to retain three most recent entries")
            }

            let expectedDate = TestConstant.baseDate.addingTimeInterval(expectedOffset)
            XCTAssertEqual(
                recordedDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }

        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }

    func testPrunesExpiredRequestDates() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let stepInterval: TimeInterval = 1.0
        let configuration = makeConfiguration()
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)
        
        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: firstTask)
        
        dateProvider.advance(by: stepInterval)
        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueueTask(dataTask: secondTask)
        
        dateProvider.advance(by: stepInterval)
        let thirdTask = DataTaskStub(taskIdentifier: 3)
        manager.enqueueTask(dataTask: thirdTask)
        
        XCTAssertEqual(firstTask.resumeCount, 1)
        XCTAssertEqual(secondTask.resumeCount, 1)
        XCTAssertEqual(thirdTask.resumeCount, 1)
        XCTAssertEqual(manager.houndServerRequestDates.count, 3)
        
        dateProvider.advance(by: TestConstant.evaluationPeriod + stepInterval)
        XCTAssertEqual(manager.houndServerRequestDates.count, 3)
        
        let fourthTask = DataTaskStub(taskIdentifier: 4)
        manager.enqueueTask(dataTask: fourthTask)
        
        XCTAssertEqual(fourthTask.resumeCount, 1)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        if let lastRequestDate = manager.houndServerRequestDates.last {
            let expectedDate = TestConstant.baseDate.addingTimeInterval(TestConstant.evaluationPeriod + (stepInterval * 3.0))
            XCTAssertEqual(
                lastRequestDate.timeIntervalSince1970,
                expectedDate.timeIntervalSince1970,
                accuracy: TestConstant.floatingPointTolerance
            )
        }
        assertAppReadyCallsProceedWhileOffline(appReady.performCalls)
    }
}
