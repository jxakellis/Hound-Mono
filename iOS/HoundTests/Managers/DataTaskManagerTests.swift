//
//  DataTaskManagerTests.swift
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
    private(set) var performCalls: [Bool] = []
    private var queuedTasks: [() -> Void] = []
    var isReady: Bool
    private let executionQueue: DataTaskMainQueueScheduling

    init(isReady: Bool = true, executionQueue: DataTaskMainQueueScheduling) {
        self.isReady = isReady
        self.executionQueue = executionQueue
    }

    func performWhenReady(requireActive: Bool, _ task: @escaping () -> Void) {
        performCalls.append(requireActive)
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

final class DataTaskManagerTests: XCTestCase {
    private enum TestConstant {
        static let baseDate = Date(timeIntervalSince1970: 1_700_000_000)
        static let evaluationPeriod: TimeInterval = 5.0
        static let timeoutPeriod: TimeInterval = 8.0
        static let requestsPerPeriod = 3
    }

    private func makeManager(
        configuration: DataTaskManagerConfiguration,
        mainQueue: DataTaskMainQueueStub,
        dateProvider: DateProviderStub,
        appReady: AppReadyHandlerStub
    ) -> DataTaskManager {
        return DataTaskManager(
            dependencies: DataTaskManagerDependencies(
                appReadyHandler: appReady,
                mainQueue: mainQueue,
                dateProvider: dateProvider
            ),
            configuration: configuration
        )
    }

    func testEnqueueTaskResumesSuspendedTasksWhenReady() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let configuration = DataTaskManagerConfiguration(
            requestsPerTimePeriod: TestConstant.requestsPerPeriod,
            rateLimitEvaluationTimePeriod: TestConstant.evaluationPeriod,
            rateLimitTimeOutTimePeriod: TestConstant.timeoutPeriod
        )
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
    }

    func testEnqueueTaskWaitsUntilAppReadyBeforeResuming() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(isReady: false, executionQueue: mainQueue)
        let configuration = DataTaskManagerConfiguration(
            requestsPerTimePeriod: TestConstant.requestsPerPeriod,
            rateLimitEvaluationTimePeriod: TestConstant.evaluationPeriod,
            rateLimitTimeOutTimePeriod: TestConstant.timeoutPeriod
        )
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
    }

    func testStartTaskDelaysWhenRequestVolumeExceedsLimit() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let configuration = DataTaskManagerConfiguration(
            requestsPerTimePeriod: 2,
            rateLimitEvaluationTimePeriod: TestConstant.evaluationPeriod,
            rateLimitTimeOutTimePeriod: TestConstant.timeoutPeriod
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
        XCTAssertEqual(scheduled.delay, 3.0, accuracy: 0.0001)
        XCTAssertEqual(manager.houndServerRequestDates.count, 2)

        dateProvider.advance(by: 3.0)
        mainQueue.runScheduledInvocation()

        XCTAssertEqual(thirdTask.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 3)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
    }

    func testStartTaskDelaysWhenCooldownPeriodActive() {
        let mainQueue = DataTaskMainQueueStub()
        let dateProvider = DateProviderStub(now: TestConstant.baseDate)
        let appReady = AppReadyHandlerStub(executionQueue: mainQueue)
        let configuration = DataTaskManagerConfiguration(
            requestsPerTimePeriod: TestConstant.requestsPerPeriod,
            rateLimitEvaluationTimePeriod: TestConstant.evaluationPeriod,
            rateLimitTimeOutTimePeriod: TestConstant.timeoutPeriod
        )
        let manager = makeManager(configuration: configuration, mainQueue: mainQueue, dateProvider: dateProvider, appReady: appReady)

        manager.lastDateRateLimitReceived = TestConstant.baseDate.addingTimeInterval(-4.0)

        let task = DataTaskStub(taskIdentifier: 1)
        manager.enqueueTask(dataTask: task)

        XCTAssertEqual(task.resumeCount, 0)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(manager.houndServerRequestDates.count, 0)
        XCTAssertEqual(mainQueue.scheduledInvocations.count, 1)

        guard let scheduled = mainQueue.scheduledInvocations.first else {
            return XCTFail("Expected scheduled invocation for cooldown delay")
        }
        XCTAssertEqual(scheduled.delay, 4.0, accuracy: 0.0001)

        dateProvider.advance(by: 5.0)
        mainQueue.runScheduledInvocation()

        XCTAssertEqual(task.resumeCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        XCTAssertTrue(mainQueue.scheduledInvocations.isEmpty)
    }
}
