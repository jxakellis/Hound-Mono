//
//  ReminderAlarmManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/15/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
@testable import Hound
import UIKit
import XCTest

private enum ReminderAlarmManagerTestError: String, HoundErrorType {
    case failure = "ER_TEST_REMINDER_ALARM_FAILURE"
}

private final class ReminderAlarmApplicationStub: ReminderAlarmApplicationProviding {
    var applicationState: UIApplication.State

    init(applicationState: UIApplication.State) {
        self.applicationState = applicationState
    }
}

private final class ReminderAlarmRequestPerformerStub: ReminderAlarmRequestPerforming {
    struct FetchCall {
        let dogUUID: UUID
        let reminder: Reminder
        let completion: FetchCompletion
    }

    struct UpdateCall {
        let dogUUID: UUID
        let reminders: [Reminder]
        let completion: UpdateCompletion
    }

    struct DeleteCall {
        let dogUUID: UUID
        let reminderUUIDs: [UUID]
        let completion: DeleteCompletion
    }

    private(set) var fetchCalls: [FetchCall] = []
    private(set) var updateCalls: [UpdateCall] = []
    private(set) var deleteCalls: [DeleteCall] = []

    @discardableResult func fetchReminder(
        dogUUID: UUID,
        reminder: Reminder,
        completionHandler: @escaping FetchCompletion
    ) -> Progress? {
        fetchCalls.append(FetchCall(dogUUID: dogUUID, reminder: reminder, completion: completionHandler))
        return nil
    }

    @discardableResult func updateReminders(
        dogUUID: UUID,
        reminders: [Reminder],
        completionHandler: @escaping UpdateCompletion
    ) -> Progress? {
        updateCalls.append(UpdateCall(dogUUID: dogUUID, reminders: reminders, completion: completionHandler))
        return nil
    }

    @discardableResult func deleteReminders(
        dogUUID: UUID,
        reminderUUIDs: [UUID],
        completionHandler: @escaping DeleteCompletion
    ) -> Progress? {
        deleteCalls.append(DeleteCall(dogUUID: dogUUID, reminderUUIDs: reminderUUIDs, completion: completionHandler))
        return nil
    }
}

private final class ReminderAlarmPresentationManagerStub: ReminderAlarmPresentationManaging {
    struct EnqueuedController {
        let viewController: UIViewController
        let forceToFront: Bool
    }

    private(set) var enqueued: [EnqueuedController] = []

    func enqueue(viewController: UIViewController, forceToFront: Bool) {
        enqueued.append(EnqueuedController(viewController: viewController, forceToFront: forceToFront))
    }
}

private final class ReminderAlarmTimingManagerStub: ReminderAlarmTimingManaging {
    struct Completion {
        let reminderUUID: UUID
        let type: ReminderTimingManager.ReminderTimerTypes
    }

    struct Reschedule {
        let dogName: String
        let dogUUID: UUID
        let reminder: Reminder
    }

    private(set) var completions: [Completion] = []
    private(set) var rescheduled: [Reschedule] = []

    func didCompleteForReminderTimer(reminderUUID: UUID, type: ReminderTimingManager.ReminderTimerTypes) {
        completions.append(Completion(reminderUUID: reminderUUID, type: type))
    }

    func rescheduleReminderAlarmTimer(dogName: String, dogUUID: UUID, reminder: Reminder) {
        rescheduled.append(Reschedule(dogName: dogName, dogUUID: dogUUID, reminder: reminder))
    }
}

private final class ReminderAlarmBonusInformationManagerStub: ReminderAlarmBonusInforming {
    private(set) var requestCount: Int = 0

    func requestSurveyAppExperienceIfNeeded() {
        requestCount += 1
    }
}

private final class ReminderAlarmDateProviderStub: ReminderAlarmDateProviding {
    var currentDate: Date

    init(currentDate: Date) {
        self.currentDate = currentDate
    }
}

private final class ReminderAlarmSnoozeProviderStub: ReminderAlarmSnoozeProviding {
    var snoozeLength: Double

    init(snoozeLength: Double) {
        self.snoozeLength = snoozeLength
    }
}

private final class ReminderAlarmMainQueueSchedulerStub: ReminderAlarmMainQueueScheduling {
    struct Scheduled {
        let interval: TimeInterval
        let work: () -> Void
    }

    private(set) var scheduled: [Scheduled] = []

