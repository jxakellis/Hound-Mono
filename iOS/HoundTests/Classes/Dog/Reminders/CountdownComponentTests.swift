//
//  CountdownComponentTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/27/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

final class CountdownComponentsTests: XCTestCase {
    func testReminderIntegrationAcrossDST() {
        let base = TestHelper.Time.Date.iso8601("2024-03-10T06:30:00Z")
        let tz = TestHelper.Time.Zone.named("America/New_York")
        let rem = TestHelper.Reminder.makeCountdown(
            basis: base,
            timeZone: tz,
            interval: 3600
        )
        // 1 hour countdown crosses DST start -> 2024-03-10T07:30:00Z
        XCTAssertEqual(rem.reminderExecutionDate, TestHelper.Time.Date.iso8601("2024-03-10T07:30:00Z"))
    }
    
    func testReminderIntegrationDifferentTZ() {
        let base = TestHelper.Time.Date.iso8601("2024-05-01T12:00:00Z")
        let tz = TestHelper.Time.Zone.named("Asia/Tokyo")
        let rem = TestHelper.Reminder.makeCountdown(
            basis: base,
            timeZone: tz,
            interval: 120
        )
        // 2 minute countdown results in 2024-05-01T12:02:00Z
        XCTAssertEqual(rem.reminderExecutionDate, TestHelper.Time.Date.iso8601("2024-05-01T12:02:00Z"))
    }
}
