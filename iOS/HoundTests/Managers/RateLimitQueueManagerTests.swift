//
//  RateLimitQueueManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

private final class MainQueueSchedulerStub: DataTaskMainQueueScheduling {
    struct ScheduledBlock {
        let delay: TimeInterval
        let block: () -> Void
    }
    
    private(set) var scheduledBlocks: [ScheduledBlock] = []
    
    func async(_ block: @escaping () -> Void) {
        block()
    }
    
    func async(after delay: TimeInterval, _ block: @escaping () -> Void) {
        scheduledBlocks.append(ScheduledBlock(delay: delay, block: block))
    }
    
    func popNextScheduledBlock() -> ScheduledBlock? {
        guard scheduledBlocks.isEmpty == false else { return nil }
        return scheduledBlocks.removeFirst()
    }
}

private final class DateProviderStub: DataTaskDateProviding {
    var now: Date
    
    init(now: Date) {
        self.now = now
    }
}

private final class DataTaskStub: DataTaskPerforming {
    let taskIdentifier: Int
    var state: URLSessionTask.State
    var originalRequest: URLRequest?
    private(set) var resumeCallCount = 0
    var resumeHandler: (() -> Void)?
    
    init(taskIdentifier: Int, state: URLSessionTask.State = .suspended) {
        self.taskIdentifier = taskIdentifier
        self.state = state
    }
    
    func resume() {
        resumeCallCount += 1
        state = .running
        resumeHandler?()
    }
}

final class RateLimitQueueManagerTests: XCTestCase {
    private enum TestConstant {
        static let initialDate = Date(timeIntervalSince1970: 1_700_000_000)
        static let comparisonAccuracy: TimeInterval = 0.000_1
    }
    
    private func makeManager(
        configuration: RateLimitQueueManagerConfiguration,
        dateProvider: DateProviderStub,
        mainQueue: MainQueueSchedulerStub
    ) -> RateLimitQueueManager {
        let dependencies = RateLimitQueueManagerDependencies(mainQueue: mainQueue, dateProvider: dateProvider)
        return RateLimitQueueManager(dependencies: dependencies, configuration: configuration)
    }
    
    func testEnqueueExecutesTasksImmediatelyWhenBelowRateLimit() {
        let mainQueue = MainQueueSchedulerStub()
        let dateProvider = DateProviderStub(now: TestConstant.initialDate)
        let configuration = RateLimitQueueManagerConfiguration(
            requestsPerTimePeriod: 5,
            rateLimitEvaluationTimePeriod: 10,
            rateLimitTimeOutTimePeriod: 10
        )
        let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)
        
        var resumeOrder: [Int] = []
        let tasks = (1 ... 3).map { index -> DataTaskStub in
            let task = DataTaskStub(taskIdentifier: index)
            task.resumeHandler = {
                resumeOrder.append(task.taskIdentifier)
            }
            return task
        }
        
        tasks.forEach { manager.enqueue(dataTask: $0) }
        
