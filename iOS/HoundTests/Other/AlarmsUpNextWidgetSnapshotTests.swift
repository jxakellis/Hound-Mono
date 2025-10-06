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
        static let referenceReminderUUID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        static let pastReminderUUID = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
        static let soonReminderUUID = UUID(uuidString: "00000000-0000-0000-0000-000000000003")!
        static let laterReminderUUID = UUID(uuidString: "00000000-0000-0000-0000-000000000004")!
    }

    private enum TimeConstant {
        static let minute: TimeInterval = 60.0
        static let hour: TimeInterval = 60.0 * minute
        static let widgetStalenessThreshold: TimeInterval = 10.0 * minute
    }

    func testUpcomingReminderCountIgnoresPastReminders() {
        let fiveMinutesInPast = TestConstant.referenceDate.addingTimeInterval(-5.0 * TimeConstant.minute)
        let tenMinutesAhead = TestConstant.referenceDate.addingTimeInterval(10.0 * TimeConstant.minute)
        let thirtyMinutesAhead = TestConstant.referenceDate.addingTimeInterval(30.0 * TimeConstant.minute)

        let snapshot = makeSnapshot(
            reminders: [
                makeReminder(executionDate: fiveMinutesInPast),
                makeReminder(executionDate: tenMinutesAhead),
                makeReminder(executionDate: thirtyMinutesAhead),
            ]
        )

        XCTAssertEqual(snapshot.upcomingReminderCount(relativeTo: TestConstant.referenceDate), 2)
    }

    func testUpcomingReminderCountRespectsReferenceProgression() {
        let twoMinutesAhead = TestConstant.referenceDate.addingTimeInterval(2.0 * TimeConstant.minute)
        let twoHoursAhead = TestConstant.referenceDate.addingTimeInterval(2.0 * TimeConstant.hour)

        let snapshot = makeSnapshot(
            familyHasMultipleDogs: true,
            reminders: [
                makeReminder(executionDate: twoMinutesAhead),
                makeReminder(executionDate: twoHoursAhead),
            ]
        )

        XCTAssertEqual(snapshot.upcomingReminderCount(relativeTo: TestConstant.referenceDate), 2)
        XCTAssertEqual(
            snapshot.upcomingReminderCount(relativeTo: TestConstant.referenceDate.addingTimeInterval(10.0 * TimeConstant.minute)),
            1
        )
        XCTAssertEqual(
            snapshot.upcomingReminderCount(relativeTo: TestConstant.referenceDate.addingTimeInterval(2.5 * TimeConstant.hour)),
            0
        )
    }

    func testUpcomingReminderCountIncludesReminderExactlyAtReferenceDate() {
        let referenceMatchingReminder = makeReminder(
            executionDate: TestConstant.referenceDate,
            identifier: TestConstant.referenceReminderUUID
        )
        let laterReminder = makeReminder(
            executionDate: TestConstant.referenceDate.addingTimeInterval(20.0 * TimeConstant.minute),
            identifier: TestConstant.laterReminderUUID
        )

        let snapshot = makeSnapshot(reminders: [referenceMatchingReminder, laterReminder])

        XCTAssertEqual(snapshot.upcomingReminderCount(relativeTo: TestConstant.referenceDate), 2)
    }

    func testUpcomingRemindersFiltersPastAndSortsAscending() {
        let pastReminder = makeReminder(
            executionDate: TestConstant.referenceDate.addingTimeInterval(-30.0 * TimeConstant.minute),
            identifier: TestConstant.pastReminderUUID
        )
        let soonReminder = makeReminder(
            executionDate: TestConstant.referenceDate.addingTimeInterval(15.0 * TimeConstant.minute),
            identifier: TestConstant.soonReminderUUID
        )
        let laterReminder = makeReminder(
            executionDate: TestConstant.referenceDate.addingTimeInterval(45.0 * TimeConstant.minute),
            identifier: TestConstant.laterReminderUUID
        )

        let snapshot = makeSnapshot(reminders: [laterReminder, pastReminder, soonReminder])

        XCTAssertEqual(
            snapshot.upcomingReminders(relativeTo: TestConstant.referenceDate),
            [soonReminder, laterReminder]
        )
    }

    func testUpcomingRemindersMaximumCountLimitsResults() {
        let firstReminder = makeReminder(
            executionDate: TestConstant.referenceDate.addingTimeInterval(10.0 * TimeConstant.minute),
            identifier: TestConstant.referenceReminderUUID
        )
        let secondReminder = makeReminder(
            executionDate: TestConstant.referenceDate.addingTimeInterval(20.0 * TimeConstant.minute),
            identifier: TestConstant.soonReminderUUID
        )
        let thirdReminder = makeReminder(
            executionDate: TestConstant.referenceDate.addingTimeInterval(30.0 * TimeConstant.minute),
            identifier: TestConstant.laterReminderUUID
        )

        let snapshot = makeSnapshot(reminders: [firstReminder, secondReminder, thirdReminder])

        XCTAssertTrue(snapshot.upcomingReminders(relativeTo: TestConstant.referenceDate, maximumCount: 0).isEmpty)
        XCTAssertTrue(snapshot.upcomingReminders(relativeTo: TestConstant.referenceDate, maximumCount: -2).isEmpty)
        XCTAssertEqual(
            snapshot.upcomingReminders(relativeTo: TestConstant.referenceDate, maximumCount: 2),
            [firstReminder, secondReminder]
        )
        XCTAssertEqual(
            snapshot.upcomingReminders(relativeTo: TestConstant.referenceDate, maximumCount: 5),
            [firstReminder, secondReminder, thirdReminder]
        )
    }

    func testIsStaleReflectsReferenceAgeAgainstThreshold() {
        let snapshot = makeSnapshot(reminders: [])

        XCTAssertFalse(
            snapshot.isStale(
                relativeTo: TestConstant.referenceDate.addingTimeInterval(5.0 * TimeConstant.minute),
                allowedAge: TimeConstant.widgetStalenessThreshold
            )
        )
        XCTAssertTrue(
            snapshot.isStale(
                relativeTo: TestConstant.referenceDate.addingTimeInterval(20.0 * TimeConstant.minute),
                allowedAge: TimeConstant.widgetStalenessThreshold
            )
        )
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

    func makeSnapshot(
        generatedAt: Date = TestConstant.referenceDate,
        familyHasMultipleDogs: Bool = false,
        reminders: [AlarmsUpNextWidgetSnapshot.Reminder]
    ) -> AlarmsUpNextWidgetSnapshot {
        return AlarmsUpNextWidgetSnapshot(
            generatedAt: generatedAt,
            familyHasMultipleDogs: familyHasMultipleDogs,
            reminders: reminders
        )
    }
}
