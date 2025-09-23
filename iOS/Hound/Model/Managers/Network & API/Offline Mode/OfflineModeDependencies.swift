//
//  OfflineModeDependencies.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/15/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

// MARK: - Manager Dependencies

struct OfflineModeManagerDependencies {
    let networking: OfflineModeNetworking
    let appStateQueue: OfflineModeAppStateQueueHandling
    let connectivityQueue: OfflineModeConnectivityQueueHandling
    let bannerQueue: OfflineModeBannerQueueing
    let mainQueue: OfflineModeMainQueueScheduling
    let dogManagerStore: OfflineModeDogManagerStoring
    let queueManager: OfflineModeQueueHandling
    let connectivityStatusProvider: OfflineModeConnectivityStatusProviding
}

extension OfflineModeManagerDependencies {
    static let live = OfflineModeManagerDependencies(
        networking: OfflineModeNetworkingLive(),
        appStateQueue: AppStateQueueManager.shared,
        connectivityQueue: ConnectivityQueueManager.shared,
        bannerQueue: PresentationManager.shared,
        mainQueue: OfflineModeMainQueueScheduler(),
        dogManagerStore: OfflineModeDogManagerStore(),
        queueManager: OfflineModeQueueManager(),
        connectivityStatusProvider: ConnectivityManager.shared
    )
}

// MARK: - Networking

