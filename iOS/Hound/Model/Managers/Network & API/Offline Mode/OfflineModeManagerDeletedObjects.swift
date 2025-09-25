//
//  OfflineModeManagerDeletedObjects.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/15/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

extension OfflineModeManager {
    enum DeletedObjectCategory: Int {
        case dog
        case reminder
        case log
        case trigger
        case contact
        case unknown
    }
    
    func addDeletedObjectToQueue(object: OfflineModeDeletedObject) {
        guard offlineModeDeletedObjects.contains(where: { $0 == object }) == false else { return }
        
        offlineModeDeletedObjects.append(object)
        
        offlineModeDeletedObjects.sort { first, second in
            let firstCategory = deletedObjectCategory(for: first)
            let secondCategory = deletedObjectCategory(for: second)
            
            if firstCategory != secondCategory {
                return firstCategory.rawValue < secondCategory.rawValue
            }
            
            return first.deletedDate <= second.deletedDate
        }
    }
    
    func helperSyncDeletedObject() {
        guard let firstDeletedObject = offlineModeDeletedObjects.first else {
            syncNextObject()
            return
        }
        
        if let deletedDog = firstDeletedObject as? OfflineModeDeletedDog {
            syncDeletedDog(deletedDog)
            return
        }
        
        if let deletedReminder = firstDeletedObject as? OfflineModeDeletedReminder {
            syncDeletedReminders(for: deletedReminder.dogUUID)
            return
        }
        
        if let deletedLog = firstDeletedObject as? OfflineModeDeletedLog {
            syncDeletedLogs(for: deletedLog.dogUUID)
            return
        }
        
        if let deletedTrigger = firstDeletedObject as? OfflineModeDeletedTrigger {
            syncDeletedTriggers(for: deletedTrigger.dogUUID)
            return
        }
        
        if let deletedContact = firstDeletedObject as? OfflineModeDeletedDogContact {
            syncDeletedContacts(for: deletedContact.dogUUID)
            return
        }
        
        HoundLogger.Storage.Offline.operations.warning(
            "Encountered an unknown OfflineModeDeletedObject type: \(type(of: firstDeletedObject)) with properties: \(firstDeletedObject). This object will not be synced with the Hound server"
        )
        offlineModeDeletedObjects.removeFirst()
        syncNextObject()
    }
}

// MARK: - Deleted Object Helpers

private extension OfflineModeManager {
    func deletedObjectCategory(for object: OfflineModeDeletedObject) -> DeletedObjectCategory {
        switch object {
        case is OfflineModeDeletedDog:
            return .dog
        case is OfflineModeDeletedReminder:
            return .reminder
        case is OfflineModeDeletedLog:
            return .log
        case is OfflineModeDeletedTrigger:
            return .trigger
        case is OfflineModeDeletedDogContact:
            return .contact
        default:
            return .unknown
        }
    }
    
    func leadingDeletedObjects<T>(
        matching dogUUID: UUID,
        transform: (OfflineModeDeletedObject) -> T?,
        dogUUIDKeyPath: KeyPath<T, UUID>
    ) -> [T] {
        var results: [T] = []
        for element in offlineModeDeletedObjects {
            guard let typed = transform(element) else { break }
            guard typed[keyPath: dogUUIDKeyPath] == dogUUID else { break }
            results.append(typed)
        }
        return results
    }
    
    func removeDeletedObjects<T>(
        matching dogUUID: UUID,
        identifiers: Set<UUID>,
        transform: (OfflineModeDeletedObject) -> T?,
        dogUUIDKeyPath: KeyPath<T, UUID>,
        identifierKeyPath: KeyPath<T, UUID>
    ) {
        offlineModeDeletedObjects.removeAll { element in
            guard let typed = transform(element) else { return false }
            guard typed[keyPath: dogUUIDKeyPath] == dogUUID else { return false }
            return identifiers.contains(typed[keyPath: identifierKeyPath])
        }
    }
    
