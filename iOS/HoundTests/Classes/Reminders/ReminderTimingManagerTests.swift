//
//  ReminderTimingManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/15/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import Foundation
import XCTest

private final class ReminderTimerSchedulerStub: ReminderTimerScheduling {
    private enum Constant {
        static let stubInterval: TimeInterval = 600.0
    }

    struct CreatedTimer {
        let fireDate: Date
        let timer: Timer
    }

    private(set) var created: [CreatedTimer] = []
    private(set) var scheduled: [Timer] = []
    private(set) var invalidated: [Timer] = []

    func makeTimer(fireAt fireDate: Date, target: AnyObject, selector: Selector) -> Timer {
        let timer = Timer(
            timeInterval: Constant.stubInterval,
            target: target,
            selector: selector,
            userInfo: nil,
            repeats: false
        )
        created.append(CreatedTimer(fireDate: fireDate, timer: timer))
        return timer
    }

    func schedule(timer: Timer) {
        scheduled.append(timer)
    }

    func invalidate(timer: Timer) {
        invalidated.append(timer)
    }
}

final class ReminderTimingManagerTests: XCTestCase {
    func testInitializeReminderTimersSchedulesAlarmAndDisableTimers() {
        let timerScheduler = ReminderTimerSchedulerStub()
        let timingManager = ReminderTimingManager(timerScheduler: timerScheduler)

        let dogUUID = UUID()
        let dog = Dog(dogUUID: dogUUID)

        let oneTimeDate = TestHelper.date("2024-01-10T10:00:00Z")
        let oneTimeReminder = Reminder(
            reminderUUID: UUID(),
            reminderType: .oneTime,
            reminderExecutionBasis: oneTimeDate,
            reminderIsEnabled: true,
            oneTimeComponents: TestHelper.oneTime(date: oneTimeDate)
        )

        let weeklyBasis = TestHelper.date("2024-01-02T10:00:00Z")
        let skippedDate = TestHelper.date("2023-12-26T10:00:00Z")
        let weeklyReminder = Reminder(
            reminderUUID: UUID(),
            reminderType: .weekly,
            reminderExecutionBasis: weeklyBasis,
            reminderIsEnabled: true,
            reminderTimeZone: TestHelper.utc,
            weeklyComponents: TestHelper.weekly(days: [.tuesday], hour: 10, minute: 0, skipped: skippedDate)
        )

        dog.reminderManager.addReminders(reminders: [oneTimeReminder, weeklyReminder])
        let dogManager = DogManager()
        dogManager.addDog(dog: dog)

        timingManager.initializeReminderTimers(dogManager: dogManager)

        XCTAssertEqual(timingManager.reminderTimers.count, 3)
        XCTAssertEqual(timerScheduler.created.count, 3)
        XCTAssertEqual(timerScheduler.scheduled.count, 3)
        XCTAssertTrue(timerScheduler.invalidated.isEmpty)

        guard let expectedOneTimeFireDate = oneTimeReminder.reminderExecutionDate,
              let expectedWeeklyFireDate = weeklyReminder.reminderExecutionDate,
              let expectedDisableDate = weeklyReminder.disableIsSkippingDate else {
            return XCTFail("Expected reminder execution metadata to be available")
        }

        for reminderTimer in timingManager.reminderTimers {
            guard let created = timerScheduler.created.first(where: { $0.timer === reminderTimer.timer }) else {
                XCTFail("Expected created timer metadata for reminder timer")
                continue
            }

            switch reminderTimer.type {
            case .alarmTimer:
                if reminderTimer.reminder.reminderUUID == oneTimeReminder.reminderUUID {
                    XCTAssertEqual(created.fireDate, expectedOneTimeFireDate)
                    XCTAssertTrue(reminderTimer.reminder.isEqual(oneTimeReminder))
                }
                else {
                    XCTAssertEqual(created.fireDate, expectedWeeklyFireDate)
                    XCTAssertTrue(reminderTimer.reminder.isEqual(weeklyReminder))
                }
            case .disableIsSkippingTimer:
                XCTAssertEqual(created.fireDate, expectedDisableDate)
                XCTAssertTrue(reminderTimer.reminder.isEqual(weeklyReminder))
            }

            XCTAssertEqual(reminderTimer.dogUUID, dogUUID)
        }
    }

