//
//  OfflineModeManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/8/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import UIKit

// MARK: - Dependencies

protocol OfflineModeNetworking {
    func getUser(completion: @escaping (ResponseStatusType, HoundError?) -> Void)
    func updateUser(body: JSONRequestBody, completion: @escaping (ResponseStatusType, HoundError?) -> Void)
    func getFamily(completion: @escaping (ResponseStatusType, HoundError?) -> Void)
    func getDogManager(
        dogManager: DogManager,
        completion: @escaping (DogManager?, ResponseStatusType, HoundError?) -> Void
    )
    func deleteDog(dogUUID: UUID, completion: @escaping (ResponseStatusType, HoundError?) -> Void)
    func deleteReminders(
        dogUUID: UUID,
        reminderUUIDs: [UUID],
        completion: @escaping (ResponseStatusType, HoundError?) -> Void
    )
    func deleteLogs(
        dogUUID: UUID,
        logUUIDs: [UUID],
        completion: @escaping (ResponseStatusType, HoundError?) -> Void
    )
    func deleteTriggers(
        dogUUID: UUID,
        triggerUUIDs: [UUID],
        completion: @escaping (ResponseStatusType, HoundError?) -> Void
    )
    func deleteContacts(
        dogUUID: UUID,
        contactUUIDs: [UUID],
        completion: @escaping (ResponseStatusType, HoundError?) -> Void
    )
    func createDog(
        dog: Dog,
        completion: @escaping (Dog?, ResponseStatusType, HoundError?) -> Void
    )
    func updateDog(
        dog: Dog,
        completion: @escaping (Dog?, ResponseStatusType, HoundError?) -> Void
    )
    func createReminders(
        dogUUID: UUID,
        reminders: [Reminder],
        completion: @escaping ([Reminder], ResponseStatusType, HoundError?) -> Void
    )
    func updateReminders(
        dogUUID: UUID,
        reminders: [Reminder],
        completion: @escaping ([Reminder], ResponseStatusType, HoundError?) -> Void
    )
    func createLogs(
        dogUUID: UUID,
        logs: [Log],
        completion: @escaping ([Log], ResponseStatusType, HoundError?) -> Void
    )
    func updateLogs(
        dogUUID: UUID,
        logs: [Log],
        completion: @escaping ([Log], ResponseStatusType, HoundError?) -> Void
    )
    func createTriggers(
        dogUUID: UUID,
        triggers: [Trigger],
        completion: @escaping ([Trigger], ResponseStatusType, HoundError?) -> Void
    )
    func updateTriggers(
        dogUUID: UUID,
        triggers: [Trigger],
        completion: @escaping ([Trigger], ResponseStatusType, HoundError?) -> Void
    )
    func createContacts(
        dogUUID: UUID,
        contacts: [DogContact],
        completion: @escaping ([DogContact], ResponseStatusType, HoundError?) -> Void
    )
    func updateContacts(
        dogUUID: UUID,
        contacts: [DogContact],
        completion: @escaping ([DogContact], ResponseStatusType, HoundError?) -> Void
    )
}

