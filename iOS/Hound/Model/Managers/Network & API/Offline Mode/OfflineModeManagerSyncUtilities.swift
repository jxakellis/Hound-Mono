//
//  OfflineModeManagerSyncUtilities.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/15/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

extension OfflineModeManager {
    func applySyncedDog(_ dog: Dog) {
        guard let globalDogManager = dogManagerStore.dogManager else { return }

        if let existingDog = globalDogManager.findDog(dogUUID: dog.dogUUID) {
            mergeSubManagers(from: existingDog, into: dog)
        }

        globalDogManager.addDog(dog: dog)
        notifyDogManagerUpdate(using: globalDogManager)
    }

    func updateStoredDog(for dogUUID: UUID, update: (Dog) -> Bool) {
        guard let globalDogManager = dogManagerStore.dogManager,
              let dog = globalDogManager.findDog(dogUUID: dogUUID)
        else {
            return
        }

        guard update(dog) else { return }

        notifyDogManagerUpdate(using: globalDogManager)
    }

    func removeDogFromStore(dogUUID: UUID) {
        guard let globalDogManager = dogManagerStore.dogManager else { return }

        guard globalDogManager.removeDog(dogUUID: dogUUID) == true else { return }

        notifyDogManagerUpdate(using: globalDogManager)
    }

    func markDogAsSynced(_ dog: Dog) {
        dog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: nil)
    }

    func markRemindersAsSynced(_ reminders: [Reminder]) {
        markOfflineComponentsAsSynced(for: reminders, keyPath: \Reminder.offlineModeComponents)
    }

    func markLogsAsSynced(_ logs: [Log]) {
        markOfflineComponentsAsSynced(for: logs, keyPath: \Log.offlineModeComponents)
    }

    func markTriggersAsSynced(_ triggers: [Trigger]) {
        markOfflineComponentsAsSynced(for: triggers, keyPath: \Trigger.offlineModeComponents)
    }

    func markContactsAsSynced(_ contacts: [DogContact]) {
        markOfflineComponentsAsSynced(for: contacts, keyPath: \DogContact.offlineModeComponents)
    }
}

private extension OfflineModeManager {
    func markOfflineComponentsAsSynced<T>(
        for objects: [T],
        keyPath: KeyPath<T, OfflineModeComponents>
    ) {
        for object in objects {
            object[keyPath: keyPath].updateInitialAttemptedSyncDate(initialAttemptedSyncDate: nil)
        }
    }
}

extension OfflineModeManager {
    func markRequestedObjectsAsSynced<T>(
        _ requestedObjects: [T],
        using returnedObjects: [T],
        identifier: KeyPath<T, UUID>,
        marker: ([T]) -> Void
    ) {
        guard returnedObjects.isEmpty == false else { return }

        let returnedIdentifiers = Set(returnedObjects.map { $0[keyPath: identifier] })
        let matchingRequestedObjects = requestedObjects.filter { requestedObject in
            returnedIdentifiers.contains(requestedObject[keyPath: identifier])
        }

        guard matchingRequestedObjects.isEmpty == false else { return }

        marker(matchingRequestedObjects)
    }
}