    func schedule(after interval: TimeInterval, execute: @escaping () -> Void) {
        scheduled.append(Scheduled(interval: interval, work: execute))
    }

    func runAll() {
        let tasks = scheduled
        scheduled.removeAll()
        tasks.forEach { $0.work() }
    }
}

private final class ReminderAlarmAppStateQueueManagerStub: ReminderAlarmAppStateQueueManaging {
    struct EnqueueCall {
        let behavior: AppReadyBehavior
        let task: () -> Void
    }

    private(set) var enqueueCalls: [EnqueueCall] = []

    func enqueue(behavior: AppReadyBehavior, _ task: @escaping () -> Void) {
        enqueueCalls.append(EnqueueCall(behavior: behavior, task: task))
    }

    func runAll() {
        let calls = enqueueCalls
        enqueueCalls.removeAll()
        calls.forEach { $0.task() }
    }
}

private final class ReminderAlarmManagerDelegateStub: ReminderAlarmManagerDelegate {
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

private struct ReminderAlarmTestEnvironment {
    let application: ReminderAlarmApplicationStub
    let requestPerformer: ReminderAlarmRequestPerformerStub
    let presentation: ReminderAlarmPresentationManagerStub
    let timing: ReminderAlarmTimingManagerStub
    let bonus: ReminderAlarmBonusInformationManagerStub
    let dateProvider: ReminderAlarmDateProviderStub
    let snoozeProvider: ReminderAlarmSnoozeProviderStub
    let scheduler: ReminderAlarmMainQueueSchedulerStub
    let appStateQueue: ReminderAlarmAppStateQueueManagerStub
    let manager: ReminderAlarmManager
}

final class ReminderAlarmManagerTests: XCTestCase {
    private func makeEnvironment(
        applicationState: UIApplication.State = .active,
        currentDate: Date = TestHelper.Time.Date.iso8601("2024-01-01T00:00:00Z"),
        snoozeLength: TimeInterval = 600.0
    ) -> ReminderAlarmTestEnvironment {
        let application = ReminderAlarmApplicationStub(applicationState: applicationState)
        let requestPerformer = ReminderAlarmRequestPerformerStub()
        let presentation = ReminderAlarmPresentationManagerStub()
        let timing = ReminderAlarmTimingManagerStub()
        let bonus = ReminderAlarmBonusInformationManagerStub()
        let dateProvider = ReminderAlarmDateProviderStub(currentDate: currentDate)
        let snoozeProvider = ReminderAlarmSnoozeProviderStub(snoozeLength: snoozeLength)
        let scheduler = ReminderAlarmMainQueueSchedulerStub()
        let appStateQueue = ReminderAlarmAppStateQueueManagerStub()

        let manager = ReminderAlarmManager(
            application: application,
            requestPerformer: requestPerformer,
            presentationManager: presentation,
            timingManager: timing,
            bonusInformationManager: bonus,
            dateProvider: dateProvider,
            snoozeProvider: snoozeProvider,
            scheduler: scheduler,
            appStateQueue: appStateQueue
        )

        return ReminderAlarmTestEnvironment(
            application: application,
            requestPerformer: requestPerformer,
            presentation: presentation,
            timing: timing,
            bonus: bonus,
            dateProvider: dateProvider,
            snoozeProvider: snoozeProvider,
            scheduler: scheduler,
            appStateQueue: appStateQueue,
            manager: manager
        )
    }

    func testWillCreateReminderQueuesWhenBackground() {
        let environment = makeEnvironment(applicationState: .background)
        let manager = environment.manager

        let dogUUID = UUID()
        let reminderUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-01T10:00:00Z")
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: reminderUUID
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(manager.queuedAlarmCount, 1)
        XCTAssertTrue(manager.isAlarmQueued(dogUUID: dogUUID, reminderUUID: reminderUUID))
        XCTAssertTrue(environment.requestPerformer.fetchCalls.isEmpty)
        XCTAssertTrue(environment.presentation.enqueued.isEmpty)
        XCTAssertEqual(environment.appStateQueue.enqueueCalls.count, 1)
        if let call = environment.appStateQueue.enqueueCalls.first {
            XCTAssertEqual(call.behavior, .requireAppActive)
        }
        XCTAssertTrue(environment.scheduler.scheduled.isEmpty)

        let duplicate = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: reminderUUID
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: duplicate)

