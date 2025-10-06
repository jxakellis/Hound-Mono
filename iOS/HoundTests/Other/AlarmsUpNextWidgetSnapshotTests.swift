//
//  AlarmsUpNextWidgetSnapshotTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 10/5/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
import HoundConstants
import XCTest

final class AlarmsUpNextWidgetSnapshotTests: XCTestCase {
    private enum TestConstant {
        static let referenceDate = TestHelper.Time.Date.iso8601("2024-09-01T12:00:00Z")
    }

    func testUpcomingReminderCountIgnoresPastReminders() {
        let past = TestConstant.referenceDate.addingTimeInterval(-300.0)
        let soon = TestConstant.referenceDate.addingTimeInterval(600.0)
        let later = TestConstant.referenceDate.addingTimeInterval(1800.0)

        let snapshot = AlarmsUpNextWidgetSnapshot(
            generatedAt: TestConstant.referenceDate,
            familyHasMultipleDogs: false,
            reminders: [
                makeReminder(executionDate: past),
                makeReminder(executionDate: soon),
                makeReminder(executionDate: later),
            ]
        )

        XCTAssertEqual(snapshot.upcomingReminderCount(relativeTo: TestConstant.referenceDate), 2)
    }

    func testUpcomingReminderCountRespectsReferenceProgression() {
        let soon = TestConstant.referenceDate.addingTimeInterval(120.0)
        let later = TestConstant.referenceDate.addingTimeInterval(7200.0)

        let snapshot = AlarmsUpNextWidgetSnapshot(
            generatedAt: TestConstant.referenceDate,
            familyHasMultipleDogs: true,
            reminders: [
                makeReminder(executionDate: soon),
                makeReminder(executionDate: later),
            ]
        )

        XCTAssertEqual(snapshot.upcomingReminderCount(relativeTo: TestConstant.referenceDate), 2)
        XCTAssertEqual(snapshot.upcomingReminderCount(relativeTo: TestConstant.referenceDate.addingTimeInterval(600.0)), 1)
        XCTAssertEqual(snapshot.upcomingReminderCount(relativeTo: TestConstant.referenceDate.addingTimeInterval(8000.0)), 0)
    }
}

private extension AlarmsUpNextWidgetSnapshotTests {
    func makeReminder(executionDate: Date, identifier: UUID = UUID()) -> AlarmsUpNextWidgetSnapshot.Reminder {
        return AlarmsUpNextWidgetSnapshot.Reminder(
            reminderUUID: identifier,
            dogName: "Ginger",
            emoji: "🐾",
            actionName: "Walk",
            isSnoozing: false,
            executionDate: executionDate
        )
    }
}
