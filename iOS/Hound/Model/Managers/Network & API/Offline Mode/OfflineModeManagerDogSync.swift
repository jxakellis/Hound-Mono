//
//  OfflineModeManagerDogSync.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/15/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

extension OfflineModeManager {
    func helperSyncDogs(syncNeededDogs: [Dog]) {
        var remainingDogs = syncNeededDogs
        
        guard let syncNeededDog = remainingDogs.first else {
            syncNextObject()
            return
        }
        
        remainingDogs.removeFirst()
        
        guard syncNeededDog.offlineModeComponents.needsSyncedWithHoundServer == true else {
            helperSyncDogs(syncNeededDogs: remainingDogs)
            return
        }
        
        guard syncNeededDog.dogId != nil else {
            networking.createDog(dog: syncNeededDog) { createdDog, responseStatus, _ in
                guard self.shouldContinueSync(after: responseStatus) else {
                    return
                }

                if responseStatus == .successResponse {
                    self.markDogAsSynced(syncNeededDog)
                    if let createdDog {
                        self.markDogAsSynced(createdDog)
                        self.applySyncedDog(createdDog)
                    }
                }

                self.helperSyncDogs(syncNeededDogs: remainingDogs)
            }
            return
        }

        networking.updateDog(dog: syncNeededDog) { updatedDog, responseStatus, _ in
            guard self.shouldContinueSync(after: responseStatus) else {
                return
            }

            if responseStatus == .successResponse {
                self.markDogAsSynced(syncNeededDog)
                if let updatedDog {
                    self.markDogAsSynced(updatedDog)
                    self.applySyncedDog(updatedDog)
                }
            }

            self.helperSyncDogs(syncNeededDogs: remainingDogs)
        }
    }
    
    func helperSyncReminders(syncNeededReminders: [(UUID, Reminder)]) {
        guard let first = syncNeededReminders.first else {
            syncNextObject()
            return
        }
        
        let dogUUID = first.0
        let currentReminders = syncNeededReminders.filter { $0.0 == dogUUID }.map { $0.1 }
        
        let remindersToCreate = currentReminders.filter { $0.offlineModeComponents.needsSyncedWithHoundServer && $0.reminderId == nil }
        
        guard remindersToCreate.isEmpty else {
            networking.createReminders(dogUUID: dogUUID, reminders: remindersToCreate) { createdReminders, responseStatus, _ in
                guard self.shouldContinueSync(after: responseStatus) else {
                    return
                }

                if responseStatus == .successResponse, createdReminders.isEmpty == false {
                    self.markRemindersAsSynced(createdReminders)
                    self.markRequestedObjectsAsSynced(
                        remindersToCreate,
                        using: createdReminders,
                        identifier: \Reminder.reminderUUID,
                        marker: { self.markRemindersAsSynced($0) }
                    )

                    self.updateStoredDog(for: dogUUID) { dog in
                        dog.reminderManager.addReminders(reminders: createdReminders)
                        return true
                    }
                }

                let processedReminderUUIDs = Set(remindersToCreate.compactMap { $0.reminderUUID })
                let remainingReminders = syncNeededReminders.filter { tuple in
                    guard tuple.0 == dogUUID else { return true }
                    return processedReminderUUIDs.contains(tuple.1.reminderUUID) == false
                }
                
                self.helperSyncReminders(syncNeededReminders: remainingReminders)
            }
            return
        }
        
        let remindersToUpdate = currentReminders.filter { $0.offlineModeComponents.needsSyncedWithHoundServer && $0.reminderId != nil }
        
        guard remindersToUpdate.isEmpty == false else {
            helperSyncReminders(syncNeededReminders: [])
            return
        }
        
        let processedReminderUUIDs = Set(remindersToUpdate.compactMap { $0.reminderUUID })
        
        networking.updateReminders(dogUUID: dogUUID, reminders: remindersToUpdate) { updatedReminders, responseStatus, _ in
            guard self.shouldContinueSync(after: responseStatus) else {
                return
            }

            if responseStatus == .successResponse {
                if updatedReminders.isEmpty == false {
                    self.markRemindersAsSynced(updatedReminders)
                    self.markRequestedObjectsAsSynced(
                        remindersToUpdate,
                        using: updatedReminders,
                        identifier: \Reminder.reminderUUID,
                        marker: { self.markRemindersAsSynced($0) }
                    )

                    self.updateStoredDog(for: dogUUID) { dog in
                        dog.reminderManager.addReminders(reminders: updatedReminders)
                        return true
                    }
                }
                else {
                    self.markRemindersAsSynced(remindersToUpdate)
                }
            }

            let remainingReminders = syncNeededReminders.filter { tuple in
                guard tuple.0 == dogUUID else { return true }
                return processedReminderUUIDs.contains(tuple.1.reminderUUID) == false
            }

            self.helperSyncReminders(syncNeededReminders: remainingReminders)
        }
    }
    