        XCTAssertEqual(manager.queuedAlarmCount, 1)
        XCTAssertTrue(manager.isAlarmQueued(dogUUID: dogUUID, reminderUUID: reminderUUID))
        XCTAssertTrue(environment.requestPerformer.fetchCalls.isEmpty)
        XCTAssertEqual(environment.appStateQueue.enqueueCalls.count, 1)
    }

    func testSynchronizeReminderAlarmQueueProcessesQueuedAlarms() {
        let environment = makeEnvironment(applicationState: .background)
        let manager = environment.manager

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-01T08:30:00Z")
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(manager.queuedAlarmCount, 1)
        XCTAssertTrue(environment.requestPerformer.fetchCalls.isEmpty)
        XCTAssertTrue(environment.scheduler.scheduled.isEmpty)
        XCTAssertEqual(environment.appStateQueue.enqueueCalls.count, 1)

        environment.application.applicationState = .active

        environment.appStateQueue.runAll()

        XCTAssertEqual(manager.queuedAlarmCount, 0)
        XCTAssertEqual(environment.scheduler.scheduled.count, 1)
        if let scheduled = environment.scheduler.scheduled.first {
            XCTAssertEqual(scheduled.interval, 0.0, accuracy: 0.0001)
        }
        XCTAssertTrue(environment.requestPerformer.fetchCalls.isEmpty)

        environment.scheduler.runAll()

        XCTAssertEqual(environment.requestPerformer.fetchCalls.count, 1)
        if let fetchCall = environment.requestPerformer.fetchCalls.first {
            XCTAssertEqual(fetchCall.dogUUID, dogUUID)
            XCTAssertEqual(fetchCall.reminder.reminderUUID, reminder.reminderUUID)
        }
    }

    func testSynchronizeReminderAlarmQueueWhenBackgroundDoesNothing() {
        let environment = makeEnvironment(applicationState: .background)
        let manager = environment.manager

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-01T08:30:00Z")
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(manager.queuedAlarmCount, 1)
        XCTAssertEqual(environment.appStateQueue.enqueueCalls.count, 1)

        manager.synchronizeReminderAlarmQueueIfNeeded()

        XCTAssertEqual(manager.queuedAlarmCount, 1)
        XCTAssertTrue(environment.scheduler.scheduled.isEmpty)
        XCTAssertEqual(environment.appStateQueue.enqueueCalls.count, 1)
    }