    func removeObjectsAssociated(with dogUUID: UUID) {
        offlineModeDeletedObjects.removeAll { element in
            switch element {
            case let dog as OfflineModeDeletedDog:
                return dog.dogUUID == dogUUID
            case let reminder as OfflineModeDeletedReminder:
                return reminder.dogUUID == dogUUID
            case let log as OfflineModeDeletedLog:
                return log.dogUUID == dogUUID
            case let trigger as OfflineModeDeletedTrigger:
                return trigger.dogUUID == dogUUID
            case let contact as OfflineModeDeletedDogContact:
                return contact.dogUUID == dogUUID
            default:
                return false
            }
        }
    }
    
    func syncDeletedDog(_ deletedDog: OfflineModeDeletedDog) {
        HoundLogger.Storage.Offline.operations.debug(
            "\(String(describing: type(of: self))).syncDeletedDog: deleting dog \(deletedDog.dogUUID)"
        )
        networking.deleteDog(dogUUID: deletedDog.dogUUID) { responseStatus, _ in
            guard self.shouldContinueSync(after: responseStatus) else {
                return
            }

            HoundLogger.Storage.Offline.operations.debug(
                "\(String(describing: type(of: self))).syncDeletedDog: deleted dog \(deletedDog.dogUUID)"
            )
            self.removeObjectsAssociated(with: deletedDog.dogUUID)
            self.removeDogFromStore(dogUUID: deletedDog.dogUUID)
            self.syncNextObject()
        }
    }

    func syncDeletedReminders(for dogUUID: UUID) {
        let reminders = leadingDeletedObjects(
            matching: dogUUID,
            transform: { $0 as? OfflineModeDeletedReminder },
            dogUUIDKeyPath: \OfflineModeDeletedReminder.dogUUID
        )
        let reminderUUIDs = reminders.map(\OfflineModeDeletedReminder.reminderUUID)

        HoundLogger.Storage.Offline.operations.debug(
            "\(String(describing: type(of: self))).syncDeletedReminders: deleting \(reminderUUIDs.count) reminders for dog \(dogUUID)"
        )
        networking.deleteReminders(dogUUID: dogUUID, reminderUUIDs: reminderUUIDs) { responseStatus, _ in
            guard self.shouldContinueSync(after: responseStatus) else {
                return
            }

            HoundLogger.Storage.Offline.operations.debug(
                "\(String(describing: type(of: self))).syncDeletedReminders: deleted \(reminderUUIDs.count) reminders for dog \(dogUUID)"
            )
            self.removeDeletedObjects(
                matching: dogUUID,
                identifiers: Set(reminderUUIDs),
                transform: { $0 as? OfflineModeDeletedReminder },
                dogUUIDKeyPath: \OfflineModeDeletedReminder.dogUUID,
                identifierKeyPath: \OfflineModeDeletedReminder.reminderUUID
            )
            
            self.updateStoredDog(for: dogUUID) { dog in
                var didUpdate = false
                for uuid in reminderUUIDs where dog.reminderManager.removeReminder(reminderUUID: uuid) {
                    didUpdate = true
                }
                return didUpdate
            }
            
            self.syncNextObject()
        }
    }
    
    func syncDeletedLogs(for dogUUID: UUID) {
        let logs = leadingDeletedObjects(
            matching: dogUUID,
            transform: { $0 as? OfflineModeDeletedLog },
            dogUUIDKeyPath: \OfflineModeDeletedLog.dogUUID
        )
        let logUUIDs = logs.map(\OfflineModeDeletedLog.logUUID)

        HoundLogger.Storage.Offline.operations.debug(
            "\(String(describing: type(of: self))).syncDeletedLogs: deleting \(logUUIDs.count) logs for dog \(dogUUID)"
        )
        networking.deleteLogs(dogUUID: dogUUID, logUUIDs: logUUIDs) { responseStatus, _ in
            guard self.shouldContinueSync(after: responseStatus) else {
                return
            }

            HoundLogger.Storage.Offline.operations.debug(
                "\(String(describing: type(of: self))).syncDeletedLogs: deleted \(logUUIDs.count) logs for dog \(dogUUID)"
            )
            self.removeDeletedObjects(
                matching: dogUUID,
                identifiers: Set(logUUIDs),
                transform: { $0 as? OfflineModeDeletedLog },
                dogUUIDKeyPath: \OfflineModeDeletedLog.dogUUID,
                identifierKeyPath: \OfflineModeDeletedLog.logUUID
            )
            
            self.updateStoredDog(for: dogUUID) { dog in
                var didUpdate = false
                for uuid in logUUIDs where dog.logManager.removeLog(logUUID: uuid) {
                    didUpdate = true
                }
                return didUpdate
            }
            
            self.syncNextObject()
        }
    }
    