protocol OfflineModeNetworking {
    func getUser(completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void)
    func updateUser(body: JSONRequestBody, completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void)
    func getFamily(completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void)
    func getDogManager(
        dogManager: DogManager,
        completion: @escaping (DogManager?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    )
    func deleteDog(dogUUID: UUID, completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void)
    func deleteReminders(
        dogUUID: UUID,
        reminderUUIDs: [UUID],
        completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    )
    func deleteLogs(
        dogUUID: UUID,
        logUUIDs: [UUID],
        completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    )
    func deleteTriggers(
        dogUUID: UUID,
        triggerUUIDs: [UUID],
        completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    )
    func deleteContacts(
        dogUUID: UUID,
        contactUUIDs: [UUID],
        completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    )
    func createDog(
        dog: Dog,
        completion: @escaping (Dog?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    )
    func updateDog(
        dog: Dog,
        completion: @escaping (Dog?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    )
    func createReminders(
        dogUUID: UUID,
        reminders: [Reminder],
        completion: @escaping ([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void
    )
    func updateReminders(
        dogUUID: UUID,
        reminders: [Reminder],
        completion: @escaping ([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void
    )
    func createLogs(
        dogUUID: UUID,
        logs: [Log],
        completion: @escaping ([Log], RequestUtils.ResponseStatusType, HoundError?) -> Void
    )
    func updateLogs(
        dogUUID: UUID,
        logs: [Log],
        completion: @escaping ([Log], RequestUtils.ResponseStatusType, HoundError?) -> Void
    )
    func createTriggers(
        dogUUID: UUID,
        triggers: [Trigger],
        completion: @escaping ([Trigger], RequestUtils.ResponseStatusType, HoundError?) -> Void
    )
    func updateTriggers(
        dogUUID: UUID,
        triggers: [Trigger],
        completion: @escaping ([Trigger], RequestUtils.ResponseStatusType, HoundError?) -> Void
    )
    func createContacts(
        dogUUID: UUID,
        contacts: [DogContact],
        completion: @escaping ([DogContact], RequestUtils.ResponseStatusType, HoundError?) -> Void
    )
    func updateContacts(
        dogUUID: UUID,
        contacts: [DogContact],
        completion: @escaping ([DogContact], RequestUtils.ResponseStatusType, HoundError?) -> Void
    )
}

struct OfflineModeNetworkingLive: OfflineModeNetworking {
    func getUser(completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void) {
        UserRequest.get(
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { responseStatus, error in
            completion(responseStatus, error)
        }
    }
    
    func updateUser(body: JSONRequestBody, completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void) {
        UserRequest.update(
            body: body,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { responseStatus, error in
            completion(responseStatus, error)
        }
    }
    
    func getFamily(completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void) {
        FamilyRequest.get(
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { responseStatus, error in
            completion(responseStatus, error)
        }
    }
    
    func getDogManager(
        dogManager: DogManager,
        completion: @escaping (DogManager?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        DogsRequest.get(
            dogManager: dogManager,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { fetchedDogManager, responseStatus, error in
            completion(fetchedDogManager, responseStatus, error)
        }
    }

    func deleteDog(dogUUID: UUID, completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void) {
        DogsRequest.delete(
            dogUUID: dogUUID,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { responseStatus, error in
            completion(responseStatus, error)
        }
    }
    
    func deleteReminders(
        dogUUID: UUID,
        reminderUUIDs: [UUID],
        completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        RemindersRequest.delete(
            dogUUID: dogUUID,
            reminderUUIDs: reminderUUIDs,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { responseStatus, error in
            completion(responseStatus, error)
        }
    }
    
    func deleteLogs(
        dogUUID: UUID,
        logUUIDs: [UUID],
        completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        LogsRequest.delete(
            dogUUID: dogUUID,
            logUUIDs: logUUIDs,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { responseStatus, error in
            completion(responseStatus, error)
        }
    }
    
    func deleteTriggers(
        dogUUID: UUID,
        triggerUUIDs: [UUID],
        completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        TriggersRequest.delete(
            dogUUID: dogUUID,
            triggerUUIDs: triggerUUIDs,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { responseStatus, error in
            completion(responseStatus, error)
        }
    }
    
    func deleteContacts(
        dogUUID: UUID,
        contactUUIDs: [UUID],
        completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        DogContactRequest.delete(
            dogUUID: dogUUID,
            contactUUIDs: contactUUIDs,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { responseStatus, error in
            completion(responseStatus, error)
        }
    }
    
    func createDog(
        dog: Dog,
        completion: @escaping (Dog?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        DogsRequest.create(
            dog: dog,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { createdDog, responseStatus, error in
            completion(createdDog, responseStatus, error)
        }
    }
    
    func updateDog(
        dog: Dog,
        completion: @escaping (Dog?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        DogsRequest.update(
            dog: dog,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { updatedDog, responseStatus, error in
            completion(updatedDog, responseStatus, error)
        }
    }
    
    func createReminders(
        dogUUID: UUID,
        reminders: [Reminder],
        completion: @escaping ([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        RemindersRequest.create(
            dogUUID: dogUUID,
            dogReminders: reminders,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { createdReminders, responseStatus, error in
            completion(createdReminders, responseStatus, error)
        }
    }
    
    func updateReminders(
        dogUUID: UUID,
        reminders: [Reminder],
        completion: @escaping ([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        RemindersRequest.update(
            dogUUID: dogUUID,
            dogReminders: reminders,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { updatedReminders, responseStatus, error in
            completion(updatedReminders, responseStatus, error)
        }
    }
    
    func createLogs(
        dogUUID: UUID,
        logs: [Log],
        completion: @escaping ([Log], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        LogsRequest.create(
            dogUUID: dogUUID,
            dogLogs: logs,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { createdLogs, responseStatus, error in
            completion(createdLogs, responseStatus, error)
        }
    }
    
    func updateLogs(
        dogUUID: UUID,
        logs: [Log],
        completion: @escaping ([Log], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        LogsRequest.update(
            dogUUID: dogUUID,
            dogLogs: logs,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { updatedLogs, responseStatus, error in
            completion(updatedLogs, responseStatus, error)
        }
    }
    
    func createTriggers(
        dogUUID: UUID,
        triggers: [Trigger],
        completion: @escaping ([Trigger], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        TriggersRequest.create(
            dogUUID: dogUUID,
            dogTriggers: triggers,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { createdTriggers, responseStatus, error in
            completion(createdTriggers, responseStatus, error)
        }
    }
    
    func updateTriggers(
        dogUUID: UUID,
        triggers: [Trigger],
        completion: @escaping ([Trigger], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        TriggersRequest.update(
            dogUUID: dogUUID,
            dogTriggers: triggers,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { updatedTriggers, responseStatus, error in
            completion(updatedTriggers, responseStatus, error)
        }
    }
    
    func createContacts(
        dogUUID: UUID,
        contacts: [DogContact],
        completion: @escaping ([DogContact], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        DogContactRequest.create(
            dogUUID: dogUUID,
            dogContacts: contacts,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { createdContacts, responseStatus, error in
            completion(createdContacts, responseStatus, error)
        }
    }
    
    func updateContacts(
        dogUUID: UUID,
        contacts: [DogContact],
        completion: @escaping ([DogContact], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        DogContactRequest.update(
            dogUUID: dogUUID,
            dogContacts: contacts,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { updatedContacts, responseStatus, error in
            completion(updatedContacts, responseStatus, error)
        }
    }
}

// MARK: - App State

protocol OfflineModeAppStateQueueHandling {
    func enqueue(
        behavior: AppReadyBehavior,
        _ task: @escaping () -> Void
    )
}

extension AppStateQueueManager: OfflineModeAppStateQueueHandling {}

// MARK: - Connectivity

protocol OfflineModeConnectivityQueueHandling {
    func enqueue(
        connectivityBehavior: ConnectivityQueueBehavior,
        timeout: TimeInterval?,
        _ task: @escaping () -> Void
    )
}

extension ConnectivityQueueManager: OfflineModeConnectivityQueueHandling {}

// MARK: - Queue Handling

protocol OfflineModeQueueHandling: AnyObject {
    func enqueue(
        behavior: OfflineModeManager.OfflineModeCheckBehavior,
        completion: @escaping OfflineModeManager.OfflineModeCheckCompletion
    )
    func fulfill(with event: OfflineModeManager.OfflineModeCheckEvent)
}

// MARK: - Connectivity Status

protocol OfflineModeConnectivityStatusProviding: AnyObject {
    var connectivityStatus: ConnectivityStatus { get }
}

extension ConnectivityManager: OfflineModeConnectivityStatusProviding {}

// MARK: - Banner Queue

protocol OfflineModeBannerQueueing {
    func enqueueOfflineModeBanner(title: String, subtitle: String?)
}

extension PresentationManager: OfflineModeBannerQueueing {
    func enqueueOfflineModeBanner(title: String, subtitle: String?) {
        PresentationManager.enqueueBanner(title: title, subtitle: subtitle, style: .info)
    }
}

// MARK: - Main Queue

protocol OfflineModeMainQueueScheduling {
    var isMainThread: Bool { get }
    func async(_ block: @escaping () -> Void)
    func async(after delay: TimeInterval, _ block: @escaping () -> Void)
}

struct OfflineModeMainQueueScheduler: OfflineModeMainQueueScheduling {
    var isMainThread: Bool { Thread.isMainThread }
    
    func async(_ block: @escaping () -> Void) {
        DispatchQueue.main.async(execute: block)
    }
    
    func async(after delay: TimeInterval, _ block: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: block)
    }
}

// MARK: - Dog Manager Store

protocol OfflineModeDogManagerStoring {
    var dogManager: DogManager? { get set }
}

struct OfflineModeDogManagerStore: OfflineModeDogManagerStoring {
    var dogManager: DogManager? {
        get { LocalConfiguration.globalDogManager }
        set { LocalConfiguration.globalDogManager = newValue }
    }
}
