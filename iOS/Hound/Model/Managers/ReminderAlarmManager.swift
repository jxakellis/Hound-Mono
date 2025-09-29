//
//  ReminderAlarmManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/20/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol ReminderAlarmManagerDelegate: AnyObject {
    func didAddReminder(sender: Sender, dogUUID: UUID, reminder: Reminder)
    func didRemoveReminder(sender: Sender, dogUUID: UUID, reminderUUID: UUID)
}

protocol ReminderAlarmApplicationProviding {
    var applicationState: UIApplication.State { get }
}

extension UIApplication: ReminderAlarmApplicationProviding {}

protocol ReminderAlarmRequestPerforming {
    typealias FetchCompletion = (Reminder?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    typealias UpdateCompletion = ([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void
    typealias DeleteCompletion = (RequestUtils.ResponseStatusType, HoundError?) -> Void

    @discardableResult func fetchReminder(
        dogUUID: UUID,
        reminder: Reminder,
        completionHandler: @escaping FetchCompletion
    ) -> Progress?

    @discardableResult func updateReminders(
        dogUUID: UUID,
        reminders: [Reminder],
        completionHandler: @escaping UpdateCompletion
    ) -> Progress?

    @discardableResult func deleteReminders(
        dogUUID: UUID,
        reminderUUIDs: [UUID],
        completionHandler: @escaping DeleteCompletion
    ) -> Progress?
}

struct ReminderAlarmRequestPerformer: ReminderAlarmRequestPerforming {
    @discardableResult func fetchReminder(
        dogUUID: UUID,
        reminder: Reminder,
        completionHandler: @escaping FetchCompletion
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
        completionHandler: @escaping UpdateCompletion
    ) -> Progress? {
        return RemindersRequest.update(
            dogUUID: dogUUID,
            dogReminders: reminders,
            errorAlert: .automaticallyAlertOnlyForFailure,
            completionHandler: completionHandler
        )
    }

    @discardableResult func deleteReminders(
        dogUUID: UUID,
        reminderUUIDs: [UUID],
        completionHandler: @escaping DeleteCompletion
    ) -> Progress? {
        return RemindersRequest.delete(
            dogUUID: dogUUID,
            reminderUUIDs: reminderUUIDs,
            errorAlert: .automaticallyAlertOnlyForFailure,
            completionHandler: completionHandler
        )
    }
}

protocol ReminderAlarmPresentationManaging {
    func enqueue(viewController: UIViewController, forceToFront: Bool)
}

struct ReminderAlarmPresenter: ReminderAlarmPresentationManaging {
    func enqueue(viewController: UIViewController, forceToFront: Bool) {
        PresentationManager.enqueueViewController(viewController, forceToFront: forceToFront)
    }
}

protocol ReminderAlarmTimingManaging {
    func didCompleteForReminderTimer(reminderUUID: UUID, type: ReminderTimingManager.ReminderTimerTypes)
    func rescheduleReminderAlarmTimer(dogName: String, dogUUID: UUID, reminder: Reminder)
}

struct ReminderAlarmTimingManagerAdapter: ReminderAlarmTimingManaging {
    func didCompleteForReminderTimer(reminderUUID: UUID, type: ReminderTimingManager.ReminderTimerTypes) {
        ReminderTimingManager.shared.didCompleteForReminderTimer(reminderUUID: reminderUUID, type: type)
    }

    func rescheduleReminderAlarmTimer(dogName: String, dogUUID: UUID, reminder: Reminder) {
        ReminderTimingManager.shared.rescheduleReminderAlarmTimer(dogName: dogName, dogUUID: dogUUID, reminder: reminder)
    }
}

protocol ReminderAlarmBonusInforming {
    func requestSurveyAppExperienceIfNeeded()
}

struct ReminderAlarmBonusInformationManagerAdapter: ReminderAlarmBonusInforming {
    func requestSurveyAppExperienceIfNeeded() {
        ShowBonusInformationManager.requestSurveyAppExperienceIfNeeded()
    }
}

protocol ReminderAlarmDateProviding {
    var currentDate: Date { get }
}

struct ReminderAlarmDateProvider: ReminderAlarmDateProviding {
    var currentDate: Date {
        return Date()
    }
}

protocol ReminderAlarmSnoozeProviding {
    var snoozeLength: Double { get }
}

struct ReminderAlarmSnoozeProvider: ReminderAlarmSnoozeProviding {
    var snoozeLength: Double {
        return UserConfiguration.snoozeLength
    }
}

protocol ReminderAlarmMainQueueScheduling {
    func schedule(after interval: TimeInterval, execute: @escaping () -> Void)
}

struct ReminderAlarmMainQueueScheduler: ReminderAlarmMainQueueScheduling {
    func schedule(after interval: TimeInterval, execute: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + interval, execute: execute)
    }
}

final class ReminderAlarmManager: HoundManagerProtocol {
    private class AlarmQueueItem {
        private(set) var dogName: String
        private(set) var dogUUID: UUID
        private(set) var reminder: Reminder

        init(dogName: String, dogUUID: UUID, reminder: Reminder) {
            self.dogName = dogName
            self.dogUUID = dogUUID
            self.reminder = reminder
        }
    }

    private enum LocalConstant {
        /// Accounts for clock drift and fetch delays when validating reminder execution dates.
        static let reminderExecutionGracePeriod: TimeInterval = 5.0
        /// Delay applied between queued alarms to preserve ordering when reprocessing.
        static let alarmQueueProcessingInterval: TimeInterval = 0.05
    }

    // MARK: - HoundManagerProtocol

    func initialize() {
        guard didInitialize == false else {
            HoundLogger.Features.reminders.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true
    }

    static let shared = ReminderAlarmManager()

    private var didInitialize = false

    weak var delegate: ReminderAlarmManagerDelegate!

    /// If the globalPresenter is not loaded, indicating that the app is in the background, we store all willCreateAndShowReminderAlarm calls in this alarmQueue. This ensures that once the app is opened, the alarm queue is executed so that it refreshes the most current information from the server.
    private var alarmQueue: [AlarmQueueItem] = []

    private let application: ReminderAlarmApplicationProviding
    private let requestPerformer: ReminderAlarmRequestPerforming
    private let presentationManager: ReminderAlarmPresentationManaging
    private let timingManager: ReminderAlarmTimingManaging
    private let bonusInformationManager: ReminderAlarmBonusInforming
    private let dateProvider: ReminderAlarmDateProviding
    private let snoozeProvider: ReminderAlarmSnoozeProviding
    private let scheduler: ReminderAlarmMainQueueScheduling

    private var hasPendingQueueSynchronization: Bool = false

    var queuedAlarmCount: Int {
        return alarmQueue.count
    }

    func isAlarmQueued(dogUUID: UUID, reminderUUID: UUID) -> Bool {
        return alarmQueue.contains { item in
            item.dogUUID == dogUUID && item.reminder.reminderUUID == reminderUUID
        }
    }

    init(
        application: ReminderAlarmApplicationProviding = UIApplication.shared,
        requestPerformer: ReminderAlarmRequestPerforming = ReminderAlarmRequestPerformer(),
        presentationManager: ReminderAlarmPresentationManaging = ReminderAlarmPresenter(),
        timingManager: ReminderAlarmTimingManaging = ReminderAlarmTimingManagerAdapter(),
        bonusInformationManager: ReminderAlarmBonusInforming = ReminderAlarmBonusInformationManagerAdapter(),
        dateProvider: ReminderAlarmDateProviding = ReminderAlarmDateProvider(),
        snoozeProvider: ReminderAlarmSnoozeProviding = ReminderAlarmSnoozeProvider(),
        scheduler: ReminderAlarmMainQueueScheduling = ReminderAlarmMainQueueScheduler()
    ) {
        self.application = application
        self.requestPerformer = requestPerformer
        self.presentationManager = presentationManager
        self.timingManager = timingManager
        self.bonusInformationManager = bonusInformationManager
        self.dateProvider = dateProvider
        self.snoozeProvider = snoozeProvider
        self.scheduler = scheduler
    }

    /// Removes any queued alarms matching the provided dog and reminder UUIDs.
    ///
    /// - Parameters:
    ///   - dogUUID: The UUID of the dog associated with the reminder.
    ///   - reminderUUID: The UUID of the reminder to remove from the queue.
    private func removeFromAlarmQueue(dogUUID: UUID, reminderUUID: UUID) {
        alarmQueue.removeAll { item in
            item.dogUUID == dogUUID && item.reminder.reminderUUID == reminderUUID
        }
    }

    private func scheduleQueuedAlarmSynchronizationIfNeeded() {
        guard hasPendingQueueSynchronization == false else { return }

        hasPendingQueueSynchronization = true
        scheduler.schedule(after: LocalConstant.alarmQueueProcessingInterval) { [weak self] in
            self?.synchronizeReminderAlarmQueueIfNeeded()
        }
    }

    /// Creates HoundAlarmAlertController to show the user about their alarm going off. We query the server with the information provided first to make sure it is up to date.
    func willCreateAndShowReminderAlarm(dogName: String, dogUUID: UUID, reminder reminderToGet: Reminder) {
        // If the app is not active (background or inactive), add the willCreateAndShowReminderAlarm to the queue. Once the app is brought to the foreground, executes synchronizeReminderAlarmQueueIfNeeded to attempt to reshow all of these alarms. This ensures that when the alarms are presented, the app is open. Otherwise, we could refresh the information for an alarm and present it, only for it to sit in the background for an hour while the app is closed, making the alarm outdated.
        let applicationState = application.applicationState
        guard applicationState == .active else {
            // make sure we don't have multiple of the same alarm in the alarm queue
            alarmQueue.removeAll { item in
                item.dogUUID == dogUUID && item.reminder.reminderUUID == reminderToGet.reminderUUID
            }
            alarmQueue.append(AlarmQueueItem(dogName: dogName, dogUUID: dogUUID, reminder: reminderToGet))
            if applicationState == .inactive {
                scheduleQueuedAlarmSynchronizationIfNeeded()
            }
            return
        }
        // before presenting alarm, make sure we are up to date locally
        requestPerformer.fetchReminder(dogUUID: dogUUID, reminder: reminderToGet) { [weak self] fetchedReminder, responseStatus, _ in
            guard let self else { return }
            guard responseStatus != .failureResponse else {
                self.timingManager.didCompleteForReminderTimer(reminderUUID: reminderToGet.reminderUUID, type: .alarmTimer)
                return
            }

            guard let fetchedReminder else {
                self.timingManager.didCompleteForReminderTimer(reminderUUID: reminderToGet.reminderUUID, type: .alarmTimer)
                self.delegate.didRemoveReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminderUUID: reminderToGet.reminderUUID)
                return
            }

            guard let reminderExecutionDate = fetchedReminder.reminderExecutionDate else {
                // We were able to retrieve the reminder and something was wrong with it. Something was disabled, the reminder was pushed back to the future, or it simply just has invalid timing components.

                // MARK: IMPORTANT - Do not try to refresh DogManager as that can (and does) cause an infinite loop. The reminder can exist but for some reason have invalid data leading to a nil executionDate. If we refresh the DogManager, we could retrieve the same invalid reminder data which leads back to this statement (and thus starts the infinite loop)

                self.timingManager.didCompleteForReminderTimer(reminderUUID: fetchedReminder.reminderUUID, type: .alarmTimer)
                self.delegate.didAddReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminder: fetchedReminder)
                return
            }

            let timeUntilExecution = self.dateProvider.currentDate.distance(to: reminderExecutionDate)
            guard timeUntilExecution <= LocalConstant.reminderExecutionGracePeriod else {
                // The reminder still exists but will execute in the future. Reschedule the local timer so the alarm can fire again once the reminder is truly ready instead of permanently completing the timer.
                self.timingManager.rescheduleReminderAlarmTimer(dogName: dogName, dogUUID: dogUUID, reminder: fetchedReminder)
                self.delegate.didAddReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminder: fetchedReminder)
                return
            }

            // the reminder exists, its executionDate exists, and its executionDate is in the past (meaning it should be valid).

            // the dogUUID and reminderUUID exist if we got a reminder back
            let title = "\(fetchedReminder.reminderActionType.convertToReadableName(customActionName: fetchedReminder.reminderCustomActionName)) - \(dogName)"

            let alarmAlertController = HoundAlarmAlertController(title: title, message: nil, dogUUID: dogUUID, reminder: fetchedReminder)

            let associatedLogActionTypes = fetchedReminder.reminderActionType.associatedLogActionTypes
            let logAlertActions: [HoundAlertController.Action] = associatedLogActionTypes.map { logActionType in
                HoundAlertController.Action(
                    title: associatedLogActionTypes.count <= 1 ? "Log \(logActionType.emoji)" : logActionType.convertToReadableName(customActionName: fetchedReminder.reminderCustomActionName, includeMatchingEmoji: true),
                    style: .default
                ) { _ in
                    var alertController = alarmAlertController

                    while alertController.absorbedInto != nil {
                        if let absorbedInto = alertController.absorbedInto {
                            alertController = absorbedInto
                        }
                    }

                    // all of these should be of the same dog and the same action type/custom name
                    for alarmReminder in [alertController.originalReminder] + alertController.absorbedReminders {
                        self.userSelectedPrepareToLogAlarm(dogUUID: dogUUID, reminder: alarmReminder)
                        self.timingManager.didCompleteForReminderTimer(reminderUUID: alarmReminder.reminderUUID, type: .alarmTimer)
                    }

                    if let dogManager = LocalConfiguration.globalDogManager,
                       let mainTBC = MainTabBarController.mainTabBarController {
                        let vc = LogsAddLogVC()
                        vc.setup(delegate: mainTBC, dogManager: dogManager, dogUUIDToUpdate: nil, logToUpdate: nil)
                        // there could be multiple reminders smashed into this alarmAlertController, so just take the first one
                        vc.prefill(reminderUUID: alertController.originalReminder.reminderUUID, dogUUID: dogUUID, logActionType: logActionType, logStartDate: Date())
                        self.presentationManager.enqueue(viewController: vc, forceToFront: true)
                    }
                }
            }

            let snoozeLength = snoozeProvider.snoozeLength
            let snoozeAlertAction = HoundAlertController.Action(
                title: "Snooze for \(snoozeLength.readable(capitalizeWords: false, abbreviationLevel: .short))",
                style: .default
            ) { _ in
                var alertController = alarmAlertController

                while alertController.absorbedInto != nil {
                    if let absorbedInto = alertController.absorbedInto {
                        alertController = absorbedInto
                    }
                }

                for alarmReminder in [alertController.originalReminder] + alertController.absorbedReminders {
                    self.userSelectedSnoozeAlarm(dogUUID: dogUUID, reminder: alarmReminder)
                    self.timingManager.didCompleteForReminderTimer(reminderUUID: alarmReminder.reminderUUID, type: .alarmTimer)
                }

                self.bonusInformationManager.requestSurveyAppExperienceIfNeeded()
            }

            let dismissAlertAction = HoundAlertController.Action(
                title: "Dismiss",
                style: .cancel
            ) { _ in
                var alertController = alarmAlertController

                while alertController.absorbedInto != nil {
                    if let absorbedInto = alertController.absorbedInto {
                        alertController = absorbedInto
                    }
                }

                for alarmReminder in [alertController.originalReminder] + alertController.absorbedReminders {
                    self.userSelectedDismissAlarm(dogUUID: dogUUID, reminder: alarmReminder)
                    self.timingManager.didCompleteForReminderTimer(reminderUUID: alarmReminder.reminderUUID, type: .alarmTimer)
                }

                self.bonusInformationManager.requestSurveyAppExperienceIfNeeded()
            }

            for logAlertAction in logAlertActions {
                alarmAlertController.addAction(logAlertAction)
            }

            alarmAlertController.addAction(snoozeAlertAction)
            alarmAlertController.addAction(dismissAlertAction)

            self.delegate.didAddReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminder: fetchedReminder)

            self.presentationManager.enqueue(viewController: alarmAlertController, forceToFront: false)
        }
    }

    /// Once the app is brought back into the foreground, meaning the alarms in the alarm queue can be presented, call this function to iterate through and present any alarms in the alarm queue
    func synchronizeReminderAlarmQueueIfNeeded() {
        hasPendingQueueSynchronization = false
        // Only attempt to show the alarms if the app isn't in the background
        guard application.applicationState != .background else { return }

        let copiedAlarmQueue = alarmQueue
        alarmQueue = []

        // We can't iterate over alarmQueue as willCreateAndShowReminderAlarm could potentially add items to alarmQueue. That means we need to empty alarmQueue before iterating over to avoid mixing.
        for (index, alarmQueueItem) in copiedAlarmQueue.enumerated() {
            // First alarm (at front of queue... should come first): execute queries right now
            // Second alarm: execute queries after 25 ms to help ensure it comes second
            // Thirds alarm: execute queries after 50 ms to help ensure it comes third
            scheduler.schedule(after: LocalConstant.alarmQueueProcessingInterval * Double(index)) {
                self.willCreateAndShowReminderAlarm(dogName: alarmQueueItem.dogName, dogUUID: alarmQueueItem.dogUUID, reminder: alarmQueueItem.reminder)
            }
        }

        if application.applicationState == .inactive, alarmQueue.isEmpty == false {
            scheduleQueuedAlarmSynchronizationIfNeeded()
        }
    }

    /// User responded to the reminder's alarm that popped up on their screen. They selected to 'Snooze' the reminder. Therefore we modify the timing data so the reminder turns into .snooze mode, alerting them again soon. We don't add a log
    func userSelectedSnoozeAlarm(dogUUID: UUID, reminder reminderToUpdate: Reminder) {
        removeFromAlarmQueue(dogUUID: dogUUID, reminderUUID: reminderToUpdate.reminderUUID)
        reminderToUpdate.resetForNextAlarm()
        reminderToUpdate.snoozeComponents.changeExecutionInterval(snoozeProvider.snoozeLength)

        // make request to the server, if successful then we persist the data. If there is an error, then we discard to data to keep client and server in sync (as server wasn't able to update)
        requestPerformer.updateReminders(dogUUID: dogUUID, reminders: [reminderToUpdate]) { updatedReminders, responseStatus, _ in
            guard responseStatus != .failureResponse, let updatedReminder = updatedReminders.first else {
                return
            }

            self.delegate.didAddReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminder: updatedReminder)
        }
    }

    /// User responded to the reminder's alarm that popped up on their screen. They selected to 'Dismiss' the reminder. Therefore we reset the timing data and don't add a log.
    func userSelectedDismissAlarm(dogUUID: UUID, reminder reminderToUpdate: Reminder) {
        removeFromAlarmQueue(dogUUID: dogUUID, reminderUUID: reminderToUpdate.reminderUUID)
        // special case. Once a oneTime reminder executes, it must be delete. Therefore there are special server queries.
        if reminderToUpdate.reminderType == .oneTime {
            // just make request to delete reminder for oneTime remidner
            requestPerformer.deleteReminders(dogUUID: dogUUID, reminderUUIDs: [reminderToUpdate.reminderUUID]) { responseStatus, _ in
                guard responseStatus != .failureResponse else {
                    return
                }

                self.delegate.didRemoveReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminderUUID: reminderToUpdate.reminderUUID)
            }
        }
        // Nest all the other cases inside this else statement as otherwise .oneTime alarms would make request with the above code then again down here.
        else {
            // the reminder just executed an alarm/alert, so we want to reset its stuff
            reminderToUpdate.resetForNextAlarm()

            // make request to the server, if successful then we persist the data. If there is an error, then we discard to data to keep client and server in sync (as server wasn't able to update)
            requestPerformer.updateReminders(dogUUID: dogUUID, reminders: [reminderToUpdate]) { updatedReminders, responseStatus, _ in
                guard responseStatus != .failureResponse, let updatedReminder = updatedReminders.first else {
                    return
                }

                self.delegate.didAddReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminder: updatedReminder)
            }
        }
    }

    /// User chose to log the reminder, so prepare the reminder for logging by updating its timing data
    /// but do not actually create a log yet.
    func userSelectedPrepareToLogAlarm(dogUUID: UUID, reminder reminderToUpdate: Reminder) {
        removeFromAlarmQueue(dogUUID: dogUUID, reminderUUID: reminderToUpdate.reminderUUID)
        if reminderToUpdate.reminderType == .oneTime {
            requestPerformer.deleteReminders(dogUUID: dogUUID, reminderUUIDs: [reminderToUpdate.reminderUUID]) { responseStatus, _ in
                guard responseStatus != .failureResponse else {
                    return
                }

                self.delegate.didRemoveReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminderUUID: reminderToUpdate.reminderUUID)
            }
        }
        else {
            reminderToUpdate.resetForNextAlarm()
            requestPerformer.updateReminders(dogUUID: dogUUID, reminders: [reminderToUpdate]) { updatedReminders, responseStatus, _ in
                guard responseStatus != .failureResponse, let updatedReminder = updatedReminders.first else {
                    return
                }

                self.delegate.didAddReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminder: updatedReminder)
            }
        }
    }
}
