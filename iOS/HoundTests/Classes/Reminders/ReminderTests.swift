//
//  ReminderTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/26/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

final class ReminderTests: XCTestCase {
    func testOneTimeReminderExecution() {
        let execDate = TestHelper.Time.Date.iso8601("2024-10-05T12:30:00Z")
        let rem = Reminder(
            reminderType: .oneTime,
            reminderExecutionBasis: execDate,
            reminderTimeZone: TestHelper.Time.Zone.utc,
            oneTimeComponents: TestHelper.Reminder.Components.oneTime(date: execDate)
        )
        XCTAssertEqual(rem.reminderExecutionDate, execDate)
    }
    
    func testCountdownReminderExecution() {
        let rem = Reminder(
            reminderType: .countdown,
            reminderExecutionBasis: TestHelper.Time.Date.iso8601("2024-01-01T00:00:00Z"),
            reminderTimeZone: TestHelper.Time.Zone.utc,
            countdownComponents: TestHelper.Reminder.Components.countdown(60)
        )
        XCTAssertEqual(rem.reminderExecutionDate, TestHelper.Time.Date.iso8601("2024-01-01T00:01:00Z"))
    }
    
    func testWeeklyReminderExecutionInDifferentTZ() {
        let rem = Reminder(
            reminderType: .weekly,
            reminderExecutionBasis: TestHelper.Time.Date.iso8601("2024-05-10T12:00:00Z"),
            reminderTimeZone: TestHelper.Time.Zone.named("America/New_York"),
            weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.monday], hour: 9, minute: 0, skipped: nil)
        )
        let next = rem.reminderExecutionDate
        // basis 2024-05-10T12:00:00Z is Friday 08:00 in New York
        // next Monday at 09:00 EDT is 2024-05-13T13:00:00Z in UTC
        XCTAssertEqual(next, TestHelper.Time.Date.iso8601("2024-05-13T13:00:00Z"))
    }
    
    func testMonthlyReminderExecutionSkipsAndDisables() {
        let rem = Reminder(
            reminderType: .monthly,
            reminderExecutionBasis: TestHelper.Time.Date.iso8601("2024-05-01T00:00:00Z"),
            reminderTimeZone: TestHelper.Time.Zone.utc,
            monthlyComponents: TestHelper.Reminder.Components.monthly(day: 20, hour: 7, minute: 0, skipped: TestHelper.Time.Date.iso8601("2024-05-20T07:00:00Z"))
        )
        // should skip the first occurrence on 2024-05-20 and move to 2024-06-20
        let next = rem.reminderExecutionDate
        XCTAssertEqual(next, TestHelper.Time.Date.iso8601("2024-06-20T07:00:00Z"))
        // disable skipping
        rem.disableIsSkipping()
        XCTAssertFalse(rem.monthlyComponents.isSkipping)
    }
    
    func testSnoozeOverridesReminder() {
        let rem = Reminder(
            reminderType: .weekly,
            reminderExecutionBasis: TestHelper.Time.Date.iso8601("2024-06-01T00:00:00Z"),
            reminderTimeZone: TestHelper.Time.Zone.utc,
            weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.sunday], hour: 8, minute: 0, skipped: nil),
            snoozeComponents: TestHelper.Reminder.Components.snooze(3600)
        )
        // 1 hour snooze from 2024-06-01T00:00:00Z results in 2024-06-01T01:00:00Z
        XCTAssertEqual(rem.reminderExecutionDate, TestHelper.Time.Date.iso8601("2024-06-01T01:00:00Z"))
    }
    
    func testWeeklyReminderDSTSpringForward() {
        let rem = Reminder(
            reminderType: .weekly,
            reminderExecutionBasis: TestHelper.Time.Date.iso8601("2024-03-01T00:00:00Z"),
            reminderTimeZone: TestHelper.Time.Zone.named("America/New_York"),
            weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.sunday], hour: 2, minute: 30, skipped: nil)
        )
        let next = rem.reminderExecutionDate
        // next Sunday 2:30 AM occurs on 2024-03-03 which is 07:30 UTC
        XCTAssertEqual(next, TestHelper.Time.Date.iso8601("2024-03-03T07:30:00Z"))
    }
    
    func testWeeklyReminderDSTFallBack() {
        let rem = Reminder(
            reminderType: .weekly,
            reminderExecutionBasis: TestHelper.Time.Date.iso8601("2024-10-20T00:00:00Z"),
            reminderTimeZone: TestHelper.Time.Zone.named("America/New_York"),
            weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.sunday], hour: 1, minute: 30, skipped: nil)
        )
        let next = rem.reminderExecutionDate
        // next Sunday 1:30 AM before fall back is 2024-10-20 at 05:30 UTC
        XCTAssertEqual(next, TestHelper.Time.Date.iso8601("2024-10-20T05:30:00Z"))
    }
    
    func testWeeklyMultipleDaysPreviousNext() {
        let rem = Reminder(
            reminderType: .weekly,
            reminderExecutionBasis: TestHelper.Time.Date.iso8601("2024-05-15T12:00:00Z"),
            reminderTimeZone: TestHelper.Time.Zone.utc,
            weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.monday, .wednesday], hour: 9, minute: 0, skipped: nil)
        )
        let next = rem.reminderExecutionDate
        // next occurrence should be Monday 2024-05-20 at 09:00 UTC
        XCTAssertEqual(next, TestHelper.Time.Date.iso8601("2024-05-20T09:00:00Z"))
        let prev = rem.weeklyComponents.previousExecutionDate(reminderExecutionBasis: rem.reminderExecutionBasis,
                                                              reminderTimeZone: rem.reminderTimeZone)
        // previous occurrence is Wednesday 2024-05-15 at 09:00 UTC
        XCTAssertEqual(prev, TestHelper.Time.Date.iso8601("2024-05-15T09:00:00Z"))
    }
    
    func testMonthlyDayOverflowNextAndPrevious() {
        let rem = Reminder(
            reminderType: .monthly,
            reminderExecutionBasis: TestHelper.Time.Date.iso8601("2024-04-01T00:00:00Z"),
            reminderTimeZone: TestHelper.Time.Zone.utc,
            monthlyComponents: TestHelper.Reminder.Components.monthly(day: 31, hour: 8, minute: 0, skipped: nil)
        )
        let next = rem.reminderExecutionDate
        // April has only 30 days so next execution occurs on 2024-04-30 at 08:00 UTC
        XCTAssertEqual(next, TestHelper.Time.Date.iso8601("2024-04-30T08:00:00Z"))
        let prev = rem.monthlyComponents.previousExecutionDate(reminderExecutionBasis: rem.reminderExecutionBasis,
                                                               reminderTimeZone: rem.reminderTimeZone)
        // previous execution was 2024-03-31 at 08:00 UTC
        XCTAssertEqual(prev, TestHelper.Time.Date.iso8601("2024-03-31T08:00:00Z"))
    }
    
    func testDisableIsSkippingDateWeekly() {
        let rem = Reminder(
            reminderType: .weekly,
            reminderExecutionBasis: TestHelper.Time.Date.iso8601("2024-07-01T00:00:00Z"),
            reminderTimeZone: TestHelper.Time.Zone.utc,
            weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.sunday], hour: 6, minute: 0, skipped: TestHelper.Time.Date.iso8601("2024-07-07T06:00:00Z"))
        )
        // disabling skipping should return the first scheduled date 2024-07-07 at 06:00 UTC
        XCTAssertEqual(rem.disableIsSkippingDate, TestHelper.Time.Date.iso8601("2024-07-07T06:00:00Z"))
    }
    
    func testDisableIsSkippingDateSnoozedReturnsNil() {
        let rem = Reminder(
            reminderType: .weekly,
            reminderExecutionBasis: TestHelper.Time.Date.iso8601("2024-07-01T00:00:00Z"),
            reminderTimeZone: TestHelper.Time.Zone.utc,
            weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.sunday], hour: 6, minute: 0, skipped: TestHelper.Time.Date.iso8601("2024-07-07T06:00:00Z")),
            snoozeComponents: TestHelper.Reminder.Components.snooze(600)
        )
        XCTAssertNil(rem.disableIsSkippingDate)
    }
    
    func testDisableIsSkippingDateMonthly() {
        let rem = Reminder(
            reminderType: .monthly,
            reminderExecutionBasis: TestHelper.Time.Date.iso8601("2024-05-01T00:00:00Z"),
            reminderTimeZone: TestHelper.Time.Zone.utc,
            monthlyComponents: TestHelper.Reminder.Components.monthly(day: 15, hour: 10, minute: 0, skipped: TestHelper.Time.Date.iso8601("2024-05-15T10:00:00Z"))
        )
        XCTAssertEqual(rem.disableIsSkippingDate, TestHelper.Time.Date.iso8601("2024-05-15T10:00:00Z"))
    }

    func testWillReceiveAlarmPushNotificationsReflectsSettings() {
        let previousUserId = UserInformation.userId
        let previousNotificationEnabled = UserConfiguration.isNotificationEnabled
        let previousReminderEnabled = UserConfiguration.isReminderNotificationEnabled
        defer {
            UserInformation.userId = previousUserId
            UserConfiguration.isNotificationEnabled = previousNotificationEnabled
            UserConfiguration.isReminderNotificationEnabled = previousReminderEnabled
        }

        let currentUserId = "reminder-owner"
        UserInformation.userId = currentUserId
        UserConfiguration.isNotificationEnabled = true
        UserConfiguration.isReminderNotificationEnabled = true

        let reminder = Reminder(
            reminderType: .countdown,
            reminderExecutionBasis: TestHelper.Time.Date.iso8601("2024-05-01T00:00:00Z"),
            reminderTimeZone: TestHelper.Time.Zone.utc,
            reminderRecipientUserIds: [currentUserId, "someoneElse"],
            countdownComponents: TestHelper.Reminder.Components.countdown(300)
        )

        XCTAssertTrue(reminder.willReceiveAlarmPushNotifications)

        UserConfiguration.isNotificationEnabled = false
        XCTAssertFalse(reminder.willReceiveAlarmPushNotifications)

        UserConfiguration.isNotificationEnabled = true
        UserConfiguration.isReminderNotificationEnabled = false
        XCTAssertFalse(reminder.willReceiveAlarmPushNotifications)

        UserConfiguration.isReminderNotificationEnabled = true
        reminder.reminderRecipientUserIds = ["someoneElse"]
        XCTAssertFalse(reminder.willReceiveAlarmPushNotifications)

        reminder.reminderRecipientUserIds = [currentUserId]
        reminder.reminderIsEnabled = false
        XCTAssertFalse(reminder.willReceiveAlarmPushNotifications)
    }

    func makeFullReminder(type: ReminderType) -> Reminder {
        let basis = TestHelper.Time.Date.iso8601("2024-01-01T00:00:00Z")
        let tz = TestHelper.Time.Zone.named("America/Los_Angeles")
        let recipients = ["a", "b"]
        let countdown = TestHelper.Reminder.Components.countdown(120)
        let weekly = TestHelper.Reminder.Components.weekly(days: [.sunday], hour: 8, minute: 0, skipped: nil)
        let monthly = TestHelper.Reminder.Components.monthly(day: 15, hour: 9, minute: 0, skipped: nil)
        let oneTime = TestHelper.Reminder.Components.oneTime(date: TestHelper.Time.Date.iso8601("2024-05-05T12:00:00Z"))
        let snooze = TestHelper.Reminder.Components.snooze(nil)
        let offline = OfflineModeComponents(initialAttemptedSyncDate: basis,
                                            initialCreationDate: basis)
        return Reminder(
            reminderId: 5,
            reminderUUID: UUID(uuidString: "00000000-0000-0000-0000-000000000555"),
            reminderActionTypeId: 2,
            reminderCustomActionName: "Walk",
            reminderType: type,
            reminderExecutionBasis: basis,
            reminderIsTriggerResult: false,
            reminderIsEnabled: true,
            reminderRecipientUserIds: recipients,
            reminderTimeZone: tz,
            countdownComponents: countdown,
            weeklyComponents: weekly,
            monthlyComponents: monthly,
            oneTimeComponents: oneTime,
            snoozeComponents: snooze,
            offlineModeComponents: offline
        )
    }
    
    func testCustomActionNameSanitization() {
        let rem = makeFullReminder(type: .countdown)
        rem.reminderCustomActionName = "   extremely long custom name that should be truncated to thirty two characters  "
        XCTAssertLessThanOrEqual(rem.reminderCustomActionName.count, Constant.Length.Reminder.customActionName)
        XCTAssertFalse(rem.reminderCustomActionName.hasPrefix(" "))
    }
    
    func testChangeTypeResetsExecutionBasis() {
        let rem = makeFullReminder(type: .countdown)
        let before = rem.reminderExecutionBasis
        rem.changeReminderType(.weekly)
        XCTAssertEqual(rem.reminderType, .weekly)
        XCTAssertGreaterThan(rem.reminderExecutionBasis, before)
    }
    
    func testEnableDisableAndReset() {
        let rem = makeFullReminder(type: .weekly)
        rem.reminderIsEnabled = false
        XCTAssertNil(rem.reminderExecutionDate)
        rem.reminderIsEnabled = true
        XCTAssertNotNil(rem.reminderExecutionDate)
    }
    
    func testSkippingAndDisableIsSkippingDate() {
        let rem = makeFullReminder(type: .weekly)
        let skipDate = TestHelper.Time.Date.iso8601("2024-05-05T15:00:00Z")
        rem.enableIsSkipping(skippedDate: skipDate)
        XCTAssertTrue(rem.weeklyComponents.isSkipping)
        XCTAssertEqual(rem.disableIsSkippingDate, rem.weeklyComponents.notSkippingExecutionDate(reminderExecutionBasis: rem.reminderExecutionBasis, reminderTimeZone: rem.reminderTimeZone))
        rem.disableIsSkipping()
        XCTAssertFalse(rem.weeklyComponents.isSkipping)
    }
    
    func testSnoozeOverridesExecution() {
        let rem = makeFullReminder(type: .countdown)
        rem.snoozeComponents.changeExecutionInterval(300)
        // 5 minute snooze from 2024-01-01T00:00:00Z results in 2024-01-01T00:05:00Z
        XCTAssertEqual(rem.reminderExecutionDate, TestHelper.Time.Date.iso8601("2024-01-01T00:05:00Z"))
    }
    
    func testResetForNextAlarmResetsState() {
        let basis = TestHelper.Time.Date.iso8601("2024-06-01T00:00:00Z")
        let rem = Reminder(reminderType: .weekly,
                           reminderExecutionBasis: basis,
                           reminderTimeZone: TestHelper.Time.Zone.utc,
                           weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.sunday], hour: 8, minute: 0, skipped: basis),
                           snoozeComponents: TestHelper.Reminder.Components.snooze(600))
        let oldBasis = rem.reminderExecutionBasis
        XCTAssertNotNil(rem.reminderExecutionDate)
        rem.resetForNextAlarm()
        XCTAssertFalse(rem.weeklyComponents.isSkipping)
        XCTAssertEqual(rem.snoozeComponents.executionInterval, 0.0)
        XCTAssertGreaterThan(rem.reminderExecutionBasis, oldBasis)
    }
    
    func testMonthlyNextExecutionCrossesYear() {
        let rem = Reminder(reminderType: .monthly,
                           reminderExecutionBasis: TestHelper.Time.Date.iso8601("2024-12-20T00:00:00Z"),
                           reminderTimeZone: TestHelper.Time.Zone.utc,
                           monthlyComponents: TestHelper.Reminder.Components.monthly(day: 15, hour: 9, minute: 0, skipped: nil))
        let next = rem.reminderExecutionDate
        XCTAssertEqual(next, TestHelper.Time.Date.iso8601("2025-01-15T09:00:00Z"))
    }
    
    func testWeeklyComparisonUsesLocalTime() {
        let previousUsesDevice = UserConfiguration.usesDeviceTimeZone
        let previousTZ = UserConfiguration.userTimeZone
        UserConfiguration.usesDeviceTimeZone = false
        UserConfiguration.userTimeZone = TestHelper.Time.Zone.utc
        defer {
            UserConfiguration.usesDeviceTimeZone = previousUsesDevice
            UserConfiguration.userTimeZone = previousTZ
        }
        
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")
        let est = TestHelper.Time.Zone.named("America/New_York")
        
        let lhs = Reminder(reminderId: 1,
                           reminderType: .weekly,
                           reminderTimeZone: pst,
                           weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.monday], hour: 8, minute: 0, skipped: nil))
        let rhs = Reminder(reminderId: 2,
                           reminderType: .weekly,
                           reminderTimeZone: est,
                           weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.monday], hour: 9, minute: 0, skipped: nil))
        
        XCTAssertTrue(rhs < lhs)
    }
    
    func testDuplicateResetsIdentifiersAndTiming() {
        let reminder = makeFullReminder(type: .weekly)
        let skipped = TestHelper.Time.Date.iso8601("2024-05-05T09:00:00Z")
        reminder.weeklyComponents.skippedDate = skipped
        XCTAssertTrue(reminder.weeklyComponents.isSkipping)
        reminder.snoozeComponents.changeExecutionInterval(180)
        let basisBeforeDuplicate = reminder.reminderExecutionBasis
        
        guard let duplicate = reminder.duplicate() else {
            return XCTFail("Expected duplicate reminder")
        }
        
        XCTAssertNil(duplicate.reminderId)
        XCTAssertNotEqual(duplicate.reminderUUID, reminder.reminderUUID)
        XCTAssertEqual(duplicate.reminderType, reminder.reminderType)
        XCTAssertTrue(reminder.weeklyComponents.isSkipping)
        XCTAssertFalse(duplicate.weeklyComponents.isSkipping)
        XCTAssertTrue(reminder.snoozeComponents.isSnoozing)
        XCTAssertFalse(duplicate.snoozeComponents.isSnoozing)
        XCTAssertGreaterThan(duplicate.reminderExecutionBasis, basisBeforeDuplicate)
    }
}
