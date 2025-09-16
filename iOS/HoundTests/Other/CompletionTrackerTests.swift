//
//  CompletionTrackerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/15/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

final class CompletionTrackerTests: XCTestCase {
    func testCompletingAllTasksFinishesTracker() {
        var completedTaskCount = 0
        var completedAllCount = 0
        var failedCount = 0
        
        let tracker = CompletionTracker(numberOfTasks: 3) {
            completedTaskCount += 1
        } completedAllTasksCompletionHandler: {
            completedAllCount += 1
        } failedTaskCompletionHandler: {
            failedCount += 1
        }
        
        XCTAssertFalse(tracker.isFinished)
        
        tracker.completedTask()
        XCTAssertEqual(completedTaskCount, 1)
        XCTAssertEqual(completedAllCount, 0)
        XCTAssertEqual(failedCount, 0)
        XCTAssertFalse(tracker.isFinished)
        
        tracker.completedTask()
        XCTAssertEqual(completedTaskCount, 2)
        XCTAssertEqual(completedAllCount, 0)
        XCTAssertEqual(failedCount, 0)
        XCTAssertFalse(tracker.isFinished)
        
        tracker.completedTask()
        XCTAssertEqual(completedTaskCount, 3)
        XCTAssertEqual(completedAllCount, 1)
        XCTAssertEqual(failedCount, 0)
        XCTAssertTrue(tracker.isFinished)
        
        tracker.completedTask()
        tracker.failedTask()
        XCTAssertEqual(completedTaskCount, 3)
        XCTAssertEqual(completedAllCount, 1)
        XCTAssertEqual(failedCount, 0)
        XCTAssertTrue(tracker.isFinished)
    }
    
    func testFailedTaskShortCircuitsTracker() {
        var completedTaskCount = 0
        var completedAllCount = 0
        var failedCount = 0
        
        let tracker = CompletionTracker(numberOfTasks: 2) {
            completedTaskCount += 1
        } completedAllTasksCompletionHandler: {
            completedAllCount += 1
        } failedTaskCompletionHandler: {
            failedCount += 1
        }
        
        tracker.completedTask()
        XCTAssertEqual(completedTaskCount, 1)
        XCTAssertEqual(completedAllCount, 0)
        XCTAssertEqual(failedCount, 0)
        XCTAssertFalse(tracker.isFinished)
        
        tracker.failedTask()
        XCTAssertEqual(completedTaskCount, 1)
        XCTAssertEqual(completedAllCount, 0)
        XCTAssertEqual(failedCount, 1)
        XCTAssertTrue(tracker.isFinished)
        
        tracker.completedTask()
        tracker.failedTask()
        XCTAssertEqual(completedTaskCount, 1)
        XCTAssertEqual(completedAllCount, 0)
        XCTAssertEqual(failedCount, 1)
        XCTAssertTrue(tracker.isFinished)
    }
    
    func testZeroOrNegativeTasksCompleteOnFirstCompletion() {
        var completedTaskCount = 0
        var completedAllCount = 0
        var failedCount = 0
        
        let tracker = CompletionTracker(numberOfTasks: -5) {
            completedTaskCount += 1
        } completedAllTasksCompletionHandler: {
            completedAllCount += 1
        } failedTaskCompletionHandler: {
            failedCount += 1
        }
        
        XCTAssertFalse(tracker.isFinished)
        
        tracker.completedTask()
        XCTAssertEqual(completedTaskCount, 1)
        XCTAssertEqual(completedAllCount, 1)
        XCTAssertEqual(failedCount, 0)
        XCTAssertTrue(tracker.isFinished)
        
        tracker.completedTask()
        tracker.failedTask()
        XCTAssertEqual(completedTaskCount, 1)
        XCTAssertEqual(completedAllCount, 1)
        XCTAssertEqual(failedCount, 0)
        XCTAssertTrue(tracker.isFinished)
    }
}
