//
//  RequestBatcher.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum RequestBatcher {
    struct PartialFailureContext<T> {
        let attemptedItems: [T]
        let succeededItems: [T]
    }

    struct FailurePolicy {
        struct Context {
            let latestStatus: RequestUtils.ResponseStatusType
            let sequentialFailureCount: Int
            let completedBatchCount: Int
            let totalBatchCount: Int
        }

        private let shouldStopClosure: (Context) -> Bool

        init(shouldStop: @escaping (Context) -> Bool) {
            shouldStopClosure = shouldStop
        }

        func shouldStopProcessing(for context: Context) -> Bool {
            shouldStopClosure(context)
        }

        static func sequentialFailures(limit: Int) -> FailurePolicy {
            let safeLimit = max(limit, LocalConstant.minimumSequentialFailureLimit)
            return FailurePolicy { context in
                guard context.latestStatus == .failureResponse else { return false }
                return context.sequentialFailureCount >= safeLimit
            }
        }
    }

    private enum LocalConstant {
        static let minimumBatchLimit = 1
        static let minimumSequentialFailureLimit = 1
    }

    @discardableResult static func process<T>(
        items: [T],
        limit: Int,
        send: @escaping ([T], @escaping ([T], RequestUtils.ResponseStatusType, HoundError?) -> Void) -> Progress?,
        completion: @escaping ([T], RequestUtils.ResponseStatusType, HoundError?) -> Void,
        failurePolicy: FailurePolicy? = nil,
        onPartialFailure: (([PartialFailureContext<T>]) -> Void)? = nil
    ) -> Progress? {
        guard items.isEmpty == false else {
            HoundLogger.apiRequest.debug("RequestBatcher.process: No items to process, completing immediately")
            completion([], .successResponse, nil)
            return nil
        }

        let safeLimit = max(limit, LocalConstant.minimumBatchLimit)

        guard items.count > safeLimit else {
            return send(items) { results, status, error in
                if status == .failureResponse {
                    let context = PartialFailureContext(attemptedItems: items, succeededItems: results)
                    onPartialFailure?([context])
                }
                completion(results, status, error)
            }
        }

        let batches = items.chunked(into: safeLimit)
        HoundLogger.apiRequest.debug(
            "RequestBatcher.process: Processing \(items.count) items in \(batches.count) batches (limit: \(safeLimit))"
        )
        let aggregatedProgress = Progress(totalUnitCount: Int64(items.count))
        let progressLock = NSLock()
        var completedCount: Int64 = 0

        func advanceProgress(by amount: Int) {
            guard amount > 0 else { return }
            progressLock.lock()
            completedCount += Int64(amount)
            aggregatedProgress.completedUnitCount = min(aggregatedProgress.totalUnitCount, completedCount)
            progressLock.unlock()
        }

        var aggregated: [T] = []
        var aggregatedStatus: RequestUtils.ResponseStatusType = .successResponse
        var aggregatedError: HoundError?
        var failureContexts: [PartialFailureContext<T>] = []
        var sequentialFailureCount = 0

        func finalizeProcessing(completedBatchCount: Int, didStopDueToPolicy: Bool) {
            if didStopDueToPolicy {
                HoundLogger.apiRequest.warning(
                    "RequestBatcher.process: Stopping after \(completedBatchCount) batches due to failure policy (sequential failures: \(sequentialFailureCount))"
                )
            }
            if failureContexts.isEmpty == false {
                HoundLogger.apiRequest.warning(
                    "RequestBatcher.process: Encountered partial failures in \(failureContexts.count) batches"
                )
                onPartialFailure?(failureContexts)
            }
            HoundLogger.apiRequest.debug(
                "RequestBatcher.process: Completed processing with aggregated status \(aggregatedStatus)"
            )
            completion(aggregated, aggregatedStatus, aggregatedError)
        }

        func continueProcessing(after index: Int, status: RequestUtils.ResponseStatusType) {
            if status == .failureResponse {
                sequentialFailureCount += 1
            }
            else {
                sequentialFailureCount = 0
            }

            let completedBatchCount = index + 1

            if completedBatchCount == batches.count {
                finalizeProcessing(completedBatchCount: completedBatchCount, didStopDueToPolicy: false)
                return
            }

            if let failurePolicy {
                let context = FailurePolicy.Context(
                    latestStatus: status,
                    sequentialFailureCount: sequentialFailureCount,
                    completedBatchCount: completedBatchCount,
                    totalBatchCount: batches.count
                )

                if failurePolicy.shouldStopProcessing(for: context) {
                    finalizeProcessing(completedBatchCount: completedBatchCount, didStopDueToPolicy: true)
                    return
                }
            }

            processBatch(at: index + 1)
        }

        func processBatch(at index: Int) {
            let batch = batches[index]
            HoundLogger.apiRequest.debug(
                "RequestBatcher.process: Sending batch \(index + 1)/\(batches.count) with \(batch.count) items"
            )
            _ = send(batch) { results, status, error in
                if aggregatedError == nil, let error {
                    aggregatedError = error
                }

                switch status {
                case .successResponse:
                    aggregated.append(contentsOf: results)
                    HoundLogger.apiRequest.debug(
                        "RequestBatcher.process: Batch \(index + 1)/\(batches.count) succeeded with \(results.count) results"
                    )
                case .noResponse:
                    if aggregatedStatus != .failureResponse {
                        aggregatedStatus = .noResponse
                    }
                    aggregated.append(contentsOf: results)
                    HoundLogger.apiRequest.warning(
                        "RequestBatcher.process: Batch \(index + 1)/\(batches.count) returned no response for \(batch.count) items"
                    )
                case .failureResponse:
                    aggregatedStatus = .failureResponse
                    failureContexts.append(PartialFailureContext(attemptedItems: batch, succeededItems: results))
                    aggregated.append(contentsOf: results)
                    HoundLogger.apiRequest.error(
                        "RequestBatcher.process: Batch \(index + 1)/\(batches.count) failed (succeeded items: \(results.count))"
                    )
                }

                advanceProgress(by: batch.count)
                continueProcessing(after: index, status: status)
            }
        }

        processBatch(at: 0)
        return aggregatedProgress
    }

    @discardableResult static func processStatuses<T>(
        items: [T],
        limit: Int,
        send: @escaping ([T], @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void) -> Progress?,
        completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void,
        failurePolicy: FailurePolicy? = nil,
        onPartialFailure: (([PartialFailureContext<T>]) -> Void)? = nil
    ) -> Progress? {
        guard items.isEmpty == false else {
            HoundLogger.apiRequest.debug("RequestBatcher.processStatuses: No items to process, completing immediately")
            completion(.successResponse, nil)
            return nil
        }

        let safeLimit = max(limit, LocalConstant.minimumBatchLimit)

        guard items.count > safeLimit else {
            return send(items) { status, error in
                if status == .failureResponse {
                    let context = PartialFailureContext(attemptedItems: items, succeededItems: [])
                    onPartialFailure?([context])
                }
                completion(status, error)
            }
        }

        let batches = items.chunked(into: safeLimit)
        HoundLogger.apiRequest.debug(
            "RequestBatcher.processStatuses: Processing \(items.count) items in \(batches.count) batches (limit: \(safeLimit))"
        )
        let aggregatedProgress = Progress(totalUnitCount: Int64(items.count))
        let progressLock = NSLock()
        var completedCount: Int64 = 0

        func advanceProgress(by amount: Int) {
            guard amount > 0 else { return }
            progressLock.lock()
            completedCount += Int64(amount)
            aggregatedProgress.completedUnitCount = min(aggregatedProgress.totalUnitCount, completedCount)
            progressLock.unlock()
        }

        var aggregatedStatus: RequestUtils.ResponseStatusType = .successResponse
        var aggregatedError: HoundError?
        var failureContexts: [PartialFailureContext<T>] = []
        var sequentialFailureCount = 0

        func finalizeProcessing(completedBatchCount: Int, didStopDueToPolicy: Bool) {
            if didStopDueToPolicy {
                HoundLogger.apiRequest.warning(
                    "RequestBatcher.processStatuses: Stopping after \(completedBatchCount) batches due to failure policy (sequential failures: \(sequentialFailureCount))"
                )
            }
            if failureContexts.isEmpty == false {
                HoundLogger.apiRequest.warning(
                    "RequestBatcher.processStatuses: Encountered partial failures in \(failureContexts.count) batches"
                )
                onPartialFailure?(failureContexts)
            }
            HoundLogger.apiRequest.debug(
                "RequestBatcher.processStatuses: Completed processing with aggregated status \(aggregatedStatus)"
            )
            completion(aggregatedStatus, aggregatedError)
        }

        func continueProcessing(after index: Int, status: RequestUtils.ResponseStatusType) {
            if status == .failureResponse {
                sequentialFailureCount += 1
            }
            else {
                sequentialFailureCount = 0
            }

            let completedBatchCount = index + 1

            if completedBatchCount == batches.count {
                finalizeProcessing(completedBatchCount: completedBatchCount, didStopDueToPolicy: false)
                return
            }

            if let failurePolicy {
                let context = FailurePolicy.Context(
                    latestStatus: status,
                    sequentialFailureCount: sequentialFailureCount,
                    completedBatchCount: completedBatchCount,
                    totalBatchCount: batches.count
                )

                if failurePolicy.shouldStopProcessing(for: context) {
                    finalizeProcessing(completedBatchCount: completedBatchCount, didStopDueToPolicy: true)
                    return
                }
            }

            processBatch(at: index + 1)
        }

        func processBatch(at index: Int) {
            let batch = batches[index]
            HoundLogger.apiRequest.debug(
                "RequestBatcher.processStatuses: Sending batch \(index + 1)/\(batches.count) with \(batch.count) items"
            )
            _ = send(batch) { status, error in
                if aggregatedError == nil, let error {
                    aggregatedError = error
                }

                switch status {
                case .successResponse:
                    break
                case .noResponse:
                    if aggregatedStatus != .failureResponse {
                        aggregatedStatus = .noResponse
                    }
                    HoundLogger.apiRequest.warning(
                        "RequestBatcher.processStatuses: Batch \(index + 1)/\(batches.count) returned no response for \(batch.count) items"
                    )
                case .failureResponse:
                    aggregatedStatus = .failureResponse
                    failureContexts.append(PartialFailureContext(attemptedItems: batch, succeededItems: []))
                    HoundLogger.apiRequest.error(
                        "RequestBatcher.processStatuses: Batch \(index + 1)/\(batches.count) failed"
                    )
                }

                advanceProgress(by: batch.count)
                continueProcessing(after: index, status: status)
            }
        }

        processBatch(at: 0)
        return aggregatedProgress
    }
}
