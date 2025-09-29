//
//  RateLimitQueueManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/18/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import Foundation

// MARK: - Dependencies

protocol DataTaskMainQueueScheduling {
    func async(_ block: @escaping () -> Void)
    func async(after delay: TimeInterval, _ block: @escaping () -> Void)
}

struct DataTaskMainQueueScheduler: DataTaskMainQueueScheduling {
    func async(_ block: @escaping () -> Void) {
        DispatchQueue.main.async(execute: block)
    }

    func async(after delay: TimeInterval, _ block: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: block)
    }
}

protocol DataTaskDateProviding {
    var now: Date { get }
}

struct DataTaskDateProvider: DataTaskDateProviding {
    var now: Date { Date() }
}

protocol DataTaskPerforming: AnyObject {
    var taskIdentifier: Int { get }
    var state: URLSessionTask.State { get }
    var originalRequest: URLRequest? { get }
    func resume()
}

extension URLSessionDataTask: DataTaskPerforming {}

struct RateLimitQueueManagerDependencies {
    let mainQueue: DataTaskMainQueueScheduling
    let dateProvider: DataTaskDateProviding
}

extension RateLimitQueueManagerDependencies {
    static let live = RateLimitQueueManagerDependencies(
        mainQueue: DataTaskMainQueueScheduler(),
        dateProvider: DataTaskDateProvider()
    )
}

struct RateLimitQueueManagerConfiguration {
    let requestsPerTimePeriod: Int
    let rateLimitEvaluationTimePeriod: TimeInterval
    let rateLimitTimeOutTimePeriod: TimeInterval
}

extension RateLimitQueueManagerConfiguration {
    static let live = RateLimitQueueManagerConfiguration(
        requestsPerTimePeriod: 50,
        rateLimitEvaluationTimePeriod: 10.0 * 1.2,
        rateLimitTimeOutTimePeriod: 10.0 * 1.2
    )
}

final class RateLimitQueueManager: HoundManagerProtocol {
    enum LocalConstant {
        static let immediateResumeDelayThreshold: TimeInterval = 0.1
        static let delayComparisonTolerance: TimeInterval = 0.000_001
    }

    // MARK: - HoundManagerProtocol