    func helperSyncLogs(syncNeededLogs: [(UUID, Log)]) {
        guard let first = syncNeededLogs.first else {
            syncNextObject()
            return
        }
        
        let dogUUID = first.0
        let currentLogs = syncNeededLogs.filter { $0.0 == dogUUID }.map { $0.1 }
        
        let logsToCreate = currentLogs.filter { $0.offlineModeComponents.needsSyncedWithHoundServer && $0.logId == nil }
        
        guard logsToCreate.isEmpty else {
            networking.createLogs(dogUUID: dogUUID, logs: logsToCreate) { createdLogs, responseStatus, _ in
                guard self.shouldContinueSync(after: responseStatus) else {
                    return
                }

                if responseStatus == .successResponse, createdLogs.isEmpty == false {
                    self.markLogsAsSynced(createdLogs)
                    self.markRequestedObjectsAsSynced(
                        logsToCreate,
                        using: createdLogs,
                        identifier: \Log.logUUID,
                        marker: { self.markLogsAsSynced($0) }
                    )

                    self.updateStoredDog(for: dogUUID) { dog in
                        dog.logManager.addLogs(logs: createdLogs, invokeDogTriggers: false)
                        return true
                    }
                }

                let processedLogUUIDs = Set(logsToCreate.compactMap { $0.logUUID })
                let remainingLogs = syncNeededLogs.filter { tuple in
                    guard tuple.0 == dogUUID else { return true }
                    return processedLogUUIDs.contains(tuple.1.logUUID) == false
                }
                
                self.helperSyncLogs(syncNeededLogs: remainingLogs)
            }
            return
        }
        
        let logsToUpdate = currentLogs.filter { $0.offlineModeComponents.needsSyncedWithHoundServer && $0.logId != nil }
        
        guard logsToUpdate.isEmpty == false else {
            helperSyncLogs(syncNeededLogs: [])
            return
        }
        
        let processedLogUUIDs = Set(logsToUpdate.compactMap { $0.logUUID })
        
        networking.updateLogs(dogUUID: dogUUID, logs: logsToUpdate) { updatedLogs, responseStatus, _ in
            guard self.shouldContinueSync(after: responseStatus) else {
                return
            }

            if responseStatus == .successResponse {
                if updatedLogs.isEmpty == false {
                    self.markLogsAsSynced(updatedLogs)
                    self.markRequestedObjectsAsSynced(
                        logsToUpdate,
                        using: updatedLogs,
                        identifier: \Log.logUUID,
                        marker: { self.markLogsAsSynced($0) }
                    )

                    self.updateStoredDog(for: dogUUID) { dog in
                        dog.logManager.addLogs(logs: updatedLogs, invokeDogTriggers: false)
                        return true
                    }
                }
                else {
                    self.markLogsAsSynced(logsToUpdate)
                }
            }

            let remainingLogs = syncNeededLogs.filter { tuple in
                guard tuple.0 == dogUUID else { return true }
                return processedLogUUIDs.contains(tuple.1.logUUID) == false
            }

            self.helperSyncLogs(syncNeededLogs: remainingLogs)
        }
    }
    
