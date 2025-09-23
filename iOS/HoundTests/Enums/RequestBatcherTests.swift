//
//  RequestBatcherTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import Foundation
import XCTest

private enum TestConstant {
    static let expectationTimeout: TimeInterval = 0.1
    static let failurePolicySequentialLimit = 2
    static let failurePolicyImmediateStopLimit = 0
}

private struct RequestBatcherTestError: HoundErrorType {
    let code: String

    init(_ code: String) {
        self.code = code
    }
}

private func makeError(name: String) -> HoundError {
    HoundError(code: RequestBatcherTestError(name), description: name, onTap: nil)
}

final class RequestBatcherTests: XCTestCase {
    func testProcessEmptyItemsCompletesImmediately() {
        let items: [Int] = []
        let limit = 3
        
        var sendCalled = false
        var partialCalled = false
        var completionResults: [Int]?
        var completionStatus: RequestUtils.ResponseStatusType?
        var completionError: HoundError?
        
        let completionExpectation = expectation(description: "completion")
        
        let progress = RequestBatcher.process(
            items: items,
            limit: limit,
            send: { _, _ in
                sendCalled = true
                return nil
            },
            completion: { results, status, error in
                completionResults = results
                completionStatus = status
                completionError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { _ in
                partialCalled = true
            }
        )
        
        wait(for: [completionExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertNil(progress)
        XCTAssertFalse(sendCalled)
        XCTAssertFalse(partialCalled)
        XCTAssertEqual(completionResults, [])
        XCTAssertEqual(completionStatus, .successResponse)
        XCTAssertNil(completionError)
    }
    
    func testProcessSingleBatchSuccessReturnsSendProgressWithoutPartialFailure() {
        let items = [1, 2, 3]
        let limit = 5
        let progressStub = Progress(totalUnitCount: 1)
        
        var sendCount = 0
        var partialCalled = false
        var completionResults: [Int]?
        var completionStatus: RequestUtils.ResponseStatusType?
        var completionError: HoundError?
        
        let completionExpectation = expectation(description: "completion")
        let partialExpectation = expectation(description: "partial failure")
        partialExpectation.isInverted = true
        
        let progress = RequestBatcher.process(
            items: items,
            limit: limit,
            send: { batch, completion in
                sendCount += 1
                XCTAssertEqual(batch, items)
                completion(items, .successResponse, nil)
                return progressStub
            },
            completion: { results, status, error in
                completionResults = results
                completionStatus = status
                completionError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { _ in
                partialCalled = true
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertTrue(progress === progressStub)
        XCTAssertEqual(sendCount, 1)
        
        wait(for: [completionExpectation, partialExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertFalse(partialCalled)
        XCTAssertEqual(completionResults, items)
        XCTAssertEqual(completionStatus, .successResponse)
        XCTAssertNil(completionError)
    }
    
    func testProcessSingleBatchFailureNotifiesPartialFailure() {
        let items = [1, 2, 3]
        let limit = 5
        let progressStub = Progress(totalUnitCount: 1)
        let failureError = makeError(name: "Failure")
        
        var sendCount = 0
        var callbackOrder: [String] = []
        var partialContexts: [RequestBatcher.PartialFailureContext<Int>]?
        var completionResults: [Int]?
        var completionStatus: RequestUtils.ResponseStatusType?
        var completionError: HoundError?
        
        let partialExpectation = expectation(description: "partial failure")
        let completionExpectation = expectation(description: "completion")
        
        let progress = RequestBatcher.process(
            items: items,
            limit: limit,
            send: { batch, completion in
                sendCount += 1
                XCTAssertEqual(batch, items)
                completion([1, 2], .failureResponse, failureError)
                return progressStub
            },
            completion: { results, status, error in
                callbackOrder.append("completion")
                completionResults = results
                completionStatus = status
                completionError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { contexts in
                callbackOrder.append("partial")
                partialContexts = contexts
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertTrue(progress === progressStub)
        XCTAssertEqual(sendCount, 1)
        
        wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertEqual(callbackOrder, ["partial", "completion"])
        XCTAssertEqual(partialContexts?.count, 1)
        XCTAssertEqual(partialContexts?.first?.attemptedItems, items)
        XCTAssertEqual(partialContexts?.first?.succeededItems, [1, 2])
        XCTAssertEqual(completionResults, [1, 2])
        XCTAssertEqual(completionStatus, .failureResponse)
        XCTAssertTrue(completionError === failureError)
    }
    
    func testProcessMultipleBatchesAggregatesResultsStatusesAndErrors() {
        let items = [1, 2, 3, 4, 5, 6]
        let limit = 2
        let firstError = makeError(name: "First Failure")
        let secondError = makeError(name: "Second Failure")
        
        var batches: [[Int]] = []
        var pendingCompletions: [([Int], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var callbackOrder: [String] = []
        var aggregatedResults: [Int]?
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        var partialContexts: [RequestBatcher.PartialFailureContext<Int>]? = []
        
        let partialExpectation = expectation(description: "partial failure")
        let completionExpectation = expectation(description: "completion")
        
        let progress = RequestBatcher.process(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { results, status, error in
                callbackOrder.append("completion")
                aggregatedResults = results
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { contexts in
                callbackOrder.append("partial")
                partialContexts = contexts
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[1, 2]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion([1], .failureResponse, firstError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion([3, 4], .successResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(4))
        XCTAssertEqual(batches, [[1, 2], [3, 4], [5, 6]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let thirdCompletion = pendingCompletions.removeFirst()
        thirdCompletion([5], .failureResponse, secondError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(6))
        XCTAssertTrue(pendingCompletions.isEmpty)
        
        wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertEqual(callbackOrder, ["partial", "completion"])
        XCTAssertEqual(aggregatedResults, [1, 3, 4, 5])
        XCTAssertEqual(aggregatedStatus, .failureResponse)
        XCTAssertTrue(aggregatedError === firstError)
        XCTAssertEqual(partialContexts?.map { $0.attemptedItems }, [[1, 2], [5, 6]])
        XCTAssertEqual(partialContexts?.map { $0.succeededItems }, [[1], [5]])
        XCTAssertEqual(progress?.completedUnitCount, Int64(items.count))
        XCTAssertEqual(batches, [[1, 2], [3, 4], [5, 6]])
    }
    
    func testProcessMultipleBatchesAllSuccessAggregatesResultsAndKeepsSuccessStatus() {
        let items = [1, 2, 3, 4]
        let limit = 2
        
        var batches: [[Int]] = []
        var pendingCompletions: [([Int], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var aggregatedResults: [Int]?
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        
        let completionExpectation = expectation(description: "completion")
        let partialExpectation = expectation(description: "partial failure")
        partialExpectation.isInverted = true
        
        let progress = RequestBatcher.process(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { results, status, error in
                aggregatedResults = results
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { _ in
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[1, 2]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion([1, 2], .successResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion([3, 4], .successResponse, nil)
        XCTAssertTrue(pendingCompletions.isEmpty)
        
        wait(for: [completionExpectation, partialExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertEqual(aggregatedResults, items)
        XCTAssertEqual(aggregatedStatus, .successResponse)
        XCTAssertNil(aggregatedError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(items.count))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
    }
    
    func testProcessMultipleBatchesWithLaterErrorCapturesFirstNonNilError() {
        let items = [1, 2, 3, 4]
        let limit = 2
        let laterError = makeError(name: "Later Failure")
        
        var batches: [[Int]] = []
        var pendingCompletions: [([Int], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var aggregatedResults: [Int]?
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        var partialContexts: [RequestBatcher.PartialFailureContext<Int>]? = []
        
        let partialExpectation = expectation(description: "partial failure")
        let completionExpectation = expectation(description: "completion")
        
        let progress = RequestBatcher.process(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { results, status, error in
                aggregatedResults = results
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { contexts in
                partialContexts = contexts
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[1, 2]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion([1], .failureResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion([3], .failureResponse, laterError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(4))
        XCTAssertTrue(pendingCompletions.isEmpty)
        
        wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertEqual(aggregatedResults, [1, 3])
        XCTAssertEqual(aggregatedStatus, .failureResponse)
        XCTAssertTrue(aggregatedError === laterError)
        XCTAssertEqual(partialContexts?.map { $0.attemptedItems }, [[1, 2], [3, 4]])
        XCTAssertEqual(partialContexts?.map { $0.succeededItems }, [[1], [3]])
        XCTAssertEqual(progress?.completedUnitCount, Int64(items.count))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
    }
    
    func testProcessMultipleBatchesAllFailuresWithoutErrorsLeaveAggregatedErrorNil() {
        let items = [1, 2, 3, 4]
        let limit = 2

        var batches: [[Int]] = []
        var pendingCompletions: [([Int], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var callbackOrder: [String] = []
        var aggregatedResults: [Int]?
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        var partialContexts: [RequestBatcher.PartialFailureContext<Int>]? = []
        
        let partialExpectation = expectation(description: "partial failure")
        let completionExpectation = expectation(description: "completion")
        
        let progress = RequestBatcher.process(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { results, status, error in
                callbackOrder.append("completion")
                aggregatedResults = results
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { contexts in
                callbackOrder.append("partial")
                partialContexts = contexts
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[1, 2]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion([1], .failureResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion([3], .failureResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(4))
        XCTAssertTrue(pendingCompletions.isEmpty)
        
        wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertEqual(callbackOrder, ["partial", "completion"])
        XCTAssertEqual(aggregatedResults, [1, 3])
        XCTAssertEqual(aggregatedStatus, .failureResponse)
        XCTAssertNil(aggregatedError)
        XCTAssertEqual(partialContexts?.map { $0.attemptedItems }, [[1, 2], [3, 4]])
        XCTAssertEqual(partialContexts?.map { $0.succeededItems }, [[1], [3]])
        XCTAssertEqual(progress?.completedUnitCount, Int64(items.count))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
    }

    func testProcessStopsAfterSequentialFailuresBasedOnPolicy() {
        let items = [1, 2, 3, 4, 5, 6]
        let limit = 2
        let firstError = makeError(name: "First Failure")
        let secondError = makeError(name: "Second Failure")

        var batches: [[Int]] = []
        var pendingCompletions: [([Int], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var callbackOrder: [String] = []
        var aggregatedResults: [Int]?
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        var partialContexts: [RequestBatcher.PartialFailureContext<Int>]? = []

        let partialExpectation = expectation(description: "partial failure")
        let completionExpectation = expectation(description: "completion")

        let progress = RequestBatcher.process(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { results, status, error in
                callbackOrder.append("completion")
                aggregatedResults = results
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            failurePolicy: .sequentialFailures(limit: TestConstant.failurePolicySequentialLimit),
            onPartialFailure: { contexts in
                callbackOrder.append("partial")
                partialContexts = contexts
                partialExpectation.fulfill()
            }
        )

        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[1, 2]])
        XCTAssertEqual(pendingCompletions.count, 1)

        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion([1], .failureResponse, firstError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
        XCTAssertEqual(pendingCompletions.count, 1)

        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion([3], .failureResponse, secondError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(4))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
        XCTAssertTrue(pendingCompletions.isEmpty)

        wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)

        XCTAssertEqual(callbackOrder, ["partial", "completion"])
        XCTAssertEqual(aggregatedResults, [1, 3])
        XCTAssertEqual(aggregatedStatus, .failureResponse)
        XCTAssertTrue(aggregatedError === firstError)
        XCTAssertEqual(partialContexts?.map { $0.attemptedItems }, [[1, 2], [3, 4]])
        XCTAssertEqual(partialContexts?.map { $0.succeededItems }, [[1], [3]])
    }

    func testProcessSequentialFailurePolicyResetsAfterSuccess() {
        let items = Array(0..<10)
        let limit = 2
        let firstError = makeError(name: "First Failure")
        let thirdError = makeError(name: "Third Failure")

        var batches: [[Int]] = []
        var pendingCompletions: [([Int], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var callbackOrder: [String] = []
        var aggregatedResults: [Int]?
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        var partialContexts: [RequestBatcher.PartialFailureContext<Int>]? = []

        let partialExpectation = expectation(description: "partial failure")
        let completionExpectation = expectation(description: "completion")

        let progress = RequestBatcher.process(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { results, status, error in
                callbackOrder.append("completion")
                aggregatedResults = results
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            failurePolicy: .sequentialFailures(limit: TestConstant.failurePolicySequentialLimit),
            onPartialFailure: { contexts in
                callbackOrder.append("partial")
                partialContexts = contexts
                partialExpectation.fulfill()
            }
        )

        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[0, 1]])
        XCTAssertEqual(pendingCompletions.count, 1)

        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion([0], .failureResponse, firstError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertEqual(batches, [[0, 1], [2, 3]])
        XCTAssertEqual(pendingCompletions.count, 1)

        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion([2, 3], .successResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(4))
        XCTAssertEqual(batches, [[0, 1], [2, 3], [4, 5]])
        XCTAssertEqual(pendingCompletions.count, 1)

        let thirdCompletion = pendingCompletions.removeFirst()
        thirdCompletion([4], .failureResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(6))
        XCTAssertEqual(batches, [[0, 1], [2, 3], [4, 5], [6, 7]])
        XCTAssertEqual(pendingCompletions.count, 1)

        let fourthCompletion = pendingCompletions.removeFirst()
        fourthCompletion([], .failureResponse, thirdError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(8))
        XCTAssertEqual(batches, [[0, 1], [2, 3], [4, 5], [6, 7]])
        XCTAssertTrue(pendingCompletions.isEmpty)

        wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)

        XCTAssertEqual(callbackOrder, ["partial", "completion"])
        XCTAssertEqual(aggregatedResults, [0, 2, 3, 4])
        XCTAssertEqual(aggregatedStatus, .failureResponse)
        XCTAssertTrue(aggregatedError === firstError)
        XCTAssertEqual(partialContexts?.map { $0.attemptedItems }, [[0, 1], [4, 5], [6, 7]])
        XCTAssertEqual(partialContexts?.map { $0.succeededItems }, [[0], [4], []])
    }

    func testProcessSequentialFailurePolicyResetsAfterNoResponse() {
        let items = Array(1...10)
        let limit = 2
        let firstError = makeError(name: "First Failure")
        let fourthError = makeError(name: "Fourth Failure")

        var batches: [[Int]] = []
        var pendingCompletions: [([Int], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var callbackOrder: [String] = []
        var aggregatedResults: [Int]?
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        var partialContexts: [RequestBatcher.PartialFailureContext<Int>]? = []

        let partialExpectation = expectation(description: "partial failure")
        let completionExpectation = expectation(description: "completion")

        let progress = RequestBatcher.process(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { results, status, error in
                callbackOrder.append("completion")
                aggregatedResults = results
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            failurePolicy: .sequentialFailures(limit: TestConstant.failurePolicySequentialLimit),
            onPartialFailure: { contexts in
                callbackOrder.append("partial")
                partialContexts = contexts
                partialExpectation.fulfill()
            }
        )

        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[1, 2]])
        XCTAssertEqual(pendingCompletions.count, 1)

        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion([1], .failureResponse, firstError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
        XCTAssertEqual(pendingCompletions.count, 1)

        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion([3, 4], .noResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(4))
        XCTAssertEqual(batches, [[1, 2], [3, 4], [5, 6]])
        XCTAssertEqual(pendingCompletions.count, 1)

        let thirdCompletion = pendingCompletions.removeFirst()
        thirdCompletion([5], .failureResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(6))
        XCTAssertEqual(batches, [[1, 2], [3, 4], [5, 6], [7, 8]])
        XCTAssertEqual(pendingCompletions.count, 1)

        let fourthCompletion = pendingCompletions.removeFirst()
        fourthCompletion([7], .failureResponse, fourthError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(8))
        XCTAssertEqual(batches, [[1, 2], [3, 4], [5, 6], [7, 8]])
        XCTAssertTrue(pendingCompletions.isEmpty)

        wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)

        XCTAssertEqual(callbackOrder, ["partial", "completion"])
        XCTAssertEqual(aggregatedResults, [1, 3, 4, 5, 7])
        XCTAssertEqual(aggregatedStatus, .failureResponse)
        XCTAssertTrue(aggregatedError === firstError)
        XCTAssertEqual(partialContexts?.map { $0.attemptedItems }, [[1, 2], [5, 6], [7, 8]])
        XCTAssertEqual(partialContexts?.map { $0.succeededItems }, [[1], [5], [7]])
    }

    func testProcessSequentialFailurePolicyHonorsMinimumLimit() {
        let items = [1, 2, 3]
        let limit = 1
        let failureError = makeError(name: "Failure")

        var batches: [[Int]] = []
        var pendingCompletions: [([Int], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var callbackOrder: [String] = []
        var aggregatedResults: [Int]?
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        var partialContexts: [RequestBatcher.PartialFailureContext<Int>]? = []

        let partialExpectation = expectation(description: "partial failure")
        let completionExpectation = expectation(description: "completion")

        let progress = RequestBatcher.process(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { results, status, error in
                callbackOrder.append("completion")
                aggregatedResults = results
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            failurePolicy: .sequentialFailures(limit: TestConstant.failurePolicyImmediateStopLimit),
            onPartialFailure: { contexts in
                callbackOrder.append("partial")
                partialContexts = contexts
                partialExpectation.fulfill()
            }
        )

        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[1]])
        XCTAssertEqual(pendingCompletions.count, 1)

        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion([], .failureResponse, failureError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(1))
        XCTAssertEqual(batches, [[1]])
        XCTAssertTrue(pendingCompletions.isEmpty)

        wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)

        XCTAssertEqual(callbackOrder, ["partial", "completion"])
        XCTAssertEqual(aggregatedResults, [])
        XCTAssertEqual(aggregatedStatus, .failureResponse)
        XCTAssertTrue(aggregatedError === failureError)
        XCTAssertEqual(partialContexts?.count, 1)
        XCTAssertEqual(partialContexts?.first?.attemptedItems, [1])
        XCTAssertEqual(partialContexts?.first?.succeededItems, [])
        XCTAssertEqual(progress?.completedUnitCount, Int64(1))
    }
    
    func testProcessSequentialFailurePolicyIgnoresNonFailureStatuses() {
            let items = Array(1...12)
            let limit = 2
            let firstError = makeError(name: "First Failure")
            let secondError = makeError(name: "Second Failure")
            let noResponseError = makeError(name: "No Response")

            var batches: [[Int]] = []
            var pendingCompletions: [([Int], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
            var callbackOrder: [String] = []
            var aggregatedResults: [Int]?
            var aggregatedStatus: RequestUtils.ResponseStatusType?
            var aggregatedError: HoundError?
            var partialContexts: [RequestBatcher.PartialFailureContext<Int>]? = []

            let partialExpectation = expectation(description: "partial failure")
            let completionExpectation = expectation(description: "completion")

            let progress = RequestBatcher.process(
                items: items,
                limit: limit,
                send: { batch, completion in
                    batches.append(batch)
                    pendingCompletions.append(completion)
                    return nil
                },
                completion: { results, status, error in
                    callbackOrder.append("completion")
                    aggregatedResults = results
                    aggregatedStatus = status
                    aggregatedError = error
                    completionExpectation.fulfill()
                },
                failurePolicy: .sequentialFailures(limit: TestConstant.failurePolicySequentialLimit),
                onPartialFailure: { contexts in
                    callbackOrder.append("partial")
                    partialContexts = contexts
                    partialExpectation.fulfill()
                }
            )

            XCTAssertNotNil(progress)
            XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
            XCTAssertEqual(progress?.completedUnitCount, Int64(0))
            XCTAssertEqual(batches, [[1, 2]])
            XCTAssertEqual(pendingCompletions.count, 1)

            let firstCompletion = pendingCompletions.removeFirst()
            firstCompletion([1], .failureResponse, firstError)
            XCTAssertEqual(progress?.completedUnitCount, Int64(2))
            XCTAssertEqual(batches, [[1, 2], [3, 4]])
            XCTAssertEqual(pendingCompletions.count, 1)

            let secondCompletion = pendingCompletions.removeFirst()
            secondCompletion([3, 4], .noResponse, noResponseError)
            XCTAssertEqual(progress?.completedUnitCount, Int64(4))
            XCTAssertEqual(batches, [[1, 2], [3, 4], [5, 6]])
            XCTAssertEqual(pendingCompletions.count, 1)

            let thirdCompletion = pendingCompletions.removeFirst()
            thirdCompletion([5], .failureResponse, nil)
            XCTAssertEqual(progress?.completedUnitCount, Int64(6))
            XCTAssertEqual(batches, [[1, 2], [3, 4], [5, 6], [7, 8]])
            XCTAssertEqual(pendingCompletions.count, 1)

            let fourthCompletion = pendingCompletions.removeFirst()
            fourthCompletion([], .failureResponse, secondError)
            XCTAssertEqual(progress?.completedUnitCount, Int64(8))
            XCTAssertEqual(batches, [[1, 2], [3, 4], [5, 6], [7, 8]])
            XCTAssertTrue(pendingCompletions.isEmpty)

            wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)

            XCTAssertEqual(callbackOrder, ["partial", "completion"])
            XCTAssertEqual(aggregatedResults, [1, 3, 4, 5])
            XCTAssertEqual(aggregatedStatus, .failureResponse)
            XCTAssertTrue(aggregatedError === firstError)
            XCTAssertEqual(partialContexts?.map { $0.attemptedItems }, [[1, 2], [5, 6], [7, 8]])
            let expectedSucceeded: [[Int]] = [[1], [5], []]
            XCTAssertEqual(partialContexts?.map { $0.succeededItems }, expectedSucceeded)
            XCTAssertEqual(progress?.completedUnitCount, Int64(8))
            XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        }

    func testProcessNoResponseWithoutFailuresAdjustsAggregatedStatusAndHonorsMinimumLimit() {
        let items = [10, 20]
        let limit = 0
        let noResponseError = makeError(name: "No Response")
        
        var batches: [[Int]] = []
        var pendingCompletions: [([Int], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var aggregatedResults: [Int]?
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        
        let completionExpectation = expectation(description: "completion")
        let partialExpectation = expectation(description: "partial failure")
        partialExpectation.isInverted = true
        
        let progress = RequestBatcher.process(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { results, status, error in
                aggregatedResults = results
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { _ in
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[10]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion([10], .successResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(1))
        XCTAssertEqual(batches, [[10], [20]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion([20], .noResponse, noResponseError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertTrue(pendingCompletions.isEmpty)
        
        wait(for: [completionExpectation, partialExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertEqual(aggregatedResults, [10, 20])
        XCTAssertEqual(aggregatedStatus, .noResponse)
        XCTAssertTrue(aggregatedError === noResponseError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(items.count))
        XCTAssertEqual(batches, [[10], [20]])
    }
    
    func testProcessLimitOneProcessesEachItemSequentiallyAndCollectsPartialFailure() {
        let items = [1, 2, 3]
        let limit = 1
        let failureError = makeError(name: "Failure")
        
        var batches: [[Int]] = []
        var pendingCompletions: [([Int], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var aggregatedResults: [Int]?
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        var partialContexts: [RequestBatcher.PartialFailureContext<Int>]? = []
        var partialCallCount = 0
        
        let partialExpectation = expectation(description: "partial failure")
        let completionExpectation = expectation(description: "completion")
        
        let progress = RequestBatcher.process(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { results, status, error in
                aggregatedResults = results
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { contexts in
                partialCallCount += 1
                partialContexts = contexts
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[1]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion([1], .successResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(1))
        XCTAssertEqual(batches, [[1], [2]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion([], .failureResponse, failureError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertEqual(batches, [[1], [2], [3]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let thirdCompletion = pendingCompletions.removeFirst()
        thirdCompletion([3], .successResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(3))
        XCTAssertTrue(pendingCompletions.isEmpty)
        
        wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertEqual(partialCallCount, 1)
        XCTAssertEqual(aggregatedResults, [1, 3])
        XCTAssertEqual(aggregatedStatus, .failureResponse)
        XCTAssertTrue(aggregatedError === failureError)
        XCTAssertEqual(partialContexts?.count, 1)
        XCTAssertEqual(partialContexts?.first?.attemptedItems, [2])
        XCTAssertEqual(partialContexts?.first?.succeededItems, [])
        XCTAssertEqual(batches, [[1], [2], [3]])
        XCTAssertEqual(progress?.completedUnitCount, Int64(items.count))
    }
    
    func testProcessStatusesEmptyItemsCompletesImmediately() {
        let items: [Int] = []
        let limit = 4
        
        var sendCalled = false
        var partialCalled = false
        var completionStatus: RequestUtils.ResponseStatusType?
        var completionError: HoundError?
        
        let completionExpectation = expectation(description: "completion")
        
        let progress = RequestBatcher.processStatuses(
            items: items,
            limit: limit,
            send: { _, _ in
                sendCalled = true
                return nil
            },
            completion: { status, error in
                completionStatus = status
                completionError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { _ in
                partialCalled = true
            }
        )
        
        wait(for: [completionExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertNil(progress)
        XCTAssertFalse(sendCalled)
        XCTAssertFalse(partialCalled)
        XCTAssertEqual(completionStatus, .successResponse)
        XCTAssertNil(completionError)
    }
    
    func testProcessStatusesSingleBatchFailureTriggersPartialFailure() {
        let items = [1, 2]
        let limit = 5
        let progressStub = Progress(totalUnitCount: 1)
        let failureError = makeError(name: "Failure")
        
        var sendCount = 0
        var callbackOrder: [String] = []
        var partialContexts: [RequestBatcher.PartialFailureContext<Int>]?
        var completionStatus: RequestUtils.ResponseStatusType?
        var completionError: HoundError?
        
        let partialExpectation = expectation(description: "partial failure")
        let completionExpectation = expectation(description: "completion")
        
        let progress = RequestBatcher.processStatuses(
            items: items,
            limit: limit,
            send: { batch, completion in
                sendCount += 1
                XCTAssertEqual(batch, items)
                completion(.failureResponse, failureError)
                return progressStub
            },
            completion: { status, error in
                callbackOrder.append("completion")
                completionStatus = status
                completionError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { contexts in
                callbackOrder.append("partial")
                partialContexts = contexts
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertTrue(progress === progressStub)
        XCTAssertEqual(sendCount, 1)
        
        wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertEqual(callbackOrder, ["partial", "completion"])
        XCTAssertEqual(partialContexts?.count, 1)
        XCTAssertEqual(partialContexts?.first?.attemptedItems, items)
        XCTAssertEqual(partialContexts?.first?.succeededItems, [])
        XCTAssertEqual(completionStatus, .failureResponse)
        XCTAssertTrue(completionError === failureError)
    }
    
    func testProcessStatusesSingleBatchSuccessReturnsSendProgressWithoutPartialFailure() {
        let items = [3, 4]
        let limit = 5
        let progressStub = Progress(totalUnitCount: 1)
        
        var sendCount = 0
        var partialCalled = false
        var completionStatus: RequestUtils.ResponseStatusType?
        var completionError: HoundError?
        
        let completionExpectation = expectation(description: "completion")
        let partialExpectation = expectation(description: "partial failure")
        partialExpectation.isInverted = true
        
        let progress = RequestBatcher.processStatuses(
            items: items,
            limit: limit,
            send: { batch, completion in
                sendCount += 1
                XCTAssertEqual(batch, items)
                completion(.successResponse, nil)
                return progressStub
            },
            completion: { status, error in
                completionStatus = status
                completionError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { _ in
                partialCalled = true
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertTrue(progress === progressStub)
        XCTAssertEqual(sendCount, 1)
        
        wait(for: [completionExpectation, partialExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertFalse(partialCalled)
        XCTAssertEqual(completionStatus, .successResponse)
        XCTAssertNil(completionError)
    }
    
    func testProcessStatusesMultipleBatchesAggregatesStatusAndError() {
        let items = [1, 2, 3, 4]
        let limit = 2
        let noResponseError = makeError(name: "No Response")
        let failureError = makeError(name: "Failure")
        
        var batches: [[Int]] = []
        var pendingCompletions: [(RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var callbackOrder: [String] = []
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        var partialContexts: [RequestBatcher.PartialFailureContext<Int>]? = []
        
        let partialExpectation = expectation(description: "partial failure")
        let completionExpectation = expectation(description: "completion")
        
        let progress = RequestBatcher.processStatuses(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { status, error in
                callbackOrder.append("completion")
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { contexts in
                callbackOrder.append("partial")
                partialContexts = contexts
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[1, 2]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion(.noResponse, noResponseError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion(.failureResponse, failureError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(4))
        XCTAssertTrue(pendingCompletions.isEmpty)
        
        wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertEqual(callbackOrder, ["partial", "completion"])
        XCTAssertEqual(aggregatedStatus, .failureResponse)
        XCTAssertTrue(aggregatedError === noResponseError)
        XCTAssertEqual(partialContexts?.map { $0.attemptedItems }, [[3, 4]])
        XCTAssertEqual(partialContexts?.map { $0.succeededItems }, [[]])
        XCTAssertEqual(progress?.completedUnitCount, Int64(items.count))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
    }
    
    func testProcessStatusesMultipleBatchesAllSuccessKeepsSuccessStatus() {
        let items = [1, 2, 3, 4]
        let limit = 2
        
        var batches: [[Int]] = []
        var pendingCompletions: [(RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        
        let completionExpectation = expectation(description: "completion")
        let partialExpectation = expectation(description: "partial failure")
        partialExpectation.isInverted = true
        
        let progress = RequestBatcher.processStatuses(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { status, error in
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { _ in
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[1, 2]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion(.successResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion(.successResponse, nil)
        XCTAssertTrue(pendingCompletions.isEmpty)
        
        wait(for: [completionExpectation, partialExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertEqual(aggregatedStatus, .successResponse)
        XCTAssertNil(aggregatedError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(items.count))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
    }
    
    func testProcessStatusesMultipleFailuresPreferFirstNonNilError() {
        let items = [1, 2, 3, 4]
        let limit = 2
        let laterError = makeError(name: "Later Failure")
        
        var batches: [[Int]] = []
        var pendingCompletions: [(RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        var partialContexts: [RequestBatcher.PartialFailureContext<Int>]? = []
        
        let partialExpectation = expectation(description: "partial failure")
        let completionExpectation = expectation(description: "completion")
        
        let progress = RequestBatcher.processStatuses(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { status, error in
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { contexts in
                partialContexts = contexts
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[1, 2]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion(.failureResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion(.failureResponse, laterError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(4))
        XCTAssertTrue(pendingCompletions.isEmpty)
        
        wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertEqual(aggregatedStatus, .failureResponse)
        XCTAssertTrue(aggregatedError === laterError)
        XCTAssertEqual(partialContexts?.map { $0.attemptedItems }, [[1, 2], [3, 4]])
        XCTAssertEqual(partialContexts?.map { $0.succeededItems }, [[], []])
        XCTAssertEqual(progress?.completedUnitCount, Int64(items.count))
        XCTAssertEqual(batches, [[1, 2], [3, 4]])
    }
    
    func testProcessStatusesMultipleFailuresWithoutErrorsLeaveAggregatedErrorNilAndHonorsMinimumLimit() {
        let items = [1, 2, 3]
        let limit = 0

        var batches: [[Int]] = []
        var pendingCompletions: [(RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var callbackOrder: [String] = []
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        var partialContexts: [RequestBatcher.PartialFailureContext<Int>]? = []
        
        let partialExpectation = expectation(description: "partial failure")
        let completionExpectation = expectation(description: "completion")
        
        let progress = RequestBatcher.processStatuses(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { status, error in
                callbackOrder.append("completion")
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { contexts in
                callbackOrder.append("partial")
                partialContexts = contexts
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[1]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion(.failureResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(1))
        XCTAssertEqual(batches, [[1], [2]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion(.failureResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertEqual(batches, [[1], [2], [3]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let thirdCompletion = pendingCompletions.removeFirst()
        thirdCompletion(.failureResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(3))
        XCTAssertTrue(pendingCompletions.isEmpty)
        
        wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertEqual(callbackOrder, ["partial", "completion"])
        XCTAssertEqual(aggregatedStatus, .failureResponse)
        XCTAssertNil(aggregatedError)
        let expectedAttempted = [[1], [2], [3]]
        let expectedSucceeded: [[Int]] = [[], [], []]
        XCTAssertEqual(partialContexts?.map { $0.attemptedItems }, expectedAttempted)
        XCTAssertEqual(partialContexts?.map { $0.succeededItems }, expectedSucceeded)
        XCTAssertEqual(progress?.completedUnitCount, Int64(items.count))
        XCTAssertEqual(batches, [[1], [2], [3]])
    }

    func testProcessStatusesSequentialFailurePolicyResetsAfterSuccess() {
        let items = Array(0..<10)
        let limit = 2
        let firstError = makeError(name: "First Failure")

        var batches: [[Int]] = []
        var pendingCompletions: [(RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var callbackOrder: [String] = []
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        var partialContexts: [RequestBatcher.PartialFailureContext<Int>]? = []

        let partialExpectation = expectation(description: "partial failure")
        let completionExpectation = expectation(description: "completion")

        let progress = RequestBatcher.processStatuses(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { status, error in
                callbackOrder.append("completion")
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            failurePolicy: .sequentialFailures(limit: TestConstant.failurePolicySequentialLimit),
            onPartialFailure: { contexts in
                callbackOrder.append("partial")
                partialContexts = contexts
                partialExpectation.fulfill()
            }
        )

        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[0, 1]])
        XCTAssertEqual(pendingCompletions.count, 1)

        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion(.failureResponse, firstError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertEqual(batches, [[0, 1], [2, 3]])
        XCTAssertEqual(pendingCompletions.count, 1)

        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion(.successResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(4))
        XCTAssertEqual(batches, [[0, 1], [2, 3], [4, 5]])
        XCTAssertEqual(pendingCompletions.count, 1)

        let thirdCompletion = pendingCompletions.removeFirst()
        thirdCompletion(.failureResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(6))
        XCTAssertEqual(batches, [[0, 1], [2, 3], [4, 5], [6, 7]])
        XCTAssertEqual(pendingCompletions.count, 1)

        let fourthCompletion = pendingCompletions.removeFirst()
        fourthCompletion(.failureResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(8))
        XCTAssertEqual(batches, [[0, 1], [2, 3], [4, 5], [6, 7]])
        XCTAssertTrue(pendingCompletions.isEmpty)

        wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)

        XCTAssertEqual(callbackOrder, ["partial", "completion"])
        XCTAssertEqual(aggregatedStatus, .failureResponse)
        XCTAssertTrue(aggregatedError === firstError)
        XCTAssertEqual(partialContexts?.map { $0.attemptedItems }, [[0, 1], [4, 5], [6, 7]])
        XCTAssertEqual(partialContexts?.map { $0.succeededItems }, Array(repeating: [Int](), count: 3))
        XCTAssertEqual(progress?.completedUnitCount, Int64(8))
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
    }

    func testProcessStatusesNoResponseWithoutFailureAdjustsAggregatedStatus() {
        let items = [1, 2, 3]
        let limit = 2
        let noResponseError = makeError(name: "No Response")
        
        var batches: [[Int]] = []
        var pendingCompletions: [(RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        
        let completionExpectation = expectation(description: "completion")
        let partialExpectation = expectation(description: "partial failure")
        partialExpectation.isInverted = true
        
        let progress = RequestBatcher.processStatuses(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { status, error in
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { _ in
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[1, 2]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion(.successResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertEqual(batches, [[1, 2], [3]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion(.noResponse, noResponseError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(3))
        XCTAssertTrue(pendingCompletions.isEmpty)
        
        wait(for: [completionExpectation, partialExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertEqual(aggregatedStatus, .noResponse)
        XCTAssertTrue(aggregatedError === noResponseError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(items.count))
        XCTAssertEqual(batches, [[1, 2], [3]])
    }
    
    func testProcessStatusesLimitOneSequentiallyProcessesItemsAndKeepsFirstError() {
        let items = [1, 2, 3]
        let limit = 0
        let failureError = makeError(name: "Failure")
        let noResponseError = makeError(name: "No Response")
        
        var batches: [[Int]] = []
        var pendingCompletions: [(RequestUtils.ResponseStatusType, HoundError?) -> Void] = []
        var aggregatedStatus: RequestUtils.ResponseStatusType?
        var aggregatedError: HoundError?
        var partialContexts: [RequestBatcher.PartialFailureContext<Int>]? = []
        var partialCallCount = 0
        
        let partialExpectation = expectation(description: "partial failure")
        let completionExpectation = expectation(description: "completion")
        
        let progress = RequestBatcher.processStatuses(
            items: items,
            limit: limit,
            send: { batch, completion in
                batches.append(batch)
                pendingCompletions.append(completion)
                return nil
            },
            completion: { status, error in
                aggregatedStatus = status
                aggregatedError = error
                completionExpectation.fulfill()
            },
            onPartialFailure: { contexts in
                partialCallCount += 1
                partialContexts = contexts
                partialExpectation.fulfill()
            }
        )
        
        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.totalUnitCount, Int64(items.count))
        XCTAssertEqual(progress?.completedUnitCount, Int64(0))
        XCTAssertEqual(batches, [[1]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let firstCompletion = pendingCompletions.removeFirst()
        firstCompletion(.failureResponse, failureError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(1))
        XCTAssertEqual(batches, [[1], [2]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let secondCompletion = pendingCompletions.removeFirst()
        secondCompletion(.successResponse, nil)
        XCTAssertEqual(progress?.completedUnitCount, Int64(2))
        XCTAssertEqual(batches, [[1], [2], [3]])
        XCTAssertEqual(pendingCompletions.count, 1)
        
        let thirdCompletion = pendingCompletions.removeFirst()
        thirdCompletion(.noResponse, noResponseError)
        XCTAssertEqual(progress?.completedUnitCount, Int64(3))
        XCTAssertTrue(pendingCompletions.isEmpty)
        
        wait(for: [partialExpectation, completionExpectation], timeout: TestConstant.expectationTimeout)
        
        XCTAssertEqual(partialCallCount, 1)
        XCTAssertEqual(aggregatedStatus, .failureResponse)
        XCTAssertTrue(aggregatedError === failureError)
        XCTAssertEqual(partialContexts?.count, 1)
        XCTAssertEqual(partialContexts?.first?.attemptedItems, [1])
        XCTAssertEqual(partialContexts?.first?.succeededItems, [])
        XCTAssertEqual(batches, [[1], [2], [3]])
        XCTAssertEqual(progress?.completedUnitCount, Int64(items.count))
    }
}
