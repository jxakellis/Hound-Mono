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
            _ = send(batch) { results, status, error in
                if aggregatedError == nil, let error = error {
                    aggregatedError = error
                }

                switch status {
                case .successResponse:
                    aggregated.append(contentsOf: results)
                case .noResponse:
                    if aggregatedStatus != .failureResponse {
                        aggregatedStatus = .noResponse
                    }
                    aggregated.append(contentsOf: results)
                case .failureResponse:
                    aggregatedStatus = .failureResponse
                    failureContexts.append(PartialFailureContext(attemptedItems: batch, succeededItems: results))
                    aggregated.append(contentsOf: results)
                }

                advanceProgress(by: batch.count)

                if index == batches.count - 1 {
                    if failureContexts.isEmpty == false {
                        onPartialFailure?(failureContexts)
                    }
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
            _ = send(batch) { status, error in
                if aggregatedError == nil, let error = error {
                    aggregatedError = error
                }

                switch status {
                case .successResponse:
                    break
                case .noResponse:
                    if aggregatedStatus != .failureResponse {
                        aggregatedStatus = .noResponse
                    }
                case .failureResponse:
                    aggregatedStatus = .failureResponse
                    failureContexts.append(PartialFailureContext(attemptedItems: batch, succeededItems: []))
                }

                advanceProgress(by: batch.count)

                if index == batches.count - 1 {
                    if failureContexts.isEmpty == false {
                        onPartialFailure?(failureContexts)
                    }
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