    func initialize() {
        guard didInitialize == false else {
            HoundLogger.Network.queue.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true
    }

    static let shared = RateLimitQueueManager()

    private let mainQueue: DataTaskMainQueueScheduling
    private let dateProvider: DataTaskDateProviding
    private let configuration: RateLimitQueueManagerConfiguration

    private var didInitialize = false

    // MARK: - Properties

    /// Tracks the date at which a certain task made a request to the Hound server in order to make sure the rate limit isn't exceeded.
    private(set) var houndServerRequestDates: [Date] = []

    /// If we receive a rate limit from the Hound server, track this date so we can delay.
    var lastDateRateLimitReceived: Date?

    /// The queue of tasks that need to perform their requests to the Hound server. Index 0 is highest priority.
    private(set) var taskQueue: [DataTaskPerforming] = []

    /// If `attemptToExecuteNextTaskIfPossible` triggered a delay that is a recursive call to itself, waiting a specified amount of time to avoid the rate limit, then this is true.
    private var isRateLimitDelayInProgress: Bool = false

    init(
        dependencies: RateLimitQueueManagerDependencies = .live,
        configuration: RateLimitQueueManagerConfiguration = .live
    ) {
        mainQueue = dependencies.mainQueue
        dateProvider = dependencies.dateProvider
        self.configuration = configuration
    }

    /// Adds a suspended data task to the queue if it is not already scheduled and begins processing the queue.
    func enqueue(dataTask: DataTaskPerforming) {
        mainQueue.async {
            guard self.taskQueue.contains(where: { existingTask in
                existingTask.taskIdentifier == dataTask.taskIdentifier
            }) == false else { return }

            guard dataTask.state == .suspended else { return }

            self.taskQueue.append(dataTask)

            self.attemptToExecuteNextTaskIfPossible()
        }
    }

    /// Attempts to send the data task at index 0 of the task queue. If the app has sent too many requests in a given time frame, then delays the next requests until safe to proceed.
    private func attemptToExecuteNextTaskIfPossible() {
        guard isRateLimitDelayInProgress == false else {
            return
        }

        guard let dataTask = taskQueue.first else {
            return
        }

        let currentDate = dateProvider.now
        let delayNeededToAvoidRateLimit = delayNeededToAvoidRateLimit(currentDate: currentDate)
        let shouldDelay = delayNeededToAvoidRateLimit > (LocalConstant.immediateResumeDelayThreshold + LocalConstant.delayComparisonTolerance)

        guard shouldDelay == false else {
            isRateLimitDelayInProgress = true
            HoundLogger.Network.queue.warning("RateLimitQueueManager.attemptToExecuteNextTaskIfPossible: Rate limit triggered, delaying next request by \(delayNeededToAvoidRateLimit) seconds for \(dataTask.originalRequest?.url?.description ?? "NO URL")")
            mainQueue.async(after: delayNeededToAvoidRateLimit) {
                self.isRateLimitDelayInProgress = false
                self.attemptToExecuteNextTaskIfPossible()
            }
            return
        }

        taskQueue.removeFirst()

        houndServerRequestDates.append(currentDate)
        trimRequestDatesToCapacity()

        dataTask.resume()

        attemptToExecuteNextTaskIfPossible()
    }

    private func delayNeededToAvoidRateLimit(currentDate: Date) -> TimeInterval {
        let cooldownDelay = cooldownDelayIfNeeded(currentDate: currentDate)
        guard cooldownDelay <= 0.0 else {
            return cooldownDelay
        }

        guard configuration.requestsPerTimePeriod > 0 else {
            houndServerRequestDates.removeAll()
            return 0.0
        }

        guard configuration.rateLimitEvaluationTimePeriod > 0 else {
            houndServerRequestDates.removeAll()
            return 0.0
        }

        pruneExpiredRequestDates(currentDate: currentDate)

        let thresholdIndex = houndServerRequestDates.count - configuration.requestsPerTimePeriod
        guard thresholdIndex >= 0,
              let oldestRequestAtStartOfTimePeriod = houndServerRequestDates[safe: thresholdIndex]
        else {
            return 0.0
        }

        let elapsedSinceOldestRequest = oldestRequestAtStartOfTimePeriod.distance(to: currentDate)
        return max(0.0, configuration.rateLimitEvaluationTimePeriod - elapsedSinceOldestRequest)
    }

    private func cooldownDelayIfNeeded(currentDate: Date) -> TimeInterval {
        guard let lastDateRateLimitReceived else {
            return 0.0
        }

        let elapsedSinceRateLimit = lastDateRateLimitReceived.distance(to: currentDate)
        let remainingCooldown = configuration.rateLimitTimeOutTimePeriod - elapsedSinceRateLimit

        guard remainingCooldown > 0.0 else {
            self.lastDateRateLimitReceived = nil
            return 0.0
        }

        return remainingCooldown
    }

    private func pruneExpiredRequestDates(currentDate: Date) {
        let cutoffDate = currentDate.addingTimeInterval(-configuration.rateLimitEvaluationTimePeriod)

        if let firstValidIndex = houndServerRequestDates.firstIndex(where: { $0 >= cutoffDate }) {
            if firstValidIndex > 0 {
                houndServerRequestDates.removeSubrange(0 ..< firstValidIndex)
            }
        }
        else {
            houndServerRequestDates.removeAll()
        }
    }

    private func trimRequestDatesToCapacity() {
        guard configuration.requestsPerTimePeriod > 0 else {
            houndServerRequestDates.removeAll()
            return
        }

        guard houndServerRequestDates.count > configuration.requestsPerTimePeriod else {
            return
        }

        let overflowCount = houndServerRequestDates.count - configuration.requestsPerTimePeriod
        houndServerRequestDates.removeFirst(overflowCount)
    }
}