    func testInitializeReminderTimersRemovesTimersWhenReminderDisabled() {
        let timerScheduler = ReminderTimerSchedulerStub()
        let timingManager = ReminderTimingManager(timerScheduler: timerScheduler)

        let fireDate = TestHelper.date("2024-02-01T08:00:00Z")
        let reminderUUID = UUID()
        let dog = Dog(dogUUID: UUID())
        let reminder = Reminder(
            reminderUUID: reminderUUID,
            reminderType: .oneTime,
            reminderExecutionBasis: fireDate,
            reminderIsEnabled: true,
            oneTimeComponents: TestHelper.oneTime(date: fireDate)
        )
        dog.reminderManager.addReminder(reminder: reminder)

        let dogManager = DogManager()
        dogManager.addDog(dog: dog)

        timingManager.initializeReminderTimers(dogManager: dogManager)
        XCTAssertEqual(timingManager.reminderTimers.count, 1)
        XCTAssertTrue(timerScheduler.invalidated.isEmpty)

        reminder.reminderIsEnabled = false
        timingManager.initializeReminderTimers(dogManager: dogManager)

        XCTAssertTrue(timingManager.reminderTimers.isEmpty)
        XCTAssertEqual(timerScheduler.invalidated.count, 1)
        if let invalidated = timerScheduler.invalidated.first, let created = timerScheduler.created.first?.timer {
            XCTAssertTrue(invalidated === created)
        }
        else {
            XCTFail("Expected timer invalidation metadata")
        }
    }

    func testInitializeReminderTimersRebuildsTimersWhenReminderChanges() {
        let timerScheduler = ReminderTimerSchedulerStub()
        let timingManager = ReminderTimingManager(timerScheduler: timerScheduler)

        let initialDate = TestHelper.date("2024-03-01T09:00:00Z")
        let reminderUUID = UUID()
        let dog = Dog(dogUUID: UUID())
        let initialReminder = Reminder(
            reminderUUID: reminderUUID,
            reminderType: .oneTime,
            reminderExecutionBasis: initialDate,
            reminderIsEnabled: true,
            oneTimeComponents: TestHelper.oneTime(date: initialDate)
        )
        dog.reminderManager.addReminder(reminder: initialReminder)

        let dogManager = DogManager()
        dogManager.addDog(dog: dog)

        timingManager.initializeReminderTimers(dogManager: dogManager)
        XCTAssertEqual(timingManager.reminderTimers.count, 1)
        guard let originalTimer = timingManager.reminderTimers.first?.timer else {
            return XCTFail("Expected original timer to exist")
        }

        let updatedDate = TestHelper.date("2024-03-05T09:00:00Z")
        let updatedReminder = Reminder(
            reminderUUID: reminderUUID,
            reminderType: .oneTime,
            reminderExecutionBasis: updatedDate,
            reminderIsEnabled: true,
            oneTimeComponents: TestHelper.oneTime(date: updatedDate)
        )
        dog.reminderManager.addReminder(reminder: updatedReminder)

        timingManager.initializeReminderTimers(dogManager: dogManager)

        XCTAssertEqual(timingManager.reminderTimers.count, 1)
        XCTAssertEqual(timerScheduler.created.count, 2)
        XCTAssertEqual(timerScheduler.invalidated.count, 1)
        if let invalidated = timerScheduler.invalidated.first {
            XCTAssertTrue(invalidated === originalTimer)
        }
        else {
            XCTFail("Expected timer invalidation metadata")
        }

        guard let storedReminder = timingManager.reminderTimers.first?.reminder else {
            return XCTFail("Expected stored reminder after rebuild")
        }

        XCTAssertTrue(storedReminder.isEqual(updatedReminder))

        guard let created = timerScheduler.created.last,
              let rebuiltTimer = timingManager.reminderTimers.first?.timer,
              let rebuiltFireDate = updatedReminder.reminderExecutionDate else {
            return XCTFail("Expected metadata for rebuilt timer")
        }

        XCTAssertEqual(created.fireDate, rebuiltFireDate)
        XCTAssertTrue(created.timer === rebuiltTimer)
    }
}