struct OfflineModeNetworkingLive: OfflineModeNetworking {
    func getUser(completion: @escaping (ResponseStatusType, HoundError?) -> Void) {
        UserRequest.get(
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { responseStatus, error in
            completion(responseStatus, error)
        }
    }

    func updateUser(body: JSONRequestBody, completion: @escaping (ResponseStatusType, HoundError?) -> Void) {
        UserRequest.update(
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            body: body
        ) { responseStatus, error in
            completion(responseStatus, error)
        }
    }

    func getFamily(completion: @escaping (ResponseStatusType, HoundError?) -> Void) {
        FamilyRequest.get(
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager
        ) { responseStatus, error in
            completion(responseStatus, error)
        }
    }

    func getDogManager(
        dogManager: DogManager,
        completion: @escaping (DogManager?, ResponseStatusType, HoundError?) -> Void
    ) {
        DogsRequest.get(
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .offlineModeManager,
            dogManager: dogManager
        ) { fetchedDogManager, responseStatus, error in
            completion(fetchedDogManager, responseStatus, error)
        }
    }

    func deleteDog(dogUUID: UUID, completion: @escaping (ResponseStatusType, HoundError?) -> Void) {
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
        completion: @escaping (ResponseStatusType, HoundError?) -> Void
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
        completion: @escaping (ResponseStatusType, HoundError?) -> Void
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
        completion: @escaping (ResponseStatusType, HoundError?) -> Void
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
        completion: @escaping (ResponseStatusType, HoundError?) -> Void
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
        completion: @escaping (Dog?, ResponseStatusType, HoundError?) -> Void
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
        completion: @escaping (Dog?, ResponseStatusType, HoundError?) -> Void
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
        completion: @escaping ([Reminder], ResponseStatusType, HoundError?) -> Void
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
        completion: @escaping ([Reminder], ResponseStatusType, HoundError?) -> Void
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
        completion: @escaping ([Log], ResponseStatusType, HoundError?) -> Void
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
        completion: @escaping ([Log], ResponseStatusType, HoundError?) -> Void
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
        completion: @escaping ([Trigger], ResponseStatusType, HoundError?) -> Void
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
        completion: @escaping ([Trigger], ResponseStatusType, HoundError?) -> Void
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
        completion: @escaping ([DogContact], ResponseStatusType, HoundError?) -> Void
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
        completion: @escaping ([DogContact], ResponseStatusType, HoundError?) -> Void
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

protocol OfflineModeAppReadyHandling {
    func performWhenReady(requireActive: Bool, _ task: @escaping () -> Void)
}

extension AppReadyManager: OfflineModeAppReadyHandling {}

protocol OfflineModeBannerQueueing {
    func enqueueOfflineModeBanner(title: String, subtitle: String?)
}

extension PresentationManager: OfflineModeBannerQueueing {
    func enqueueOfflineModeBanner(title: String, subtitle: String?) {
        PresentationManager.enqueueBanner(title: title, subtitle: subtitle, style: .info)
    }
}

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

protocol OfflineModeManagerDelegate: AnyObject {
    func didUpdateDogManager(sender: Sender, dogManager: DogManager)
}

final class OfflineModeManager: NSObject, NSCoding, UserDefaultPersistable, HoundManagerProtocol {
    enum Default {
        static let delayBeforeAttemptingToSyncAgain: TimeInterval = 15.0
    }

    // MARK: - HoundManagerProtocol

    func initialize() {
        startMonitoring()
    }

    static var shared: OfflineModeManager = .init()

    private let networking: OfflineModeNetworking
    private let appReadyHandler: OfflineModeAppReadyHandling
    private let bannerQueue: OfflineModeBannerQueueing
    private let mainQueue: OfflineModeMainQueueScheduling
    private let delayBeforeAttemptingToSyncAgain: TimeInterval

    // MARK: - UserDefaultPersistable

    static func persist() {
        do {
            let dataShared = try NSKeyedArchiver.archivedData(withRootObject: shared, requiringSecureCoding: false)
            UserDefaults.standard.set(dataShared, forKey: Constant.Key.offlineModeManagerShared.rawValue)
        }
        catch {
            HoundLogger.general.error("OfflineModeManager.persist: Failed to persist shared with NSKeyedArchiver: \(error)")
        }
    }

    static func retrieve() {
        guard let dataShared: Data = UserDefaults.standard.data(forKey: Constant.Key.offlineModeManagerShared.rawValue) else {
            HoundLogger.general.error("OfflineModeManager.retrieve: No data found for shared in UserDefaults")
            return
        }

        if let shared = try? NSKeyedUnarchiver.unarchivedObject(ofClass: OfflineModeManager.self, from: dataShared) {
            OfflineModeManager.shared = shared
        }
        else {
            do {
                let unarchiver = try NSKeyedUnarchiver(forReadingFrom: dataShared)
                unarchiver.requiresSecureCoding = false
                if let shared = unarchiver.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? OfflineModeManager {
                    OfflineModeManager.shared = shared
                }
                else {
                    HoundLogger.general.error("OfflineModeManager.retrieve: Failed to unarchive shared")
                }
                unarchiver.finishDecoding()
            }
            catch {
                HoundLogger.general.error("OfflineModeManager.retrieve: Failed to unarchive shared: \(error)")
            }
        }
    }

    static func reset() {
        HoundLogger.general.debug("OfflineModeManager.reset: Resetting")
        OfflineModeManager.shared = OfflineModeManager()
        UserDefaults.standard.removeObject(forKey: Constant.Key.offlineModeManagerShared.rawValue)
    }

    // MARK: - NSCoding
    
    required convenience init?(coder aDecoder: NSCoder) {
        self.init()
        shouldUpdateUser = aDecoder.decodeOptionalBool(forKey: Constant.Key.offlineModeManagerShouldUpdateUser.rawValue) ?? shouldUpdateUser
        shouldGetUser = aDecoder.decodeOptionalBool(forKey: Constant.Key.offlineModeManagerShouldGetUser.rawValue) ?? shouldGetUser
        shouldGetFamily = aDecoder.decodeOptionalBool(forKey: Constant.Key.offlineModeManagerShouldGetFamily.rawValue) ?? shouldGetFamily
        shouldGetDogManager = aDecoder.decodeOptionalBool(forKey: Constant.Key.offlineModeManagerShouldGetDogManager.rawValue) ?? shouldGetDogManager
        offlineModeDeletedObjects = aDecoder.decodeOptionalArray(of: OfflineModeDeletedObject.self, forKey: Constant.Key.offlineModeManagerOfflineModeDeletedObjects.rawValue) ?? offlineModeDeletedObjects
        // isSyncInProgress is false when the object is created; changed when startMonitoring is invoked
        // hasDisplayedOfflineModeBanner is false when the object is created; changed when we enter offline mode
    }
    
    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.
        
        aCoder.encodeRigid(shouldUpdateUser, forKey: Constant.Key.offlineModeManagerShouldUpdateUser.rawValue)
        aCoder.encodeRigid(shouldGetUser, forKey: Constant.Key.offlineModeManagerShouldGetUser.rawValue)
        aCoder.encodeRigid(shouldGetFamily, forKey: Constant.Key.offlineModeManagerShouldGetFamily.rawValue)
        aCoder.encodeRigid(shouldGetDogManager, forKey: Constant.Key.offlineModeManagerShouldGetDogManager.rawValue)
        aCoder.encodeRigid(offlineModeDeletedObjects, forKey: Constant.Key.offlineModeManagerOfflineModeDeletedObjects.rawValue)
        // isSyncInProgress is false when the object is created; changed when startMonitoring is invoked
    }
    
    // MARK: - Properties

    // MARK: Sync-able Variables
    
    /// If true, a updateUser request got no response. The user's local data is updated and needs to be synced with the server. This is set to true if a update request for a user request receives no response from the Hound server
    private(set) var shouldUpdateUser: Bool = false
    /// If true, a getUser request got no response. The user's data is outdated and needs to be fetched from the server. This is set to true if a get request for a user request receives no response from the Hound server
    private var shouldGetUser: Bool = false
    /// If true, a getFamily request got no response. The user's family data is outdated and needs to be fetched from the server. This is set to true if a get request for a family request receives no response from the Hound server
    private var shouldGetFamily: Bool = false
    /// If true, the first invocation of sync from startMonitoring requires that the dogManager be synced. This is set to true if a get request for a dog manager, dog, reminder, or log request receives no response from the Hound server
    private var shouldGetDogManager: Bool = false
    /// Dogs, reminders, or logs that were deleted in offline mode and need their deletion synced with the Hound server
    private var offlineModeDeletedObjects: [OfflineModeDeletedObject] = []
    
    // MARK: Syncing Variables
    
    /// True if the process of either determining if a sync is needed or actual syncing is in progress. False if there is no active syncing.
    private(set) var isSyncInProgress: Bool = false {
        didSet {
            // When isSyncInProgress gets turned off, meaning the syncing has completed, then reset hasDisplayedOfflineModeBanner so that if offline mode is entered again, the banner will display again
            if oldValue == true, isSyncInProgress == false, isSyncNeeded == false {
                hasDisplayedOfflineModeBanner = false
            }
        }
    }
    
    /// When Hound first enters offline mode, display a banner that it has done so.
    private(set) var hasDisplayedOfflineModeBanner: Bool = false
    /// Sends updates when OfflineModeManager syncs any dog, reminder, or log objects
    weak var delegate: OfflineModeManagerDelegate!

    // MARK: - Main

    init(
        networking: OfflineModeNetworking,
        appReadyHandler: OfflineModeAppReadyHandling,
        bannerQueue: OfflineModeBannerQueueing,
        mainQueue: OfflineModeMainQueueScheduling,
        delayBeforeAttemptingToSyncAgain: TimeInterval = OfflineModeManager.Default.delayBeforeAttemptingToSyncAgain
    ) {
        self.networking = networking
        self.appReadyHandler = appReadyHandler
        self.bannerQueue = bannerQueue
        self.mainQueue = mainQueue
        self.delayBeforeAttemptingToSyncAgain = delayBeforeAttemptingToSyncAgain
        super.init()
    }

    override convenience init() {
        self.init(
            networking: OfflineModeNetworkingLive(),
            appReadyHandler: AppReadyManager.shared,
            bannerQueue: PresentationManager.shared,
            mainQueue: OfflineModeMainQueueScheduler()
        )
    }
    
    // MARK: - Computed Properties
    
    /// Returns true upon finding the first dog, reminder, or log which has needsSyncedWithHoundServer set to true. Returns false if no dog, reminder, or log needs synced.
    private var isDogManagerSyncNeeded: Bool {
        for dog in LocalConfiguration.globalDogManager?.dogs ?? [] {
            if dog.offlineModeComponents.needsSyncedWithHoundServer == true {
                return true
            }
            
            for reminder in dog.reminderManager.dogReminders where reminder.offlineModeComponents.needsSyncedWithHoundServer == true {
                return true
            }
            
            for trigger in dog.triggerManager.dogTriggers where trigger.offlineModeComponents.needsSyncedWithHoundServer == true {
                return true
            }

            for contact in dog.contactManager.dogContacts where contact.offlineModeComponents.needsSyncedWithHoundServer == true {
                return true
            }

            for log in dog.logManager.dogLogs where log.offlineModeComponents.needsSyncedWithHoundServer == true {
                return true
            }
        }
        
        return false
    }
    
    /// Returns true if any of the following need synced: getUser, getFamily, getDogManager, deletedObjects, dogManager. Returns false if nothing needs synced.
    private var isSyncNeeded: Bool {
        if shouldUpdateUser == true {
            return true
        }
        if shouldGetUser == true {
            return true
        }
        if shouldGetFamily == true {
            return true
        }
        if shouldGetDogManager == true {
            return true
        }
        if offlineModeDeletedObjects.isEmpty == false {
            return true
        }
        if isDogManagerSyncNeeded == true {
            return true
        }
        
        return false
    }
    
    // MARK: - Functions
    
    // MARK: Sync Queue Management
    
    enum OfflineModeGetNoResponseTypes {
        case userRequestUpdate
        case userRequestGet
        case familyRequestGet
        case dogManagerGet
    }
    
    /// Invoke this function with the corresponding OfflineModeGetNoResponseTypes if a get user, family, dog manager, dog, reminder, or log request received no response from the server.
    func didGetNoResponse(type: OfflineModeGetNoResponseTypes) {
        switch type {
        case .userRequestUpdate:
            shouldUpdateUser = true
        case .userRequestGet:
            shouldGetUser = true
        case .familyRequestGet:
            shouldGetFamily = true
        case .dogManagerGet:
            shouldGetDogManager = true
        }
    }
    
    /// Invoke this function if a dog, reminder, log, or trigger was attempted to be deleted, however it failed due to no response from the Hound server
    func addDeletedObjectToQueue(object: OfflineModeDeletedObject) {
        // Ensure that the queue doesn't already have the deleted object waiting in it.
        guard offlineModeDeletedObjects.contains(where: { o in
            o == object
        }) == false else { return }
        
        offlineModeDeletedObjects.append(object)
        
        offlineModeDeletedObjects.sort { objectOne, objectTwo in
            // If both objects are the same type, compare by deletedDate
            if type(of: objectOne) == type(of: objectTwo) {
                return objectOne.deletedDate <= objectTwo.deletedDate
            }
            
            // OfflineModeDeletedDog always comes first
            if objectOne is OfflineModeDeletedDog { return true }
            if objectTwo is OfflineModeDeletedDog { return false }
            
            // OfflineModeDeletedReminder comes next
            if objectOne is OfflineModeDeletedReminder { return true }
            if objectTwo is OfflineModeDeletedReminder { return false }
            
            // OfflineModeDeletedLog comes next
            if objectOne is OfflineModeDeletedLog { return true }
            if objectTwo is OfflineModeDeletedLog { return false }
            
            // OfflineModeDeletedTrigger comes next
            if objectOne is OfflineModeDeletedTrigger { return true }
            if objectTwo is OfflineModeDeletedTrigger { return false }

            // OfflineModeDeletedDogContact comes next
            if objectOne is OfflineModeDeletedDogContact { return true }
            if objectTwo is OfflineModeDeletedDogContact { return false }

            // Remaining case
            return true
        }
    }
    
    // MARK: Monitoring and Syncing
    
    /// Invoke this function when there is an indication of lost connectivity to either the internet as a whole or the Hound server. OfflineModeManager will attempt to start syncing its data with the Hound server once connection is re-established.
    func startMonitoring() {
        if mainQueue.isMainThread == false {
            mainQueue.async { [weak self] in
                self?.startMonitoring()
            }
            return
        }

        // Avoid invoking the code below unless a sync is not in progress
        guard isSyncInProgress == false else {
            return
        }
        
        // Perform the isSyncNeeded check second as it is slightly resource intensive. If we can avert it by checking isSyncInProgress first, then that is good.
        guard isSyncNeeded == true else { return }

        if hasDisplayedOfflineModeBanner == false {
            hasDisplayedOfflineModeBanner = true
            bannerQueue.enqueueOfflineModeBanner(title: Constant.Visual.BannerText.infoEnteredOfflineModeTitle, subtitle: Constant.Visual.BannerText.infoEnteredOfflineModeSubtitle)
        }

        appReadyHandler.performWhenReady(requireActive: true) {
            // async call & isSyncInProgress could hve changed value
            guard self.isSyncInProgress == false else {
                return
            }
            self.isSyncInProgress = true
            self.syncNextObject()
        }
    }

    /// Invoke if an OfflineModeManager request to the Hound server from syncNextObject() received no response. This invoke a delay before the client will restart the syncing process.
    private func noResponseForSync() {
        // Stop all syncing and wait for a delay until we try again to sync. This should begin again from startMonitoring so it goes through the same network checks to see if the user still has connection.
        mainQueue.async(after: delayBeforeAttemptingToSyncAgain) { [weak self] in
            guard let self else { return }
            self.isSyncInProgress = false
            self.startMonitoring()
        }
    }

    /// Helper function for sync. Attempts to sync getUser. Invokes sync or noResponseForSync depending upon its result when it completes.
    private func helperSyncGetUser() {
        networking.getUser { responseStatus, _ in
            guard responseStatus != .noResponse else {
                self.noResponseForSync()
                return
            }
            // If we got a response for this request, set this flag to false as we no longer need to perform the request. If the request failed, then we ignore it as it will most likely fail again.
            self.shouldGetUser = false
            
            // Continue to sync more upon successful completion
            self.syncNextObject()
        }
    }

    /// Helper function for sync. Attempts to sync updateUser. Invokes sync or noResponseForSync depending upon its result when it completes.
    private func helperSyncUpdateUser() {
        networking.updateUser(body: UserConfiguration.createBody(addingOntoBody: [:])) { responseStatus, _ in
            guard responseStatus != .noResponse else {
                self.noResponseForSync()
                return
            }
            // If we got a response for this request, set this flag to false as we no longer need to perform the request. If the request failed, then we ignore it as it will most likely fail again.
            self.shouldUpdateUser = false

            // Continue to sync more upon successful completion
            self.syncNextObject()
        }
    }

    /// Helper function for sync. Attempts to sync getFamily. Invokes sync or noResponseForSync depending upon its result when it completes.
    private func helperSyncGetFamily() {
        networking.getFamily { responseStatus, _ in
            guard responseStatus != .noResponse else {
                self.noResponseForSync()
                return
            }
            // If we got a response for this request, set this flag to false as we no longer need to perform the request. If the request failed, then we ignore it as it will most likely fail again.
            self.shouldGetFamily = false

            // Continue to sync more upon successful completion
            self.syncNextObject()
        }
    }
    
    /// Helper function for sync. Attempts to sync getDogManager. Invokes sync or noResponseForSync depending upon its result when it completes.
    private func helperSyncGetDogManager() {
        guard let globalDogManager = LocalConfiguration.globalDogManager else {
            // Unable to retrieve a dogManager to use to sync from.
            shouldGetDogManager = false
            syncNextObject()
            return
        }
        
        networking.getDogManager(dogManager: globalDogManager) { fetchedDogManager, responseStatus, _ in
            guard responseStatus != .noResponse else {
                self.noResponseForSync()
                return
            }
            // If we got a response for this request, set this flag to false as we no longer need to perform the request. If the request failed, then we ignore it as it will most likely fail again.
            self.shouldGetDogManager = false
            
            if let fetchedDogManager = fetchedDogManager {
                self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: fetchedDogManager)
            }
            
            self.syncNextObject()
        }
    }
    
    /// Helper function for sync. Attempts to sync a deleted object. Invokes sync or noResponseForSync depending upon its result when it completes.
    private func helperSyncDeletedObject() {
        // offlineModeDeletedObjects is already sorted
        // Primary sort / grouping: dog then reminders then logs then triggers
        // Secondary sort within primary group: deletedDate
        
        guard let offlineModeDeletedObject = offlineModeDeletedObjects.first else {
            // No more offlineModeDeletedObjects to sync
            syncNextObject()
            return
        }
        
        // Attempt to cast offlineModeDeletedObject as the three possible different objects. If the cast is successful, then try to sync that object
        if let deletedDog = offlineModeDeletedObject as? OfflineModeDeletedDog {
            networking.deleteDog(dogUUID: deletedDog.dogUUID) { responseStatus, _ in
                guard responseStatus != .noResponse else {
                    self.noResponseForSync()
                    return
                }
                
                // Got a response for this request. Whether it was successful or a failure, clear this object and any
                // associated deletions for the dog from being synced
                self.offlineModeDeletedObjects.removeAll { object in
                    if let dog = object as? OfflineModeDeletedDog {
                        return dog == deletedDog
                    }
                    if let reminder = object as? OfflineModeDeletedReminder {
                        return reminder.dogUUID == deletedDog.dogUUID
                    }
                    if let log = object as? OfflineModeDeletedLog {
                        return log.dogUUID == deletedDog.dogUUID
                    }
                    if let trigger = object as? OfflineModeDeletedTrigger {
                        return trigger.dogUUID == deletedDog.dogUUID
                    }
                    if let contact = object as? OfflineModeDeletedDogContact {
                        return contact.dogUUID == deletedDog.dogUUID
                    }
                    return false
                }
                
                // If the dog got added back into the dogManager, remove it again and then push the change to everything else
                if let globalDogManager = LocalConfiguration.globalDogManager,
                   globalDogManager.removeDog(dogUUID: deletedDog.dogUUID) == true {
                    self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: globalDogManager)
                }
                
                self.syncNextObject()
            }
        }
        else if let deletedReminder = offlineModeDeletedObject as? OfflineModeDeletedReminder {
            let dogUUID = deletedReminder.dogUUID
            var reminderUUIDs: [UUID] = []
            for object in offlineModeDeletedObjects {
                if let reminder = object as? OfflineModeDeletedReminder, reminder.dogUUID == dogUUID {
                    reminderUUIDs.append(reminder.reminderUUID)
                }
                else {
                    break
                }
            }

            networking.deleteReminders(dogUUID: dogUUID, reminderUUIDs: reminderUUIDs) { responseStatus, _ in
                guard responseStatus != .noResponse else {
                    self.noResponseForSync()
                    return
                }
                
                self.offlineModeDeletedObjects.removeAll { o in
                    if let reminder = o as? OfflineModeDeletedReminder {
                        return reminder.dogUUID == dogUUID && reminderUUIDs.contains(reminder.reminderUUID)
                    }
                    return false
                }
                
                if let globalDogManager = LocalConfiguration.globalDogManager,
                   let dog = globalDogManager.findDog(dogUUID: dogUUID) {
                    var didUpdate = false
                    for uuid in reminderUUIDs where dog.reminderManager.removeReminder(reminderUUID: uuid) {
                        didUpdate = true
                    }
                    if didUpdate {
                        self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: globalDogManager)
                    }
                }
                
                self.syncNextObject()
            }
        }
        else if let deletedLog = offlineModeDeletedObject as? OfflineModeDeletedLog {
            let dogUUID = deletedLog.dogUUID
            var logUUIDs: [UUID] = []
            for object in offlineModeDeletedObjects {
                if let log = object as? OfflineModeDeletedLog, log.dogUUID == dogUUID {
                    logUUIDs.append(log.logUUID)
                }
                else {
                    break
                }
            }

            networking.deleteLogs(dogUUID: dogUUID, logUUIDs: logUUIDs) { responseStatus, _ in
                guard responseStatus != .noResponse else {
                    self.noResponseForSync()
                    return
                }
                
                self.offlineModeDeletedObjects.removeAll { o in
                    if let log = o as? OfflineModeDeletedLog {
                        return log.dogUUID == dogUUID && logUUIDs.contains(log.logUUID)
                    }
                    return false
                }
                
                if let globalDogManager = LocalConfiguration.globalDogManager,
                   let dog = globalDogManager.findDog(dogUUID: dogUUID) {
                    var didUpdate = false
                    for uuid in logUUIDs where dog.logManager.removeLog(logUUID: uuid) {
                        didUpdate = true
                    }
                    if didUpdate {
                        self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: globalDogManager)
                    }
                }
                
                self.syncNextObject()
            }
        }
        else if let deletedTrigger = offlineModeDeletedObject as? OfflineModeDeletedTrigger {
            let dogUUID = deletedTrigger.dogUUID
            var triggerUUIDs: [UUID] = []
            for object in offlineModeDeletedObjects {
                if let trigger = object as? OfflineModeDeletedTrigger, trigger.dogUUID == dogUUID {
                    triggerUUIDs.append(trigger.triggerUUID)
                }
                else {
                    break
                }
            }

            networking.deleteTriggers(dogUUID: dogUUID, triggerUUIDs: triggerUUIDs) { responseStatus, _ in
                guard responseStatus != .noResponse else {
                    self.noResponseForSync()
                    return
                }
                
                self.offlineModeDeletedObjects.removeAll { o in
                    if let trigger = o as? OfflineModeDeletedTrigger {
                        return trigger.dogUUID == dogUUID && triggerUUIDs.contains(trigger.triggerUUID)
                    }
                    return false
                }
                
                if let globalDogManager = LocalConfiguration.globalDogManager,
                   let dog = globalDogManager.findDog(dogUUID: dogUUID) {
                    var didUpdate = false
                    for uuid in triggerUUIDs where  dog.triggerManager.removeTrigger(triggerUUID: uuid) {
                        didUpdate = true
                    }
                    if didUpdate {
                        self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: globalDogManager)
                    }
                }
                
                self.syncNextObject()
            }
        }
        else if let deletedContact = offlineModeDeletedObject as? OfflineModeDeletedDogContact {
            let dogUUID = deletedContact.dogUUID
            var contactUUIDs: [UUID] = []
            for object in offlineModeDeletedObjects {
                if let contact = object as? OfflineModeDeletedDogContact, contact.dogUUID == dogUUID {
                    contactUUIDs.append(contact.contactUUID)
                }
                else {
                    break
                }
            }

            networking.deleteContacts(dogUUID: dogUUID, contactUUIDs: contactUUIDs) { responseStatus, _ in
                guard responseStatus != .noResponse else {
                    self.noResponseForSync()
                    return
                }

                self.offlineModeDeletedObjects.removeAll { o in
                    if let contact = o as? OfflineModeDeletedDogContact {
                        return contact.dogUUID == dogUUID && contactUUIDs.contains(contact.contactUUID)
                    }
                    return false
                }

                if let globalDogManager = LocalConfiguration.globalDogManager,
                   let dog = globalDogManager.findDog(dogUUID: dogUUID) {
                    var didUpdate = false
                    for uuid in contactUUIDs where dog.contactManager.removeContact(contactUUID: uuid) {
                        didUpdate = true
                    }
                    if didUpdate {
                        self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: globalDogManager)
                    }
                }

                self.syncNextObject()
            }
        }
        else {
            HoundLogger.general.warning("Encountered an unknown OfflineModeDeletedObject type: \(type(of: offlineModeDeletedObject)) with properties: \(offlineModeDeletedObject). This object will not be synced with the Hound server.")
            offlineModeDeletedObjects.removeFirst()
            syncNextObject()
        }
    }
    
    /// Helper function for sync. Attempts to sync all of the unsynced dogs. Recursively invokes itself until all syncNeededDogs have been synced. Invokes sync or noResponseForSync depending upon its result when it completes.
    private func helperSyncDogs(syncNeededDogs: [Dog]) {
        var syncNeededDogs = syncNeededDogs
        
        guard let syncNeededDog = syncNeededDogs.first else {
            syncNextObject()
            return
        }
        
        // Remove first dog so next invocation has one less dog to sync
        syncNeededDogs.removeFirst()
        
        guard syncNeededDog.offlineModeComponents.needsSyncedWithHoundServer == true else {
            helperSyncDogs(syncNeededDogs: syncNeededDogs)
            return
        }
        
        guard syncNeededDog.dogId != nil else {
            networking.createDog(dog: syncNeededDog) { createdDog, responseStatus, _ in
                guard responseStatus != .noResponse else {
                    self.noResponseForSync()
                    return
                }

                if responseStatus == .successResponse,
                   let createdDog = createdDog,
                   let globalDogManager = LocalConfiguration.globalDogManager {
                    // Ensure that dogs synced after offline changes retain any local reminders,
                    // logs, and triggers that still need to be synchronized. The sync helpers merge
                    // these sub-objects back into the dog returned from the server before the
                    // global dog manager is updated.
                    if let existingDog = globalDogManager.findDog(dogUUID: createdDog.dogUUID) {
                        if createdDog.reminderManager !== existingDog.reminderManager {
                            createdDog.reminderManager.addReminders(reminders: existingDog.reminderManager.dogReminders)
                        }
                        if createdDog.logManager !== existingDog.logManager {
                            createdDog.logManager.addLogs(logs: existingDog.logManager.dogLogs, invokeDogTriggers: false)
                        }
                        if createdDog.triggerManager !== existingDog.triggerManager {
                            createdDog.triggerManager.addTriggers(dogTriggers: existingDog.triggerManager.dogTriggers)
                        }
                        if createdDog.contactManager !== existingDog.contactManager {
                            createdDog.contactManager.addContacts(contacts: existingDog.contactManager.dogContacts)
                        }
                    }
                    globalDogManager.addDog(dog: createdDog)
                    self.delegate?.didUpdateDogManager(
                        sender: Sender(source: self, lastLocation: self),
                        dogManager: globalDogManager
                    )
                }
                
                self.helperSyncDogs(syncNeededDogs: syncNeededDogs)
            }
            return
        }
        
        networking.updateDog(dog: syncNeededDog) { updatedDog, responseStatus, _ in
            guard responseStatus != .noResponse else {
                self.noResponseForSync()
                return
            }
            if responseStatus == .successResponse,
               let updatedDog = updatedDog,
               let globalDogManager = LocalConfiguration.globalDogManager {
                // Ensure that dogs synced after offline changes retain any local reminders,
                // logs, and triggers that still need to be synchronized. The sync helpers merge
                // these sub-objects back into the dog returned from the server before the
                // global dog manager is updated.
                if let existingDog = globalDogManager.findDog(dogUUID: updatedDog.dogUUID) {
                    if updatedDog.reminderManager !== existingDog.reminderManager {
                        updatedDog.reminderManager.addReminders(reminders: existingDog.reminderManager.dogReminders)
                    }
                    if updatedDog.logManager !== existingDog.logManager {
                        updatedDog.logManager.addLogs(logs: existingDog.logManager.dogLogs, invokeDogTriggers: false)
                    }
                    if updatedDog.triggerManager !== existingDog.triggerManager {
                        updatedDog.triggerManager.addTriggers(dogTriggers: existingDog.triggerManager.dogTriggers)
                    }
                    if updatedDog.contactManager !== existingDog.contactManager {
                        updatedDog.contactManager.addContacts(contacts: existingDog.contactManager.dogContacts)
                    }
                }
                globalDogManager.addDog(dog: updatedDog)
                self.delegate?.didUpdateDogManager(
                    sender: Sender(source: self, lastLocation: self),
                    dogManager: globalDogManager
                )
            }
            self.helperSyncDogs(syncNeededDogs: syncNeededDogs)
        }
    }
    
    /// Helper function for sync. Attempts to sync all of the unsynced reminders. Groups reminders by dog and performs bulk create/update requests.
    private func helperSyncReminders(syncNeededReminders: [(UUID, Reminder)]) {
        guard let first = syncNeededReminders.first else {
            syncNextObject()
            return
        }
        
        let dogUUID = first.0
        let currentReminders = syncNeededReminders.filter { $0.0 == dogUUID }.map { $0.1 }
        
        let remindersToCreate = currentReminders.filter { $0.offlineModeComponents.needsSyncedWithHoundServer && $0.reminderId == nil }
        
        guard remindersToCreate.isEmpty else {
            networking.createReminders(dogUUID: dogUUID, reminders: remindersToCreate) { createdReminders, responseStatus, _ in
                guard responseStatus != .noResponse else {
                    self.noResponseForSync()
                    return
                }
                if responseStatus == .successResponse,
                   let globalDogManager = LocalConfiguration.globalDogManager,
                   let dog = globalDogManager.findDog(dogUUID: dogUUID) {
                    dog.reminderManager.addReminders(reminders: createdReminders)
                    self.delegate?.didUpdateDogManager(
                        sender: Sender(source: self, lastLocation: self),
                        dogManager: globalDogManager
                    )
                }
                
                let createdReminderUUIDs = remindersToCreate.compactMap { $0.reminderUUID }
                self.helperSyncReminders(syncNeededReminders: syncNeededReminders.filter { !createdReminderUUIDs.contains($0.1.reminderUUID) })
            }
            return
        }
        
        let remindersToUpdate = currentReminders.filter { $0.offlineModeComponents.needsSyncedWithHoundServer && $0.reminderId != nil }
        
        guard remindersToUpdate.isEmpty else {
            networking.updateReminders(dogUUID: dogUUID, reminders: remindersToUpdate) { updatedReminders, responseStatus, _ in
                guard responseStatus != .noResponse else {
                    self.noResponseForSync()
                    return
                }

                if responseStatus == .successResponse,
                   let globalDogManager = LocalConfiguration.globalDogManager,
                   let dog = globalDogManager.findDog(dogUUID: dogUUID) {
                    dog.reminderManager.addReminders(reminders: updatedReminders)
                    self.delegate?.didUpdateDogManager(
                        sender: Sender(source: self, lastLocation: self),
                        dogManager: globalDogManager
                    )
                }
                
                self.helperSyncReminders(syncNeededReminders: [])
            }
            return
        }
        
        self.helperSyncReminders(syncNeededReminders: [])
    }
    
    /// Helper function for sync. Attempts to sync all of the unsynced logs. Groups logs by dog and performs bulk create/update requests.
    private func helperSyncLogs(syncNeededLogs: [(UUID, Log)]) {
        guard let first = syncNeededLogs.first else {
            syncNextObject()
            return
        }
        
        let dogUUID = first.0
        let currentLogs = syncNeededLogs.filter { $0.0 == dogUUID }.map { $0.1 }
        
        let logsToCreate = currentLogs.filter { $0.offlineModeComponents.needsSyncedWithHoundServer && $0.logId == nil }
        
        guard logsToCreate.isEmpty else {
            networking.createLogs(dogUUID: dogUUID, logs: logsToCreate) { createdLogs, responseStatus, _ in
                guard responseStatus != .noResponse else {
                    self.noResponseForSync()
                    return
                }
                if responseStatus == .successResponse,
                   let globalDogManager = LocalConfiguration.globalDogManager,
                   let dog = globalDogManager.findDog(dogUUID: dogUUID) {
                    dog.logManager.addLogs(logs: createdLogs, invokeDogTriggers: false)
                    self.delegate?.didUpdateDogManager(
                        sender: Sender(source: self, lastLocation: self),
                        dogManager: globalDogManager
                    )
                }
                
                let createdLogUUIDs = logsToCreate.compactMap { $0.logUUID }
                self.helperSyncLogs(syncNeededLogs: syncNeededLogs.filter { !createdLogUUIDs.contains($0.1.logUUID) })
            }
            return
        }
        
        let logsToUpdate = currentLogs.filter { $0.offlineModeComponents.needsSyncedWithHoundServer && $0.logId != nil }
        
        guard logsToUpdate.isEmpty else {
            networking.updateLogs(dogUUID: dogUUID, logs: logsToUpdate) { updatedLogs, responseStatus, _ in
                guard responseStatus != .noResponse else {
                    self.noResponseForSync()
                    return
                }
                if responseStatus == .successResponse,
                   let globalDogManager = LocalConfiguration.globalDogManager,
                   let dog = globalDogManager.findDog(dogUUID: dogUUID) {
                    dog.logManager.addLogs(logs: updatedLogs, invokeDogTriggers: false)
                    self.delegate?.didUpdateDogManager(
                        sender: Sender(source: self, lastLocation: self),
                        dogManager: globalDogManager
                    )
                }
                
                self.helperSyncLogs(syncNeededLogs: [])
            }
            return
        }
        
        self.helperSyncLogs(syncNeededLogs: [])
    }

    /// Helper function for sync. Attempts to sync all of the unsynced triggers. Groups triggers by dog and performs bulk create/update requests.
    private func helperSyncTriggers(syncNeededTriggers: [(UUID, Trigger)]) {
        guard let first = syncNeededTriggers.first else {
            syncNextObject()
            return
        }
        
        let dogUUID = first.0
        let currentTriggers = syncNeededTriggers.filter { $0.0 == dogUUID }.map { $0.1 }
        
        let triggersToCreate = currentTriggers.filter { $0.triggerId == nil }
        
        guard triggersToCreate.isEmpty else {
            networking.createTriggers(dogUUID: dogUUID, triggers: triggersToCreate) { createdTriggers, responseStatus, _ in
                guard responseStatus != .noResponse else {
                    self.noResponseForSync()
                    return
                }
                if responseStatus == .successResponse,
                   let globalDogManager = LocalConfiguration.globalDogManager,
                   let dog = globalDogManager.findDog(dogUUID: dogUUID) {
                    dog.triggerManager.addTriggers(dogTriggers: createdTriggers)
                    self.delegate?.didUpdateDogManager(
                        sender: Sender(source: self, lastLocation: self),
                        dogManager: globalDogManager
                    )
                }
                
                let createdTriggerUUIDs = triggersToCreate.compactMap { $0.triggerUUID }
                self.helperSyncTriggers(syncNeededTriggers: syncNeededTriggers.filter { !createdTriggerUUIDs.contains($0.1.triggerUUID) })
            }
            return
        }
        
        let triggersToUpdate = currentTriggers.filter { $0.triggerId != nil }
        
        guard triggersToUpdate.isEmpty else {
            networking.updateTriggers(dogUUID: dogUUID, triggers: triggersToUpdate) { updatedTriggers, responseStatus, _ in
                guard responseStatus != .noResponse else {
                    self.noResponseForSync()
                    return
                }
                if responseStatus == .successResponse,
                   let globalDogManager = LocalConfiguration.globalDogManager,
                   let dog = globalDogManager.findDog(dogUUID: dogUUID) {
                    dog.triggerManager.addTriggers(dogTriggers: updatedTriggers)
                    self.delegate?.didUpdateDogManager(
                        sender: Sender(source: self, lastLocation: self),
                        dogManager: globalDogManager
                    )
                }
                
                self.helperSyncTriggers(syncNeededTriggers: [])
            }
            return
        }
        
        self.helperSyncTriggers(syncNeededTriggers: [])
    }

    /// Helper function for sync. Attempts to sync all of the unsynced contacts. Groups contacts by dog and performs bulk create/update requests.
    private func helperSyncContacts(syncNeededContacts: [(UUID, DogContact)]) {
        guard let first = syncNeededContacts.first else {
            syncNextObject()
            return
        }

        let dogUUID = first.0
        let currentContacts = syncNeededContacts.filter { $0.0 == dogUUID }.map { $0.1 }

        let contactsToCreate = currentContacts.filter { $0.offlineModeComponents.needsSyncedWithHoundServer && $0.contactId == nil }

        guard contactsToCreate.isEmpty else {
            networking.createContacts(dogUUID: dogUUID, contacts: contactsToCreate) { createdContacts, responseStatus, _ in
                guard responseStatus != .noResponse else {
                    self.noResponseForSync()
                    return
                }
                if responseStatus == .successResponse,
                   let globalDogManager = LocalConfiguration.globalDogManager,
                   let dog = globalDogManager.findDog(dogUUID: dogUUID) {
                    dog.contactManager.addContacts(contacts: createdContacts)
                    self.delegate?.didUpdateDogManager(
                        sender: Sender(source: self, lastLocation: self),
                        dogManager: globalDogManager
                    )
                }

                let createdContactUUIDs = contactsToCreate.compactMap { $0.contactUUID }
                self.helperSyncContacts(syncNeededContacts: syncNeededContacts.filter { !createdContactUUIDs.contains($0.1.contactUUID) })
            }
            return
        }

        let contactsToUpdate = currentContacts.filter { $0.offlineModeComponents.needsSyncedWithHoundServer && $0.contactId != nil }

        guard contactsToUpdate.isEmpty else {
            networking.updateContacts(dogUUID: dogUUID, contacts: contactsToUpdate) { updatedContacts, responseStatus, _ in
                guard responseStatus != .noResponse else {
                    self.noResponseForSync()
                    return
                }
                if responseStatus == .successResponse,
                   let globalDogManager = LocalConfiguration.globalDogManager,
                   let dog = globalDogManager.findDog(dogUUID: dogUUID) {
                    dog.contactManager.addContacts(contacts: updatedContacts)
                    self.delegate?.didUpdateDogManager(
                        sender: Sender(source: self, lastLocation: self),
                        dogManager: globalDogManager
                    )
                }

                self.helperSyncContacts(syncNeededContacts: [])
            }
            return
        }

        self.helperSyncContacts(syncNeededContacts: [])
    }
    
    /// Helper function for sync. Attempts to sync, in order of priority, unsynced dogs, reminders, triggers, contacts, and logs. Invokes sync or noResponseForSync depending upon its result when it completes.
    private func helperSyncDogsRemindersLogsTriggers() {
        guard let globalDogManager = LocalConfiguration.globalDogManager else {
            syncNextObject()
            return
        }
        
        // Find all dogs that need to be synced and order them by oldest initialAttemptedSyncDate (index 0) to newest (index end)
        let syncNeededDogs = globalDogManager.dogs.filter { dog in
            dog.offlineModeComponents.needsSyncedWithHoundServer
        }
            .sorted { dog1, dog2 in
                (dog1.offlineModeComponents.initialAttemptedSyncDate ?? dog1.offlineModeComponents.initialCreationDate) <= (dog2.offlineModeComponents.initialAttemptedSyncDate ?? dog2.offlineModeComponents.initialCreationDate)
            }
        
        guard syncNeededDogs.isEmpty == true else {
            helperSyncDogs(syncNeededDogs: syncNeededDogs)
            return
        }
        
        // Find all reminders that need to be synced and order them by oldest initialAttemptedSyncDate (index 0) to newest (index end)
        let syncNeededReminders = globalDogManager.dogs.flatMap { dog -> [(UUID, Reminder)] in
            return dog.reminderManager.dogReminders
                .filter { $0.offlineModeComponents.needsSyncedWithHoundServer }
                .map { (dog.dogUUID, $0) }
        }
            .sorted { tuple1, tuple2 in
                let reminder1 = tuple1.1
                let reminder2 = tuple2.1
                return (reminder1.offlineModeComponents.initialAttemptedSyncDate ?? reminder1.offlineModeComponents.initialCreationDate) <= (reminder2.offlineModeComponents.initialAttemptedSyncDate ?? reminder2.offlineModeComponents.initialCreationDate)
            }
        
        guard syncNeededReminders.isEmpty == true else {
            helperSyncReminders(syncNeededReminders: syncNeededReminders)
            return
        }
        
        // Find all triggers that need to be synced and order them by oldest initialAttemptedSyncDate (index 0) to newest (index end)
        let syncNeededTriggers = globalDogManager.dogs.flatMap { dog -> [(UUID, Trigger)] in
            return dog.triggerManager.dogTriggers
                .filter { $0.offlineModeComponents.needsSyncedWithHoundServer }
                .map { (dog.dogUUID, $0) }
        }
            .sorted { tuple1, tuple2 in
                let trigger1 = tuple1.1
                let trigger2 = tuple2.1
                return (trigger1.offlineModeComponents.initialAttemptedSyncDate ?? trigger1.offlineModeComponents.initialCreationDate) <= (trigger2.offlineModeComponents.initialAttemptedSyncDate ?? trigger2.offlineModeComponents.initialCreationDate)
            }

        guard syncNeededTriggers.isEmpty == true else {
            helperSyncTriggers(syncNeededTriggers: syncNeededTriggers)
            return
        }

        // Find all contacts that need to be synced and order them by oldest initialAttemptedSyncDate (index 0) to newest (index end)
        let syncNeededContacts = globalDogManager.dogs.flatMap { dog -> [(UUID, DogContact)] in
            return dog.contactManager.dogContacts
                .filter { $0.offlineModeComponents.needsSyncedWithHoundServer }
                .map { (dog.dogUUID, $0) }
        }
            .sorted { tuple1, tuple2 in
                let contact1 = tuple1.1
                let contact2 = tuple2.1
                return (contact1.offlineModeComponents.initialAttemptedSyncDate ?? contact1.offlineModeComponents.initialCreationDate) <= (contact2.offlineModeComponents.initialAttemptedSyncDate ?? contact2.offlineModeComponents.initialCreationDate)
            }

        guard syncNeededContacts.isEmpty == true else {
            helperSyncContacts(syncNeededContacts: syncNeededContacts)
            return
        }

        // Find all logs that need to be synced and order them by oldest initialAttemptedSyncDate (index 0) to newest (index end)
        let syncNeededLogs = globalDogManager.dogs.flatMap { dog -> [(UUID, Log)] in
            return dog.logManager.dogLogs
                .filter { $0.offlineModeComponents.needsSyncedWithHoundServer }
                .map { (dog.dogUUID, $0) } // Create a tuple of dogUUID and reminder
        }
            .sorted { tuple1, tuple2 in
                let log1 = tuple1.1
                let log2 = tuple2.1
                return (log1.offlineModeComponents.initialAttemptedSyncDate ?? log1.offlineModeComponents.initialCreationDate) <= (log2.offlineModeComponents.initialAttemptedSyncDate ?? log2.offlineModeComponents.initialCreationDate)
            }
        
        // If we have logs to sync, sync them
        guard syncNeededLogs.isEmpty == true else {
            helperSyncLogs(syncNeededLogs: syncNeededLogs)
            return
        }
        
        // We have synced all the dogs, reminders, triggers, contacts, and logs
        syncNextObject()
    }
    
    /// In order of a heirarchy of priority, begins to perform requests to the Hound server to progressively re-sync the users data with the server. Waits for a single network call to finish before that request's completionHandler invokes syncNextObject()
    private func syncNextObject() {
        // shouldUpdateUser should come before shouldGetUser otherwise shouldGetUser would overwrite the local changes to UserConfiguration
        guard shouldUpdateUser == false else {
            helperSyncUpdateUser()
            return
        }
        
        guard shouldGetUser == false else {
            helperSyncGetUser()
            return
        }
        
        guard shouldGetFamily == false else {
            helperSyncGetFamily()
            return
        }
        
        guard shouldGetDogManager == false else {
            helperSyncGetDogManager()
            return
        }
        
        guard offlineModeDeletedObjects.isEmpty == true else {
            helperSyncDeletedObject()
            return
        }
        
        guard isDogManagerSyncNeeded == false else {
            helperSyncDogsRemindersLogsTriggers()
            return
        }
        
        // We have finished syncing everything. Push an update to the MainTabBarVC with the update dogManager
        if let globalDogManager = LocalConfiguration.globalDogManager {
            delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: globalDogManager)
        }
        
        isSyncInProgress = false
    }
}
