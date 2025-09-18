//
//  OfflineModeManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/8/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol OfflineModeManagerDelegate: AnyObject {
    func didUpdateDogManager(sender: Sender, dogManager: DogManager)
}

final class OfflineModeManager: NSObject, NSCoding, UserDefaultPersistable, HoundManagerProtocol {
    enum Default {
        static let delayBeforeAttemptingToSyncAgain: TimeInterval = 15.0
    }

    // MARK: - HoundManagerProtocol

    func initialize() {
       // startMonitoring should NOT be called on initialize. only by server sync (when app starts) or when no response is found
    }

    static var shared: OfflineModeManager = .init()

    let networking: OfflineModeNetworking
    let appReadyHandler: OfflineModeAppReadyHandling
    let bannerQueue: OfflineModeBannerQueueing
    let mainQueue: OfflineModeMainQueueScheduling
    let dogManagerStore: OfflineModeDogManagerStoring
    let delayBeforeAttemptingToSyncAgain: TimeInterval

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
    var offlineModeDeletedObjects: [OfflineModeDeletedObject] = []
    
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
    weak var delegate: OfflineModeManagerDelegate?

    /// Returns true when OfflineModeManager either has active sync work or pending work awaiting execution.
    var hasActiveOrPendingSync: Bool {
        return isSyncInProgress || isSyncNeeded
    }

    // MARK: - Main

    init(
        dependencies: OfflineModeManagerDependencies,
        delayBeforeAttemptingToSyncAgain: TimeInterval = OfflineModeManager.Default.delayBeforeAttemptingToSyncAgain
    ) {
        networking = dependencies.networking
        appReadyHandler = dependencies.appReadyHandler
        bannerQueue = dependencies.bannerQueue
        mainQueue = dependencies.mainQueue
        dogManagerStore = dependencies.dogManagerStore
        self.delayBeforeAttemptingToSyncAgain = delayBeforeAttemptingToSyncAgain
        super.init()
    }

    override convenience init() {
        self.init(dependencies: .live)
    }
    
    // MARK: - Computed Properties
    
