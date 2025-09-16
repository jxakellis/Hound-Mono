//
//  SnoozeComponentTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/27/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

final class SnoozeComponentsTests: XCTestCase {
    func testSnoozeAcrossDSTSpringForward() {
        let tz = TestHelper.TimeZone.named("America/New_York")
        let base = TestHelper.Date.iso8601("2024-03-10T06:30:00Z") // 1:30 EST before jump
        let rem = TestHelper.Reminder.make(
            type: .oneTime,
            basis: base,
            timeZone: tz,
            oneTimeDate: base,
            snoozeInterval: 3600
        )
        // adding one hour crosses into DST resulting in 2024-03-10T07:30:00Z
        XCTAssertEqual(rem.reminderExecutionDate, TestHelper.Date.iso8601("2024-03-10T07:30:00Z"))
    }

    func testSnoozeAcrossDSTFallBack() {
        let tz = TestHelper.TimeZone.named("America/New_York")
        let base = TestHelper.Date.iso8601("2024-11-03T04:30:00Z") // 0:30 EDT before fall back
        let rem = TestHelper.Reminder.make(
            type: .oneTime,
            basis: base,
            timeZone: tz,
            oneTimeDate: base,
            snoozeInterval: 7200
        )
        // adding two hours lands in repeated hour at 2024-11-03T06:30:00Z
        XCTAssertEqual(rem.reminderExecutionDate, TestHelper.Date.iso8601("2024-11-03T06:30:00Z"))
    }

    func testResetForNextAlarmClearsSnooze() {
        let base = TestHelper.Date.iso8601("2024-05-01T00:00:00Z")
        let rem = TestHelper.Reminder.make(
            type: .countdown,
            basis: base,
            timeZone: TestHelper.TimeZone.utc,
            countdownInterval: 60,
            snoozeInterval: 120
        )
        XCTAssertNotNil(rem.snoozeComponents.executionInterval)
        XCTAssertTrue(rem.snoozeComponents.isSnoozing)
        rem.resetForNextAlarm()
        XCTAssertEqual(rem.snoozeComponents.executionInterval, 0.0)
        XCTAssertFalse(rem.snoozeComponents.isSnoozing)
    }

    func testChangeExecutionIntervalValidation() {
        let comp = SnoozeComponents(executionInterval: 60)
        XCTAssertTrue(comp.changeExecutionInterval(120))
        XCTAssertEqual(comp.executionInterval, 120)
        XCTAssertTrue(comp.isSnoozing)

        XCTAssertTrue(comp.changeExecutionInterval(0.0))
        XCTAssertEqual(comp.executionInterval, 0.0)
        XCTAssertFalse(comp.isSnoozing)

        XCTAssertTrue(comp.changeExecutionInterval(0.1))
        XCTAssertEqual(comp.executionInterval, 0.1)
        XCTAssertTrue(comp.isSnoozing)

        XCTAssertFalse(comp.changeExecutionInterval(-0.1))
        XCTAssertEqual(comp.executionInterval, 0.1)
        XCTAssertTrue(comp.isSnoozing)

        XCTAssertFalse(comp.changeExecutionInterval(-5))
        XCTAssertTrue(comp.isSnoozing)
    }
}
