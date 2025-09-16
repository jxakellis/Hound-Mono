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

private final class ReminderAlarmManagerStub: ReminderAlarmManaging {
    struct AlarmInvocation {
        let dogName: String
        let dogUUID: UUID
        let reminder: Reminder
    }

    private(set) var invocations: [AlarmInvocation] = []

    func willCreateAndShowReminderAlarm(dogName: String, dogUUID: UUID, reminder: Reminder) {
        invocations.append(AlarmInvocation(dogName: dogName, dogUUID: dogUUID, reminder: reminder))
    }
}

private final class ReminderRequestPerformerStub: ReminderRequestPerforming {
    typealias FetchCompletion = (Reminder?, ResponseStatusType, HoundError?) -> Void
    typealias UpdateCompletion = ([Reminder], ResponseStatusType, HoundError?) -> Void

    struct FetchCall {
        let dogUUID: UUID
        let reminder: Reminder
        let completionHandler: FetchCompletion
    }

    struct UpdateCall {
        let dogUUID: UUID
        let reminders: [Reminder]
        let completionHandler: UpdateCompletion
    }

    private(set) var fetchCalls: [FetchCall] = []
    private(set) var updateCalls: [UpdateCall] = []

    @discardableResult func fetchReminder(
        dogUUID: UUID,
        reminder: Reminder,
        completionHandler: @escaping FetchCompletion
    ) -> Progress? {
        fetchCalls.append(FetchCall(dogUUID: dogUUID, reminder: reminder, completionHandler: completionHandler))
        return nil
    }

    @discardableResult func updateReminders(
        dogUUID: UUID,
        reminders: [Reminder],
        completionHandler: @escaping UpdateCompletion
    ) -> Progress? {
        updateCalls.append(UpdateCall(dogUUID: dogUUID, reminders: reminders, completionHandler: completionHandler))
        return nil
    }
}

private final class ReminderTimingManagerDelegateStub: ReminderTimingManagerDelegate {
    struct Added {
        let sender: Sender
        let dogUUID: UUID
        let reminder: Reminder
    }

    struct Removed {
        let sender: Sender
        let dogUUID: UUID
        let reminderUUID: UUID
    }

    private(set) var added: [Added] = []
    private(set) var removed: [Removed] = []

    func didAddReminder(sender: Sender, dogUUID: UUID, reminder: Reminder) {
        added.append(Added(sender: sender, dogUUID: dogUUID, reminder: reminder))
    }

    func didRemoveReminder(sender: Sender, dogUUID: UUID, reminderUUID: UUID) {
        removed.append(Removed(sender: sender, dogUUID: dogUUID, reminderUUID: reminderUUID))
    }
}

