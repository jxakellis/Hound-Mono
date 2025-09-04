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

final class ReminderAlarmManager {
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
    
    static weak var delegate: ReminderAlarmManagerDelegate!
    
    /// If the globalPresenter is not loaded, indicating that the app is in the background, we store all willCreateAndShowReminderAlarm calls in this alarmQueue. This ensures that once the app is opened, the alarm queue is executed so that it refreshes the most current information from the server.
    private static var alarmQueue: [AlarmQueueItem] = []

    /// Removes any queued alarms matching the provided dog and reminder UUIDs.
    ///
    /// - Parameters:
    ///   - dogUUID: The UUID of the dog associated with the reminder.
    ///   - reminderUUID: The UUID of the reminder to remove from the queue.
    private static func removeFromAlarmQueue(dogUUID: UUID, reminderUUID: UUID) {
        alarmQueue.removeAll { item in
            item.dogUUID == dogUUID && item.reminder.reminderUUID == reminderUUID
        }
    }
    
    /// Creates HoundAlarmAlertController to show the user about their alarm going off. We query the server with the information provided first to make sure it is up to date.
    static func willCreateAndShowReminderAlarm(dogName: String, dogUUID: UUID, reminder reminderToGet: Reminder) {
        // If the app is in the background, add the willCreateAndShowReminderAlarm to the queue. Once the app is brought to the foreground, executes synchronizeReminderAlarmQueueIfNeeded to attempt to reshow all of these alarms. This ensures that when the alarms are presented, the app is open. Otherwise, we could refresh the information for an alarm and present it, only for it to sit in the background for an hour while the app is closed, making the alarm outdated.
        guard UIApplication.shared.applicationState != .background else {
            // make sure we don't have multiple of the same alarm in the alarm queue
            alarmQueue.removeAll { item in
                item.dogUUID == dogUUID && item.reminder.reminderUUID == reminderToGet.reminderUUID
            }
            alarmQueue.append(AlarmQueueItem(dogName: dogName, dogUUID: dogUUID, reminder: reminderToGet))
            return
        }
        
        // before presenting alarm, make sure we are up to date locally
        RemindersRequest.get(errorAlert: .automaticallyAlertForNone, dogUUID: dogUUID, reminder: reminderToGet) { fetchedReminder, responseStatus, _ in
            guard responseStatus != .failureResponse else {
                ReminderTimingManager.didCompleteForReminderTimer(reminderUUID: reminderToGet.reminderUUID, type: .alarmTimer)
                return
            }
            
            guard let fetchedReminder = fetchedReminder else {
                ReminderTimingManager.didCompleteForReminderTimer(reminderUUID: reminderToGet.reminderUUID, type: .alarmTimer)
                delegate.didRemoveReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminderUUID: reminderToGet.reminderUUID)
                return
            }
            
            guard let reminderExecutionDate = fetchedReminder.reminderExecutionDate, Date().distance(to: reminderExecutionDate) < 0 else {
                // We were able to retrieve the reminder and something was wrong with it. Something was disabled, the reminder was pushed back to the future, or it simply just has invalid timing components.
                
                // MARK: IMPORTANT - Do not try to refresh DogManager as that can (and does) cause an infinite loop. The reminder can exist but for some reason have invalid data leading to a nil executionDate. If we refresh the DogManager, we could retrieve the same invalid reminder data which leads back to this statement (and thus starts the infinite loop)
                
                ReminderTimingManager.didCompleteForReminderTimer(reminderUUID: fetchedReminder.reminderUUID, type: .alarmTimer)
                self.delegate.didAddReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminder: fetchedReminder)
                return
            }
            
            // the reminder exists, its executionDate exists, and its executionDate is in the past (meaning it should be valid).
            
            // the dogUUID and reminderUUID exist if we got a reminder back
            let title = "\(fetchedReminder.reminderActionType.convertToReadableName(customActionName: fetchedReminder.reminderCustomActionName)) - \(dogName)"
            
            let alarmAlertController = HoundAlarmAlertController(title: title, message: nil, dogUUID: dogUUID, reminder: fetchedReminder)

