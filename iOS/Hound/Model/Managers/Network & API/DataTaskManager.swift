//
//  DataTaskManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/18/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import UIKit

// MARK: - Dependencies

protocol DataTaskAppReadyHandling: AnyObject {
    func performWhenReady(requireActive: Bool, requireConnectivity: Bool, _ task: @escaping () -> Void)
}

private final class DataTaskAppReadyHandlerAdapter: DataTaskAppReadyHandling {
    private let appReadyManager: AppReadyManager

    init(appReadyManager: AppReadyManager = .shared) {
        self.appReadyManager = appReadyManager
    }

    func performWhenReady(requireActive: Bool, requireConnectivity: Bool, _ task: @escaping () -> Void) {
        appReadyManager.performWhenReady(
            requireActive: requireActive,
            requireConnectivity: requireConnectivity,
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

struct DataTaskManagerDependencies {
    let appReadyHandler: DataTaskAppReadyHandling
    let mainQueue: DataTaskMainQueueScheduling
    let dateProvider: DataTaskDateProviding
}

extension DataTaskManagerDependencies {
    static let live = DataTaskManagerDependencies(
        appReadyHandler: DataTaskAppReadyHandlerAdapter(),
        mainQueue: DataTaskMainQueueScheduler(),
        dateProvider: DataTaskDateProvider()
    )
}

struct DataTaskManagerConfiguration {
    let requestsPerTimePeriod: Int
    let rateLimitEvaluationTimePeriod: TimeInterval
    let rateLimitTimeOutTimePeriod: TimeInterval
}

extension DataTaskManagerConfiguration {
    static let live = DataTaskManagerConfiguration(
        requestsPerTimePeriod: 50,
        rateLimitEvaluationTimePeriod: (10.0 * 1.2),
        rateLimitTimeOutTimePeriod: (10.0 * 1.2)
    )
}

final class DataTaskManager: HoundManagerProtocol {
    enum Constant {
        static let immediateResumeDelayThreshold: TimeInterval = 0.1
        static let delayComparisonTolerance: TimeInterval = 0.000_001
    }

    // MARK: - HoundManagerProtocol

    func initialize() {}

    static let shared = DataTaskManager()

    private let appReadyHandler: DataTaskAppReadyHandling
    private let mainQueue: DataTaskMainQueueScheduling
    private let dateProvider: DataTaskDateProviding
    private let configuration: DataTaskManagerConfiguration

    // MARK: - Properties

    /// Tracks the date at which a certain task made a request to the Hound server in order to make sure the rate limit isn't exceeded.
    private(set) var houndServerRequestDates: [Date] = []

    /// If we receive a rate limit from the Hound server, track this date so we can delay
    var lastDateRateLimitReceived: Date?

    /// The queue of tasks that need to perform their requests to the Hound server. Index 0 is highest priority
    private(set) var taskQueue: [DataTaskPerforming] = []

    /// If startTask triggered a delay that is a recursive call to itself, waiting a specified amount of time to avoid the rate limit, then this is true
    private var isDelayInProgress: Bool = false

    init(
        dependencies: DataTaskManagerDependencies = .live,
        configuration: DataTaskManagerConfiguration = .live
    ) {
        appReadyHandler = dependencies.appReadyHandler
        mainQueue = dependencies.mainQueue
        dateProvider = dependencies.dateProvider
        self.configuration = configuration
    }

    /// If a dataTask hasn't been queued yet
    func enqueueTask(dataTask: DataTaskPerforming) {
        // TODO only request utils uses enqueueTask. should startTask actually wait for requireConnectivity? request utils has some logic for rejecting calls immediatley if there is no connectivity (and the app has had long enough to process to know there is no connectivity). appReadyHandler.performWhenReady could possibly get funky with hanging tasks forever. we want a little bit of hang possibly. idk evaluate it all
        mainQueue.async {
            guard self.taskQueue.contains(where: { dt in
                dt.taskIdentifier == dataTask.taskIdentifier
            }) == false else { return }

            guard dataTask.state == .suspended else { return }

            self.taskQueue.append(dataTask)

            self.startTask()
        }
    }

    /// Attempts to send the dataTask at index 0 of the taskQueue. If the app has sent too many requests in a given time frame, then delays the next requests until
    private func startTask() {
        appReadyHandler.performWhenReady(requireActive: false, requireConnectivity: true) {
            guard self.isDelayInProgress == false else {
                return
            }

            guard let dataTask = self.taskQueue.first else {
                return
            }

            let currentDate = self.dateProvider.now
            let delayNeededToAvoidRateLimit = self.delayNeededToAvoidRateLimit(currentDate: currentDate)
            let shouldDelay = delayNeededToAvoidRateLimit > (Constant.immediateResumeDelayThreshold + Constant.delayComparisonTolerance)

            guard shouldDelay == false else {
                self.isDelayInProgress = true
                HoundLogger.apiRequest.warning("DataTaskManager.startTask: Rate limit triggered, delaying next request by \(delayNeededToAvoidRateLimit) seconds for \(dataTask.originalRequest?.url?.description ?? "NO URL")")
                self.mainQueue.async(after: delayNeededToAvoidRateLimit) {
                    self.isDelayInProgress = false
                    self.startTask()
                }
                return
            }

            self.taskQueue.removeFirst()

            self.houndServerRequestDates.append(currentDate)
            self.trimRequestDatesToCapacity()

            dataTask.resume()

            self.startTask()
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