    func syncDeletedTriggers(for dogUUID: UUID) {
        let triggers = leadingDeletedObjects(
            matching: dogUUID,
            transform: { $0 as? OfflineModeDeletedTrigger },
            dogUUIDKeyPath: \OfflineModeDeletedTrigger.dogUUID
        )
        let triggerUUIDs = triggers.map(\OfflineModeDeletedTrigger.triggerUUID)

        HoundLogger.Storage.Offline.operations.debug(
            "\(String(describing: type(of: self))).syncDeletedTriggers: deleting \(triggerUUIDs.count) triggers for dog \(dogUUID)"
        )
        networking.deleteTriggers(dogUUID: dogUUID, triggerUUIDs: triggerUUIDs) { responseStatus, _ in
            guard self.shouldContinueSync(after: responseStatus) else {
                return
            }

            HoundLogger.Storage.Offline.operations.debug(
                "\(String(describing: type(of: self))).syncDeletedTriggers: deleted \(triggerUUIDs.count) triggers for dog \(dogUUID)"
            )
            self.removeDeletedObjects(
                matching: dogUUID,
                identifiers: Set(triggerUUIDs),
                transform: { $0 as? OfflineModeDeletedTrigger },
                dogUUIDKeyPath: \OfflineModeDeletedTrigger.dogUUID,
                identifierKeyPath: \OfflineModeDeletedTrigger.triggerUUID
            )
            
            self.updateStoredDog(for: dogUUID) { dog in
                var didUpdate = false
                for uuid in triggerUUIDs where dog.triggerManager.removeTrigger(triggerUUID: uuid) {
                    didUpdate = true
                }
                return didUpdate
            }
            
            self.syncNextObject()
        }
    }
    
    func syncDeletedContacts(for dogUUID: UUID) {
        let contacts = leadingDeletedObjects(
            matching: dogUUID,
            transform: { $0 as? OfflineModeDeletedDogContact },
            dogUUIDKeyPath: \OfflineModeDeletedDogContact.dogUUID
        )
        let contactUUIDs = contacts.map(\OfflineModeDeletedDogContact.contactUUID)

        HoundLogger.Storage.Offline.operations.debug(
            "\(String(describing: type(of: self))).syncDeletedContacts: deleting \(contactUUIDs.count) contacts for dog \(dogUUID)"
        )
        networking.deleteContacts(dogUUID: dogUUID, contactUUIDs: contactUUIDs) { responseStatus, _ in
            guard self.shouldContinueSync(after: responseStatus) else {
                return
            }

            HoundLogger.Storage.Offline.operations.debug(
                "\(String(describing: type(of: self))).syncDeletedContacts: deleted \(contactUUIDs.count) contacts for dog \(dogUUID)"
            )
            self.removeDeletedObjects(
                matching: dogUUID,
                identifiers: Set(contactUUIDs),
                transform: { $0 as? OfflineModeDeletedDogContact },
                dogUUIDKeyPath: \OfflineModeDeletedDogContact.dogUUID,
                identifierKeyPath: \OfflineModeDeletedDogContact.contactUUID
            )
            
            self.updateStoredDog(for: dogUUID) { dog in
                var didUpdate = false
                for uuid in contactUUIDs where dog.contactManager.removeContact(contactUUID: uuid) {
                    didUpdate = true
                }
                return didUpdate
            }
            
            self.syncNextObject()
        }
    }
}
