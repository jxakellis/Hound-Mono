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

    private enum LocalConstant {
        static let minimumBatchLimit = 1
    }

    @discardableResult static func process<T>(
        items: [T],
        limit: Int,
        send: @escaping ([T], @escaping ([T], ResponseStatusType, HoundError?) -> Void) -> Progress?,
        completion: @escaping ([T], ResponseStatusType, HoundError?) -> Void,
        onPartialFailure: (([PartialFailureContext<T>]) -> Void)? = nil
    ) -> Progress? {
        guard items.isEmpty == false else {
            HoundLogger.apiRequest.debug("RequestBatcher.process: No items to process, completing immediately")
            completion([], .successResponse, nil)
            return nil
        }

        let safeLimit = max(limit, LocalConstant.minimumBatchLimit)

        guard items.count > safeLimit else {
            HoundLogger.apiRequest.debug(
                "RequestBatcher.process: Processing single batch with \(items.count) items (limit: \(safeLimit))"
            )
            return send(items) { results, status, error in
                if status == .failureResponse {
                    let context = PartialFailureContext(attemptedItems: items, succeededItems: results)
                    onPartialFailure?([context])
                }
                switch status {
                case .successResponse:
                    HoundLogger.apiRequest.debug(
                        "RequestBatcher.process: Completed single batch successfully with \(results.count) results"
                    )
                case .noResponse:
                    HoundLogger.apiRequest.warning(
                        "RequestBatcher.process: Single batch completed with no response for \(items.count) items"
                    )
                case .failureResponse:
                    HoundLogger.apiRequest.error(
                        "RequestBatcher.process: Single batch failed for \(items.count) items"
                    )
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
        var aggregatedStatus: ResponseStatusType = .successResponse
        var aggregatedError: HoundError?
        var failureContexts: [PartialFailureContext<T>] = []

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

                if index == batches.count - 1 {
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
                    return
                }

                processBatch(at: index + 1)
            }
        }

        processBatch(at: 0)
        return aggregatedProgress
    }

    @discardableResult static func processStatuses<T>(
        items: [T],
        limit: Int,
        send: @escaping ([T], @escaping (ResponseStatusType, HoundError?) -> Void) -> Progress?,
        completion: @escaping (ResponseStatusType, HoundError?) -> Void,
        onPartialFailure: (([PartialFailureContext<T>]) -> Void)? = nil
    ) -> Progress? {
        guard items.isEmpty == false else {
            HoundLogger.apiRequest.debug("RequestBatcher.processStatuses: No items to process, completing immediately")
            completion(.successResponse, nil)
            return nil
        }

        let safeLimit = max(limit, LocalConstant.minimumBatchLimit)

        guard items.count > safeLimit else {
            HoundLogger.apiRequest.debug(
                "RequestBatcher.processStatuses: Processing single batch with \(items.count) items (limit: \(safeLimit))"
            )
            return send(items) { status, error in
                if status == .failureResponse {
                    let context = PartialFailureContext(attemptedItems: items, succeededItems: [])
                    onPartialFailure?([context])
                }
                switch status {
                case .successResponse:
                    HoundLogger.apiRequest.debug("RequestBatcher.processStatuses: Completed single batch successfully")
                case .noResponse:
                    HoundLogger.apiRequest.warning(
                        "RequestBatcher.processStatuses: Single batch completed with no response for \(items.count) items"
                    )
                case .failureResponse:
                    HoundLogger.apiRequest.error(
                        "RequestBatcher.processStatuses: Single batch failed for \(items.count) items"
                    )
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

        var aggregatedStatus: ResponseStatusType = .successResponse
        var aggregatedError: HoundError?
        var failureContexts: [PartialFailureContext<T>] = []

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

                if index == batches.count - 1 {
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
                    return
                }

                processBatch(at: index + 1)
            }
        }

        processBatch(at: 0)
        return aggregatedProgress
    }
}