final class ReminderTimingManagerTests: XCTestCase {
    func testInitializeReminderTimersSchedulesAlarmAndDisableTimers() {
        let timerScheduler = ReminderTimerSchedulerStub()
        let timingManager = ReminderTimingManager(timerScheduler: timerScheduler)

        let dogUUID = UUID()
        let dog = Dog(dogUUID: dogUUID)

        let oneTimeDate = TestHelper.Date.iso8601("2024-01-10T10:00:00Z")
                let oneTimeReminder = TestHelper.Reminder.make(
                    uuid: UUID(),
                    type: .oneTime,
                    basis: oneTimeDate,
                    oneTimeDate: oneTimeDate
                )

        let weeklyBasis = TestHelper.Date.iso8601("2024-01-02T10:00:00Z")
                let skippedDate = TestHelper.Date.iso8601("2023-12-26T10:00:00Z")
                let weeklyReminder = TestHelper.Reminder.make(
                    uuid: UUID(),
                    type: .weekly,
                    basis: weeklyBasis,
                    timeZone: TestHelper.TimeZone.utc,
                    weekly: (days: [.tuesday], hour: 10, minute: 0, skipped: skippedDate)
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

        let fireDate = TestHelper.Date.iso8601("2024-02-01T08:00:00Z")
        let reminderUUID = UUID()
        let dog = Dog(dogUUID: UUID())
        let reminder = TestHelper.Reminder.make(
                    uuid: reminderUUID,
                    type: .oneTime,
                    basis: fireDate,
                    oneTimeDate: fireDate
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

        let initialDate = TestHelper.Date.iso8601("2024-03-01T09:00:00Z")
        let reminderUUID = UUID()
        let dog = Dog(dogUUID: UUID())
        let initialReminder = TestHelper.Reminder.make(
                    uuid: reminderUUID,
                    type: .oneTime,
                    basis: initialDate,
                    oneTimeDate: initialDate
                )
        dog.reminderManager.addReminder(reminder: initialReminder)

        let dogManager = DogManager()
        dogManager.addDog(dog: dog)

        timingManager.initializeReminderTimers(dogManager: dogManager)
        XCTAssertEqual(timingManager.reminderTimers.count, 1)
        guard let originalTimer = timingManager.reminderTimers.first?.timer else {
            return XCTFail("Expected original timer to exist")
        }

        let updatedDate = TestHelper.Date.iso8601("2024-03-05T09:00:00Z")
                let updatedReminder = TestHelper.Reminder.make(
                    uuid: reminderUUID,
                    type: .oneTime,
                    basis: updatedDate,
                    oneTimeDate: updatedDate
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

    func testDidExecuteReminderAlarmTimerNotifiesAlarmManager() {
        let timerScheduler = ReminderTimerSchedulerStub()
        let requestPerformer = ReminderRequestPerformerStub()
        let alarmManager = ReminderAlarmManagerStub()
        let timingManager = ReminderTimingManager(
            timerScheduler: timerScheduler,
            reminderRequestPerformer: requestPerformer,
            reminderAlarmManager: alarmManager
        )

        let dogUUID = UUID()
        let dogName = "Atlas"
        let dog = Dog(dogUUID: dogUUID, dogName: dogName)

        let fireDate = TestHelper.date("2024-04-01T07:30:00Z")
        let reminder = Reminder(
            reminderUUID: UUID(),
            reminderType: .oneTime,
            reminderExecutionBasis: fireDate,
            reminderIsEnabled: true,
            oneTimeComponents: TestHelper.oneTime(date: fireDate)
        )
        dog.reminderManager.addReminder(reminder: reminder)

        let dogManager = DogManager()
        dogManager.addDog(dog: dog)

        timingManager.initializeReminderTimers(dogManager: dogManager)

        guard let alarmTimer = timingManager.reminderTimers.first(where: { $0.type == .alarmTimer }) else {
            return XCTFail("Expected alarm timer to be scheduled")
        }

        alarmTimer.timer.fire()

        XCTAssertEqual(alarmManager.invocations.count, 1)
        guard let invocation = alarmManager.invocations.first else {
            return XCTFail("Expected alarm manager invocation")
        }

        XCTAssertEqual(invocation.dogUUID, dogUUID)
        XCTAssertEqual(invocation.dogName, dogName)
        XCTAssertTrue(invocation.reminder.isEqual(reminder))
        XCTAssertTrue(requestPerformer.fetchCalls.isEmpty)
        XCTAssertTrue(requestPerformer.updateCalls.isEmpty)
    }

    func testDisableIsSkippingTimerHandlesMissingReminder() {
        let timerScheduler = ReminderTimerSchedulerStub()
        let requestPerformer = ReminderRequestPerformerStub()
        let alarmManager = ReminderAlarmManagerStub()
        let delegate = ReminderTimingManagerDelegateStub()
        let timingManager = ReminderTimingManager(
            timerScheduler: timerScheduler,
            reminderRequestPerformer: requestPerformer,
            reminderAlarmManager: alarmManager
        )
        timingManager.delegate = delegate

        let dogUUID = UUID()
        let dog = Dog(dogUUID: dogUUID)

        let basis = TestHelper.date("2024-05-07T12:00:00Z")
        let skipped = TestHelper.date("2024-04-30T12:00:00Z")
        let reminderUUID = UUID()
        let reminder = Reminder(
            reminderUUID: reminderUUID,
            reminderType: .weekly,
            reminderExecutionBasis: basis,
            reminderIsEnabled: true,
            reminderTimeZone: TestHelper.utc,
            weeklyComponents: TestHelper.weekly(days: [.tuesday], hour: 12, minute: 0, skipped: skipped)
        )
        dog.reminderManager.addReminder(reminder: reminder)

        let dogManager = DogManager()
        dogManager.addDog(dog: dog)

        timingManager.initializeReminderTimers(dogManager: dogManager)

        guard let disableTimer = timingManager.reminderTimers.first(where: { $0.type == .disableIsSkippingTimer }) else {
            return XCTFail("Expected disable skip timer to be scheduled")
        }

        disableTimer.timer.fire()

        XCTAssertEqual(requestPerformer.fetchCalls.count, 1)
        guard let fetchCall = requestPerformer.fetchCalls.first else {
            return XCTFail("Expected fetch to be enqueued")
        }

        fetchCall.completionHandler(nil, .successResponse, nil)

        XCTAssertEqual(delegate.removed.count, 1)
        guard let removed = delegate.removed.first else {
            return XCTFail("Expected delegate to be notified of removal")
        }

        XCTAssertEqual(removed.dogUUID, dogUUID)
        XCTAssertEqual(removed.reminderUUID, reminderUUID)
        XCTAssertTrue(delegate.added.isEmpty)
        XCTAssertTrue(requestPerformer.updateCalls.isEmpty)
        XCTAssertTrue(alarmManager.invocations.isEmpty)
        XCTAssertTrue(timerScheduler.invalidated.isEmpty)
    }

    func testDisableIsSkippingTimerUpdatesReminder() {
        let timerScheduler = ReminderTimerSchedulerStub()
        let requestPerformer = ReminderRequestPerformerStub()
        let alarmManager = ReminderAlarmManagerStub()
        let delegate = ReminderTimingManagerDelegateStub()
        let timingManager = ReminderTimingManager(
            timerScheduler: timerScheduler,
            reminderRequestPerformer: requestPerformer,
            reminderAlarmManager: alarmManager
        )
        timingManager.delegate = delegate

        let dogUUID = UUID()
        let dog = Dog(dogUUID: dogUUID, dogName: "Luna")

        let basis = TestHelper.date("2024-06-01T09:00:00Z")
        let skipped = TestHelper.date("2024-05-25T09:00:00Z")
        let reminderUUID = UUID()
        let reminder = Reminder(
            reminderUUID: reminderUUID,
            reminderType: .weekly,
            reminderExecutionBasis: basis,
            reminderIsEnabled: true,
            reminderTimeZone: TestHelper.utc,
            weeklyComponents: TestHelper.weekly(days: [.saturday], hour: 9, minute: 0, skipped: skipped)
        )
        dog.reminderManager.addReminder(reminder: reminder)

        let dogManager = DogManager()
        dogManager.addDog(dog: dog)

        timingManager.initializeReminderTimers(dogManager: dogManager)

        guard let disableTimer = timingManager.reminderTimers.first(where: { $0.type == .disableIsSkippingTimer }) else {
            return XCTFail("Expected disable skip timer to be scheduled")
        }

        disableTimer.timer.fire()

        XCTAssertEqual(requestPerformer.fetchCalls.count, 1)
        guard let fetchCall = requestPerformer.fetchCalls.first else {
            return XCTFail("Expected fetch to be enqueued")
        }

        guard let fetchedReminder = reminder.copy() as? Reminder else {
            return XCTFail("Expected to duplicate reminder for fetch response")
        }

        fetchCall.completionHandler(fetchedReminder, .successResponse, nil)

        XCTAssertEqual(requestPerformer.updateCalls.count, 1)
        guard let updateCall = requestPerformer.updateCalls.first else {
            return XCTFail("Expected update to be enqueued")
        }

        XCTAssertEqual(updateCall.dogUUID, dogUUID)
        XCTAssertEqual(updateCall.reminders.count, 1)
        if let reminderPassed = updateCall.reminders.first {
            XCTAssertTrue(reminderPassed === fetchedReminder)
            XCTAssertNil(reminderPassed.weeklyComponents.skippedDate)
        }
        else {
            XCTFail("Expected reminder to be passed through update call")
        }

        XCTAssertFalse(timingManager.reminderTimers.contains(where: { $0.type == .disableIsSkippingTimer }))
        XCTAssertEqual(timerScheduler.invalidated.count, 1)

        guard let updatedReminder = fetchedReminder.copy() as? Reminder else {
            return XCTFail("Expected to prepare updated reminder payload")
        }
        updatedReminder.reminderCustomActionName = "Updated"

        updateCall.completionHandler([updatedReminder], .successResponse, nil)

        XCTAssertEqual(delegate.added.count, 1)
        guard let added = delegate.added.first else {
            return XCTFail("Expected delegate to be notified of addition")
        }

        XCTAssertEqual(added.dogUUID, dogUUID)
        XCTAssertTrue(added.reminder.isEqual(updatedReminder))
        XCTAssertTrue(delegate.removed.isEmpty)
        XCTAssertTrue(alarmManager.invocations.isEmpty)
    }
    
    func testInitializeReminderTimersRemovesTimersForMissingDog() {
            let timerScheduler = ReminderTimerSchedulerStub()
            let timingManager = ReminderTimingManager(timerScheduler: timerScheduler)

            let dog = Dog(dogUUID: UUID())
            let basis = TestHelper.date("2024-02-01T08:00:00Z")
            let reminder = Reminder(
                reminderUUID: UUID(),
                reminderType: .weekly,
                reminderExecutionBasis: basis,
                reminderIsEnabled: true,
                reminderTimeZone: TestHelper.utc,
                weeklyComponents: TestHelper.weekly(days: [.thursday], hour: 8, minute: 0, skipped: basis)
            )
            dog.reminderManager.addReminder(reminder: reminder)

            let dogManager = DogManager()
            dogManager.addDog(dog: dog)

            timingManager.initializeReminderTimers(dogManager: dogManager)
            XCTAssertEqual(timingManager.reminderTimers.count, 2)
            XCTAssertEqual(timerScheduler.created.count, 2)
            XCTAssertTrue(timerScheduler.invalidated.isEmpty)

            let existingTimers = timingManager.reminderTimers.map { $0.timer }
            XCTAssertTrue(dogManager.removeDog(dogUUID: dog.dogUUID))

            timingManager.initializeReminderTimers(dogManager: dogManager)

            XCTAssertTrue(timingManager.reminderTimers.isEmpty)
            XCTAssertEqual(timerScheduler.invalidated.count, existingTimers.count)
            for timer in existingTimers {
                XCTAssertTrue(timerScheduler.invalidated.contains { $0 === timer })
            }
        }
    
    func testInitializeReminderTimersRemovesTimersWhenReminderDeleted() {
            let timerScheduler = ReminderTimerSchedulerStub()
            let timingManager = ReminderTimingManager(timerScheduler: timerScheduler)

            let dogUUID = UUID()
            let dog = Dog(dogUUID: dogUUID)

            let executionBasis = TestHelper.date("2024-06-01T00:00:00Z")
            let skippedDate = TestHelper.date("2024-06-02T08:00:00Z")
            let reminder = Reminder(
                reminderUUID: UUID(),
                reminderType: .weekly,
                reminderExecutionBasis: executionBasis,
                reminderIsEnabled: true,
                reminderTimeZone: TestHelper.utc,
                weeklyComponents: TestHelper.weekly(days: [.sunday], hour: 8, minute: 0, skipped: skippedDate)
            )

            dog.reminderManager.addReminder(reminder: reminder)

            let dogManager = DogManager()
            dogManager.addDog(dog: dog)

            timingManager.initializeReminderTimers(dogManager: dogManager)

            XCTAssertEqual(timingManager.reminderTimers.count, 2)
            XCTAssertEqual(timerScheduler.created.count, 2)

            let createdTimers = timerScheduler.created.map { $0.timer }

            dog.reminderManager.removeReminder(reminderUUID: reminder.reminderUUID)

            timingManager.initializeReminderTimers(dogManager: dogManager)

            XCTAssertTrue(timingManager.reminderTimers.isEmpty)
            XCTAssertEqual(timerScheduler.invalidated.count, 2)
            XCTAssertEqual(timerScheduler.created.count, 2)

            for invalidatedTimer in timerScheduler.invalidated {
                XCTAssertTrue(createdTimers.contains { $0 === invalidatedTimer })
            }
        }
}
