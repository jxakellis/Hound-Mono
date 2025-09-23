//
//  OfflineModeManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/15/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

private final class OfflineModeNetworkingMock: OfflineModeNetworking {

    private(set) var getUserCalls = 0
    private var getUserCompletions: [(RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var updateUserCalls = 0
    private var updateUserCompletions: [(RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var getFamilyCalls = 0
    private var getFamilyCompletions: [(RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var getDogManagerCalls: [DogManager] = []
    private var getDogManagerCompletions: [(DogManager?, RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var deleteDogCalls: [UUID] = []
    private var deleteDogCompletions: [(RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var deleteReminderCalls: [(UUID, [UUID])] = []
    private var deleteReminderCompletions: [(RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var deleteLogCalls: [(UUID, [UUID])] = []
    private var deleteLogCompletions: [(RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var deleteTriggerCalls: [(UUID, [UUID])] = []
    private var deleteTriggerCompletions: [(RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var deleteContactCalls: [(UUID, [UUID])] = []
    private var deleteContactCompletions: [(RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var createDogCalls: [Dog] = []
    private var createDogCompletions: [(Dog?, RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var updateDogCalls: [Dog] = []
    private var updateDogCompletions: [(Dog?, RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var createReminderCalls: [(UUID, [Reminder])] = []
    private var createReminderCompletions: [([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var updateReminderCalls: [(UUID, [Reminder])] = []
    private var updateReminderCompletions: [([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var createLogCalls: [(UUID, [Log])] = []
    private var createLogCompletions: [([Log], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var updateLogCalls: [(UUID, [Log])] = []
    private var updateLogCompletions: [([Log], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var createTriggerCalls: [(UUID, [Trigger])] = []
    private var createTriggerCompletions: [([Trigger], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var updateTriggerCalls: [(UUID, [Trigger])] = []
    private var updateTriggerCompletions: [([Trigger], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var createContactCalls: [(UUID, [DogContact])] = []
    private var createContactCompletions: [([DogContact], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    private(set) var updateContactCalls: [(UUID, [DogContact])] = []
    private var updateContactCompletions: [([DogContact], RequestUtils.ResponseStatusType, HoundError?) -> Void] = []

    func getUser(completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void) {
        getUserCalls += 1
        getUserCompletions.append(completion)
    }

    func completeGetUser(status: RequestUtils.ResponseStatusType, error: HoundError? = nil, at index: Int = 0) {
        guard getUserCompletions.indices.contains(index) else { return }
        let completion = getUserCompletions.remove(at: index)
        completion(status, error)
    }

    func updateUser(body _: JSONRequestBody, completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void) {
        updateUserCalls += 1
        updateUserCompletions.append(completion)
    }

    func completeUpdateUser(status: RequestUtils.ResponseStatusType, error: HoundError? = nil, at index: Int = 0) {
        guard updateUserCompletions.indices.contains(index) else { return }
        let completion = updateUserCompletions.remove(at: index)
        completion(status, error)
    }

    func getFamily(completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void) {
        getFamilyCalls += 1
        getFamilyCompletions.append(completion)
    }

    func completeGetFamily(status: RequestUtils.ResponseStatusType, error: HoundError? = nil, at index: Int = 0) {
        guard getFamilyCompletions.indices.contains(index) else { return }
        let completion = getFamilyCompletions.remove(at: index)
        completion(status, error)
    }

    func getDogManager(
        dogManager: DogManager,
        completion: @escaping (DogManager?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        getDogManagerCalls.append(dogManager)
        getDogManagerCompletions.append(completion)
    }

    func completeGetDogManager(
        dogManager: DogManager?,
        status: RequestUtils.ResponseStatusType,
        error: HoundError? = nil,
        at index: Int = 0
    ) {
        guard getDogManagerCompletions.indices.contains(index) else { return }
        let completion = getDogManagerCompletions.remove(at: index)
        completion(dogManager, status, error)
    }

    func deleteDog(dogUUID: UUID, completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void) {
        deleteDogCalls.append(dogUUID)
        deleteDogCompletions.append(completion)
    }

    func completeDeleteDog(status: RequestUtils.ResponseStatusType, error: HoundError? = nil, at index: Int = 0) {
        guard deleteDogCompletions.indices.contains(index) else { return }
        let completion = deleteDogCompletions.remove(at: index)
        completion(status, error)
    }

    func deleteReminders(
        dogUUID: UUID,
        reminderUUIDs: [UUID],
        completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        deleteReminderCalls.append((dogUUID, reminderUUIDs))
        deleteReminderCompletions.append(completion)
    }

    func completeDeleteReminders(status: RequestUtils.ResponseStatusType, error: HoundError? = nil, at index: Int = 0) {
        guard deleteReminderCompletions.indices.contains(index) else { return }
        let completion = deleteReminderCompletions.remove(at: index)
        completion(status, error)
    }

    func deleteLogs(
        dogUUID: UUID,
        logUUIDs: [UUID],
        completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        deleteLogCalls.append((dogUUID, logUUIDs))
        deleteLogCompletions.append(completion)
    }

    func completeDeleteLogs(status: RequestUtils.ResponseStatusType, error: HoundError? = nil, at index: Int = 0) {
        guard deleteLogCompletions.indices.contains(index) else { return }
        let completion = deleteLogCompletions.remove(at: index)
        completion(status, error)
    }

    func deleteTriggers(
        dogUUID: UUID,
        triggerUUIDs: [UUID],
        completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        deleteTriggerCalls.append((dogUUID, triggerUUIDs))
        deleteTriggerCompletions.append(completion)
    }

    func completeDeleteTriggers(status: RequestUtils.ResponseStatusType, error: HoundError? = nil, at index: Int = 0) {
        guard deleteTriggerCompletions.indices.contains(index) else { return }
        let completion = deleteTriggerCompletions.remove(at: index)
        completion(status, error)
    }

    func deleteContacts(
        dogUUID: UUID,
        contactUUIDs: [UUID],
        completion: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        deleteContactCalls.append((dogUUID, contactUUIDs))
        deleteContactCompletions.append(completion)
    }

    func completeDeleteContacts(status: RequestUtils.ResponseStatusType, error: HoundError? = nil, at index: Int = 0) {
        guard deleteContactCompletions.indices.contains(index) else { return }
        let completion = deleteContactCompletions.remove(at: index)
        completion(status, error)
    }

    func createDog(
        dog: Dog,
        completion: @escaping (Dog?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        createDogCalls.append(dog)
        createDogCompletions.append(completion)
    }

    func completeCreateDog(
        dog: Dog?,
        status: RequestUtils.ResponseStatusType,
        error: HoundError? = nil,
        at index: Int = 0
    ) {
        guard createDogCompletions.indices.contains(index) else { return }
        let completion = createDogCompletions.remove(at: index)
        completion(dog, status, error)
    }

    func updateDog(
        dog: Dog,
        completion: @escaping (Dog?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        updateDogCalls.append(dog)
        updateDogCompletions.append(completion)
    }

    func completeUpdateDog(
        dog: Dog?,
        status: RequestUtils.ResponseStatusType,
        error: HoundError? = nil,
        at index: Int = 0
    ) {
        guard updateDogCompletions.indices.contains(index) else { return }
        let completion = updateDogCompletions.remove(at: index)
        completion(dog, status, error)
    }

    func createReminders(
        dogUUID: UUID,
        reminders: [Reminder],
        completion: @escaping ([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        createReminderCalls.append((dogUUID, reminders))
        createReminderCompletions.append(completion)
    }

    func completeCreateReminders(
        reminders: [Reminder],
        status: RequestUtils.ResponseStatusType,
        error: HoundError? = nil,
        at index: Int = 0
    ) {
        guard createReminderCompletions.indices.contains(index) else { return }
        let completion = createReminderCompletions.remove(at: index)
        completion(reminders, status, error)
    }

    func updateReminders(
        dogUUID: UUID,
        reminders: [Reminder],
        completion: @escaping ([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        updateReminderCalls.append((dogUUID, reminders))
        updateReminderCompletions.append(completion)
    }

    func completeUpdateReminders(
        reminders: [Reminder],
        status: RequestUtils.ResponseStatusType,
        error: HoundError? = nil,
        at index: Int = 0
    ) {
        guard updateReminderCompletions.indices.contains(index) else { return }
        let completion = updateReminderCompletions.remove(at: index)
        completion(reminders, status, error)
    }

    func createLogs(
        dogUUID: UUID,
        logs: [Log],
        completion: @escaping ([Log], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        createLogCalls.append((dogUUID, logs))
        createLogCompletions.append(completion)
    }

    func completeCreateLogs(
        logs: [Log],
        status: RequestUtils.ResponseStatusType,
        error: HoundError? = nil,
        at index: Int = 0
    ) {
        guard createLogCompletions.indices.contains(index) else { return }
        let completion = createLogCompletions.remove(at: index)
        completion(logs, status, error)
    }

    func updateLogs(
        dogUUID: UUID,
        logs: [Log],
        completion: @escaping ([Log], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        updateLogCalls.append((dogUUID, logs))
        updateLogCompletions.append(completion)
    }

    func completeUpdateLogs(
        logs: [Log],
        status: RequestUtils.ResponseStatusType,
        error: HoundError? = nil,
        at index: Int = 0
    ) {
        guard updateLogCompletions.indices.contains(index) else { return }
        let completion = updateLogCompletions.remove(at: index)
        completion(logs, status, error)
    }

    func createTriggers(
        dogUUID: UUID,
        triggers: [Trigger],
        completion: @escaping ([Trigger], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        createTriggerCalls.append((dogUUID, triggers))
        createTriggerCompletions.append(completion)
    }

    func completeCreateTriggers(
        triggers: [Trigger],
        status: RequestUtils.ResponseStatusType,
        error: HoundError? = nil,
        at index: Int = 0
    ) {
        guard createTriggerCompletions.indices.contains(index) else { return }
        let completion = createTriggerCompletions.remove(at: index)
        completion(triggers, status, error)
    }

    func updateTriggers(
        dogUUID: UUID,
        triggers: [Trigger],
        completion: @escaping ([Trigger], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        updateTriggerCalls.append((dogUUID, triggers))
        updateTriggerCompletions.append(completion)
    }

    func completeUpdateTriggers(
        triggers: [Trigger],
        status: RequestUtils.ResponseStatusType,
        error: HoundError? = nil,
        at index: Int = 0
    ) {
        guard updateTriggerCompletions.indices.contains(index) else { return }
        let completion = updateTriggerCompletions.remove(at: index)
        completion(triggers, status, error)
    }

    func createContacts(
        dogUUID: UUID,
        contacts: [DogContact],
        completion: @escaping ([DogContact], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        createContactCalls.append((dogUUID, contacts))
        createContactCompletions.append(completion)
    }

    func completeCreateContacts(
        contacts: [DogContact],
        status: RequestUtils.ResponseStatusType,
        error: HoundError? = nil,
        at index: Int = 0
    ) {
        guard createContactCompletions.indices.contains(index) else { return }
        let completion = createContactCompletions.remove(at: index)
        completion(contacts, status, error)
    }

    func updateContacts(
        dogUUID: UUID,
        contacts: [DogContact],
        completion: @escaping ([DogContact], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) {
        updateContactCalls.append((dogUUID, contacts))
        updateContactCompletions.append(completion)
    }

    func completeUpdateContacts(
        contacts: [DogContact],
        status: RequestUtils.ResponseStatusType,
        error: HoundError? = nil,
        at index: Int = 0
    ) {
        guard updateContactCompletions.indices.contains(index) else { return }
        let completion = updateContactCompletions.remove(at: index)
        completion(contacts, status, error)
    }
}

private final class OfflineModeAppStateQueueMock: OfflineModeAppStateQueueHandling {
    private(set) var enqueuedBehaviors: [AppReadyBehavior] = []
    private(set) var tasks: [() -> Void] = []
    var shouldExecuteImmediately = true

    func enqueue(behavior: AppReadyBehavior, _ task: @escaping () -> Void) {
        enqueuedBehaviors.append(behavior)
        tasks.append(task)
        if shouldExecuteImmediately {
            task()
        }
    }

    func execute(at index: Int = 0) {
        guard tasks.indices.contains(index) else { return }
        tasks[index]()
    }
}

private final class OfflineModeConnectivityQueueMock: OfflineModeConnectivityQueueHandling {
    private(set) var enqueuedBehaviors: [ConnectivityQueueBehavior] = []
    private(set) var enqueuedTimeouts: [TimeInterval?] = []
    private(set) var tasks: [() -> Void] = []
    var shouldExecuteImmediately = true

    func enqueue(
        connectivityBehavior: ConnectivityQueueBehavior,
        timeout: TimeInterval?,
        _ task: @escaping () -> Void
    ) {
        enqueuedBehaviors.append(connectivityBehavior)
        enqueuedTimeouts.append(timeout)
        tasks.append(task)
        if shouldExecuteImmediately {
            task()
        }
    }

    func execute(at index: Int = 0) {
        guard tasks.indices.contains(index) else { return }
        tasks[index]()
    }
}

private final class OfflineModeBannerQueueMock: OfflineModeBannerQueueing {
    private(set) var messages: [(title: String, subtitle: String?)] = []

    func enqueueOfflineModeBanner(title: String, subtitle: String?) {
        messages.append((title, subtitle))
    }
}

private final class OfflineModeMainQueueMock: OfflineModeMainQueueScheduling {
    var isMainThread: Bool = true
    private(set) var asyncBlocks: [() -> Void] = []
    private(set) var asyncAfterBlocks: [(delay: TimeInterval, block: () -> Void)] = []
    var shouldExecuteAsyncImmediately = true
    var shouldExecuteAsyncAfterImmediately = true

    func async(_ block: @escaping () -> Void) {
        asyncBlocks.append(block)
        if shouldExecuteAsyncImmediately {
            block()
        }
    }

    func async(after delay: TimeInterval, _ block: @escaping () -> Void) {
        asyncAfterBlocks.append((delay, block))
        if shouldExecuteAsyncAfterImmediately {
            block()
        }
    }

    func executeAsync(at index: Int = 0) {
        guard asyncBlocks.indices.contains(index) else { return }
        asyncBlocks[index]()
    }

    func executeAsyncAfter(at index: Int = 0) {
        guard asyncAfterBlocks.indices.contains(index) else { return }
        asyncAfterBlocks[index].block()
    }
}

private final class OfflineModeQueueMock: OfflineModeQueueHandling {
    private(set) var enqueuedBehaviors: [OfflineModeManager.OfflineModeCheckBehavior] = []
    private var queuedRequests: [(OfflineModeManager.OfflineModeCheckBehavior, OfflineModeManager.OfflineModeCheckCompletion)] = []
    private(set) var fulfilledEvents: [OfflineModeManager.OfflineModeCheckEvent] = []

    func enqueue(
        behavior: OfflineModeManager.OfflineModeCheckBehavior,
        completion: @escaping OfflineModeManager.OfflineModeCheckCompletion
    ) {
        enqueuedBehaviors.append(behavior)
        queuedRequests.append((behavior, completion))
    }

    func fulfill(with event: OfflineModeManager.OfflineModeCheckEvent) {
        fulfilledEvents.append(event)

        guard queuedRequests.isEmpty == false else { return }

        var remainingRequests: [(OfflineModeManager.OfflineModeCheckBehavior, OfflineModeManager.OfflineModeCheckCompletion)] = []
        var completionsToExecute: [OfflineModeManager.OfflineModeCheckCompletion] = []

        for (behavior, completion) in queuedRequests {
            if behavior.shouldResolve(for: event) {
                completionsToExecute.append(completion)
            }
            else {
                remainingRequests.append((behavior, completion))
            }
        }

        queuedRequests = remainingRequests

        completionsToExecute.forEach { $0(event) }
    }
}

private final class OfflineModeConnectivityStatusProviderMock: OfflineModeConnectivityStatusProviding {
    var connectivityStatus: ConnectivityStatus = .connected
}

private final class OfflineModeDogManagerStoreMock: OfflineModeDogManagerStoring {
    var dogManager: DogManager?
}

private final class OfflineModeManagerDelegateMock: OfflineModeManagerDelegate {
    private(set) var receivedDogManagers: [DogManager] = []
    private(set) var receivedSenders: [Sender] = []

    func didUpdateDogManager(sender: Sender, dogManager: DogManager) {
        receivedSenders.append(sender)
        receivedDogManagers.append(dogManager)
    }
}

private final class UnknownOfflineModeDeletedObject: OfflineModeDeletedObject {}

private struct SyncFixture {
    let identifier: UUID
}

private struct OfflineModeManagerTestEnvironment {
    let networking = OfflineModeNetworkingMock()
    let appStateQueue = OfflineModeAppStateQueueMock()
    let connectivityQueue = OfflineModeConnectivityQueueMock()
    let bannerQueue = OfflineModeBannerQueueMock()
    let mainQueue = OfflineModeMainQueueMock()
    let dogManagerStore = OfflineModeDogManagerStoreMock()
    let queueManager = OfflineModeQueueMock()
    let connectivityStatusProvider = OfflineModeConnectivityStatusProviderMock()

    func makeManager(delay: TimeInterval = OfflineModeManager.Default.delayBeforeAttemptingToSyncAgain) -> OfflineModeManager {
        return OfflineModeManager(
            dependencies: OfflineModeManagerDependencies(
                networking: networking,
                appStateQueue: appStateQueue,
                connectivityQueue: connectivityQueue,
                bannerQueue: bannerQueue,
                mainQueue: mainQueue,
                dogManagerStore: dogManagerStore,
                queueManager: queueManager,
                connectivityStatusProvider: connectivityStatusProvider
            ),
            delayBeforeAttemptingToSyncAgain: delay
        )
    }
}

final class OfflineModeManagerTests: XCTestCase {

    private enum TestConstant {
        static let retryDelay: TimeInterval = 4.0
        static let initialTimestamp: TimeInterval = 1_700_000_000
        static let secondaryTimestamp: TimeInterval = 1_700_000_050
        static let tertiaryTimestamp: TimeInterval = 1_700_000_100
        static let quaternaryTimestamp: TimeInterval = 1_700_000_150
        static let updatedDogName = "Updated Pup"
        static let createdDogName = "Created Pup"
        static let reminderIdentifier = 21
                static let createdReminderActionName = "Created Reminder"
                static let updatedReminderActionName = "Updated Reminder"
                static let initialReminderActionName = "Initial Reminder"
    }

    func testCheckForSyncDoesNothingWhenSyncNotNeeded() {
        let environment = OfflineModeManagerTestEnvironment()
        environment.mainQueue.isMainThread = true
        let manager = environment.makeManager()

        var receivedEvents: [OfflineModeManager.OfflineModeCheckEvent] = []
        manager.checkForSync(behavior: .waitForSyncCompletionOrSyncNotNeeded) { event in
            receivedEvents.append(event)
        }

        XCTAssertFalse(manager.hasActiveOrPendingSync)
        XCTAssertTrue(environment.appStateQueue.enqueuedBehaviors.isEmpty)
        XCTAssertTrue(environment.connectivityQueue.enqueuedBehaviors.isEmpty)
        XCTAssertTrue(environment.bannerQueue.messages.isEmpty)
        XCTAssertEqual(environment.networking.getUserCalls, 0)
        XCTAssertFalse(manager.hasDisplayedOfflineModeBanner)
        XCTAssertEqual(receivedEvents, [.syncNotNeeded])
        XCTAssertEqual(environment.queueManager.fulfilledEvents, [.syncNotNeeded])
    }

    func testCheckForSyncQueuesWorkAndCompletesSync() {
        let environment = OfflineModeManagerTestEnvironment()
        environment.mainQueue.isMainThread = true
        environment.connectivityStatusProvider.connectivityStatus = .notConnected
        let manager = environment.makeManager()
        let delegate = OfflineModeManagerDelegateMock()
        manager.delegate = delegate

        environment.dogManagerStore.dogManager = DogManager()

        manager.didGetNoResponse(type: .userRequestGet)
        XCTAssertTrue(manager.hasActiveOrPendingSync)

        var receivedEvents: [OfflineModeManager.OfflineModeCheckEvent] = []
        manager.checkForSync(behavior: .waitForSyncCompletion) { event in
            receivedEvents.append(event)
        }

        XCTAssertTrue(manager.hasActiveOrPendingSync)
        XCTAssertEqual(environment.bannerQueue.messages.count, 1)
        XCTAssertEqual(environment.bannerQueue.messages.first?.title, Constant.Visual.BannerText.infoEnteredOfflineModeTitle)
        XCTAssertEqual(environment.appStateQueue.enqueuedBehaviors, [.requireAppActive])
        XCTAssertEqual(environment.connectivityQueue.enqueuedBehaviors, [.waitForConnected])
        XCTAssertEqual(environment.networking.getUserCalls, 1)
        XCTAssertEqual(environment.queueManager.enqueuedBehaviors, [.waitForSyncCompletion])
        XCTAssertTrue(receivedEvents.isEmpty)

        environment.networking.completeGetUser(status: .successResponse)

        XCTAssertFalse(manager.hasActiveOrPendingSync)
        XCTAssertEqual(environment.networking.getUserCalls, 1)
        XCTAssertEqual(delegate.receivedDogManagers.count, 1)
        XCTAssertTrue(delegate.receivedDogManagers.first === environment.dogManagerStore.dogManager)
        XCTAssertEqual(receivedEvents, [.syncCompleted])
        XCTAssertEqual(environment.queueManager.fulfilledEvents.last, .syncCompleted)
    }

    func testCheckForSyncDoesNotQueueWhileAlreadySyncing() {
        let environment = OfflineModeManagerTestEnvironment()
        environment.mainQueue.isMainThread = true
        environment.connectivityStatusProvider.connectivityStatus = .notConnected
        let manager = environment.makeManager()

        manager.didGetNoResponse(type: .userRequestGet)
        manager.checkForSync(behavior: .waitForSyncCompletion)

        XCTAssertEqual(environment.bannerQueue.messages.count, 1)
        XCTAssertEqual(environment.appStateQueue.enqueuedBehaviors.count, 1)
        XCTAssertEqual(environment.connectivityQueue.enqueuedBehaviors.count, 1)
        XCTAssertEqual(environment.networking.getUserCalls, 1)
        XCTAssertTrue(manager.hasDisplayedOfflineModeBanner)

        manager.checkForSync(behavior: .waitForSyncCompletion)

        XCTAssertEqual(environment.bannerQueue.messages.count, 1)
        XCTAssertEqual(environment.appStateQueue.enqueuedBehaviors.count, 1)
        XCTAssertEqual(environment.connectivityQueue.enqueuedBehaviors.count, 1)
        XCTAssertEqual(environment.networking.getUserCalls, 1)
    }

    func testCheckForSyncDispatchesWhenNotOnMainThread() {
        let environment = OfflineModeManagerTestEnvironment()
        environment.mainQueue.isMainThread = false
        environment.mainQueue.shouldExecuteAsyncImmediately = false
        environment.appStateQueue.shouldExecuteImmediately = false
        let manager = environment.makeManager()

        manager.didGetNoResponse(type: .userRequestGet)
        manager.checkForSync(behavior: .waitForSyncCompletion)

        XCTAssertEqual(environment.mainQueue.asyncBlocks.count, 1)
        XCTAssertTrue(environment.appStateQueue.enqueuedBehaviors.isEmpty)

        environment.mainQueue.isMainThread = true
        environment.mainQueue.executeAsync()

        XCTAssertEqual(environment.appStateQueue.enqueuedBehaviors, [.requireAppActive])
    }

    func testCheckForSyncReturnsConnectivityUnavailableImmediately() {
        let environment = OfflineModeManagerTestEnvironment()
        environment.mainQueue.isMainThread = true
        environment.connectivityQueue.shouldExecuteImmediately = false
        environment.connectivityStatusProvider.connectivityStatus = .notConnected
        environment.dogManagerStore.dogManager = DogManager()
        let manager = environment.makeManager()

        manager.didGetNoResponse(type: .userRequestGet)

        var receivedEvents: [OfflineModeManager.OfflineModeCheckEvent] = []
        manager.checkForSync(behavior: .waitForSyncCompletionOrConnectivityUnavailable) { event in
            receivedEvents.append(event)
        }

        XCTAssertEqual(receivedEvents, [.connectivityUnavailable])
        XCTAssertTrue(environment.queueManager.enqueuedBehaviors.isEmpty)
        XCTAssertTrue(manager.hasActiveOrPendingSync)
        XCTAssertEqual(environment.connectivityQueue.enqueuedBehaviors, [.waitForConnected])
        XCTAssertEqual(environment.queueManager.fulfilledEvents, [.connectivityUnavailable])
    }

    func testCheckForSyncWaitsWhenConnectivityUnavailableAndBehaviorExcludesEvent() {
        let environment = OfflineModeManagerTestEnvironment()
        environment.mainQueue.isMainThread = true
        environment.connectivityQueue.shouldExecuteImmediately = false
        environment.connectivityStatusProvider.connectivityStatus = .notConnected
        let manager = environment.makeManager()

        manager.didGetNoResponse(type: .userRequestGet)

        var receivedEvents: [OfflineModeManager.OfflineModeCheckEvent] = []
        manager.checkForSync(behavior: .waitForSyncCompletion) { event in
            receivedEvents.append(event)
        }

        XCTAssertTrue(receivedEvents.isEmpty)
        XCTAssertEqual(environment.queueManager.enqueuedBehaviors, [.waitForSyncCompletion])
        XCTAssertEqual(environment.connectivityQueue.enqueuedBehaviors, [.waitForConnected])
        XCTAssertTrue(environment.queueManager.fulfilledEvents.isEmpty)
        XCTAssertTrue(manager.hasActiveOrPendingSync)

        environment.connectivityQueue.execute()
        environment.networking.completeGetUser(status: .successResponse)

        XCTAssertEqual(environment.queueManager.fulfilledEvents.last, .syncCompleted)
    }

    func testCheckForSyncReturnsCompletionWhenExistingSyncFinishes() {
        let environment = OfflineModeManagerTestEnvironment()
        environment.mainQueue.isMainThread = true
        environment.connectivityQueue.shouldExecuteImmediately = false
        let manager = environment.makeManager()

        manager.didGetNoResponse(type: .userRequestGet)
        manager.checkForSync(behavior: .waitForSyncCompletion)

        var receivedEvents: [OfflineModeManager.OfflineModeCheckEvent] = []
        manager.checkForSync(behavior: .waitForSyncCompletion) { event in
            receivedEvents.append(event)
        }

        XCTAssertTrue(receivedEvents.isEmpty)
        XCTAssertEqual(environment.queueManager.enqueuedBehaviors, [.waitForSyncCompletion])
        XCTAssertTrue(manager.hasActiveOrPendingSync)

        environment.connectivityQueue.execute()
        XCTAssertEqual(environment.networking.getUserCalls, 1)

        environment.networking.completeGetUser(status: .successResponse)

        XCTAssertEqual(receivedEvents, [.syncCompleted])
        XCTAssertEqual(environment.queueManager.fulfilledEvents.last, .syncCompleted)
    }

    func testCheckForSyncDeliversCompletionsInFIFOOrder() {
        let environment = OfflineModeManagerTestEnvironment()
        environment.mainQueue.isMainThread = true
        environment.dogManagerStore.dogManager = DogManager()
        let manager = environment.makeManager()

        manager.didGetNoResponse(type: .userRequestGet)

        var firstEvents: [OfflineModeManager.OfflineModeCheckEvent] = []
        manager.checkForSync(behavior: .waitForSyncCompletion) { event in
            firstEvents.append(event)
        }

        var secondEvents: [OfflineModeManager.OfflineModeCheckEvent] = []
        manager.checkForSync(behavior: .waitForSyncCompletion) { event in
            secondEvents.append(event)
        }

        XCTAssertEqual(environment.queueManager.enqueuedBehaviors, [.waitForSyncCompletion, .waitForSyncCompletion])
        XCTAssertTrue(firstEvents.isEmpty)
        XCTAssertTrue(secondEvents.isEmpty)

        environment.networking.completeGetUser(status: .successResponse)

        XCTAssertEqual(firstEvents, [.syncCompleted])
        XCTAssertEqual(secondEvents, [.syncCompleted])
        XCTAssertEqual(environment.queueManager.fulfilledEvents.last, .syncCompleted)
    }

    func testShouldContinueSyncNoResponseSchedulesRetry() {
        let environment = OfflineModeManagerTestEnvironment()
        environment.mainQueue.shouldExecuteAsyncAfterImmediately = false
        environment.appStateQueue.shouldExecuteImmediately = true
        environment.connectivityQueue.shouldExecuteImmediately = true
        environment.mainQueue.isMainThread = true

        let manager = environment.makeManager(delay: TestConstant.retryDelay)
        manager.didGetNoResponse(type: .userRequestGet)
        manager.checkForSync(behavior: .waitForSyncCompletion)

        environment.networking.completeGetUser(status: .noResponse)

        XCTAssertTrue(manager.hasActiveOrPendingSync)
        XCTAssertEqual(environment.mainQueue.asyncAfterBlocks.count, 1)
        XCTAssertEqual(environment.mainQueue.asyncAfterBlocks.first?.delay, TestConstant.retryDelay)

        let initialAppStateEnqueueCount = environment.appStateQueue.enqueuedBehaviors.count

        environment.mainQueue.executeAsyncAfter()

        XCTAssertEqual(environment.appStateQueue.enqueuedBehaviors.count, initialAppStateEnqueueCount + 1)
        XCTAssertTrue(manager.hasActiveOrPendingSync)
    }

    func testCheckForSyncResetsBannerAfterSyncCompletes() {
        let environment = OfflineModeManagerTestEnvironment()
        environment.mainQueue.isMainThread = true
        environment.dogManagerStore.dogManager = DogManager()
        environment.connectivityStatusProvider.connectivityStatus = .notConnected
        let manager = environment.makeManager()

        manager.didGetNoResponse(type: .userRequestGet)
        manager.checkForSync(behavior: .waitForSyncCompletion)

        XCTAssertTrue(manager.hasDisplayedOfflineModeBanner)

        environment.networking.completeGetUser(status: .successResponse)

        XCTAssertFalse(manager.hasActiveOrPendingSync)
        XCTAssertFalse(manager.hasDisplayedOfflineModeBanner)
    }

    func testAddDeletedObjectToQueueSortingAndDeduplication() {
        let environment = OfflineModeManagerTestEnvironment()
        let manager = environment.makeManager()

        let dogUUID = UUID()
        let reminderUUID = UUID()
        let logUUID = UUID()
        let triggerUUID = UUID()
        let contactUUID = UUID()

        let dogEarlier = OfflineModeDeletedDog(
            dogUUID: dogUUID,
            deletedDate: Date(timeIntervalSince1970: TestConstant.initialTimestamp)
        )
        let dogLater = OfflineModeDeletedDog(
            dogUUID: dogUUID,
            deletedDate: Date(timeIntervalSince1970: TestConstant.tertiaryTimestamp)
        )
        let reminder = OfflineModeDeletedReminder(
            dogUUID: dogUUID,
            reminderUUID: reminderUUID,
            deletedDate: Date(timeIntervalSince1970: TestConstant.secondaryTimestamp)
        )
        let reminderLater = OfflineModeDeletedReminder(
            dogUUID: dogUUID,
            reminderUUID: UUID(),
            deletedDate: Date(timeIntervalSince1970: TestConstant.quaternaryTimestamp)
        )
        let log = OfflineModeDeletedLog(
            dogUUID: dogUUID,
            logUUID: logUUID,
            deletedDate: Date(timeIntervalSince1970: TestConstant.initialTimestamp)
        )
        let trigger = OfflineModeDeletedTrigger(
            dogUUID: dogUUID,
            triggerUUID: triggerUUID,
            deletedDate: Date(timeIntervalSince1970: TestConstant.secondaryTimestamp)
        )
        let contact = OfflineModeDeletedDogContact(
            dogUUID: dogUUID,
            contactUUID: contactUUID,
            deletedDate: Date(timeIntervalSince1970: TestConstant.secondaryTimestamp)
        )

        manager.addDeletedObjectToQueue(object: log)
        manager.addDeletedObjectToQueue(object: dogLater)
        manager.addDeletedObjectToQueue(object: reminderLater)
        manager.addDeletedObjectToQueue(object: reminder)
        manager.addDeletedObjectToQueue(object: dogEarlier)
        manager.addDeletedObjectToQueue(object: trigger)
        manager.addDeletedObjectToQueue(object: contact)
        manager.addDeletedObjectToQueue(object: dogEarlier)

        let objects = manager.offlineModeDeletedObjects
        XCTAssertEqual(objects.count, 7)
        XCTAssertTrue(objects[0] === dogEarlier)
        XCTAssertTrue(objects[1] === dogLater)
        XCTAssertTrue(objects[2] === reminder)
        XCTAssertTrue(objects[3] === reminderLater)
        XCTAssertTrue(objects[4] === log)
        XCTAssertTrue(objects[5] === trigger)
        XCTAssertTrue(objects[6] === contact)
    }

    func testHelperSyncDogsCreatesDogAddsToStoreAndMarksSynced() {
        let environment = OfflineModeManagerTestEnvironment()
        environment.dogManagerStore.dogManager = DogManager()
        let manager = environment.makeManager()
        let delegate = OfflineModeManagerDelegateMock()
        manager.delegate = delegate

        let dog = makeDog(needsSync: true)
        let createdDog = Dog(
            dogId: 12,
            dogUUID: dog.dogUUID,
            dogName: TestConstant.createdDogName,
            offlineModeComponents: OfflineModeComponents()
        )

        manager.helperSyncDogs(syncNeededDogs: [dog])
        XCTAssertEqual(environment.networking.createDogCalls.count, 1)
        XCTAssertTrue(environment.networking.createDogCalls.first === dog)

        environment.networking.completeCreateDog(dog: createdDog, status: .successResponse)

        XCTAssertFalse(dog.offlineModeComponents.needsSyncedWithHoundServer)
        let storedDog = environment.dogManagerStore.dogManager?.findDog(dogUUID: dog.dogUUID)
        XCTAssertEqual(storedDog?.dogName, TestConstant.createdDogName)
        XCTAssertFalse(storedDog?.offlineModeComponents.needsSyncedWithHoundServer ?? true)
        XCTAssertEqual(delegate.receivedDogManagers.count, 2)
        XCTAssertTrue(delegate.receivedDogManagers.allSatisfy { $0 === environment.dogManagerStore.dogManager })
    }

    func testHelperSyncDogsUpdatesDogAppliesReturnedDog() {
        let environment = OfflineModeManagerTestEnvironment()
        let storedDog = makeDog(dogId: 24, needsSync: false)
        storedDog.changeDogName(dogName: "Initial")
        environment.dogManagerStore.dogManager = DogManager()
        environment.dogManagerStore.dogManager?.addDog(dog: storedDog)
        let manager = environment.makeManager()

        storedDog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        let updatedDog = Dog(
            dogId: storedDog.dogId,
            dogUUID: storedDog.dogUUID,
            dogName: TestConstant.updatedDogName,
            offlineModeComponents: OfflineModeComponents()
        )

        manager.helperSyncDogs(syncNeededDogs: [storedDog])
        XCTAssertEqual(environment.networking.updateDogCalls.count, 1)
        XCTAssertTrue(environment.networking.updateDogCalls.first === storedDog)

        environment.networking.completeUpdateDog(dog: updatedDog, status: .successResponse)

        XCTAssertFalse(storedDog.offlineModeComponents.needsSyncedWithHoundServer)
        let refreshedDog = environment.dogManagerStore.dogManager?.findDog(dogUUID: storedDog.dogUUID)
        XCTAssertEqual(refreshedDog?.dogName, TestConstant.updatedDogName)
    }
    
    func testHelperSyncRemindersCreatesReminderMarksAndUpdatesStore() {
            let environment = OfflineModeManagerTestEnvironment()
            let manager = environment.makeManager()
            let delegate = OfflineModeManagerDelegateMock()
            manager.delegate = delegate

            let dog = makeDog(needsSync: false)
            let reminder = makeReminder(
                reminderId: nil,
                needsSync: true,
                customActionName: TestConstant.initialReminderActionName
            )
            dog.reminderManager.addReminder(reminder: reminder)

            let dogManager = DogManager()
            dogManager.addDog(dog: dog)
            environment.dogManagerStore.dogManager = dogManager

            manager.helperSyncReminders(syncNeededReminders: [(dog.dogUUID, reminder)])

            XCTAssertEqual(environment.networking.createReminderCalls.count, 1)
            guard let createCall = environment.networking.createReminderCalls.first else {
                XCTFail("Expected create reminders request")
                return
            }
            XCTAssertEqual(createCall.0, dog.dogUUID)
            XCTAssertEqual(createCall.1.count, 1)
            XCTAssertTrue(createCall.1.first === reminder)

            let createdReminder = Reminder(
                reminderId: TestConstant.reminderIdentifier,
                reminderUUID: reminder.reminderUUID,
                reminderCustomActionName: TestConstant.createdReminderActionName,
                offlineModeComponents: OfflineModeComponents()
            )

            environment.networking.completeCreateReminders(
                reminders: [createdReminder],
                status: .successResponse
            )

            XCTAssertFalse(reminder.offlineModeComponents.needsSyncedWithHoundServer)
            XCTAssertFalse(createdReminder.offlineModeComponents.needsSyncedWithHoundServer)

            let storedDog = environment.dogManagerStore.dogManager?.findDog(dogUUID: dog.dogUUID)
            let storedReminder = storedDog?.reminderManager.findReminder(reminderUUID: reminder.reminderUUID)
            XCTAssertEqual(storedReminder?.reminderId, TestConstant.reminderIdentifier)
            XCTAssertEqual(storedReminder?.reminderCustomActionName, TestConstant.createdReminderActionName)
            XCTAssertFalse(storedReminder?.offlineModeComponents.needsSyncedWithHoundServer ?? true)
            XCTAssertFalse(delegate.receivedDogManagers.isEmpty)
        }

        func testHelperSyncRemindersUpdatesReminderMarksAndUpdatesStore() {
            let environment = OfflineModeManagerTestEnvironment()
            let manager = environment.makeManager()
            let delegate = OfflineModeManagerDelegateMock()
            manager.delegate = delegate

            let dog = makeDog(needsSync: false)
            let reminder = makeReminder(
                reminderId: TestConstant.reminderIdentifier,
                needsSync: true,
                customActionName: TestConstant.initialReminderActionName
            )
            dog.reminderManager.addReminder(reminder: reminder)

            let dogManager = DogManager()
            dogManager.addDog(dog: dog)
            environment.dogManagerStore.dogManager = dogManager

            manager.helperSyncReminders(syncNeededReminders: [(dog.dogUUID, reminder)])

            XCTAssertEqual(environment.networking.updateReminderCalls.count, 1)
            guard let updateCall = environment.networking.updateReminderCalls.first else {
                XCTFail("Expected update reminders request")
                return
            }
            XCTAssertEqual(updateCall.0, dog.dogUUID)
            XCTAssertEqual(updateCall.1.count, 1)
            XCTAssertTrue(updateCall.1.first === reminder)

            let updatedReminder = Reminder(
                reminderId: TestConstant.reminderIdentifier,
                reminderUUID: reminder.reminderUUID,
                reminderCustomActionName: TestConstant.updatedReminderActionName,
                offlineModeComponents: OfflineModeComponents()
            )

            environment.networking.completeUpdateReminders(
                reminders: [updatedReminder],
                status: .successResponse
            )

            XCTAssertFalse(reminder.offlineModeComponents.needsSyncedWithHoundServer)
            XCTAssertFalse(updatedReminder.offlineModeComponents.needsSyncedWithHoundServer)

            let storedDog = environment.dogManagerStore.dogManager?.findDog(dogUUID: dog.dogUUID)
            let storedReminder = storedDog?.reminderManager.findReminder(reminderUUID: reminder.reminderUUID)
            XCTAssertEqual(storedReminder?.reminderId, TestConstant.reminderIdentifier)
            XCTAssertEqual(storedReminder?.reminderCustomActionName, TestConstant.updatedReminderActionName)
            XCTAssertFalse(storedReminder?.offlineModeComponents.needsSyncedWithHoundServer ?? true)
            XCTAssertFalse(delegate.receivedDogManagers.isEmpty)
        }

    func testMarkRequestedObjectsAsSyncedOnlyMarksMatchingIdentifiers() {
        let environment = OfflineModeManagerTestEnvironment()
        let manager = environment.makeManager()

        let first = SyncFixture(identifier: UUID())
        let second = SyncFixture(identifier: UUID())
        let third = SyncFixture(identifier: UUID())

        var markedIdentifiers: [UUID] = []
        manager.markRequestedObjectsAsSynced(
            [first, second],
            using: [second, third],
            identifier: \SyncFixture.identifier
        ) { matched in
            markedIdentifiers = matched.map(\SyncFixture.identifier)
        }

        XCTAssertEqual(markedIdentifiers, [second.identifier])
    }

    func testMarkRequestedObjectsAsSyncedDoesNotInvokeMarkerWhenNoMatches() {
        let environment = OfflineModeManagerTestEnvironment()
        let manager = environment.makeManager()

        let first = SyncFixture(identifier: UUID())
        let second = SyncFixture(identifier: UUID())
        let unmatched = SyncFixture(identifier: UUID())

        var markerInvocations = 0
        manager.markRequestedObjectsAsSynced(
            [first, second],
            using: [],
            identifier: \SyncFixture.identifier
        ) { _ in
            markerInvocations += 1
        }

        manager.markRequestedObjectsAsSynced(
            [first, second],
            using: [unmatched],
            identifier: \SyncFixture.identifier
        ) { _ in
            markerInvocations += 1
        }

        XCTAssertEqual(markerInvocations, 0)
    }

    func testHelperSyncDeletedObjectSkipsUnknownTypes() {
        let environment = OfflineModeManagerTestEnvironment()
        environment.dogManagerStore.dogManager = DogManager()
        let manager = environment.makeManager()
        let delegate = OfflineModeManagerDelegateMock()
        manager.delegate = delegate

        let unknown = UnknownOfflineModeDeletedObject(deletedDate: Date())
        manager.offlineModeDeletedObjects = [unknown]

        manager.helperSyncDeletedObject()

        XCTAssertTrue(manager.offlineModeDeletedObjects.isEmpty)
        XCTAssertEqual(delegate.receivedDogManagers.count, 1)
    }

    func testHelperSyncDeletedDogRemovesAssociatedObjectsAndUpdatesStore() {
        let environment = OfflineModeManagerTestEnvironment()
        let dogManager = DogManager()
        let dog = makeDog(dogId: 15, needsSync: false)
        dogManager.addDog(dog: dog)
        environment.dogManagerStore.dogManager = dogManager
        let manager = environment.makeManager()
        let delegate = OfflineModeManagerDelegateMock()
        manager.delegate = delegate

        let deletedDog = OfflineModeDeletedDog(
            dogUUID: dog.dogUUID,
            deletedDate: Date(timeIntervalSince1970: TestConstant.initialTimestamp)
        )
        let deletedReminder = OfflineModeDeletedReminder(
            dogUUID: dog.dogUUID,
            reminderUUID: UUID(),
            deletedDate: Date(timeIntervalSince1970: TestConstant.secondaryTimestamp)
        )

        manager.offlineModeDeletedObjects = [deletedDog, deletedReminder]

        manager.helperSyncDeletedObject()

        XCTAssertEqual(environment.networking.deleteDogCalls, [dog.dogUUID])

        environment.networking.completeDeleteDog(status: .successResponse)

        XCTAssertTrue(manager.offlineModeDeletedObjects.isEmpty)
        XCTAssertNil(environment.dogManagerStore.dogManager?.findDog(dogUUID: dog.dogUUID))
        XCTAssertEqual(delegate.receivedDogManagers.count, 2)
        XCTAssertTrue(delegate.receivedDogManagers.allSatisfy { $0 === dogManager })
        XCTAssertEqual(environment.queueManager.fulfilledEvents.last, .syncCompleted)
        XCTAssertFalse(manager.hasActiveOrPendingSync)
    }

    func testHelperSyncGetDogManagerHandlesMissingStoreGracefully() {
        let environment = OfflineModeManagerTestEnvironment()
        let manager = environment.makeManager()

        manager.didGetNoResponse(type: .dogManagerGet)
        XCTAssertTrue(manager.hasActiveOrPendingSync)

        manager.helperSyncGetDogManager()

        XCTAssertTrue(environment.networking.getDogManagerCalls.isEmpty)
        XCTAssertFalse(manager.hasActiveOrPendingSync)
    }

    func testHelperSyncGetDogManagerUsesFetchedManager() {
        let environment = OfflineModeManagerTestEnvironment()
        environment.dogManagerStore.dogManager = DogManager()
        let manager = environment.makeManager()
        let delegate = OfflineModeManagerDelegateMock()
        manager.delegate = delegate

        manager.didGetNoResponse(type: .dogManagerGet)
        manager.helperSyncGetDogManager()

        XCTAssertEqual(environment.networking.getDogManagerCalls.count, 1)
        XCTAssertTrue(environment.networking.getDogManagerCalls.first === environment.dogManagerStore.dogManager)
        XCTAssertTrue(manager.hasActiveOrPendingSync)

        let fetchedDogManager = DogManager()
        fetchedDogManager.addDog(dog: makeDog(needsSync: false))

        environment.networking.completeGetDogManager(
            dogManager: fetchedDogManager,
            status: .successResponse
        )

        XCTAssertEqual(delegate.receivedDogManagers.count, 2)
        XCTAssertTrue(delegate.receivedDogManagers.first === fetchedDogManager)
        XCTAssertTrue(delegate.receivedDogManagers.last === environment.dogManagerStore.dogManager)
        XCTAssertFalse(manager.hasActiveOrPendingSync)
    }

    private func makeDog(dogId: Int? = nil, needsSync: Bool) -> Dog {
        let dog = Dog(
            dogId: dogId,
            dogUUID: UUID(),
            dogName: "Dog",
            offlineModeComponents: OfflineModeComponents()
        )
        if needsSync {
            dog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        }
        return dog
    }
    
    private func makeReminder(
            reminderId: Int?,
            needsSync: Bool,
            customActionName: String
        ) -> Reminder {
            let reminder = Reminder(
                reminderId: reminderId,
                reminderUUID: UUID(),
                reminderCustomActionName: customActionName,
                offlineModeComponents: OfflineModeComponents()
            )
            if needsSync {
                reminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
            }
            return reminder
        }
}
