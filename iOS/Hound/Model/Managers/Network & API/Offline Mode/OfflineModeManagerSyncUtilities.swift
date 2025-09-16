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
              let dog = globalDogManager.findDog(dogUUID: dogUUID) else {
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
}
