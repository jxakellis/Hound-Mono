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
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            body: body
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
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dogManager: dogManager
        ) { fetchedDogManager, responseStatus, error in
            completion(fetchedDogManager, responseStatus, error)
        }
    }
    
    func deleteDog(dogUUID: UUID, completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void) {
        DogsRequest.delete(
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dogUUID: dogUUID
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
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dogUUID: dogUUID,
            reminderUUIDs: reminderUUIDs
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
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dogUUID: dogUUID,
            logUUIDs: logUUIDs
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
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dogUUID: dogUUID,
            triggerUUIDs: triggerUUIDs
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
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dogUUID: dogUUID,
            contactUUIDs: contactUUIDs
        ) { responseStatus, error in
            completion(responseStatus, error)
        }
    }
    
    func createDog(
        dog: Dog,
        completion: @escaping (Dog?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        DogsRequest.create(
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dog: dog
        ) { createdDog, responseStatus, error in
            completion(createdDog, responseStatus, error)
        }
    }
    
    func updateDog(
        dog: Dog,
        completion: @escaping (Dog?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        DogsRequest.update(
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dog: dog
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
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dogUUID: dogUUID,
            dogReminders: reminders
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
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dogUUID: dogUUID,
            dogReminders: reminders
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
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dogUUID: dogUUID,
            dogLogs: logs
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
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dogUUID: dogUUID,
            dogLogs: logs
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
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dogUUID: dogUUID,
            dogTriggers: triggers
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
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dogUUID: dogUUID,
            dogTriggers: triggers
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
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dogUUID: dogUUID,
            dogContacts: contacts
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
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dogUUID: dogUUID,
            dogContacts: contacts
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
