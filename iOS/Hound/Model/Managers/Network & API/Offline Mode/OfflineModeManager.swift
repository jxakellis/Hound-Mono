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

    enum OfflineModeCheckEvent: Hashable {
        case syncCompleted
        case syncNotNeeded
        case connectivityUnavailable
    }

    typealias OfflineModeCheckCompletion = (OfflineModeCheckEvent) -> Void

    enum OfflineModeCheckBehavior: Equatable {
        case waitForFirstMatch(of: Set<OfflineModeCheckEvent>)

        static var waitForSyncCompletion: OfflineModeCheckBehavior {
            return .waitForFirstMatch(of: [.syncCompleted])
        }

        static var waitForSyncCompletionOrSyncNotNeeded: OfflineModeCheckBehavior {
            return .waitForFirstMatch(of: [.syncCompleted, .syncNotNeeded])
        }

        static var waitForSyncCompletionOrSyncNotNeededOrConnectivityUnavailable: OfflineModeCheckBehavior {
            return .waitForFirstMatch(of: [.syncCompleted, .syncNotNeeded, .connectivityUnavailable])
        }

        func shouldResolve(for event: OfflineModeCheckEvent) -> Bool {
            switch self {
            case let .waitForFirstMatch(conditions):
                return conditions.contains(event)
            }
        }
    }

    // MARK: - HoundManagerProtocol

    func initialize() {
        guard didInitialize == false else {
            HoundLogger.Storage.Offline.operations.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true

        // checkForSync should NOT be called on initialize. only by server sync (when app starts) or when no response is found
    }

    static var shared: OfflineModeManager = .init()

    private var didInitialize = false

    let networking: OfflineModeNetworking
    let appStateQueue: OfflineModeAppStateQueueHandling
    let connectivityQueue: OfflineModeConnectivityQueueHandling
    let bannerQueue: OfflineModeBannerQueueing
    let mainQueue: OfflineModeMainQueueScheduling
    let dogManagerStore: OfflineModeDogManagerStoring
    let queueManager: OfflineModeQueueHandling
    let connectivityStatusProvider: OfflineModeConnectivityStatusProviding
    let delayBeforeAttemptingToSyncAgain: TimeInterval

    // MARK: - UserDefaultPersistable

    static func persist() {
        do {
            let dataShared = try NSKeyedArchiver.archivedData(withRootObject: shared, requiringSecureCoding: false)
            do {
                try DiskStorageManager.shared.persist(.offlineModeManager, data: dataShared)
            }
            catch {
                HoundLogger.Storage.Offline.operations.error("OfflineModeManager.persist: Failed to persist shared to disk: \(error)")
            }
        }
        catch {
            HoundLogger.Storage.Offline.operations.error("OfflineModeManager.persist: Failed to persist shared with NSKeyedArchiver: \(error)")
        }
    }

    static func retrieve() {
        func decodeOfflineModeManager(data: Data) -> OfflineModeManager? {
            if let decoded = try? NSKeyedUnarchiver.unarchivedObject(ofClass: OfflineModeManager.self, from: data) {
                return decoded
            }

            do {
                let unarchiver = try NSKeyedUnarchiver(forReadingFrom: data)
                unarchiver.requiresSecureCoding = false
                defer { unarchiver.finishDecoding() }

                if let decoded = unarchiver.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? OfflineModeManager {
                    return decoded
                }

                HoundLogger.Storage.Offline.operations.error("OfflineModeManager.retrieve: Failed to unarchive shared")
            }
            catch {
                HoundLogger.Storage.Offline.operations.error("OfflineModeManager.retrieve: Failed to unarchive shared: \(error)")
            }

            return nil
        }

        do {
            let dataShared = try DiskStorageManager.shared.retrieve(.offlineModeManager)
            if let decoded = decodeOfflineModeManager(data: dataShared) {
                OfflineModeManager.shared = decoded
            }
            else {
                OfflineModeManager.reset()
            }
        }
        catch let storageError as DiskStorageManager.StorageError {
            HoundLogger.Storage.Offline.operations.error(storageError.logMessage(prefix: "OfflineModeManager.retrieve"))
            switch storageError {
            case .dataNotFound:
                break
            default:
                OfflineModeManager.reset()
            }
        }
        catch {
            HoundLogger.Storage.Offline.operations.error("OfflineModeManager.retrieve: Failed to retrieve shared from disk: \(error)")
            OfflineModeManager.reset()
        }
    }

    static func reset() {
        HoundLogger.Storage.Offline.operations.debug("OfflineModeManager.reset: Resetting")
        OfflineModeManager.shared = OfflineModeManager()
        // Before 4.3.0, stored these properties in UserDefaults
        UserDefaults.standard.removeObject(forKey: "offlineModeManager")
        UserDefaults.standard.removeObject(forKey: "offlineModeManagerShared")

        do {
            try DiskStorageManager.shared.remove(.offlineModeManager)
        }
        catch let storageError as DiskStorageManager.StorageError {
            switch storageError {
            case .dataNotFound:
                break
            default:
                HoundLogger.Storage.Offline.operations.error(storageError.logMessage(prefix: "OfflineModeManager.reset"))
            }
        }
        catch {
            HoundLogger.Storage.Offline.operations.error("OfflineModeManager.reset: Failed to remove shared from disk: \(error)")
        }
    }

    // MARK: - NSCoding
    
    required convenience init?(coder aDecoder: NSCoder) {
        self.init()
        shouldUpdateUser = aDecoder.decodeOptionalBool(forKey: Constant.Key.offlineModeManagerShouldUpdateUser.rawValue) ?? shouldUpdateUser
        shouldGetUser = aDecoder.decodeOptionalBool(forKey: Constant.Key.offlineModeManagerShouldGetUser.rawValue) ?? shouldGetUser
        shouldGetFamily = aDecoder.decodeOptionalBool(forKey: Constant.Key.offlineModeManagerShouldGetFamily.rawValue) ?? shouldGetFamily
        shouldGetDogManager = aDecoder.decodeOptionalBool(forKey: Constant.Key.offlineModeManagerShouldGetDogManager.rawValue) ?? shouldGetDogManager
        offlineModeDeletedObjects = aDecoder.decodeOptionalArray(of: OfflineModeDeletedObject.self, forKey: Constant.Key.offlineModeManagerOfflineModeDeletedObjects.rawValue) ?? offlineModeDeletedObjects
        // isSyncInProgress is false when the object is created; changed when checkForSync is invoked
        // hasDisplayedOfflineModeBanner is false when the object is created; changed when we enter offline mode
    }
    
    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.
        
        aCoder.encodeRigid(shouldUpdateUser, forKey: Constant.Key.offlineModeManagerShouldUpdateUser.rawValue)
        aCoder.encodeRigid(shouldGetUser, forKey: Constant.Key.offlineModeManagerShouldGetUser.rawValue)
        aCoder.encodeRigid(shouldGetFamily, forKey: Constant.Key.offlineModeManagerShouldGetFamily.rawValue)
        aCoder.encodeRigid(shouldGetDogManager, forKey: Constant.Key.offlineModeManagerShouldGetDogManager.rawValue)
        aCoder.encodeRigid(offlineModeDeletedObjects, forKey: Constant.Key.offlineModeManagerOfflineModeDeletedObjects.rawValue)
        // isSyncInProgress is false when the object is created; changed when checkForSync is invoked
    }
    
    // MARK: - Properties

    // MARK: Sync-able Variables
    
    /// If true, a updateUser request got no response. The user's local data is updated and needs to be synced with the server. This is set to true if a update request for a user request receives no response from the Hound server
    private(set) var shouldUpdateUser: Bool = false
    /// If true, a getUser request got no response. The user's data is outdated and needs to be fetched from the server. This is set to true if a get request for a user request receives no response from the Hound server
    private var shouldGetUser: Bool = false
    /// If true, a getFamily request got no response. The user's family data is outdated and needs to be fetched from the server. This is set to true if a get request for a family request receives no response from the Hound server
    private var shouldGetFamily: Bool = false
    /// If true, the first invocation of sync from checkForSync requires that the dogManager be synced. This is set to true if a get request for a dog manager, dog, reminder, or log request receives no response from the Hound server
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
        appStateQueue = dependencies.appStateQueue
        connectivityQueue = dependencies.connectivityQueue
        bannerQueue = dependencies.bannerQueue
        mainQueue = dependencies.mainQueue
        dogManagerStore = dependencies.dogManagerStore
        queueManager = dependencies.queueManager
        connectivityStatusProvider = dependencies.connectivityStatusProvider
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

    func shouldContinueSync(after status: RequestUtils.ResponseStatusType) -> Bool {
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
    
    private func beginMonitoringIfNecessary() {
        guard isSyncInProgress == false else { return }
        guard isSyncNeeded == true else { return }

        HoundLogger.Network.queue.debug("OfflineModeManager.checkForSync: needs to sync and queued to do so")

        if hasDisplayedOfflineModeBanner == false, connectivityStatusProvider.connectivityStatus == .notConnected {
            hasDisplayedOfflineModeBanner = true
            bannerQueue.enqueueOfflineModeBanner(title: Constant.Visual.BannerText.infoEnteredOfflineModeTitle, subtitle: Constant.Visual.BannerText.infoEnteredOfflineModeSubtitle)
        }

        isSyncInProgress = true

        appStateQueue.enqueue(behavior: .requireAppActive) { [weak self] in
            guard let self else { return }
            self.connectivityQueue.enqueue(connectivityBehavior: .waitForConnected, timeout: nil) {
                guard self.isSyncNeeded == true else { return }
                self.syncNextObject()
            }
        }
    }

    /// Call to ensure OfflineModeManager attempts to sync and optionally wait for specific lifecycle events before invoking completion.
    func checkForSync(
        behavior: OfflineModeCheckBehavior,
        completion: OfflineModeCheckCompletion? = nil
    ) {
        guard mainQueue.isMainThread else {
            mainQueue.async { [weak self] in
                self?.checkForSync(behavior: behavior, completion: completion)
            }
            return
        }

        guard isSyncNeeded == true else {
            queueManager.fulfill(with: .syncNotNeeded)
            completion?(.syncNotNeeded)
            return
        }
        
        if behavior.shouldResolve(for: .connectivityUnavailable),
           connectivityStatusProvider.connectivityStatus == .notConnected {
            queueManager.fulfill(with: .connectivityUnavailable)
            completion?(.connectivityUnavailable)
            beginMonitoringIfNecessary()
            return
        }

        guard !isSyncInProgress else {
            if let completion {
                queueManager.enqueue(behavior: behavior, completion: completion)
            }
            return
        }

        if let completion {
            queueManager.enqueue(behavior: behavior, completion: completion)
        }

        beginMonitoringIfNecessary()
    }

    /// Invoke if an OfflineModeManager request to the Hound server from syncNextObject() received no response. This invoke a delay before the client will restart the syncing process.
    private func noResponseForSync() {
        // Stop all syncing and wait for a delay until we try again to sync. This should begin again from checkForSync so it goes through the same network checks to see if the user still has connection.
        mainQueue.async(after: delayBeforeAttemptingToSyncAgain) { [weak self] in
            guard let self else { return }
            self.isSyncInProgress = false
            self.checkForSync(behavior: .waitForSyncCompletion)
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
            
            if let fetchedDogManager {
                self.notifyDogManagerUpdate(using: fetchedDogManager)
            }
            
            self.syncNextObject()
        }
    }
    
    /// In order of a heirarchy of priority, begins to perform requests to the Hound server to progressively re-sync the users data with the server. Waits for a single network call to finish before that request's completionHandler invokes syncNextObject()
    func syncNextObject() {
        // shouldUpdateUser should come before shouldGetUser otherwise shouldGetUser would overwrite the local changes to UserConfiguration
        guard shouldUpdateUser == false else {
            HoundLogger.Storage.Offline.operations.debug(
                "\(String(describing: type(of: self))).syncNextObject: syncing pending user updates"
            )
            helperSyncUpdateUser()
            return
        }

        guard shouldGetUser == false else {
            HoundLogger.Storage.Offline.operations.debug(
                "\(String(describing: type(of: self))).syncNextObject: requesting latest user settings"
            )
            helperSyncGetUser()
            return
        }

        guard shouldGetFamily == false else {
            HoundLogger.Storage.Offline.operations.debug(
                "\(String(describing: type(of: self))).syncNextObject: requesting latest family data"
            )
            helperSyncGetFamily()
            return
        }

        guard shouldGetDogManager == false else {
            HoundLogger.Storage.Offline.operations.debug(
                "\(String(describing: type(of: self))).syncNextObject: requesting full dog manager"
            )
            helperSyncGetDogManager()
            return
        }

        guard offlineModeDeletedObjects.isEmpty == true else {
            HoundLogger.Storage.Offline.operations.debug(
                "\(String(describing: type(of: self))).syncNextObject: syncing deleted objects (count: \(offlineModeDeletedObjects.count))"
            )
            helperSyncDeletedObject()
            return
        }

        guard isDogManagerSyncNeeded == false else {
            HoundLogger.Storage.Offline.operations.debug(
                "\(String(describing: type(of: self))).syncNextObject: syncing dogs, reminders, logs, triggers, and contacts"
            )
            helperSyncDogsRemindersLogsTriggers()
            return
        }

        // We have finished syncing everything. Push an update to the MainTabBarVC with the update dogManager
        HoundLogger.Storage.Offline.operations.debug(
            "\(String(describing: type(of: self))).syncNextObject: sync completed"
        )
        notifyDogManagerUpdate()

        isSyncInProgress = false
        queueManager.fulfill(with: .syncCompleted)
    }
}
