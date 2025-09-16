//
//  RequestBatcher.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum RequestBatcher {
    @discardableResult static func process<T>(
        items: [T],
        limit: Int,
        send: @escaping ([T], @escaping ([T], ResponseStatusType, HoundError?) -> Void) -> Progress?,
        completion: @escaping ([T], ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard !items.isEmpty else {
            completion([], .successResponse, nil)
            return nil
        }
        guard items.count > limit else {
            return send(items, completion)
        }

        let batches = items.chunked(into: limit)
        var aggregated: [T] = []
        var aggregatedStatus: ResponseStatusType = .successResponse
        var aggregatedError: HoundError?
        var aggregatedProgress: Progress?
        var didFail = false

        func processBatch(at index: Int) {
            let progress = send(batches[index]) { results, status, error in
                if didFail { return }
                if aggregatedError == nil, let error = error {
                    aggregatedError = error
                }
                if status == .failureResponse {
                    didFail = true
                    aggregatedStatus = .failureResponse
                    aggregated.append(contentsOf: results)
                    completion(aggregated, aggregatedStatus, aggregatedError)
                    return
                }
                if status == .noResponse {
                    aggregatedStatus = .noResponse
                }
                aggregated.append(contentsOf: results)
                if index == batches.count - 1 {
                    completion(aggregated, aggregatedStatus, aggregatedError)
                    return
                }
                processBatch(at: index + 1)
            }
            if index == 0 {
                aggregatedProgress = progress
            }
        }

        processBatch(at: 0)
        return aggregatedProgress
    }

    @discardableResult static func processStatuses<T>(
        items: [T],
        limit: Int,
        send: @escaping ([T], @escaping (ResponseStatusType, HoundError?) -> Void) -> Progress?,
        completion: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard !items.isEmpty else {
            completion(.successResponse, nil)
            return nil
        }
        guard items.count > limit else {
            return send(items, completion)
        }

        let batches = items.chunked(into: limit)
        var aggregatedStatus: ResponseStatusType = .successResponse
        var aggregatedError: HoundError?
        var aggregatedProgress: Progress?
        var didFail = false

        func processBatch(at index: Int) {
            let progress = send(batches[index]) { status, error in
                if didFail { return }
                if aggregatedError == nil, let error = error {
                    aggregatedError = error
                }
                if status == .failureResponse {
                    didFail = true
                    aggregatedStatus = .failureResponse
                    completion(aggregatedStatus, aggregatedError)
                    return
                }
                if status == .noResponse {
                    aggregatedStatus = .noResponse
                }
                if index == batches.count - 1 {
                    completion(aggregatedStatus, aggregatedError)
                    return
                }
                processBatch(at: index + 1)
            }
            if index == 0 {
                aggregatedProgress = progress
            }
        }

        processBatch(at: 0)
        return aggregatedProgress
    }
}
