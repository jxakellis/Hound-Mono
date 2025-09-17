//
//  RateLimitManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/18/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import UIKit

// MARK: - Dependencies

protocol DataTaskAppReadyHandling: AnyObject {
    func performOnceDeterminedConnectivity(
        appReadyBehavior: AppReadyBehavior,
        connectivityBehavior: AppReadyConnectivityBehavior,
        _ task: @escaping () -> Void
    )
}

private final class DataTaskAppReadyHandlerAdapter: DataTaskAppReadyHandling {
    private let appReadyManager: AppReadyManager

    init(appReadyManager: AppReadyManager = .shared) {
        self.appReadyManager = appReadyManager
    }

    func performOnceDeterminedConnectivity(
        appReadyBehavior: AppReadyBehavior,
        connectivityBehavior: AppReadyConnectivityBehavior,
        _ task: @escaping () -> Void
    ) {
        appReadyManager.performOnceDeterminedConnectivity(
            appReadyBehavior: appReadyBehavior,
            connectivityBehavior: connectivityBehavior,
            task
        )
    }
}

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

struct RateLimitManagerDependencies {
    let appReadyHandler: DataTaskAppReadyHandling
    let mainQueue: DataTaskMainQueueScheduling
    let dateProvider: DataTaskDateProviding
}

extension RateLimitManagerDependencies {
    static let live = RateLimitManagerDependencies(
        appReadyHandler: DataTaskAppReadyHandlerAdapter(),
        mainQueue: DataTaskMainQueueScheduler(),
        dateProvider: DataTaskDateProvider()
    )
}

struct RateLimitManagerConfiguration {
    let requestsPerTimePeriod: Int
    let rateLimitEvaluationTimePeriod: TimeInterval
    let rateLimitTimeOutTimePeriod: TimeInterval
}

extension RateLimitManagerConfiguration {
    static let live = RateLimitManagerConfiguration(
        requestsPerTimePeriod: 50,
        rateLimitEvaluationTimePeriod: (10.0 * 1.2),
        rateLimitTimeOutTimePeriod: (10.0 * 1.2)
    )
}

final class RateLimitManager: HoundManagerProtocol {
    enum Constant {
        static let immediateResumeDelayThreshold: TimeInterval = 0.1
        static let delayComparisonTolerance: TimeInterval = 0.000_001
    }

    // MARK: - HoundManagerProtocol

    func initialize() {}

    static let shared = RateLimitManager()

    private let appReadyHandler: DataTaskAppReadyHandling
    private let mainQueue: DataTaskMainQueueScheduling
    private let dateProvider: DataTaskDateProviding
    private let configuration: RateLimitManagerConfiguration

    // MARK: - Properties

    /// Tracks the date at which a certain task made a request to the Hound server in order to make sure the rate limit isn't exceeded.
    private(set) var houndServerRequestDates: [Date] = []

    /// If we receive a rate limit from the Hound server, track this date so we can delay
    var lastDateRateLimitReceived: Date?

    /// The queue of tasks that need to perform their requests to the Hound server. Index 0 is highest priority
    private(set) var taskQueue: [DataTaskPerforming] = []

    /// If attemptToStartTaskIfNotLimited triggered a delay that is a recursive call to itself, waiting a specified amount of time to avoid the rate limit, then this is true
    private var isRateLimitDelayInProgress: Bool = false

    init(
        dependencies: RateLimitManagerDependencies = .live,
        configuration: RateLimitManagerConfiguration = .live
    ) {
        appReadyHandler = dependencies.appReadyHandler
        mainQueue = dependencies.mainQueue
        dateProvider = dependencies.dateProvider
        self.configuration = configuration
    }

    /// If a dataTask hasn't been queued yet
    func enqueueTask(dataTask: DataTaskPerforming) {
        // RequestUtils is the only entry point for network work and it applies connectivity checks before enqueueing.
        // AppReadyManager is configured to proceed while offline so that requests surface a noResponse immediately instead of
        // sitting in this queue until connectivity returns.
        mainQueue.async {
            guard self.taskQueue.contains(where: { dt in
                dt.taskIdentifier == dataTask.taskIdentifier
            }) == false else { return }

            guard dataTask.state == .suspended else { return }

            self.taskQueue.append(dataTask)

            self.attemptToStartTaskIfNotLimited()
        }
    }

    /// Attempts to send the dataTask at index 0 of the taskQueue. If the app has sent too many requests in a given time frame, then delays the next requests until
    private func attemptToStartTaskIfNotLimited() {
        appReadyHandler.performOnceDeterminedConnectivity(
            appReadyBehavior: .anyAppState,
            connectivityBehavior: .proceedWhenOffline
        ) {
            guard self.isRateLimitDelayInProgress == false else {
                return
            }

            guard let dataTask = self.taskQueue.first else {
                return
            }

            let currentDate = self.dateProvider.now
            let delayNeededToAvoidRateLimit = self.delayNeededToAvoidRateLimit(currentDate: currentDate)
            let shouldDelay = delayNeededToAvoidRateLimit > (Constant.immediateResumeDelayThreshold + Constant.delayComparisonTolerance)

            guard shouldDelay == false else {
                self.isRateLimitDelayInProgress = true
                HoundLogger.apiRequest.warning("RateLimitManager.attemptToStartTaskIfNotLimited: Rate limit triggered, delaying next request by \(delayNeededToAvoidRateLimit) seconds for \(dataTask.originalRequest?.url?.description ?? "NO URL")")
                self.mainQueue.async(after: delayNeededToAvoidRateLimit) {
                    self.isRateLimitDelayInProgress = false
                    self.attemptToStartTaskIfNotLimited()
                }
                return
            }

            self.taskQueue.removeFirst()

            self.houndServerRequestDates.append(currentDate)
            self.trimRequestDatesToCapacity()

            dataTask.resume()

            self.attemptToStartTaskIfNotLimited()
        }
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
              let oldestRequestAtStartOfTimePeriod = houndServerRequestDates[safe: thresholdIndex] else {
            return 0.0
        }

        // Find the delay in which we wait long enough to perform the next request, so the tail end of the rate limit requests is older than the rate limit period. This ensures that, for examples, we have a 10 second rate limit period where CloudFlare won't allow more than 20 requests, we wait long enough so that 20th request is older than 10 seconds. Ensuring CloudFlare is ready to accept a new request.
        // E.g. rateLimitEvaluationTimePeriod 10 seconds
        // oldestRequestAtStartOfTimePeriod 30.0 seconds ago -> (10.0 - 30.0) -> -20.0 -> 0.0
        // oldestRequestAtStartOfTimePeriod 5.0 seconds ago -> (10.0 - 5.0) -> 5.0 -> 5.0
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