            let associatedLogActionTypes = fetchedReminder.reminderActionType.associatedLogActionTypes
            let logAlertActions: [HoundAlertController.Action] = associatedLogActionTypes.map { logActionType in
                return HoundAlertController.Action(
                    title: associatedLogActionTypes.count <= 1 ? "Log" : logActionType.convertToReadableName(customActionName: fetchedReminder.reminderCustomActionName, includeMatchingEmoji: true),
                    style: .default
                ) { _ in
                    var alertController = alarmAlertController
                    
                    while alertController.absorbedInto != nil {
                        if let absorbedInto = alertController.absorbedInto {
                            alertController = absorbedInto
                        }
                    }
                    
                    // all of these should be of the same dog and the same action type/custom name
                    for alarmReminder in ([alertController.originalReminder] + alertController.absorbedReminders) {
                        ReminderAlarmManager.userSelectedPrepareToLogAlarm(dogUUID: dogUUID, reminder: alarmReminder)
                        ReminderTimingManager.didCompleteForReminderTimer(reminderUUID: alarmReminder.reminderUUID, type: .alarmTimer)
                    }
                    
                    if let dogManager = LocalConfiguration.globalDogManager,
                       let mainTBC = MainTabBarController.mainTabBarController {
                        let vc = LogsAddLogVC()
                        vc.setup(delegate: mainTBC, dogManager: dogManager, dogUUIDToUpdate: nil, logToUpdate: nil)
                        // there could be multiple reminders smashed into this alarmAlertController, so just take the first one
                        vc.prefill(reminderUUID: alertController.originalReminder.reminderUUID, dogUUID: dogUUID, logActionType: logActionType, logStartDate: Date())
                        PresentationManager.enqueueViewController(vc, forceToFront: true)
                    }
                }
            }
            
            let snoozeAlertAction = HoundAlertController.Action(
                title: "Snooze for \(UserConfiguration.snoozeLength.readable(capitalizeWords: false, abbreviationLevel: .short))",
                style: .default
            ) { _ in
                var alertController = alarmAlertController
                
                while alertController.absorbedInto != nil {
                    if let absorbedInto = alertController.absorbedInto {
                        alertController = absorbedInto
                    }
                }
                
                for alarmReminder in ([alertController.originalReminder] + alertController.absorbedReminders) {
                    ReminderAlarmManager.userSelectedSnoozeAlarm(dogUUID: dogUUID, reminder: alarmReminder)
                    ReminderTimingManager.didCompleteForReminderTimer(reminderUUID: alarmReminder.reminderUUID, type: .alarmTimer)
                }
                
                ShowBonusInformationManager.requestSurveyAppExperienceIfNeeded()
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
                
                for alarmReminder in ([alertController.originalReminder] + alertController.absorbedReminders) {
                    ReminderAlarmManager.userSelectedDismissAlarm(dogUUID: dogUUID, reminder: alarmReminder)
                    ReminderTimingManager.didCompleteForReminderTimer(reminderUUID: alarmReminder.reminderUUID, type: .alarmTimer)
                }
                
                ShowBonusInformationManager.requestSurveyAppExperienceIfNeeded()
            }
            
            logAlertActions.forEach { logAlertAction in
                alarmAlertController.addAction(logAlertAction)
            }
            
            alarmAlertController.addAction(snoozeAlertAction)
            alarmAlertController.addAction(dismissAlertAction)
            
