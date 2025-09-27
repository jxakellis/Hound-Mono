//
//  ReminderTimingManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/20/20.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol ReminderTimerScheduling {
    func makeTimer(fireAt fireDate: Date, target: AnyObject, selector: Selector) -> Timer
    func schedule(timer: Timer)
    func invalidate(timer: Timer)
}

struct ReminderTimerScheduler: ReminderTimerScheduling {
    func makeTimer(fireAt fireDate: Date, target: AnyObject, selector: Selector) -> Timer {
        return Timer(
            fireAt: fireDate,
            interval: -1,
            target: target,
            selector: selector,
            userInfo: nil,
            repeats: false
        )
    }

    func schedule(timer: Timer) {
        RunLoop.main.add(timer, forMode: .common)
    }

    func invalidate(timer: Timer) {
        timer.invalidate()
    }
}

protocol ReminderAlarmManaging {
    func willCreateAndShowReminderAlarm(dogName: String, dogUUID: UUID, reminder: Reminder)
}

struct ReminderAlarmManagerAdapter: ReminderAlarmManaging {
    func willCreateAndShowReminderAlarm(dogName: String, dogUUID: UUID, reminder: Reminder) {
        ReminderAlarmManager.shared.willCreateAndShowReminderAlarm(
            dogName: dogName,
            dogUUID: dogUUID,
            reminder: reminder
        )
    }
}

