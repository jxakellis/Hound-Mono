//
//  DataTaskManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/18/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class DataTaskManager: HoundManagerProtocol {

    // MARK: - HoundManagerProtocol

    func initialize() {}

    static let shared = DataTaskManager()

    private init() {}

    // MARK: - Properties

    /// Tracks the date at which a certain task made a request to the Hound server in order to make sure the rate limit isn't exceeded.
    private var houndServerRequestDates: [Date] = []

    /// For a given rateLimitEvaluationTimePeriod, this is the amount of requests that can be performed without triggering a rate limit. Requests per period: The number of requests over the period of time that will trigger the rate limiting rule.
    private let numberOfRequestsAllowedInTimePeriod: Int = (50 - 1)

    /// The time period in which a specified number of requests can be made to the hound server without getting a rate limit from cloudflare. The true value is multiplied by 1.2 to provide extra padding. Period: The period of time to consider (in seconds) when evaluating the rate.
    private let rateLimitEvaluationTimePeriod: Double = (10.0 * 1.2)

    /// If a rate limit is triggered, this is the time period for how long we are timed out for. The true value is multiplied by 1.2 to provide extra padding
    private let rateLimitTimeOutTimePeriod: Double = (10.0 * 1.2)

    /// If we receive a rate limit from the Hound server, track this date so we can delay
    var lastDateRateLimitReceived: Date?

    /// The queue of URLSessionDataTask that need to perform their requests to the Hound server. Index 0 is highest priority
    private var taskQueue: [URLSessionDataTask] = []

    /// If startTask triggered a delay that is a recursive call to itself, waiting a specified amount of time to avoid the rate limit, then this is true
    private var isDelayInProgress: Bool = false

    /// If a dataTask hasn't been queued yet
    func enqueueTask(dataTask: URLSessionDataTask) {
        DispatchQueue.main.async {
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
        AppReadyManager.shared.performWhenReady(requireActive: false) {
            guard self.isDelayInProgress == false else {
                return
            }

            let delayNeededToAvoidRateLimit: Double = {
                    // E.g. rateLimitTimeOutTimePeriod 10 seconds
                    // lastDateRateLimitReceived 30.0 seconds ago -> 30.0 <= 10.0 -> false -> this code not invoked
                    // lastDateRateLimitReceived 5.0 seconds ago -> 10.0 - 5.0 -> 5.0
                if let lastDateRateLimitReceived = self.lastDateRateLimitReceived,
                   lastDateRateLimitReceived.distance(to: Date()) <= self.rateLimitTimeOutTimePeriod {
                    return self.rateLimitTimeOutTimePeriod - lastDateRateLimitReceived.distance(to: Date())
                }

                guard let oldestRequestAtStartOfTimePeriod = self.houndServerRequestDates[safe: self.houndServerRequestDates.count - 1 - self.numberOfRequestsAllowedInTimePeriod] else {
                    return 0.0
                }

                // Find the delay in which we wait long enough to perform the next request, so the tail end of the rate limit requests is older than the rate limit period. This ensures that, for examples, we have a 10 second rate limit period where CloudFlare won't allow more than 20 requests, we wait long enough so that 20th request is older than 10 seconds. Ensuring CloudFlare is ready to accept a new request.
                // E.g. rateLimitEvaluationTimePeriod 10 seconds
                // oldestRequestAtStartOfTimePeriod 30.0 seconds ago -> (10.0 - 30.0) -> -20.0 -> 0.0
                // oldestRequestAtStartOfTimePeriod 5.0 seconds ago -> (10.0 - 5.0) -> 5.0 -> 5.0
                return max(0.0, self.rateLimitEvaluationTimePeriod - oldestRequestAtStartOfTimePeriod.distance(to: Date()))
            }()

            guard delayNeededToAvoidRateLimit <= 0.1 else {
                self.isDelayInProgress = true
                HoundLogger.apiRequest.warning("DataTaskManager.startTask: Rate limit triggered, delaying next request by \(delayNeededToAvoidRateLimit) seconds for \(self.taskQueue.first?.originalRequest?.url?.description ?? "NO URL")")
                DispatchQueue.main.asyncAfter(deadline: .now() + delayNeededToAvoidRateLimit) {
                    self.isDelayInProgress = false
                    self.startTask()
                }
                return
            }

            guard let dataTask = self.taskQueue.first else {
                return
            }

            // If we successfully for the first element from taskQueue, we can explictely remove that element without fear of crashing
            self.taskQueue.removeFirst()

            self.houndServerRequestDates.append(Date())

            dataTask.resume()

            self.startTask()
        }
    }
}