    func helperSyncTriggers(syncNeededTriggers: [(UUID, Trigger)]) {
        guard let first = syncNeededTriggers.first else {
            syncNextObject()
            return
        }
        
        let dogUUID = first.0
        let currentTriggers = syncNeededTriggers.filter { $0.0 == dogUUID }.map { $0.1 }
        
        let triggersToCreate = currentTriggers.filter {
            $0.offlineModeComponents.needsSyncedWithHoundServer && $0.triggerId == nil
        }
        
        guard triggersToCreate.isEmpty else {
            networking.createTriggers(dogUUID: dogUUID, triggers: triggersToCreate) { createdTriggers, responseStatus, _ in
                guard self.shouldContinueSync(after: responseStatus) else {
                    return
                }

                if responseStatus == .successResponse, createdTriggers.isEmpty == false {
                    self.markTriggersAsSynced(createdTriggers)
                    self.markRequestedObjectsAsSynced(
                        triggersToCreate,
                        using: createdTriggers,
                        identifier: \Trigger.triggerUUID,
                        marker: { self.markTriggersAsSynced($0) }
                    )

                    self.updateStoredDog(for: dogUUID) { dog in
                        dog.triggerManager.addTriggers(dogTriggers: createdTriggers)
                        return true
                    }
                }

                let processedTriggerUUIDs = Set(triggersToCreate.compactMap { $0.triggerUUID })
                let remainingTriggers = syncNeededTriggers.filter { tuple in
                    guard tuple.0 == dogUUID else { return true }
                    return processedTriggerUUIDs.contains(tuple.1.triggerUUID) == false
                }
                
                self.helperSyncTriggers(syncNeededTriggers: remainingTriggers)
            }
            return
        }
        
        let triggersToUpdate = currentTriggers.filter {
            $0.offlineModeComponents.needsSyncedWithHoundServer && $0.triggerId != nil
        }
        
        guard triggersToUpdate.isEmpty == false else {
            helperSyncTriggers(syncNeededTriggers: [])
            return
        }
        
        let processedTriggerUUIDs = Set(triggersToUpdate.compactMap { $0.triggerUUID })
        
        networking.updateTriggers(dogUUID: dogUUID, triggers: triggersToUpdate) { updatedTriggers, responseStatus, _ in
            guard self.shouldContinueSync(after: responseStatus) else {
                return
            }

            if responseStatus == .successResponse {
                if updatedTriggers.isEmpty == false {
                    self.markTriggersAsSynced(updatedTriggers)
                    self.markRequestedObjectsAsSynced(
                        triggersToUpdate,
                        using: updatedTriggers,
                        identifier: \Trigger.triggerUUID,
                        marker: { self.markTriggersAsSynced($0) }
                    )

                    self.updateStoredDog(for: dogUUID) { dog in
                        dog.triggerManager.addTriggers(dogTriggers: updatedTriggers)
                        return true
                    }
                }
                else {
                    self.markTriggersAsSynced(triggersToUpdate)
                }
            }

            let remainingTriggers = syncNeededTriggers.filter { tuple in
                guard tuple.0 == dogUUID else { return true }
                return processedTriggerUUIDs.contains(tuple.1.triggerUUID) == false
            }

            self.helperSyncTriggers(syncNeededTriggers: remainingTriggers)
        }
    }
    
    func helperSyncContacts(syncNeededContacts: [(UUID, DogContact)]) {
        guard let first = syncNeededContacts.first else {
            syncNextObject()
            return
        }
        
        let dogUUID = first.0
        let currentContacts = syncNeededContacts.filter { $0.0 == dogUUID }.map { $0.1 }
        
        let contactsToCreate = currentContacts.filter { $0.offlineModeComponents.needsSyncedWithHoundServer && $0.contactId == nil }
        
        guard contactsToCreate.isEmpty else {
            networking.createContacts(dogUUID: dogUUID, contacts: contactsToCreate) { createdContacts, responseStatus, _ in
                guard self.shouldContinueSync(after: responseStatus) else {
                    return
                }

                if responseStatus == .successResponse, createdContacts.isEmpty == false {
                    self.markContactsAsSynced(createdContacts)
                    self.markRequestedObjectsAsSynced(
                        contactsToCreate,
                        using: createdContacts,
                        identifier: \DogContact.contactUUID,
                        marker: { self.markContactsAsSynced($0) }
                    )

                    self.updateStoredDog(for: dogUUID) { dog in
                        dog.contactManager.addContacts(contacts: createdContacts)
                        return true
                    }
                }

                let processedContactUUIDs = Set(contactsToCreate.compactMap { $0.contactUUID })
                let remainingContacts = syncNeededContacts.filter { tuple in
                    guard tuple.0 == dogUUID else { return true }
                    return processedContactUUIDs.contains(tuple.1.contactUUID) == false
                }
                
                self.helperSyncContacts(syncNeededContacts: remainingContacts)
            }
            return
        }
        
        let contactsToUpdate = currentContacts.filter { $0.offlineModeComponents.needsSyncedWithHoundServer && $0.contactId != nil }
        
        guard contactsToUpdate.isEmpty == false else {
            helperSyncContacts(syncNeededContacts: [])
            return
        }
        
        let processedContactUUIDs = Set(contactsToUpdate.compactMap { $0.contactUUID })
        
        networking.updateContacts(dogUUID: dogUUID, contacts: contactsToUpdate) { updatedContacts, responseStatus, _ in
            guard self.shouldContinueSync(after: responseStatus) else {
                return
            }

            if responseStatus == .successResponse {
                if updatedContacts.isEmpty == false {
                    self.markContactsAsSynced(updatedContacts)
                    self.markRequestedObjectsAsSynced(
                        contactsToUpdate,
                        using: updatedContacts,
                        identifier: \DogContact.contactUUID,
                        marker: { self.markContactsAsSynced($0) }
                    )

                    self.updateStoredDog(for: dogUUID) { dog in
                        dog.contactManager.addContacts(contacts: updatedContacts)
                        return true
                    }
                }
                else {
                    self.markContactsAsSynced(contactsToUpdate)
                }
            }

            let remainingContacts = syncNeededContacts.filter { tuple in
                guard tuple.0 == dogUUID else { return true }
                return processedContactUUIDs.contains(tuple.1.contactUUID) == false
            }

            self.helperSyncContacts(syncNeededContacts: remainingContacts)
        }
    }
    