protocol ReminderRequestPerforming {
    @discardableResult func fetchReminder(
        dogUUID: UUID,
        reminder: Reminder,
        completionHandler: @escaping (Reminder?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress?

    @discardableResult func updateReminders(
        dogUUID: UUID,
        reminders: [Reminder],
        completionHandler: @escaping ([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress?
}

struct ReminderRequestPerformer: ReminderRequestPerforming {
    @discardableResult func fetchReminder(
        dogUUID: UUID,
        reminder: Reminder,
        completionHandler: @escaping (Reminder?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        return RemindersRequest.get(
            dogUUID: dogUUID,
            reminder: reminder,
            errorAlert: .automaticallyAlertForNone,
            completionHandler: completionHandler
        )
    }

    @discardableResult func updateReminders(
        dogUUID: UUID,
        reminders: [Reminder],
        completionHandler: @escaping ([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        return RemindersRequest.update(
            dogUUID: dogUUID,
            dogReminders: reminders,
            errorAlert: .automaticallyAlertForNone,
            completionHandler: completionHandler
        )
    }
}

protocol ReminderTimingManagerDelegate: AnyObject {
    func didAddReminder(sender: Sender, dogUUID: UUID, reminder: Reminder)
    func didRemoveReminder(sender: Sender, dogUUID: UUID, reminderUUID: UUID)
}

final class ReminderTimingManager: HoundManagerProtocol {
    enum ReminderTimerTypes {
        /// Represents a Timer that is used for managing a reminder's alarms (which trigger an alert / alarm for when the reminder is scheduled)
        case alarmTimer
        /// Represents a Timer that is used to change a reminder from isSkipping true to false. This triggers when the current date passes the original reminderExecutionDate that was skipped, indicating the reminder should go back into regular, non-skipping mode.
        case disableIsSkippingTimer
    }

    class ReminderTimer {
        var timer: Timer
        var type: ReminderTimerTypes
        var dogName: String
        var dogUUID: UUID
        var reminder: Reminder

        init(timer: Timer, type: ReminderTimerTypes, dogName: String, dogUUID: UUID, reminder: Reminder) {
            self.timer = timer
            self.type = type
            self.dogName = dogName
            self.dogUUID = dogUUID
            self.reminder = reminder
        }
    }

    // MARK: - HoundManagerProtocol

    func initialize() {
        guard didInitialize == false else {
            HoundLogger.Features.reminders.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        guard let dogManager = MainTabBarController.mainTabBarController?.dogManager ?? LocalConfiguration.globalDogManager else {
            return
        }

        didInitialize = true
        initializeReminderTimers(dogManager: dogManager)
    }

    // MARK: - Properties

    static let shared = ReminderTimingManager()

    private var didInitialize = false

    weak var delegate: ReminderTimingManagerDelegate!

    private(set) var reminderTimers: [ReminderTimer] = []
    private let timerScheduler: ReminderTimerScheduling
    private let reminderRequestPerformer: ReminderRequestPerforming
    private let reminderAlarmManager: ReminderAlarmManaging

    init(
        timerScheduler: ReminderTimerScheduling = ReminderTimerScheduler(),
        reminderRequestPerformer: ReminderRequestPerforming = ReminderRequestPerformer(),
        reminderAlarmManager: ReminderAlarmManaging = ReminderAlarmManagerAdapter()
    ) {
        self.timerScheduler = timerScheduler
        self.reminderRequestPerformer = reminderRequestPerformer
        self.reminderAlarmManager = reminderAlarmManager
    }

    // MARK: - Main

    /// Initializes all reminder timers
    func initializeReminderTimers(dogManager: DogManager) {
        removeTimersForDeletedReminders(dogManager: dogManager)

        for dog in dogManager.dogs {
            for reminder in dog.reminderManager.dogReminders {
                guard reminder.reminderIsEnabled, reminder.reminderExecutionDate != nil else {
                    removeTimer(reminderUUID: reminder.reminderUUID, type: .alarmTimer)
                    removeTimer(reminderUUID: reminder.reminderUUID, type: .disableIsSkippingTimer)
                    continue
                }

                var alarmTimer = findTimer(reminderUUID: reminder.reminderUUID, type: .alarmTimer)
                if let timer = alarmTimer {
                    if timer.reminder != reminder {
                        removeTimer(reminderUUID: reminder.reminderUUID, type: .alarmTimer)
                        alarmTimer = nil
                    }
                    else {
                        timer.dogName = dog.dogName
                        timer.dogUUID = dog.dogUUID
                        timer.reminder = reminder.copy() as? Reminder ?? reminder
                    }
                }

                if alarmTimer == nil, let reminderExecutionDate = reminder.reminderExecutionDate {
                    let alarmTimer = timerScheduler.makeTimer(
                        fireAt: reminderExecutionDate,
                        target: self,
                        selector: #selector(didExecuteReminderAlarmTimer(sender:))
                    )
                    reminderTimers.append(
                        ReminderTimer(
                            timer: alarmTimer,
                            type: .alarmTimer,
                            dogName: dog.dogName,
                            dogUUID: dog.dogUUID,
                            reminder: reminder.copy() as? Reminder ?? reminder
                        )
                    )
                    timerScheduler.schedule(timer: alarmTimer)
                }

                var disableIsSkippingTimer = findTimer(reminderUUID: reminder.reminderUUID, type: .disableIsSkippingTimer)
                if let timer = disableIsSkippingTimer {
                    if timer.reminder != reminder {
                        removeTimer(reminderUUID: reminder.reminderUUID, type: .disableIsSkippingTimer)
                        disableIsSkippingTimer = nil
                    }
                    else {
                        timer.dogName = dog.dogName
                        timer.dogUUID = dog.dogUUID
                        timer.reminder = reminder.copy() as? Reminder ?? reminder
                    }
                }

                if disableIsSkippingTimer == nil, let disableIsSkippingDate = reminder.disableIsSkippingDate {
                    let disableIsSkippingTimer = timerScheduler.makeTimer(
                        fireAt: disableIsSkippingDate,
                        target: self,
                        selector: #selector(didExecuteReminderDisableIsSkippingTimer(sender:))
                    )
                    reminderTimers.append(
                        ReminderTimer(
                            timer: disableIsSkippingTimer,
                            type: .disableIsSkippingTimer,
                            dogName: dog.dogName,
                            dogUUID: dog.dogUUID,
                            reminder: reminder.copy() as? Reminder ?? reminder
                        )
                    )
                    timerScheduler.schedule(timer: disableIsSkippingTimer)
                }
            }
        }
    }

    // MARK: - Functions

    /// For a given reminderUUID, find the first occurance in reminderTimers of a ReminderTimer with the same reminderUUID.
    private func findTimer(reminderUUID: UUID, type: ReminderTimerTypes) -> ReminderTimer? {
        return reminderTimers.first { reminderTimer in
            guard reminderTimer.type == type else {
                return false
            }

            return reminderTimer.reminder.reminderUUID == reminderUUID
        }
    }

    /// Removes all reminderTimers with the same reminderUUID from reminderTimers, invalidating their timers in the process
    private func removeTimer(reminderUUID: UUID, type: ReminderTimerTypes) {
        reminderTimers.removeAll { rt in
            guard rt.type == type else {
                return false
            }

            guard rt.reminder.reminderUUID == reminderUUID else {
                return false
            }

            timerScheduler.invalidate(timer: rt.timer)
            return true
        }
    }

    private func removeTimersForDeletedReminders(dogManager: DogManager) {
        for reminderTimer in reminderTimers {
            let dogUUID = reminderTimer.dogUUID
            let reminderUUID = reminderTimer.reminder.reminderUUID

            // If the dog or reminder no longer exists, then we have a timer for nothing. Therefore, we should remove it
            if dogManager.findDog(dogUUID: dogUUID)?.reminderManager.findReminder(reminderUUID: reminderUUID) == nil {
                removeTimer(reminderUUID: reminderUUID, type: .alarmTimer)
                removeTimer(reminderUUID: reminderUUID, type: .disableIsSkippingTimer)
            }
        }
    }

    /// When a reminderAlarmTimer executes, it invokes ReminderAlarmManager.willCreateAndShowReminderAlarm. This timer stays in the array of timers until the user responds to the alert, otherwise ReminderTimingManager would create more timers which would create more alerts for the user to click through. Therefore, we only remove the timer once the user has responded to the alert.
    func didCompleteForReminderTimer(reminderUUID: UUID, type: ReminderTimerTypes) {
        removeTimer(reminderUUID: reminderUUID, type: type)
    }

    /// Replaces any existing alarm timer for the provided reminder with a freshly scheduled timer.
    /// Used when ReminderAlarmManager determines the reminder should fire at a later date than originally expected (for example due to device clock changes) and wants to reshow the reminder once it is actually due.
    func rescheduleReminderAlarmTimer(dogName: String, dogUUID: UUID, reminder: Reminder) {
        removeTimer(reminderUUID: reminder.reminderUUID, type: .alarmTimer)

        guard reminder.reminderIsEnabled, let reminderExecutionDate = reminder.reminderExecutionDate else {
            return
        }

        let alarmTimer = timerScheduler.makeTimer(
            fireAt: reminderExecutionDate,
            target: self,
            selector: #selector(didExecuteReminderAlarmTimer(sender:))
        )

        reminderTimers.append(
            ReminderTimer(
                timer: alarmTimer,
                type: .alarmTimer,
                dogName: dogName,
                dogUUID: dogUUID,
                reminder: reminder.copy() as? Reminder ?? reminder
            )
        )

        timerScheduler.schedule(timer: alarmTimer)
    }

    // MARK: - Timer Actions

    /// Used as a selector when constructing timer in initializeReminderTimers. Invoke ReminderAlarmManager to show alart controller for reminder alarm
    @objc private func didExecuteReminderAlarmTimer(sender: Timer) {
        guard let reminderTimer = reminderTimers.first(where: { $0.timer == sender }) else { return }

        reminderAlarmManager.willCreateAndShowReminderAlarm(
            dogName: reminderTimer.dogName,
            dogUUID: reminderTimer.dogUUID,
            reminder: reminderTimer.reminder
        )
    }

    /// Used as a selector when constructing timer in initializeReminderTimers. It triggers when the current date passes the original reminderExecutionDate that was skipped, indicating the reminder should go back into regular, non-skipping mode. If assigning new timer, invalidates the current timer then assigns reminderDisableIsSkippingTimer to new timer.
    @objc private func didExecuteReminderDisableIsSkippingTimer(sender: Timer) {
        guard let reminderTimer = reminderTimers.first(where: { $0.timer == sender }) else { return }

        reminderRequestPerformer.fetchReminder(dogUUID: reminderTimer.dogUUID, reminder: reminderTimer.reminder) { [weak self] fetchedReminder, responseStatusReminderGet, _ in
            guard let self else { return }
            guard responseStatusReminderGet != .failureResponse else {
                return
            }

            guard let fetchedReminder else {
                // If the response was successful but no reminder was returned, that means the reminder was deleted. Therefore, update the dogManager to indicate as such.
                self.delegate.didRemoveReminder(sender: Sender(source: self, lastLocation: self), dogUUID: reminderTimer.dogUUID, reminderUUID: reminderTimer.reminder.reminderUUID)
                return
            }

            fetchedReminder.resetForNextAlarm()
            self.didCompleteForReminderTimer(reminderUUID: fetchedReminder.reminderUUID, type: .disableIsSkippingTimer)

            self.reminderRequestPerformer.updateReminders(dogUUID: reminderTimer.dogUUID, reminders: [fetchedReminder]) { updatedReminders, responseStatusReminderUpdate, _ in
                guard responseStatusReminderUpdate != .failureResponse, let updatedReminder = updatedReminders.first else {
                    return
                }

                self.delegate.didAddReminder(sender: Sender(source: self, lastLocation: self), dogUUID: reminderTimer.dogUUID, reminder: updatedReminder)
            }
        }
    }
}