    /// Returns true upon finding the first dog, reminder, or log which has needsSyncedWithHoundServer set to true. Returns false if no dog, reminder, or log needs synced.
    private var isDogManagerSyncNeeded: Bool {
        for dog in dogManagerStore.dogManager?.dogs ?? [] {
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

    // MARK: Helpers

    func shouldContinueSync(after status: ResponseStatusType) -> Bool {
        guard status != .noResponse else {
            noResponseForSync()
            return false
        }
        return true
    }

    func notifyDogManagerUpdate(using dogManager: DogManager? = nil) {
        let sender = Sender(source: self, lastLocation: self)

        if let dogManager {
            delegate?.didUpdateDogManager(sender: sender, dogManager: dogManager)
            return
        }

        guard let dogManager = dogManagerStore.dogManager else { return }
        delegate?.didUpdateDogManager(sender: sender, dogManager: dogManager)
    }

    func mergeSubManagers(from existingDog: Dog, into targetDog: Dog) {
        if targetDog.reminderManager !== existingDog.reminderManager {
            targetDog.reminderManager.addReminders(reminders: existingDog.reminderManager.dogReminders)
        }
        if targetDog.logManager !== existingDog.logManager {
            targetDog.logManager.addLogs(logs: existingDog.logManager.dogLogs, invokeDogTriggers: false)
        }
        if targetDog.triggerManager !== existingDog.triggerManager {
            targetDog.triggerManager.addTriggers(dogTriggers: existingDog.triggerManager.dogTriggers)
        }
        if targetDog.contactManager !== existingDog.contactManager {
            targetDog.contactManager.addContacts(contacts: existingDog.contactManager.dogContacts)
        }
    }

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
    
    // MARK: Monitoring and Syncing
    
    // TODO this should take a callback as a parameter, where the callback only returns which every single object has successfully sync'd
    /// Invoke this function when there is an indication of lost connectivity to either the internet as a whole or the Hound server. OfflineModeManager will attempt to start syncing its data with the Hound server once connection is re-established.
    func startMonitoring() {
        guard mainQueue.isMainThread else {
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
        
        HoundLogger.apiRequest.debug("OfflineModeManager.startMonitoring: needs to sync and queued to do so")
        
        if hasDisplayedOfflineModeBanner == false {
            hasDisplayedOfflineModeBanner = true
            bannerQueue.enqueueOfflineModeBanner(title: Constant.Visual.BannerText.infoEnteredOfflineModeTitle, subtitle: Constant.Visual.BannerText.infoEnteredOfflineModeSubtitle)
        }
        
        isSyncInProgress = true
        
        // TODO this should instead be an app ready wrapped with a network connectivity inside (appreadyhandler and performOnceDeterminedConnectivity no longer exist)

        appReadyHandler.performOnceDeterminedConnectivity(
            appReadyBehavior: .requireAppActive,
            connectivityBehavior: .waitForActiveConnection
        ) { [weak self] in
            guard let self else { return }
            self.isWaitingForReadiness = false
            // async call & isSyncInProgress could have changed value
            guard self.isSyncInProgress == false else {
                return
            }
            guard self.isSyncNeeded == true else {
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
    func helperSyncGetUser() {
        networking.getUser { responseStatus, _ in
            guard self.shouldContinueSync(after: responseStatus) else {
                return
            }
            // If we got a response for this request, set this flag to false as we no longer need to perform the request. If the request failed, then we ignore it as it will most likely fail again.
            self.shouldGetUser = false
            
            // Continue to sync more upon successful completion
            self.syncNextObject()
        }
    }

    /// Helper function for sync. Attempts to sync updateUser. Invokes sync or noResponseForSync depending upon its result when it completes.
    func helperSyncUpdateUser() {
        networking.updateUser(body: UserConfiguration.createBody(addingOntoBody: [:])) { responseStatus, _ in
            guard self.shouldContinueSync(after: responseStatus) else {
                return
            }
            // If we got a response for this request, set this flag to false as we no longer need to perform the request. If the request failed, then we ignore it as it will most likely fail again.
            self.shouldUpdateUser = false

            // Continue to sync more upon successful completion
            self.syncNextObject()
        }
    }

    /// Helper function for sync. Attempts to sync getFamily. Invokes sync or noResponseForSync depending upon its result when it completes.
    func helperSyncGetFamily() {
        networking.getFamily { responseStatus, _ in
            guard self.shouldContinueSync(after: responseStatus) else {
                return
            }
            // If we got a response for this request, set this flag to false as we no longer need to perform the request. If the request failed, then we ignore it as it will most likely fail again.
            self.shouldGetFamily = false

            // Continue to sync more upon successful completion
            self.syncNextObject()
        }
    }
    
    /// Helper function for sync. Attempts to sync getDogManager. Invokes sync or noResponseForSync depending upon its result when it completes.
    func helperSyncGetDogManager() {
        guard let globalDogManager = dogManagerStore.dogManager else {
            // Unable to retrieve a dogManager to use to sync from.
            shouldGetDogManager = false
            syncNextObject()
            return
        }
        
        networking.getDogManager(dogManager: globalDogManager) { fetchedDogManager, responseStatus, _ in
            guard self.shouldContinueSync(after: responseStatus) else {
                return
            }
            // If we got a response for this request, set this flag to false as we no longer need to perform the request. If the request failed, then we ignore it as it will most likely fail again.
            self.shouldGetDogManager = false
            
            if let fetchedDogManager = fetchedDogManager {
                self.notifyDogManagerUpdate(using: fetchedDogManager)
            }
            
            self.syncNextObject()
        }
    }
    
    /// In order of a heirarchy of priority, begins to perform requests to the Hound server to progressively re-sync the users data with the server. Waits for a single network call to finish before that request's completionHandler invokes syncNextObject()
    func syncNextObject() {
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
        notifyDogManagerUpdate()
        
        isSyncInProgress = false
    }
}