            delegate.didAddReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminder: fetchedReminder)
            
            PresentationManager.enqueueViewController(alarmAlertController)
        }
    }
    
    /// Once the app is brought back into the foreground, meaning the alarms in the alarm queue can be presented, call this function to iterate through and present any alarms in the alarm queue
    static func synchronizeReminderAlarmQueueIfNeeded() {
        // Only attempt to show the alarms if the app isn't in the background
        guard UIApplication.shared.applicationState != .background else { return }
        
        let copiedAlarmQueue = alarmQueue
        alarmQueue = []
        
        // We can't iterate over alarmQueue as willCreateAndShowReminderAlarm could potentially add items to alarmQueue. That means we need to empty alarmQueue before iterating over to avoid mixing.
        for (index, alarmQueueItem) in copiedAlarmQueue.enumerated() {
            // First alarm (at front of queue... should come first): execute queries right now
            // Second alarm: execute queries after 25 ms to help ensure it comes second
            // Thirds alarm: execute queries after 50 ms to help ensure it comes third
            DispatchQueue.main.asyncAfter(deadline: .now() + (0.05 * Double(index))) {
                willCreateAndShowReminderAlarm(dogName: alarmQueueItem.dogName, dogUUID: alarmQueueItem.dogUUID, reminder: alarmQueueItem.reminder)
            }
        }
    }
    
    /// User responded to the reminder's alarm that popped up on their screen. They selected to 'Snooze' the reminder. Therefore we modify the timing data so the reminder turns into .snooze mode, alerting them again soon. We don't add a log
    static func userSelectedSnoozeAlarm(dogUUID: UUID, reminder reminderToUpdate: Reminder) {
        removeFromAlarmQueue(dogUUID: dogUUID, reminderUUID: reminderToUpdate.reminderUUID)
        reminderToUpdate.resetForNextAlarm()
        reminderToUpdate.snoozeComponents.changeExecutionInterval(UserConfiguration.snoozeLength)
        
        // make request to the server, if successful then we persist the data. If there is an error, then we discard to data to keep client and server in sync (as server wasn't able to update)
        RemindersRequest.update(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dogUUID, dogReminders: [reminderToUpdate]) { updatedReminders, responseStatus, _ in
            guard responseStatus != .failureResponse, let updatedReminder = updatedReminders.first else {
                return
            }
            
            delegate.didAddReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminder: updatedReminder)
        }
    }
    
    /// User responded to the reminder's alarm that popped up on their screen. They selected to 'Dismiss' the reminder. Therefore we reset the timing data and don't add a log.
    static func userSelectedDismissAlarm(dogUUID: UUID, reminder reminderToUpdate: Reminder) {
        removeFromAlarmQueue(dogUUID: dogUUID, reminderUUID: reminderToUpdate.reminderUUID)
        // special case. Once a oneTime reminder executes, it must be delete. Therefore there are special server queries.
        if reminderToUpdate.reminderType == .oneTime {
            // just make request to delete reminder for oneTime remidner
            RemindersRequest.delete(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dogUUID, reminderUUIDs: [reminderToUpdate.reminderUUID]) { responseStatus, _ in
                guard responseStatus != .failureResponse else {
                    return
                }
                
                delegate.didRemoveReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminderUUID: reminderToUpdate.reminderUUID)
            }
        }
        // Nest all the other cases inside this else statement as otherwise .oneTime alarms would make request with the above code then again down here.
        else {
            // the reminder just executed an alarm/alert, so we want to reset its stuff
            reminderToUpdate.resetForNextAlarm()
            
            // make request to the server, if successful then we persist the data. If there is an error, then we discard to data to keep client and server in sync (as server wasn't able to update)
            RemindersRequest.update(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dogUUID, dogReminders: [reminderToUpdate]) { updatedReminders, responseStatus, _ in
                guard responseStatus != .failureResponse, let updatedReminder = updatedReminders.first else {
                    return
                }
                
                delegate.didAddReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminder: updatedReminder)
            }
        }
    }
    
    /// User chose to log the reminder, so prepare the reminder for logging by updating its timing data
    /// but do not actually create a log yet.
    static func userSelectedPrepareToLogAlarm(dogUUID: UUID, reminder reminderToUpdate: Reminder) {
        removeFromAlarmQueue(dogUUID: dogUUID, reminderUUID: reminderToUpdate.reminderUUID)
        if reminderToUpdate.reminderType == .oneTime {
            RemindersRequest.delete(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dogUUID, reminderUUIDs: [reminderToUpdate.reminderUUID]) { responseStatus, _ in
                guard responseStatus != .failureResponse else {
                    return
                }
                
                delegate.didRemoveReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminderUUID: reminderToUpdate.reminderUUID)
            }
        }
        else {
            reminderToUpdate.resetForNextAlarm()
            RemindersRequest.update(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dogUUID, dogReminders: [reminderToUpdate]) { updatedReminders, responseStatus, _ in
                guard responseStatus != .failureResponse, let updatedReminder = updatedReminders.first else {
                    return
                }
                
                delegate.didAddReminder(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, reminder: updatedReminder)
            }
        }
    }
}