    func testSynchronizeReminderAlarmQueueSchedulesMultipleAlarmsSequentially() {
        let environment = makeEnvironment(applicationState: .background)
        let manager = environment.manager

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-01T05:00:00Z")

        let reminderOne = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID()
        )
        let reminderTwo = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID()
        )
        let reminderThree = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminderOne)
        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminderTwo)
        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminderThree)

        XCTAssertEqual(environment.appStateQueue.enqueueCalls.count, 1)

        environment.application.applicationState = .active

        environment.appStateQueue.runAll()

        XCTAssertEqual(manager.queuedAlarmCount, 0)
        XCTAssertEqual(environment.scheduler.scheduled.count, 3)
        XCTAssertEqual(environment.scheduler.scheduled[0].interval, 0.0, accuracy: 0.0001)
        XCTAssertEqual(environment.scheduler.scheduled[1].interval, 0.05, accuracy: 0.0001)
        XCTAssertEqual(environment.scheduler.scheduled[2].interval, 0.1, accuracy: 0.0001)

        environment.scheduler.runAll()

        XCTAssertEqual(environment.requestPerformer.fetchCalls.count, 3)
    }

    func testQueuedAlarmReprocessesAfterInactiveState() {
        let environment = makeEnvironment(applicationState: .inactive)
        let manager = environment.manager

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-02-01T05:00:00Z")
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(manager.queuedAlarmCount, 1)
        XCTAssertTrue(environment.scheduler.scheduled.isEmpty)
        XCTAssertEqual(environment.appStateQueue.enqueueCalls.count, 1)

        manager.synchronizeReminderAlarmQueueIfNeeded()
        XCTAssertEqual(manager.queuedAlarmCount, 1)
        XCTAssertTrue(environment.scheduler.scheduled.isEmpty)
        XCTAssertEqual(environment.appStateQueue.enqueueCalls.count, 1)

        environment.application.applicationState = .active

        environment.appStateQueue.runAll()
        XCTAssertEqual(manager.queuedAlarmCount, 0)
        XCTAssertEqual(environment.scheduler.scheduled.count, 1)

        environment.scheduler.runAll()
        XCTAssertEqual(environment.requestPerformer.fetchCalls.count, 1)
        if let fetchCall = environment.requestPerformer.fetchCalls.first {
            XCTAssertEqual(fetchCall.dogUUID, dogUUID)
            XCTAssertEqual(fetchCall.reminder.reminderUUID, reminder.reminderUUID)
        }
    }

    func testWillCreateReminderHandlesMissingReminder() {
        let environment = makeEnvironment(applicationState: .active)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-01T12:00:00Z")
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(environment.requestPerformer.fetchCalls.count, 1)
        guard let fetchCall = environment.requestPerformer.fetchCalls.first else {
            return XCTFail("Expected fetch call to be captured")
        }

        fetchCall.completion(nil, .successResponse, nil)

        XCTAssertEqual(environment.timing.completions.count, 1)
        if let completion = environment.timing.completions.first {
            XCTAssertEqual(completion.reminderUUID, reminder.reminderUUID)
            XCTAssertEqual(completion.type, .alarmTimer)
        }

        XCTAssertEqual(delegate.removed.count, 1)
        if let removed = delegate.removed.first {
            XCTAssertEqual(removed.dogUUID, dogUUID)
            XCTAssertEqual(removed.reminderUUID, reminder.reminderUUID)
        }

        XCTAssertTrue(environment.presentation.enqueued.isEmpty)
        XCTAssertTrue(environment.requestPerformer.updateCalls.isEmpty)
        XCTAssertTrue(environment.requestPerformer.deleteCalls.isEmpty)
    }

    func testWillCreateReminderHandlesReminderWithoutExecutionDate() {
        let environment = makeEnvironment(applicationState: .active)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-01T12:00:00Z")
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(environment.requestPerformer.fetchCalls.count, 1)
        guard let fetchCall = environment.requestPerformer.fetchCalls.first else {
            return XCTFail("Expected fetch call to be captured")
        }

        guard let fetchedReminder = reminder.copy() as? Reminder else {
            return XCTFail("Expected to duplicate reminder for fetch response")
        }

        fetchedReminder.reminderIsEnabled = false

        fetchCall.completion(fetchedReminder, .successResponse, nil)

        XCTAssertEqual(environment.timing.completions.count, 1)
        if let completion = environment.timing.completions.first {
            XCTAssertEqual(completion.reminderUUID, reminder.reminderUUID)
            XCTAssertEqual(completion.type, .alarmTimer)
        }
        XCTAssertTrue(environment.timing.rescheduled.isEmpty)

        XCTAssertEqual(delegate.added.count, 1)
        if let added = delegate.added.first {
            XCTAssertTrue(added.reminder.isEqual(fetchedReminder))
        }

        XCTAssertTrue(environment.presentation.enqueued.isEmpty)
        XCTAssertTrue(environment.requestPerformer.updateCalls.isEmpty)
        XCTAssertTrue(environment.requestPerformer.deleteCalls.isEmpty)
    }

    func testWillCreateReminderPresentsAlarm() {
        let currentDate = TestHelper.Time.Date.iso8601("2024-01-02T00:00:00Z")
        let environment = makeEnvironment(applicationState: .active, currentDate: currentDate)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let dogName = "Atlas"
        let basis = TestHelper.Time.Date.iso8601("2024-01-01T06:00:00Z")
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: dogName, dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(environment.requestPerformer.fetchCalls.count, 1)
        guard let fetchCall = environment.requestPerformer.fetchCalls.first else {
            return XCTFail("Expected fetch call to be captured")
        }
        guard let fetchedReminder = reminder.copy() as? Reminder else {
            return XCTFail("Expected to duplicate reminder for fetch response")
        }

        fetchCall.completion(fetchedReminder, .successResponse, nil)

        XCTAssertEqual(delegate.added.count, 1)
        if let added = delegate.added.first {
            XCTAssertEqual(added.dogUUID, dogUUID)
            XCTAssertTrue(added.reminder.isEqual(fetchedReminder))
        }

        XCTAssertEqual(environment.presentation.enqueued.count, 1)
        if let enqueued = environment.presentation.enqueued.first {
            XCTAssertTrue(enqueued.viewController is HoundAlarmAlertController)
            XCTAssertFalse(enqueued.forceToFront)
        }

        XCTAssertTrue(environment.timing.completions.isEmpty)
        XCTAssertTrue(environment.requestPerformer.updateCalls.isEmpty)
        XCTAssertTrue(environment.requestPerformer.deleteCalls.isEmpty)
    }

    func testWillCreateReminderPresentsAlarmWhenExecutionDateMatchesCurrentDate() {
        let executionDate = TestHelper.Time.Date.iso8601("2024-01-03T12:00:00Z")
        let environment = makeEnvironment(applicationState: .active, currentDate: executionDate)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let dogName = "Atlas"
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: executionDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: executionDate,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: dogName, dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(environment.requestPerformer.fetchCalls.count, 1)
        guard let fetchCall = environment.requestPerformer.fetchCalls.first else {
            return XCTFail("Expected fetch call to be captured")
        }

        guard let fetchedReminder = reminder.copy() as? Reminder else {
            return XCTFail("Expected to duplicate reminder for fetch response")
        }

        fetchCall.completion(fetchedReminder, .successResponse, nil)

        XCTAssertEqual(delegate.added.count, 1)
        if let added = delegate.added.first {
            XCTAssertEqual(added.dogUUID, dogUUID)
            XCTAssertTrue(added.reminder.isEqual(fetchedReminder))
        }

        XCTAssertEqual(environment.presentation.enqueued.count, 1)
        if let enqueued = environment.presentation.enqueued.first {
            XCTAssertTrue(enqueued.viewController is HoundAlarmAlertController)
        }

        XCTAssertTrue(environment.timing.completions.isEmpty)
        XCTAssertTrue(environment.requestPerformer.updateCalls.isEmpty)
        XCTAssertTrue(environment.requestPerformer.deleteCalls.isEmpty)
    }

    func testWillCreateReminderAllowsSlightFutureExecutionDate() {
        let currentDate = TestHelper.Time.Date.iso8601("2024-01-01T00:00:00Z")
        let environment = makeEnvironment(applicationState: .active, currentDate: currentDate)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let dogName = "Atlas"
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: currentDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: currentDate,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: dogName, dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(environment.requestPerformer.fetchCalls.count, 1)
        guard let fetchCall = environment.requestPerformer.fetchCalls.first else {
            return XCTFail("Expected fetch call to be captured")
        }

        let nearFutureDate = currentDate.addingTimeInterval(1.0)
        guard let fetchedReminder = TestHelper.Reminder.makeOneTime(
            basis: nearFutureDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: nearFutureDate,
            uuid: reminder.reminderUUID
        ).copy() as? Reminder else {
            return XCTFail("Expected to duplicate reminder for fetch response")
        }

        fetchCall.completion(fetchedReminder, .successResponse, nil)

        XCTAssertEqual(delegate.added.count, 1)
        XCTAssertEqual(environment.presentation.enqueued.count, 1)
        XCTAssertTrue(environment.timing.completions.isEmpty)
    }

    func testWillCreateReminderHandlesFailureResponse() {
        let environment = makeEnvironment(applicationState: .active)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-01T13:00:00Z")
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(environment.requestPerformer.fetchCalls.count, 1)
        guard let fetchCall = environment.requestPerformer.fetchCalls.first else {
            return XCTFail("Expected fetch call to be captured")
        }

        let error = HoundError(code: ReminderAlarmManagerTestError.failure, description: "Fetch failed", onTap: nil)
        fetchCall.completion(nil, .failureResponse, error)

        XCTAssertTrue(delegate.added.isEmpty)
        XCTAssertTrue(delegate.removed.isEmpty)
        XCTAssertTrue(environment.presentation.enqueued.isEmpty)
        XCTAssertTrue(environment.requestPerformer.updateCalls.isEmpty)
        XCTAssertTrue(environment.requestPerformer.deleteCalls.isEmpty)

        XCTAssertEqual(environment.timing.completions.count, 1)
        XCTAssertEqual(environment.timing.rescheduled.count, 0)
    }

    func testWillCreateReminderSkipsReminderWithFutureExecutionDate() {
        let currentDate = TestHelper.Time.Date.iso8601("2024-01-01T00:00:00Z")
        let environment = makeEnvironment(applicationState: .active, currentDate: currentDate)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-01T02:00:00Z")
        let futureFireDate = TestHelper.Time.Date.iso8601("2024-01-01T03:00:00Z")
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(environment.requestPerformer.fetchCalls.count, 1)
        guard let fetchCall = environment.requestPerformer.fetchCalls.first else {
            return XCTFail("Expected fetch call to be captured")
        }

        guard let fetchedReminder = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: futureFireDate,
            uuid: reminder.reminderUUID
        ).copy() as? Reminder else {
            return XCTFail("Expected to duplicate reminder for fetch response")
        }

        fetchCall.completion(fetchedReminder, .successResponse, nil)

        XCTAssertTrue(environment.timing.completions.isEmpty)
        XCTAssertEqual(environment.timing.rescheduled.count, 1)
        if let rescheduled = environment.timing.rescheduled.first {
            XCTAssertEqual(rescheduled.dogName, "Atlas")
            XCTAssertEqual(rescheduled.dogUUID, dogUUID)
            XCTAssertTrue(rescheduled.reminder.isEqual(fetchedReminder))
        }

        XCTAssertTrue(environment.presentation.enqueued.isEmpty)
        XCTAssertTrue(environment.requestPerformer.updateCalls.isEmpty)
        XCTAssertTrue(environment.requestPerformer.deleteCalls.isEmpty)

        XCTAssertEqual(delegate.added.count, 1)
        if let added = delegate.added.first {
            XCTAssertTrue(added.reminder.isEqual(fetchedReminder))
        }
    }

    func testUserSelectedSnoozeAlarmUpdatesReminder() {
        let snoozeLength: TimeInterval = 180.0
        let environment = makeEnvironment(applicationState: .background, snoozeLength: snoozeLength)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-03T09:00:00Z")
        let reminder = TestHelper.Reminder.makeWeekly(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            days: [.wednesday],
            hour: 9,
            minute: 0,
            skipped: nil,
            uuid: UUID()
        )
        let reminderCopy = reminder.copy() as? Reminder

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)
        XCTAssertEqual(manager.queuedAlarmCount, 1)

        manager.userSelectedSnoozeAlarm(dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(manager.queuedAlarmCount, 0)
        XCTAssertEqual(environment.requestPerformer.updateCalls.count, 1)
        var expectedUpdatedReminder: Reminder?
        if let updateCall = environment.requestPerformer.updateCalls.first {
            XCTAssertEqual(updateCall.dogUUID, dogUUID)
            XCTAssertEqual(updateCall.reminders.count, 1)
            XCTAssertTrue(updateCall.reminders.first === reminder)
            XCTAssertFalse(updateCall.reminders.first === reminderCopy)
            XCTAssertEqual(updateCall.reminders.first?.snoozeComponents.executionInterval, snoozeLength)

            guard let updatedReminder = reminder.copy() as? Reminder else {
                return XCTFail("Expected to duplicate reminder for update response")
            }
            updatedReminder.reminderCustomActionName = "Updated"
            expectedUpdatedReminder = updatedReminder
            updateCall.completion([updatedReminder], .successResponse, nil)
        }

        XCTAssertEqual(delegate.added.count, 1)
        if let added = delegate.added.first, let expectedUpdatedReminder {
            XCTAssertTrue(added.reminder.isEqual(expectedUpdatedReminder))
        }
        XCTAssertTrue(environment.requestPerformer.deleteCalls.isEmpty)
    }

    func testUserSelectedSnoozeAlarmDoesNotNotifyDelegateWhenUpdateFails() {
        let snoozeLength: TimeInterval = 120.0
        let environment = makeEnvironment(applicationState: .background, snoozeLength: snoozeLength)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-08T09:00:00Z")
        let reminder = TestHelper.Reminder.makeWeekly(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            days: [.monday],
            hour: 9,
            minute: 0,
            skipped: nil,
            uuid: UUID()
        )
        let reminderCopy = reminder.copy() as? Reminder

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)

        manager.userSelectedSnoozeAlarm(dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(environment.requestPerformer.updateCalls.count, 1)
        if let updateCall = environment.requestPerformer.updateCalls.first {
            updateCall.completion([], .failureResponse, HoundError(code: ReminderAlarmManagerTestError.failure, description: "Update failed", onTap: nil))

            XCTAssertTrue(updateCall.reminders.first === reminder)
            XCTAssertFalse(updateCall.reminders.first === reminderCopy)
            XCTAssertEqual(updateCall.reminders.first?.snoozeComponents.executionInterval, snoozeLength)
        }

        XCTAssertTrue(delegate.added.isEmpty)
        XCTAssertTrue(delegate.removed.isEmpty)
    }

    func testUserSelectedDismissAlarmDeletesOneTimeReminder() {
        let environment = makeEnvironment(applicationState: .background)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-04T07:30:00Z")
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)
        XCTAssertEqual(manager.queuedAlarmCount, 1)

        manager.userSelectedDismissAlarm(dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(manager.queuedAlarmCount, 0)
        XCTAssertEqual(environment.requestPerformer.deleteCalls.count, 1)
        XCTAssertTrue(environment.requestPerformer.updateCalls.isEmpty)
        if let deleteCall = environment.requestPerformer.deleteCalls.first {
            XCTAssertEqual(deleteCall.dogUUID, dogUUID)
            XCTAssertEqual(deleteCall.reminderUUIDs, [reminder.reminderUUID])
            deleteCall.completion(.successResponse, nil)
        }

        XCTAssertEqual(delegate.removed.count, 1)
        if let removed = delegate.removed.first {
            XCTAssertEqual(removed.reminderUUID, reminder.reminderUUID)
        }
    }

    func testUserSelectedDismissAlarmDoesNotNotifyDelegateWhenDeleteFails() {
        let environment = makeEnvironment(applicationState: .background)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-04T07:30:00Z")
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)

        manager.userSelectedDismissAlarm(dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(environment.requestPerformer.deleteCalls.count, 1)
        if let deleteCall = environment.requestPerformer.deleteCalls.first {
            deleteCall.completion(.failureResponse, HoundError(code: ReminderAlarmManagerTestError.failure, description: "Delete failed", onTap: nil))
        }

        XCTAssertTrue(delegate.added.isEmpty)
        XCTAssertTrue(delegate.removed.isEmpty)
    }

    func testUserSelectedDismissAlarmUpdatesRecurringReminder() {
        let environment = makeEnvironment(applicationState: .background)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-05T18:00:00Z")
        let reminder = TestHelper.Reminder.makeWeekly(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            days: [.friday],
            hour: 18,
            minute: 0,
            skipped: nil,
            uuid: UUID()
        )
        let reminderCopy = reminder.copy() as? Reminder

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)
        XCTAssertEqual(manager.queuedAlarmCount, 1)

        manager.userSelectedDismissAlarm(dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(manager.queuedAlarmCount, 0)
        XCTAssertEqual(environment.requestPerformer.updateCalls.count, 1)
        XCTAssertTrue(environment.requestPerformer.deleteCalls.isEmpty)
        var expectedUpdatedReminder: Reminder?
        if let updateCall = environment.requestPerformer.updateCalls.first {
            XCTAssertEqual(updateCall.dogUUID, dogUUID)
            XCTAssertTrue(updateCall.reminders.first === reminder)
            XCTAssertFalse(updateCall.reminders.first === reminderCopy)
            guard let updatedReminder = reminder.copy() as? Reminder else {
                return XCTFail("Expected to duplicate reminder for update response")
            }
            expectedUpdatedReminder = updatedReminder
            updateCall.completion([updatedReminder], .successResponse, nil)
        }

        XCTAssertEqual(delegate.added.count, 1)
        if let added = delegate.added.first, let expectedUpdatedReminder {
            XCTAssertTrue(added.reminder.isEqual(expectedUpdatedReminder))
        }
    }

    func testUserSelectedDismissAlarmDoesNotNotifyDelegateWhenUpdateFails() {
        let environment = makeEnvironment(applicationState: .background)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-05T18:00:00Z")
        let reminder = TestHelper.Reminder.makeWeekly(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            days: [.friday],
            hour: 18,
            minute: 0,
            skipped: nil,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)

        manager.userSelectedDismissAlarm(dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(environment.requestPerformer.updateCalls.count, 1)
        if let updateCall = environment.requestPerformer.updateCalls.first {
            updateCall.completion([], .failureResponse, HoundError(code: ReminderAlarmManagerTestError.failure, description: "Update failed", onTap: nil))
        }

        XCTAssertTrue(delegate.added.isEmpty)
        XCTAssertTrue(delegate.removed.isEmpty)
    }

    func testUserSelectedPrepareToLogAlarmDeletesOneTimeReminder() {
        let environment = makeEnvironment(applicationState: .background)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-06T20:15:00Z")
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)
        XCTAssertEqual(manager.queuedAlarmCount, 1)

        manager.userSelectedPrepareToLogAlarm(dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(manager.queuedAlarmCount, 0)
        XCTAssertEqual(environment.requestPerformer.deleteCalls.count, 1)
        XCTAssertTrue(environment.requestPerformer.updateCalls.isEmpty)
        if let deleteCall = environment.requestPerformer.deleteCalls.first {
            XCTAssertEqual(deleteCall.reminderUUIDs, [reminder.reminderUUID])
            deleteCall.completion(.successResponse, nil)
        }

        XCTAssertEqual(delegate.removed.count, 1)
    }

    func testUserSelectedPrepareToLogAlarmUpdatesRecurringReminder() {
        let environment = makeEnvironment(applicationState: .background)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-07T15:45:00Z")
        let reminder = TestHelper.Reminder.makeWeekly(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            days: [.sunday],
            hour: 15,
            minute: 45,
            skipped: nil,
            uuid: UUID()
        )
        let reminderCopy = reminder.copy() as? Reminder

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)
        XCTAssertEqual(manager.queuedAlarmCount, 1)

        manager.userSelectedPrepareToLogAlarm(dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(manager.queuedAlarmCount, 0)
        XCTAssertEqual(environment.requestPerformer.updateCalls.count, 1)
        XCTAssertTrue(environment.requestPerformer.deleteCalls.isEmpty)
        var expectedUpdatedReminder: Reminder?
        if let updateCall = environment.requestPerformer.updateCalls.first {
            XCTAssertEqual(updateCall.dogUUID, dogUUID)
            XCTAssertTrue(updateCall.reminders.first === reminder)
            XCTAssertFalse(updateCall.reminders.first === reminderCopy)
            guard let updatedReminder = reminder.copy() as? Reminder else {
                return XCTFail("Expected to duplicate reminder for update response")
            }
            expectedUpdatedReminder = updatedReminder
            updateCall.completion([updatedReminder], .successResponse, nil)
        }

        XCTAssertEqual(delegate.added.count, 1)
        if let added = delegate.added.first, let expectedUpdatedReminder {
            XCTAssertTrue(added.reminder.isEqual(expectedUpdatedReminder))
        }
    }

    func testUserSelectedPrepareToLogAlarmDoesNotNotifyDelegateWhenDeleteFails() {
        let environment = makeEnvironment(applicationState: .background)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-06T20:15:00Z")
        let reminder = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)

        manager.userSelectedPrepareToLogAlarm(dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(environment.requestPerformer.deleteCalls.count, 1)
        if let deleteCall = environment.requestPerformer.deleteCalls.first {
            deleteCall.completion(.failureResponse, HoundError(code: ReminderAlarmManagerTestError.failure, description: "Delete failed", onTap: nil))
        }

        XCTAssertTrue(delegate.added.isEmpty)
        XCTAssertTrue(delegate.removed.isEmpty)
    }

    func testUserSelectedPrepareToLogAlarmDoesNotNotifyDelegateWhenUpdateFails() {
        let environment = makeEnvironment(applicationState: .background)
        let manager = environment.manager
        let delegate = ReminderAlarmManagerDelegateStub()
        manager.delegate = delegate

        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-07T15:45:00Z")
        let reminder = TestHelper.Reminder.makeWeekly(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            days: [.sunday],
            hour: 15,
            minute: 45,
            skipped: nil,
            uuid: UUID()
        )

        manager.willCreateAndShowReminderAlarm(dogName: "Atlas", dogUUID: dogUUID, reminder: reminder)

        manager.userSelectedPrepareToLogAlarm(dogUUID: dogUUID, reminder: reminder)

        XCTAssertEqual(environment.requestPerformer.updateCalls.count, 1)
        if let updateCall = environment.requestPerformer.updateCalls.first {
            updateCall.completion([], .failureResponse, HoundError(code: ReminderAlarmManagerTestError.failure, description: "Update failed", onTap: nil))
        }

        XCTAssertTrue(delegate.added.isEmpty)
        XCTAssertTrue(delegate.removed.isEmpty)
    }
}
