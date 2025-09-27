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
    private enum TestConstant {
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
            fireAt: fireDate,
            interval: TestConstant.stubInterval,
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
    typealias FetchCompletion = (Reminder?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    typealias UpdateCompletion = ([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void
    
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
        
        let oneTimeDate = TestHelper.Time.Date.iso8601("2024-01-10T10:00:00Z")
        let oneTimeReminder = TestHelper.Reminder.makeOneTime(
            basis: oneTimeDate,
            timeZone: nil,
            fireDate: oneTimeDate,
            uuid: UUID()
        )
        
        let weeklyBasis = TestHelper.Time.Date.iso8601("2024-01-02T10:00:00Z")
        let skippedDate = TestHelper.Time.Date.iso8601("2023-12-26T10:00:00Z")
        let weeklyReminder = TestHelper.Reminder.makeWeekly(
            basis: weeklyBasis,
            timeZone: TestHelper.Time.Zone.utc,
            days: [.tuesday],
            hour: 10,
            minute: 0,
            skipped: skippedDate,
            uuid: UUID()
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

        let fireDate = TestHelper.Time.Date.iso8601("2024-02-01T08:00:00Z")
        let reminderUUID = UUID()
        let dog = Dog(dogUUID: UUID())
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: fireDate,
            timeZone: nil,
            fireDate: fireDate,
            uuid: reminderUUID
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

    func testInitializeReminderTimersDoesNotRecreateTimersWhenReminderUnchanged() {
        let timerScheduler = ReminderTimerSchedulerStub()
        let timingManager = ReminderTimingManager(timerScheduler: timerScheduler)

        let fireDate = TestHelper.Time.Date.iso8601("2024-02-01T08:00:00Z")
        let reminderUUID = UUID()
        let dog = Dog(dogUUID: UUID())
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: fireDate,
            timeZone: nil,
            fireDate: fireDate,
            uuid: reminderUUID
        )
        dog.reminderManager.addReminder(reminder: reminder)

        let dogManager = DogManager()
        dogManager.addDog(dog: dog)

        timingManager.initializeReminderTimers(dogManager: dogManager)

        XCTAssertEqual(timerScheduler.created.count, 1)
        XCTAssertEqual(timingManager.reminderTimers.count, 1)

        guard let originalTimer = timingManager.reminderTimers.first else {
            return XCTFail("Expected timer to exist after initialization")
        }

        timingManager.initializeReminderTimers(dogManager: dogManager)

        XCTAssertEqual(timerScheduler.created.count, 1)
        XCTAssertTrue(timerScheduler.invalidated.isEmpty)
        XCTAssertEqual(timingManager.reminderTimers.count, 1)

        guard let retainedTimer = timingManager.reminderTimers.first else {
            return XCTFail("Expected timer to remain after reinitialization")
        }

        XCTAssertTrue(retainedTimer === originalTimer)
        XCTAssertEqual(retainedTimer.dogUUID, dog.dogUUID)
        XCTAssertTrue(retainedTimer.reminder.isEqual(reminder))
    }

    func testInitializeReminderTimersRebuildsTimersWhenReminderChanges() {
        let timerScheduler = ReminderTimerSchedulerStub()
        let timingManager = ReminderTimingManager(timerScheduler: timerScheduler)

        let initialDate = TestHelper.Time.Date.iso8601("2024-03-01T09:00:00Z")
        let reminderUUID = UUID()
        let dog = Dog(dogUUID: UUID())
        let initialReminder = TestHelper.Reminder.makeOneTime(
            basis: initialDate,
            timeZone: nil,
            fireDate: initialDate,
            uuid: reminderUUID
        )
        dog.reminderManager.addReminder(reminder: initialReminder)
        
        let dogManager = DogManager()
        dogManager.addDog(dog: dog)
        
        timingManager.initializeReminderTimers(dogManager: dogManager)
        XCTAssertEqual(timingManager.reminderTimers.count, 1)
        guard let originalTimer = timingManager.reminderTimers.first?.timer else {
            return XCTFail("Expected original timer to exist")
        }
        
        let updatedDate = TestHelper.Time.Date.iso8601("2024-03-05T09:00:00Z")
        let updatedReminder = TestHelper.Reminder.makeOneTime(
            basis: updatedDate,
            timeZone: nil,
            fireDate: updatedDate,
            uuid: reminderUUID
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

    func testInitializeReminderTimersUpdatesExistingTimerMetadata() {
        let timerScheduler = ReminderTimerSchedulerStub()
        let timingManager = ReminderTimingManager(timerScheduler: timerScheduler)

        let basis = TestHelper.Time.Date.iso8601("2024-06-01T08:00:00Z")
        let reminderUUID = UUID()
        let dogUUID = UUID()
        let dog = Dog(dogUUID: dogUUID, dogName: "Atlas")

        let reminder = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: reminderUUID
        )
        reminder.overrideWithServerMeta(
            reminderId: reminder.reminderId,
            reminderCreated: reminder.reminderCreated,
            reminderCreatedBy: reminder.reminderCreatedBy,
            // this is IMPORTANT for this tests right here
            reminderLastModified: reminder.reminderCreated,
            reminderLastModifiedBy: reminder.reminderLastModifiedBy,
            offlineModeComponents: reminder.offlineModeComponents
        )
        dog.reminderManager.addReminder(reminder: reminder)

        let dogManager = DogManager()
        dogManager.addDog(dog: dog)

        timingManager.initializeReminderTimers(dogManager: dogManager)

        guard let originalTimer = timingManager.reminderTimers.first(where: { $0.type == .alarmTimer }) else {
            return XCTFail("Expected alarm timer to be scheduled")
        }

        XCTAssertEqual(originalTimer.dogName, "Atlas")

        let updatedName = "Nova"
        dog.changeDogName(dogName: updatedName)

        let previousLastModified = reminder.reminderLastModified ?? reminder.reminderCreated
        let updatedLastModified = previousLastModified.addingTimeInterval(0.5)
        reminder.overrideWithServerMeta(
            reminderId: reminder.reminderId,
            reminderCreated: reminder.reminderCreated,
            reminderCreatedBy: reminder.reminderCreatedBy,
            reminderLastModified: updatedLastModified,
            reminderLastModifiedBy: reminder.reminderLastModifiedBy,
            offlineModeComponents: reminder.offlineModeComponents
        )

        timingManager.initializeReminderTimers(dogManager: dogManager)

        guard let updatedTimer = timingManager.reminderTimers.first(where: { $0.type == .alarmTimer }) else {
            return XCTFail("Expected alarm timer to remain scheduled")
        }

        XCTAssertTrue(updatedTimer === originalTimer)
        XCTAssertEqual(updatedTimer.dogName, updatedName)
        XCTAssertEqual(updatedTimer.reminder.reminderLastModified, updatedLastModified)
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
        
        let fireDate = TestHelper.Time.Date.iso8601("2024-04-01T07:30:00Z")
        let reminder = Reminder(
            reminderUUID: UUID(),
            reminderType: .oneTime,
            reminderExecutionBasis: fireDate,
            reminderIsEnabled: true,
            oneTimeComponents: TestHelper.Reminder.Components.oneTime(date: fireDate)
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
        
        let basis = TestHelper.Time.Date.iso8601("2024-05-07T12:00:00Z")
        let skipped = TestHelper.Time.Date.iso8601("2024-04-30T12:00:00Z")
        let reminderUUID = UUID()
        let reminder = Reminder(
            reminderUUID: reminderUUID,
            reminderType: .weekly,
            reminderExecutionBasis: basis,
            reminderIsEnabled: true,
            reminderTimeZone: TestHelper.Time.Zone.utc,
            weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.tuesday], hour: 12, minute: 0, skipped: skipped)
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
        
        let basis = TestHelper.Time.Date.iso8601("2024-06-01T09:00:00Z")
        let skipped = TestHelper.Time.Date.iso8601("2024-05-25T09:00:00Z")
        let reminderUUID = UUID()
        let reminder = Reminder(
            reminderUUID: reminderUUID,
            reminderType: .weekly,
            reminderExecutionBasis: basis,
            reminderIsEnabled: true,
            reminderTimeZone: TestHelper.Time.Zone.utc,
            weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.saturday], hour: 9, minute: 0, skipped: skipped)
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
        let basis = TestHelper.Time.Date.iso8601("2024-02-01T08:00:00Z")
        let reminder = Reminder(
            reminderUUID: UUID(),
            reminderType: .weekly,
            reminderExecutionBasis: basis,
            reminderIsEnabled: true,
            reminderTimeZone: TestHelper.Time.Zone.utc,
            weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.thursday], hour: 8, minute: 0, skipped: basis)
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
        
        let executionBasis = TestHelper.Time.Date.iso8601("2024-06-01T00:00:00Z")
        let skippedDate = TestHelper.Time.Date.iso8601("2024-06-02T08:00:00Z")
        let reminder = Reminder(
            reminderUUID: UUID(),
            reminderType: .weekly,
            reminderExecutionBasis: executionBasis,
            reminderIsEnabled: true,
            reminderTimeZone: TestHelper.Time.Zone.utc,
            weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.sunday], hour: 8, minute: 0, skipped: skippedDate)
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

    func testInitializeReminderTimersRemovesDisableTimerWhenSkipCleared() {
        let timerScheduler = ReminderTimerSchedulerStub()
        let timingManager = ReminderTimingManager(timerScheduler: timerScheduler)

        let dog = Dog(dogUUID: UUID())
        let executionBasis = TestHelper.Time.Date.iso8601("2024-06-01T00:00:00Z")
        let skippedDate = TestHelper.Time.Date.iso8601("2024-06-02T08:00:00Z")
        let reminder = Reminder(
            reminderUUID: UUID(),
            reminderType: .weekly,
            reminderExecutionBasis: executionBasis,
            reminderIsEnabled: true,
            reminderTimeZone: TestHelper.Time.Zone.utc,
            weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.sunday], hour: 8, minute: 0, skipped: skippedDate)
        )

        dog.reminderManager.addReminder(reminder: reminder)

        let dogManager = DogManager()
        dogManager.addDog(dog: dog)

        timingManager.initializeReminderTimers(dogManager: dogManager)

        XCTAssertEqual(timerScheduler.created.count, 2)
        guard let disableTimer = timingManager.reminderTimers.first(where: { $0.type == .disableIsSkippingTimer }) else {
            return XCTFail("Expected disable skip timer to be scheduled")
        }

        reminder.weeklyComponents.skippedDate = nil

        timingManager.initializeReminderTimers(dogManager: dogManager)

        XCTAssertEqual(timerScheduler.created.count, 3)
        XCTAssertEqual(timerScheduler.invalidated.count, 2)
        XCTAssertFalse(timingManager.reminderTimers.contains(where: { $0.type == .disableIsSkippingTimer }))
        XCTAssertEqual(timingManager.reminderTimers.count, 1)
        XCTAssertTrue(timingManager.reminderTimers.contains(where: { $0.type == .alarmTimer }))
        XCTAssertTrue(timerScheduler.invalidated.contains { $0 === disableTimer.timer })
    }

    func testRescheduleReminderAlarmTimerReplacesExistingTimer() {
        let timerScheduler = ReminderTimerSchedulerStub()
        let timingManager = ReminderTimingManager(timerScheduler: timerScheduler)

        let dogName = "Atlas"
        let dogUUID = UUID()
        let executionBasis = TestHelper.Time.Date.iso8601("2024-06-05T12:00:00Z")
        let reminder = Reminder(
            reminderUUID: UUID(),
            reminderType: .weekly,
            reminderExecutionBasis: executionBasis,
            reminderIsEnabled: true,
            reminderTimeZone: TestHelper.Time.Zone.utc,
            weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.wednesday], hour: 12, minute: 0, skipped: nil)
        )

        guard let executionDate = reminder.reminderExecutionDate else {
            return XCTFail("Expected reminder execution date to exist")
        }

        timingManager.rescheduleReminderAlarmTimer(dogName: dogName, dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(timerScheduler.created.count, 1)
        XCTAssertEqual(timerScheduler.scheduled.count, 1)
        XCTAssertTrue(timerScheduler.invalidated.isEmpty)
        XCTAssertEqual(timingManager.reminderTimers.count, 1)

        guard let reminderTimer = timingManager.reminderTimers.first else {
            return XCTFail("Expected a reminder timer to be stored")
        }

        XCTAssertEqual(reminderTimer.dogName, dogName)
        XCTAssertEqual(reminderTimer.dogUUID, dogUUID)
        XCTAssertTrue(reminderTimer.reminder.isEqual(reminder))
        XCTAssertEqual(timerScheduler.created.first?.fireDate, executionDate)

        let updatedReminder = Reminder(
            reminderUUID: reminder.reminderUUID,
            reminderType: .weekly,
            reminderExecutionBasis: executionBasis.addingTimeInterval(3600),
            reminderIsEnabled: true,
            reminderTimeZone: TestHelper.Time.Zone.utc,
            weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.wednesday], hour: 13, minute: 0, skipped: nil)
        )

        timingManager.rescheduleReminderAlarmTimer(dogName: dogName, dogUUID: dogUUID, reminder: updatedReminder)

        XCTAssertEqual(timerScheduler.created.count, 2)
        XCTAssertEqual(timerScheduler.scheduled.count, 2)
        XCTAssertEqual(timerScheduler.invalidated.count, 1)

        XCTAssertEqual(timingManager.reminderTimers.count, 1)
        guard let rescheduledTimer = timingManager.reminderTimers.first else {
            return XCTFail("Expected rescheduled timer to be stored")
        }

        XCTAssertEqual(rescheduledTimer.dogName, dogName)
        XCTAssertEqual(rescheduledTimer.dogUUID, dogUUID)
        XCTAssertTrue(rescheduledTimer.reminder.isEqual(updatedReminder))
        guard let updatedExecutionDate = updatedReminder.reminderExecutionDate else {
            return XCTFail("Expected updated reminder execution date to exist")
        }

        XCTAssertEqual(timerScheduler.created.last?.fireDate, updatedExecutionDate)

        guard let invalidatedTimer = timerScheduler.invalidated.first else {
            return XCTFail("Expected original timer to be invalidated")
        }

        XCTAssertTrue(timerScheduler.scheduled.contains { $0 === rescheduledTimer.timer })
        XCTAssertTrue(timerScheduler.created.contains { $0.timer === rescheduledTimer.timer })

        guard let originalTimer = timerScheduler.created.first?.timer else {
            return XCTFail("Expected original timer to be tracked")
        }

        XCTAssertIdentical(originalTimer, invalidatedTimer)
    }

    func testRescheduleReminderAlarmTimerDoesNotCreateTimerWhenDisabled() {
        let timerScheduler = ReminderTimerSchedulerStub()
        let timingManager = ReminderTimingManager(timerScheduler: timerScheduler)

        let dogUUID = UUID()
        let reminder = Reminder(
            reminderUUID: UUID(),
            reminderType: .weekly,
            reminderExecutionBasis: TestHelper.Time.Date.iso8601("2024-06-01T00:00:00Z"),
            reminderIsEnabled: false,
            reminderTimeZone: TestHelper.Time.Zone.utc,
            weeklyComponents: TestHelper.Reminder.Components.weekly(days: [.saturday], hour: 8, minute: 0, skipped: nil)
        )

        timingManager.rescheduleReminderAlarmTimer(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)

        XCTAssertTrue(timerScheduler.created.isEmpty)
        XCTAssertTrue(timerScheduler.scheduled.isEmpty)
        XCTAssertTrue(timerScheduler.invalidated.isEmpty)
        XCTAssertTrue(timingManager.reminderTimers.isEmpty)
    }
}