    func helperSyncDogsRemindersLogsTriggers() {
        guard let globalDogManager = dogManagerStore.dogManager else {
            syncNextObject()
            return
        }
        
        let syncNeededDogs = globalDogManager.dogs
            .filter { $0.offlineModeComponents.needsSyncedWithHoundServer }
            .sorted { first, second in
                (first.offlineModeComponents.initialAttemptedSyncDate ?? first.offlineModeComponents.initialCreationDate)
                <= (second.offlineModeComponents.initialAttemptedSyncDate ?? second.offlineModeComponents.initialCreationDate)
            }
        
        guard syncNeededDogs.isEmpty == false else {
            processReminderSyncIfNeeded(using: globalDogManager)
            return
        }
        
        helperSyncDogs(syncNeededDogs: syncNeededDogs)
    }
}

private extension OfflineModeManager {
    func processReminderSyncIfNeeded(using dogManager: DogManager) {
        let syncNeededReminders = dogManager.dogs
            .flatMap { dog in
                dog.reminderManager.dogReminders
                    .filter { $0.offlineModeComponents.needsSyncedWithHoundServer }
                    .map { (dog.dogUUID, $0) }
            }
            .sorted { first, second in
                let firstReminder = first.1
                let secondReminder = second.1
                return (firstReminder.offlineModeComponents.initialAttemptedSyncDate ?? firstReminder.offlineModeComponents.initialCreationDate)
                <= (secondReminder.offlineModeComponents.initialAttemptedSyncDate ?? secondReminder.offlineModeComponents.initialCreationDate)
            }
        
        guard syncNeededReminders.isEmpty == false else {
            processTriggerSyncIfNeeded(using: dogManager)
            return
        }
        
        helperSyncReminders(syncNeededReminders: syncNeededReminders)
    }
    
    func processTriggerSyncIfNeeded(using dogManager: DogManager) {
        let syncNeededTriggers = dogManager.dogs
            .flatMap { dog in
                dog.triggerManager.dogTriggers
                    .filter { $0.offlineModeComponents.needsSyncedWithHoundServer }
                    .map { (dog.dogUUID, $0) }
            }
            .sorted { first, second in
                let firstTrigger = first.1
                let secondTrigger = second.1
                return (firstTrigger.offlineModeComponents.initialAttemptedSyncDate ?? firstTrigger.offlineModeComponents.initialCreationDate)
                <= (secondTrigger.offlineModeComponents.initialAttemptedSyncDate ?? secondTrigger.offlineModeComponents.initialCreationDate)
            }
        
        guard syncNeededTriggers.isEmpty == false else {
            processContactSyncIfNeeded(using: dogManager)
            return
        }
        
        helperSyncTriggers(syncNeededTriggers: syncNeededTriggers)
    }
    
    func processContactSyncIfNeeded(using dogManager: DogManager) {
        let syncNeededContacts = dogManager.dogs
            .flatMap { dog in
                dog.contactManager.dogContacts
                    .filter { $0.offlineModeComponents.needsSyncedWithHoundServer }
                    .map { (dog.dogUUID, $0) }
            }
            .sorted { first, second in
                let firstContact = first.1
                let secondContact = second.1
                return (firstContact.offlineModeComponents.initialAttemptedSyncDate ?? firstContact.offlineModeComponents.initialCreationDate)
                <= (secondContact.offlineModeComponents.initialAttemptedSyncDate ?? secondContact.offlineModeComponents.initialCreationDate)
            }
        
        guard syncNeededContacts.isEmpty == false else {
            processLogSyncIfNeeded(using: dogManager)
            return
        }
        
        helperSyncContacts(syncNeededContacts: syncNeededContacts)
    }
    
    func processLogSyncIfNeeded(using dogManager: DogManager) {
        let syncNeededLogs = dogManager.dogs
            .flatMap { dog in
                dog.logManager.dogLogs
                    .filter { $0.offlineModeComponents.needsSyncedWithHoundServer }
                    .map { (dog.dogUUID, $0) }
            }
            .sorted { first, second in
                let firstLog = first.1
                let secondLog = second.1
                return (firstLog.offlineModeComponents.initialAttemptedSyncDate ?? firstLog.offlineModeComponents.initialCreationDate)
                <= (secondLog.offlineModeComponents.initialAttemptedSyncDate ?? secondLog.offlineModeComponents.initialCreationDate)
            }
        
        guard syncNeededLogs.isEmpty == false else {
            syncNextObject()
            return
        }
        
        helperSyncLogs(syncNeededLogs: syncNeededLogs)
    }
}