        XCTAssertEqual(resumeOrder, tasks.map { $0.taskIdentifier })
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, tasks.count)
        XCTAssertTrue(mainQueue.scheduledBlocks.isEmpty)
    }
    
    func testEnqueueIgnoresTasksNotSuspended() {
        let mainQueue = MainQueueSchedulerStub()
        let dateProvider = DateProviderStub(now: TestConstant.initialDate)
        let configuration = RateLimitQueueManagerConfiguration(
            requestsPerTimePeriod: 5,
            rateLimitEvaluationTimePeriod: 10,
            rateLimitTimeOutTimePeriod: 10
        )
        let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)
        
        let task = DataTaskStub(taskIdentifier: 1, state: .running)
        manager.enqueue(dataTask: task)
        
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(task.resumeCallCount, 0)
        XCTAssertTrue(mainQueue.scheduledBlocks.isEmpty)
    }
    
    func testEnqueueDoesNotScheduleDuplicateTasksDuringActiveCooldown() {
        let mainQueue = MainQueueSchedulerStub()
        let dateProvider = DateProviderStub(now: TestConstant.initialDate)
        let configuration = RateLimitQueueManagerConfiguration(
            requestsPerTimePeriod: 5,
            rateLimitEvaluationTimePeriod: 10,
            rateLimitTimeOutTimePeriod: 5
        )
        let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)
        
        let task = DataTaskStub(taskIdentifier: 1)
        manager.lastDateRateLimitReceived = dateProvider.now
        
        manager.enqueue(dataTask: task)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(task.resumeCallCount, 0)
        XCTAssertEqual(mainQueue.scheduledBlocks.count, 1)
        XCTAssertEqual(mainQueue.scheduledBlocks.first?.delay ?? -1.0, configuration.rateLimitTimeOutTimePeriod, accuracy: TestConstant.comparisonAccuracy)
        
        manager.enqueue(dataTask: task)
        XCTAssertEqual(manager.taskQueue.count, 1)
        XCTAssertEqual(mainQueue.scheduledBlocks.count, 1)
        
        dateProvider.now = dateProvider.now.addingTimeInterval(configuration.rateLimitTimeOutTimePeriod + 1)
        let scheduledBlock = mainQueue.popNextScheduledBlock()
        scheduledBlock?.block()
        
        XCTAssertEqual(task.resumeCallCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledBlocks.isEmpty)
        XCTAssertNil(manager.lastDateRateLimitReceived)
    }
    
    func testRateLimitBasedOnRecentRequestsDelaysAndResumesTasks() {
        let mainQueue = MainQueueSchedulerStub()
        let dateProvider = DateProviderStub(now: TestConstant.initialDate)
        let configuration = RateLimitQueueManagerConfiguration(
            requestsPerTimePeriod: 2,
            rateLimitEvaluationTimePeriod: 4,
            rateLimitTimeOutTimePeriod: 10
        )
        let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)
        
        var resumeOrder: [Int] = []
        
        let taskOne = DataTaskStub(taskIdentifier: 1)
        taskOne.resumeHandler = { resumeOrder.append(1) }
        manager.enqueue(dataTask: taskOne)
        XCTAssertEqual(resumeOrder, [1])
        
        dateProvider.now = TestConstant.initialDate.addingTimeInterval(0.01)
        let taskTwo = DataTaskStub(taskIdentifier: 2)
        taskTwo.resumeHandler = { resumeOrder.append(2) }
        manager.enqueue(dataTask: taskTwo)
        XCTAssertEqual(resumeOrder, [1, 2])
        XCTAssertEqual(manager.houndServerRequestDates.count, 2)
        
        dateProvider.now = TestConstant.initialDate.addingTimeInterval(1)
        let taskThree = DataTaskStub(taskIdentifier: 3)
        taskThree.resumeHandler = { resumeOrder.append(3) }
        manager.enqueue(dataTask: taskThree)
        
        XCTAssertEqual(resumeOrder, [1, 2])
        XCTAssertEqual(mainQueue.scheduledBlocks.count, 1)
        let elapsedSinceOldestRequest = TestConstant.initialDate.distance(to: TestConstant.initialDate.addingTimeInterval(1))
        let expectedDelay = configuration.rateLimitEvaluationTimePeriod - elapsedSinceOldestRequest
        XCTAssertEqual(mainQueue.scheduledBlocks.first?.delay ?? -1.0, expectedDelay, accuracy: TestConstant.comparisonAccuracy)
        XCTAssertEqual(manager.taskQueue.map { $0.taskIdentifier }, [3])
        
        dateProvider.now = TestConstant.initialDate.addingTimeInterval(1.5)
        let taskFour = DataTaskStub(taskIdentifier: 4)
        taskFour.resumeHandler = { resumeOrder.append(4) }
        manager.enqueue(dataTask: taskFour)
        XCTAssertEqual(manager.taskQueue.map { $0.taskIdentifier }, [3, 4])
        XCTAssertEqual(mainQueue.scheduledBlocks.count, 1)
        
        dateProvider.now = TestConstant.initialDate.addingTimeInterval(4.1)
        let scheduledBlock = mainQueue.popNextScheduledBlock()
        scheduledBlock?.block()
        
        XCTAssertEqual(resumeOrder, [1, 2, 3, 4])
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, configuration.requestsPerTimePeriod)
        XCTAssertTrue(mainQueue.scheduledBlocks.isEmpty)
    }
    
    func testCooldownExpirationClearsLastRateLimitDate() {
        let mainQueue = MainQueueSchedulerStub()
        let dateProvider = DateProviderStub(now: TestConstant.initialDate)
        let configuration = RateLimitQueueManagerConfiguration(
            requestsPerTimePeriod: 5,
            rateLimitEvaluationTimePeriod: 10,
            rateLimitTimeOutTimePeriod: 2
        )
        let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)
        
        manager.lastDateRateLimitReceived = dateProvider.now
        
        let task = DataTaskStub(taskIdentifier: 1)
        manager.enqueue(dataTask: task)
        XCTAssertEqual(mainQueue.scheduledBlocks.count, 1)
        
        dateProvider.now = dateProvider.now.addingTimeInterval(configuration.rateLimitTimeOutTimePeriod + 0.5)
        let scheduledBlock = mainQueue.popNextScheduledBlock()
        scheduledBlock?.block()
        
        XCTAssertNil(manager.lastDateRateLimitReceived)
        XCTAssertEqual(task.resumeCallCount, 1)
        XCTAssertTrue(manager.taskQueue.isEmpty)
    }
    
    func testRequestsPerTimePeriodZeroPreventsTrackingAndDelays() {
        let mainQueue = MainQueueSchedulerStub()
        let dateProvider = DateProviderStub(now: TestConstant.initialDate)
        let configuration = RateLimitQueueManagerConfiguration(
            requestsPerTimePeriod: 0,
            rateLimitEvaluationTimePeriod: 10,
            rateLimitTimeOutTimePeriod: 10
        )
        let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)
        
        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueue(dataTask: firstTask)
        
        dateProvider.now = dateProvider.now.addingTimeInterval(1)
        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueue(dataTask: secondTask)
        
        XCTAssertEqual(firstTask.resumeCallCount, 1)
        XCTAssertEqual(secondTask.resumeCallCount, 1)
        XCTAssertTrue(manager.houndServerRequestDates.isEmpty)
        XCTAssertTrue(mainQueue.scheduledBlocks.isEmpty)
    }
    
    func testDelayBelowImmediateThresholdExecutesWithoutScheduling() {
        let mainQueue = MainQueueSchedulerStub()
        let dateProvider = DateProviderStub(now: TestConstant.initialDate)
        let configuration = RateLimitQueueManagerConfiguration(
            requestsPerTimePeriod: 1,
            rateLimitEvaluationTimePeriod: RateLimitQueueManager.Constant.immediateResumeDelayThreshold + 0.05,
            rateLimitTimeOutTimePeriod: 10
        )
        let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)
        
        var resumeOrder: [Int] = []
        
        let firstTask = DataTaskStub(taskIdentifier: 1)
        firstTask.resumeHandler = { resumeOrder.append(1) }
        manager.enqueue(dataTask: firstTask)
        XCTAssertEqual(resumeOrder, [1])
        
        dateProvider.now = dateProvider.now.addingTimeInterval(0.05)
        let secondTask = DataTaskStub(taskIdentifier: 2)
        secondTask.resumeHandler = { resumeOrder.append(2) }
        manager.enqueue(dataTask: secondTask)
        
        XCTAssertEqual(resumeOrder, [1, 2])
        XCTAssertTrue(mainQueue.scheduledBlocks.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
    }
    
    func testEnqueueSkipsDuplicateIdentifiersWhileDelayedByRequestLimit() {
        let mainQueue = MainQueueSchedulerStub()
        let dateProvider = DateProviderStub(now: TestConstant.initialDate)
        let configuration = RateLimitQueueManagerConfiguration(
            requestsPerTimePeriod: 1,
            rateLimitEvaluationTimePeriod: 2,
            rateLimitTimeOutTimePeriod: 10
        )
        let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)
        
        var resumeOrder: [Int] = []
        
        let firstTask = DataTaskStub(taskIdentifier: 1)
        firstTask.resumeHandler = { resumeOrder.append(1) }
        manager.enqueue(dataTask: firstTask)
        XCTAssertEqual(resumeOrder, [1])
        
        let resumeDelayBuffer: TimeInterval = 0.2
        
        let delayedTask = DataTaskStub(taskIdentifier: 2)
        delayedTask.resumeHandler = {
            resumeOrder.append(2)
            dateProvider.now = dateProvider.now.addingTimeInterval(configuration.rateLimitEvaluationTimePeriod + resumeDelayBuffer)
        }
        manager.enqueue(dataTask: delayedTask)
        
        XCTAssertEqual(manager.taskQueue.map { $0.taskIdentifier }, [2])
        XCTAssertEqual(mainQueue.scheduledBlocks.count, 1)
        
        let duplicateDelayedTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueue(dataTask: duplicateDelayedTask)
        
        XCTAssertEqual(manager.taskQueue.map { $0.taskIdentifier }, [2])
        XCTAssertEqual(mainQueue.scheduledBlocks.count, 1)
        
        let additionalQueueDelay: TimeInterval = 0.5
        dateProvider.now = dateProvider.now.addingTimeInterval(additionalQueueDelay)
        
        let thirdTask = DataTaskStub(taskIdentifier: 3)
        thirdTask.resumeHandler = { resumeOrder.append(3) }
        manager.enqueue(dataTask: thirdTask)
        
        XCTAssertEqual(manager.taskQueue.map { $0.taskIdentifier }, [2, 3])
        XCTAssertEqual(mainQueue.scheduledBlocks.count, 1)
        
        dateProvider.now = dateProvider.now.addingTimeInterval(configuration.rateLimitEvaluationTimePeriod + resumeDelayBuffer)
        let scheduledBlock = mainQueue.popNextScheduledBlock()
        scheduledBlock?.block()
        
        XCTAssertEqual(resumeOrder, [1, 2, 3])
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledBlocks.isEmpty)
    }
    
    func testRateLimitEvaluationTimePeriodZeroDoesNotDelayRequests() {
        let mainQueue = MainQueueSchedulerStub()
        let dateProvider = DateProviderStub(now: TestConstant.initialDate)
        let configuration = RateLimitQueueManagerConfiguration(
            requestsPerTimePeriod: 2,
            rateLimitEvaluationTimePeriod: 0,
            rateLimitTimeOutTimePeriod: 10
        )
        let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)
        
        var resumeOrder: [Int] = []
        
        let tasks = (1 ... 3).map { index -> DataTaskStub in
            let task = DataTaskStub(taskIdentifier: index)
            task.resumeHandler = { resumeOrder.append(index) }
            return task
        }
        
        tasks.enumerated().forEach { offset, task in
            dateProvider.now = TestConstant.initialDate.addingTimeInterval(TimeInterval(offset))
            manager.enqueue(dataTask: task)
        }
        
        XCTAssertEqual(resumeOrder, tasks.map { $0.taskIdentifier })
        XCTAssertTrue(mainQueue.scheduledBlocks.isEmpty)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        XCTAssertEqual(manager.houndServerRequestDates.first, dateProvider.now)
    }
    
    func testCooldownTimeOutZeroExecutesTaskImmediately() {
        let mainQueue = MainQueueSchedulerStub()
        let dateProvider = DateProviderStub(now: TestConstant.initialDate)
        let configuration = RateLimitQueueManagerConfiguration(
            requestsPerTimePeriod: 5,
            rateLimitEvaluationTimePeriod: 10,
            rateLimitTimeOutTimePeriod: 0
        )
        let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)
        
        manager.lastDateRateLimitReceived = dateProvider.now
        
        let task = DataTaskStub(taskIdentifier: 1)
        manager.enqueue(dataTask: task)
        
        XCTAssertEqual(task.resumeCallCount, 1)
        XCTAssertTrue(mainQueue.scheduledBlocks.isEmpty)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertNil(manager.lastDateRateLimitReceived)
    }
    
    func testCooldownZeroTimeoutExecutesImmediately() {
        let mainQueue = MainQueueSchedulerStub()
        let dateProvider = DateProviderStub(now: TestConstant.initialDate)
        let configuration = RateLimitQueueManagerConfiguration(
            requestsPerTimePeriod: 3,
            rateLimitEvaluationTimePeriod: 10,
            rateLimitTimeOutTimePeriod: 0
        )
        let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)
        
        manager.lastDateRateLimitReceived = dateProvider.now
        
        let task = DataTaskStub(taskIdentifier: 1)
        manager.enqueue(dataTask: task)
        
        XCTAssertEqual(task.resumeCallCount, 1)
        XCTAssertNil(manager.lastDateRateLimitReceived)
        XCTAssertTrue(manager.taskQueue.isEmpty)
        XCTAssertTrue(mainQueue.scheduledBlocks.isEmpty)
    }
    
    func testRateLimitEvaluationTimePeriodZeroSkipsDelaysAndClearsHistory() {
        let mainQueue = MainQueueSchedulerStub()
        let dateProvider = DateProviderStub(now: TestConstant.initialDate)
        let configuration = RateLimitQueueManagerConfiguration(
            requestsPerTimePeriod: 2,
            rateLimitEvaluationTimePeriod: 0,
            rateLimitTimeOutTimePeriod: 10
        )
        let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)
        
        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueue(dataTask: firstTask)
        XCTAssertEqual(firstTask.resumeCallCount, 1)
        
        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueue(dataTask: secondTask)
        XCTAssertEqual(secondTask.resumeCallCount, 1)
        
        let thirdTask = DataTaskStub(taskIdentifier: 3)
        manager.enqueue(dataTask: thirdTask)
        XCTAssertEqual(thirdTask.resumeCallCount, 1)
        
        XCTAssertTrue(mainQueue.scheduledBlocks.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
    }
    
    func testExpiredRequestDatesArePrunedBeforeEvaluatingDelay() {
        let mainQueue = MainQueueSchedulerStub()
        let dateProvider = DateProviderStub(now: TestConstant.initialDate)
        let configuration = RateLimitQueueManagerConfiguration(
            requestsPerTimePeriod: 2,
            rateLimitEvaluationTimePeriod: 2,
            rateLimitTimeOutTimePeriod: 10
        )
        let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)
        
        let firstTask = DataTaskStub(taskIdentifier: 1)
        manager.enqueue(dataTask: firstTask)
        
        dateProvider.now = dateProvider.now.addingTimeInterval(0.5)
        let secondTask = DataTaskStub(taskIdentifier: 2)
        manager.enqueue(dataTask: secondTask)
        
        dateProvider.now = TestConstant.initialDate.addingTimeInterval(configuration.rateLimitEvaluationTimePeriod + 1)
        let thirdTask = DataTaskStub(taskIdentifier: 3)
        manager.enqueue(dataTask: thirdTask)
        
        XCTAssertEqual(firstTask.resumeCallCount, 1)
        XCTAssertEqual(secondTask.resumeCallCount, 1)
        XCTAssertEqual(thirdTask.resumeCallCount, 1)
        XCTAssertTrue(mainQueue.scheduledBlocks.isEmpty)
        XCTAssertEqual(manager.houndServerRequestDates.count, 1)
    }
    
    func testCooldownZeroTimeoutExecutesImmediately() {
            let mainQueue = MainQueueSchedulerStub()
            let dateProvider = DateProviderStub(now: TestConstant.initialDate)
            let configuration = RateLimitQueueManagerConfiguration(
                requestsPerTimePeriod: 3,
                rateLimitEvaluationTimePeriod: 10,
                rateLimitTimeOutTimePeriod: 0
            )
            let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)

            manager.lastDateRateLimitReceived = dateProvider.now

            let task = DataTaskStub(taskIdentifier: 1)
            manager.enqueue(dataTask: task)

            XCTAssertEqual(task.resumeCallCount, 1)
            XCTAssertNil(manager.lastDateRateLimitReceived)
            XCTAssertTrue(manager.taskQueue.isEmpty)
            XCTAssertTrue(mainQueue.scheduledBlocks.isEmpty)
        }

        func testRateLimitEvaluationTimePeriodZeroSkipsDelaysAndClearsHistory() {
            let mainQueue = MainQueueSchedulerStub()
            let dateProvider = DateProviderStub(now: TestConstant.initialDate)
            let configuration = RateLimitQueueManagerConfiguration(
                requestsPerTimePeriod: 2,
                rateLimitEvaluationTimePeriod: 0,
                rateLimitTimeOutTimePeriod: 10
            )
            let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)

            let firstTask = DataTaskStub(taskIdentifier: 1)
            manager.enqueue(dataTask: firstTask)
            XCTAssertEqual(firstTask.resumeCallCount, 1)

            let secondTask = DataTaskStub(taskIdentifier: 2)
            manager.enqueue(dataTask: secondTask)
            XCTAssertEqual(secondTask.resumeCallCount, 1)

            let thirdTask = DataTaskStub(taskIdentifier: 3)
            manager.enqueue(dataTask: thirdTask)
            XCTAssertEqual(thirdTask.resumeCallCount, 1)

            XCTAssertTrue(mainQueue.scheduledBlocks.isEmpty)
            XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        }

        func testExpiredRequestDatesArePrunedBeforeEvaluatingDelay() {
            let mainQueue = MainQueueSchedulerStub()
            let dateProvider = DateProviderStub(now: TestConstant.initialDate)
            let configuration = RateLimitQueueManagerConfiguration(
                requestsPerTimePeriod: 2,
                rateLimitEvaluationTimePeriod: 2,
                rateLimitTimeOutTimePeriod: 10
            )
            let manager = makeManager(configuration: configuration, dateProvider: dateProvider, mainQueue: mainQueue)

            let firstTask = DataTaskStub(taskIdentifier: 1)
            manager.enqueue(dataTask: firstTask)

            dateProvider.now = dateProvider.now.addingTimeInterval(0.5)
            let secondTask = DataTaskStub(taskIdentifier: 2)
            manager.enqueue(dataTask: secondTask)

            dateProvider.now = TestConstant.initialDate.addingTimeInterval(configuration.rateLimitEvaluationTimePeriod + 1)
            let thirdTask = DataTaskStub(taskIdentifier: 3)
            manager.enqueue(dataTask: thirdTask)

            XCTAssertEqual(firstTask.resumeCallCount, 1)
            XCTAssertEqual(secondTask.resumeCallCount, 1)
            XCTAssertEqual(thirdTask.resumeCallCount, 1)
            XCTAssertTrue(mainQueue.scheduledBlocks.isEmpty)
            XCTAssertEqual(manager.houndServerRequestDates.count, 1)
        }
}
