//
//  OfflineModeManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/15/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import Foundation
import UIKit
import XCTest

private final class OfflineModeNetworkStub: OfflineModeNetworking {
    enum Call: Equatable {
        case getUser
        case updateUser
        case getFamily
        case getDogManager
        case deleteDog(UUID)
        case deleteReminders(UUID, [UUID])
        case deleteLogs(UUID, [UUID])
        case deleteTriggers(UUID, [UUID])
        case deleteContacts(UUID, [UUID])
        case createDog(UUID)
        case updateDog(UUID)
        case createReminders(UUID, [UUID])
        case updateReminders(UUID, [UUID])
        case createLogs(UUID, [UUID])
        case updateLogs(UUID, [UUID])
        case createTriggers(UUID, [UUID])
        case updateTriggers(UUID, [UUID])
        case createContacts(UUID, [UUID])
        case updateContacts(UUID, [UUID])
    }
    
    var calls: [Call] = []
    
    var getUserCompletions: [(ResponseStatusType, HoundError?) -> Void] = []
    var updateUserCompletions: [(ResponseStatusType, HoundError?) -> Void] = []
    var getFamilyCompletions: [(ResponseStatusType, HoundError?) -> Void] = []
    var getDogManagerCompletions: [(DogManager?, ResponseStatusType, HoundError?) -> Void] = []
    var deleteDogCompletions: [(ResponseStatusType, HoundError?) -> Void] = []
    var deleteRemindersCompletions: [(ResponseStatusType, HoundError?) -> Void] = []
    var deleteLogsCompletions: [(ResponseStatusType, HoundError?) -> Void] = []
    var deleteTriggersCompletions: [(ResponseStatusType, HoundError?) -> Void] = []
    var deleteContactsCompletions: [(ResponseStatusType, HoundError?) -> Void] = []
    var createDogCompletions: [(Dog?, ResponseStatusType, HoundError?) -> Void] = []
    var updateDogCompletions: [(Dog?, ResponseStatusType, HoundError?) -> Void] = []
    var createRemindersCompletions: [([Reminder], ResponseStatusType, HoundError?) -> Void] = []
    var updateRemindersCompletions: [([Reminder], ResponseStatusType, HoundError?) -> Void] = []
    var createLogsCompletions: [([Log], ResponseStatusType, HoundError?) -> Void] = []
    var updateLogsCompletions: [([Log], ResponseStatusType, HoundError?) -> Void] = []
    var createTriggersCompletions: [([Trigger], ResponseStatusType, HoundError?) -> Void] = []
    var updateTriggersCompletions: [([Trigger], ResponseStatusType, HoundError?) -> Void] = []
    var createContactsCompletions: [([DogContact], ResponseStatusType, HoundError?) -> Void] = []
    var updateContactsCompletions: [([DogContact], ResponseStatusType, HoundError?) -> Void] = []
    
    func getUser(completion: @escaping (ResponseStatusType, HoundError?) -> Void) {
        calls.append(.getUser)
        getUserCompletions.append(completion)
    }
    
    func updateUser(body _: JSONRequestBody, completion: @escaping (ResponseStatusType, HoundError?) -> Void) {
        calls.append(.updateUser)
        updateUserCompletions.append(completion)
    }
    
    func getFamily(completion: @escaping (ResponseStatusType, HoundError?) -> Void) {
        calls.append(.getFamily)
        getFamilyCompletions.append(completion)
    }
    
    func getDogManager(
        dogManager: DogManager,
        completion: @escaping (DogManager?, ResponseStatusType, HoundError?) -> Void
    ) {
        _ = dogManager
        calls.append(.getDogManager)
        getDogManagerCompletions.append(completion)
    }
    
    func deleteDog(dogUUID: UUID, completion: @escaping (ResponseStatusType, HoundError?) -> Void) {
        calls.append(.deleteDog(dogUUID))
        deleteDogCompletions.append(completion)
    }
    
    func deleteReminders(
        dogUUID: UUID,
        reminderUUIDs: [UUID],
        completion: @escaping (ResponseStatusType, HoundError?) -> Void
    ) {
        calls.append(.deleteReminders(dogUUID, reminderUUIDs))
        deleteRemindersCompletions.append(completion)
    }
    
    func deleteLogs(
        dogUUID: UUID,
        logUUIDs: [UUID],
        completion: @escaping (ResponseStatusType, HoundError?) -> Void
    ) {
        calls.append(.deleteLogs(dogUUID, logUUIDs))
        deleteLogsCompletions.append(completion)
    }
    
    func deleteTriggers(
        dogUUID: UUID,
        triggerUUIDs: [UUID],
        completion: @escaping (ResponseStatusType, HoundError?) -> Void
    ) {
        calls.append(.deleteTriggers(dogUUID, triggerUUIDs))
        deleteTriggersCompletions.append(completion)
    }
    
    func deleteContacts(
        dogUUID: UUID,
        contactUUIDs: [UUID],
        completion: @escaping (ResponseStatusType, HoundError?) -> Void
    ) {
        calls.append(.deleteContacts(dogUUID, contactUUIDs))
        deleteContactsCompletions.append(completion)
    }
    
    func createDog(
        dog: Dog,
        completion: @escaping (Dog?, ResponseStatusType, HoundError?) -> Void
    ) {
        calls.append(.createDog(dog.dogUUID))
        createDogCompletions.append(completion)
    }
    
    func updateDog(
        dog: Dog,
        completion: @escaping (Dog?, ResponseStatusType, HoundError?) -> Void
    ) {
        calls.append(.updateDog(dog.dogUUID))
        updateDogCompletions.append(completion)
    }
    
    func createReminders(
        dogUUID: UUID,
        reminders: [Reminder],
        completion: @escaping ([Reminder], ResponseStatusType, HoundError?) -> Void
    ) {
        calls.append(.createReminders(dogUUID, reminders.compactMap { $0.reminderUUID }))
        createRemindersCompletions.append(completion)
    }
    
    func updateReminders(
        dogUUID: UUID,
        reminders: [Reminder],
        completion: @escaping ([Reminder], ResponseStatusType, HoundError?) -> Void
    ) {
        calls.append(.updateReminders(dogUUID, reminders.compactMap { $0.reminderUUID }))
        updateRemindersCompletions.append(completion)
    }
    
    func createLogs(
        dogUUID: UUID,
        logs: [Log],
        completion: @escaping ([Log], ResponseStatusType, HoundError?) -> Void
    ) {
        calls.append(.createLogs(dogUUID, logs.compactMap { $0.logUUID }))
        createLogsCompletions.append(completion)
    }
    
    func updateLogs(
        dogUUID: UUID,
        logs: [Log],
        completion: @escaping ([Log], ResponseStatusType, HoundError?) -> Void
    ) {
        calls.append(.updateLogs(dogUUID, logs.compactMap { $0.logUUID }))
        updateLogsCompletions.append(completion)
    }
    
    func createTriggers(
        dogUUID: UUID,
        triggers: [Trigger],
        completion: @escaping ([Trigger], ResponseStatusType, HoundError?) -> Void
    ) {
        calls.append(.createTriggers(dogUUID, triggers.compactMap { $0.triggerUUID }))
        createTriggersCompletions.append(completion)
    }
    
    func updateTriggers(
        dogUUID: UUID,
        triggers: [Trigger],
        completion: @escaping ([Trigger], ResponseStatusType, HoundError?) -> Void
    ) {
        calls.append(.updateTriggers(dogUUID, triggers.compactMap { $0.triggerUUID }))
        updateTriggersCompletions.append(completion)
    }
    
    func createContacts(
        dogUUID: UUID,
        contacts: [DogContact],
        completion: @escaping ([DogContact], ResponseStatusType, HoundError?) -> Void
    ) {
        calls.append(.createContacts(dogUUID, contacts.compactMap { $0.contactUUID }))
        createContactsCompletions.append(completion)
    }
    
    func updateContacts(
        dogUUID: UUID,
        contacts: [DogContact],
        completion: @escaping ([DogContact], ResponseStatusType, HoundError?) -> Void
    ) {
        calls.append(.updateContacts(dogUUID, contacts.compactMap { $0.contactUUID }))
        updateContactsCompletions.append(completion)
    }
}

private final class AppReadyStub: OfflineModeAppReadyHandling {
    struct Invocation {
        let appReadyBehavior: AppReadyBehavior
        let connectivityBehavior: AppReadyConnectivityBehavior
        let task: () -> Void
    }

    private(set) var invocations: [Invocation] = []
    var shouldAutoExecute = true

    func performOnceDeterminedConnectivity(
        appReadyBehavior: AppReadyBehavior,
        connectivityBehavior: AppReadyConnectivityBehavior,
        _ task: @escaping () -> Void
    ) {
        invocations.append(
            Invocation(
                appReadyBehavior: appReadyBehavior,
                connectivityBehavior: connectivityBehavior,
                task: task
            )
        )
        if shouldAutoExecute {
            task()
        }
    }
}

private final class BannerQueueStub: OfflineModeBannerQueueing {
    private(set) var enqueued: [(String, String?)] = []
    
    func enqueueOfflineModeBanner(title: String, subtitle: String?) {
        enqueued.append((title, subtitle))
    }
}

private final class MainQueueStub: OfflineModeMainQueueScheduling {
    var isMainThread: Bool = true
    var autoExecuteAsync = true
    var autoExecuteAfter = false
    
    var asyncBlocks: [() -> Void] = []
    var asyncAfterCalls: [(TimeInterval, () -> Void)] = []
    
    func async(_ block: @escaping () -> Void) {
        asyncBlocks.append(block)
        if autoExecuteAsync {
            block()
        }
    }
    
    func async(after delay: TimeInterval, _ block: @escaping () -> Void) {
        asyncAfterCalls.append((delay, block))
        if autoExecuteAfter {
            block()
        }
    }
}

private final class DogManagerStoreStub: OfflineModeDogManagerStoring {
    var dogManager: DogManager?
}

private final class UnknownDeletedObject: OfflineModeDeletedObject {
    override init(deletedDate: Date) {
        super.init(deletedDate: deletedDate)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

private final class OfflineModeDelegateStub: OfflineModeManagerDelegate {
    private(set) var updates: [DogManager] = []
    
    func didUpdateDogManager(sender _: Sender, dogManager: DogManager) {
        updates.append(dogManager)
    }
}

private final class MainTabBarControllerStub: MainTabBarController {
    private(set) var updates: [DogManager] = []
    
    override func setDogManager(sender _: Sender, dogManager: DogManager) {
        updates.append(dogManager)
        self.dogManager = dogManager
    }
}

private extension Array {
    mutating func dequeueFirstElement() -> Element? {
        guard isEmpty == false else { return nil }
        return remove(at: startIndex)
    }
}

@discardableResult
private func expectDequeue<T>(
    _ array: inout [T],
    message: @autoclosure () -> String = "Expected to dequeue an element",
    file: StaticString = #filePath,
    line: UInt = #line
) -> T? {
    guard let element = array.dequeueFirstElement() else {
        XCTFail(message(), file: file, line: line)
        return nil
    }
    return element
}

private struct OfflineModeTestHarness {
    let network = OfflineModeNetworkStub()
    let appReady = AppReadyStub()
    let banner = BannerQueueStub()
    let mainQueue = MainQueueStub()
    let dogStore = DogManagerStoreStub()
    let manager: OfflineModeManager
    
    init(retryDelay: TimeInterval = 0.01) {
        mainQueue.autoExecuteAsync = true
        let dependencies = OfflineModeManagerDependencies(
            networking: network,
            appReadyHandler: appReady,
            bannerQueue: banner,
            mainQueue: mainQueue,
            dogManagerStore: dogStore
        )
        manager = OfflineModeManager(
            dependencies: dependencies,
            delayBeforeAttemptingToSyncAgain: retryDelay
        )
    }
}

final class OfflineModeManagerTests: XCTestCase {
    
    func testStartMonitoringSyncsFlagsInOrder() {
        let harness = OfflineModeTestHarness()
        harness.dogStore.dogManager = DogManager()
        
        harness.manager.didGetNoResponse(type: .userRequestUpdate)
        harness.manager.didGetNoResponse(type: .userRequestGet)
        harness.manager.didGetNoResponse(type: .familyRequestGet)
        harness.manager.didGetNoResponse(type: .dogManagerGet)
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.first, .updateUser)
        guard let updateCompletion = expectDequeue(&harness.network.updateUserCompletions) else { return }
        updateCompletion(.successResponse, nil)
        
        XCTAssertEqual(harness.network.calls[1], .getUser)
        guard let getUserCompletion = expectDequeue(&harness.network.getUserCompletions) else { return }
        getUserCompletion(.successResponse, nil)
        
        XCTAssertEqual(harness.network.calls[2], .getFamily)
        guard let getFamilyCompletion = expectDequeue(&harness.network.getFamilyCompletions) else { return }
        getFamilyCompletion(.successResponse, nil)
        
        XCTAssertEqual(harness.network.calls[3], .getDogManager)
        guard let getDogManagerCompletion = expectDequeue(&harness.network.getDogManagerCompletions) else { return }
        getDogManagerCompletion(DogManager(), .successResponse, nil)
        
        XCTAssertFalse(harness.manager.isSyncInProgress)
        XCTAssertEqual(harness.network.calls, [.updateUser, .getUser, .getFamily, .getDogManager])
        XCTAssertEqual(harness.banner.enqueued.count, 1)
    }
    
    func testStartMonitoringDoesNothingWhenNoSyncNeeded() {
        let harness = OfflineModeTestHarness()
        
        harness.manager.startMonitoring()
        
        XCTAssertTrue(harness.network.calls.isEmpty)
        XCTAssertTrue(harness.banner.enqueued.isEmpty)
        XCTAssertTrue(harness.appReady.invocations.isEmpty)
    }
    
    func testDogManagerSyncSkipsWhenStoreMissing() {
        let harness = OfflineModeTestHarness()
        
        harness.manager.didGetNoResponse(type: .dogManagerGet)
        harness.manager.startMonitoring()
        
        XCTAssertTrue(harness.network.calls.isEmpty)
        XCTAssertFalse(harness.manager.isSyncInProgress)
        XCTAssertEqual(harness.banner.enqueued.count, 1)
    }
    
    func testBannerDisplayedOncePerSyncCycle() {
        let harness = OfflineModeTestHarness()
        harness.dogStore.dogManager = DogManager()
        
        harness.manager.didGetNoResponse(type: .userRequestUpdate)
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.banner.enqueued.count, 1)
        
        harness.manager.startMonitoring()
        XCTAssertEqual(harness.banner.enqueued.count, 1)
        
        guard let updateCompletion = expectDequeue(&harness.network.updateUserCompletions) else { return }
        updateCompletion(.successResponse, nil)
        XCTAssertFalse(harness.manager.hasDisplayedOfflineModeBanner)
        
        harness.manager.didGetNoResponse(type: .userRequestUpdate)
        harness.manager.startMonitoring()
        XCTAssertEqual(harness.banner.enqueued.count, 2)
    }
    
    func testNoResponseSchedulesRetry() {
        let harness = OfflineModeTestHarness(retryDelay: 0.2)
        harness.dogStore.dogManager = DogManager()
        harness.mainQueue.autoExecuteAfter = false
        
        harness.manager.didGetNoResponse(type: .userRequestUpdate)
        harness.manager.startMonitoring()
        XCTAssertEqual(harness.network.calls, [.updateUser])
        
        guard let updateCompletion = expectDequeue(&harness.network.updateUserCompletions) else { return }
        updateCompletion(.noResponse, nil)
        
        XCTAssertEqual(harness.mainQueue.asyncAfterCalls.count, 1)
        guard let scheduled = expectDequeue(&harness.mainQueue.asyncAfterCalls) else { return }
        XCTAssertEqual(scheduled.0, 0.2, accuracy: 0.0001)
        XCTAssertTrue(harness.manager.isSyncInProgress)
        
        scheduled.1()
        XCTAssertEqual(harness.network.calls, [.updateUser, .updateUser])
    }
    
    func testStartMonitoringDispatchesToMainThreadWhenNeeded() {
        let harness = OfflineModeTestHarness()
        harness.mainQueue.isMainThread = false
        harness.mainQueue.autoExecuteAsync = false
        harness.dogStore.dogManager = DogManager()
        
        harness.manager.didGetNoResponse(type: .userRequestUpdate)
        harness.manager.startMonitoring()
        
        XCTAssertTrue(harness.network.calls.isEmpty)
        XCTAssertEqual(harness.mainQueue.asyncBlocks.count, 1)
        
        harness.mainQueue.isMainThread = true
        harness.mainQueue.autoExecuteAsync = true
        guard let execute = expectDequeue(&harness.mainQueue.asyncBlocks) else { return }
        execute()
        
        XCTAssertEqual(harness.network.calls.first, .updateUser)
    }
    
    func testStartMonitoringWaitsForAppReadyExecution() {
        let harness = OfflineModeTestHarness()
        harness.appReady.shouldAutoExecute = false
        harness.dogStore.dogManager = DogManager()
        
        harness.manager.didGetNoResponse(type: .userRequestUpdate)
        harness.manager.startMonitoring()

        XCTAssertTrue(harness.network.calls.isEmpty)
        XCTAssertEqual(harness.appReady.invocations.count, 1)
        XCTAssertEqual(harness.appReady.invocations.first?.appReadyBehavior, .requireAppActive)
        XCTAssertEqual(harness.appReady.invocations.first?.connectivityBehavior, .waitForActiveConnection)

        harness.appReady.invocations.first?.task()

        XCTAssertEqual(harness.network.calls.first, .updateUser)
    }
    
    func testStartMonitoringSkipsWhileAwaitingReadiness() {
            let harness = OfflineModeTestHarness()
            harness.appReady.shouldAutoExecute = false
            harness.dogStore.dogManager = DogManager()

            harness.manager.didGetNoResponse(type: .userRequestUpdate)
            harness.manager.startMonitoring()

            XCTAssertEqual(harness.appReady.invocations.count, 1)
            XCTAssertEqual(harness.banner.enqueued.count, 1)
            XCTAssertTrue(harness.network.calls.isEmpty)

            harness.manager.startMonitoring()

            XCTAssertEqual(harness.appReady.invocations.count, 1)
            XCTAssertEqual(harness.banner.enqueued.count, 1)
            XCTAssertTrue(harness.network.calls.isEmpty)

            harness.appReady.invocations.first?.task()

            XCTAssertEqual(harness.network.calls.first, .updateUser)

            guard let updateCompletion = expectDequeue(&harness.network.updateUserCompletions) else { return }
            updateCompletion(.successResponse, nil)

            XCTAssertFalse(harness.manager.isSyncInProgress)
        }
    
    func testStartMonitoringDoesNotRestartWhileSyncing() {
        let harness = OfflineModeTestHarness()
        harness.dogStore.dogManager = DogManager()
        
        harness.manager.didGetNoResponse(type: .userRequestUpdate)
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.appReady.invocations.count, 1)
        XCTAssertEqual(harness.network.calls, [.updateUser])
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.appReady.invocations.count, 1)
        XCTAssertEqual(harness.network.calls, [.updateUser])
    }
    
    func testHasActiveOrPendingSyncReflectsState() {
        let harness = OfflineModeTestHarness()
        harness.dogStore.dogManager = DogManager()
        
        XCTAssertFalse(harness.manager.hasActiveOrPendingSync)
        
        harness.manager.didGetNoResponse(type: .userRequestUpdate)
        XCTAssertTrue(harness.manager.hasActiveOrPendingSync)
        
        harness.manager.startMonitoring()
        guard let updateCompletion = expectDequeue(&harness.network.updateUserCompletions) else { return }
        updateCompletion(.successResponse, nil)
        
        XCTAssertFalse(harness.manager.hasActiveOrPendingSync)
    }
    
    func testQueuedAppReadySyncProcessesAllObjects() {
        let harness = OfflineModeTestHarness()
        harness.appReady.shouldAutoExecute = false
        
        let dogManager = DogManager()
        let dog = Dog(dogId: 7)
        dog.changeDogName(dogName: "Scout")
        dog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        
        let contact = DogContact()
        contact.contactName = "Vet"
        contact.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        dog.contactManager.addContacts(contacts: [contact])
        
        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager
        
        harness.manager.didGetNoResponse(type: .userRequestUpdate)
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.appReady.invocations.count, 1)
        XCTAssertTrue(harness.network.calls.isEmpty)
        
        harness.appReady.invocations.first?.task()
        
        XCTAssertEqual(harness.network.calls.first, .updateUser)
        
        guard let updateUser = expectDequeue(&harness.network.updateUserCompletions) else { return }
        updateUser(.successResponse, nil)
        
        XCTAssertEqual(harness.network.calls[1], .updateDog(dog.dogUUID))
        guard let updateDog = expectDequeue(&harness.network.updateDogCompletions) else { return }
        updateDog(dog, .successResponse, nil)
        
        XCTAssertEqual(harness.network.calls[2], .createContacts(dog.dogUUID, [contact.contactUUID]))
        guard let createContacts = expectDequeue(&harness.network.createContactsCompletions) else { return }
        createContacts([contact], .successResponse, nil)
        
        XCTAssertFalse(dog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertFalse(contact.offlineModeComponents.needsSyncedWithHoundServer)
    }
    
    func testAppRefreshDefersUntilOfflineSyncCompletes() {
        let harness = OfflineModeTestHarness()
        
        let dogManager: DogManager
        if let existing = harness.dogStore.dogManager {
            dogManager = existing
        }
        else {
            let manager = DogManager()
            harness.dogStore.dogManager = manager
            dogManager = manager
        }
        
        let dog = Dog(dogId: 42)
        dog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        dogManager.addDog(dog: dog)
        
        let previousShared = OfflineModeManager.shared
        OfflineModeManager.shared = harness.manager
        
        let mainTabBarController = MainTabBarControllerStub()
        mainTabBarController.dogManager = dogManager
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = mainTabBarController
        window.makeKeyAndVisible()
        mainTabBarController.loadViewIfNeeded()
        let retryDelay: TimeInterval = 0.01
        RunLoop.main.run(until: Date().addingTimeInterval(retryDelay))
        
        let originalController = MainTabBarController.mainTabBarController
        MainTabBarController.mainTabBarController = mainTabBarController
        
        let appRefresh = AppRefreshManager.shared
        appRefresh.fetchDogManagerOverride = { _, _ in
            XCTFail("Fetch should be deferred while offline sync is pending")
        }
        appRefresh.applicationStateOverride = .active
        appRefresh.pendingOfflineRetryDelayOverride = retryDelay
        
        defer {
            window.isHidden = true
            MainTabBarController.mainTabBarController = originalController
            OfflineModeManager.shared = previousShared
            appRefresh.fetchDogManagerOverride = nil
            appRefresh.applicationStateOverride = nil
            appRefresh.pendingOfflineRetryDelayOverride = nil
        }
        
        appRefresh.requestDogManagerRefresh()

        RunLoop.main.run(until: Date().addingTimeInterval(retryDelay * 5))
        XCTAssertEqual(mainTabBarController.updates.count, 0)
        XCTAssertTrue(OfflineModeManager.shared.hasActiveOrPendingSync)

        let fetchExpectation = expectation(description: "Fetch executes after offline sync clears")
        var fetchCount = 0
        appRefresh.fetchDogManagerOverride = { _, completion in
            fetchCount += 1
            completion(DogManager())
            if fetchCount == 1 {
                fetchExpectation.fulfill()
            }
        }

        dog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: nil)
        XCTAssertFalse(OfflineModeManager.shared.hasActiveOrPendingSync)

        wait(for: [fetchExpectation], timeout: 1.0)
        RunLoop.main.run(until: Date().addingTimeInterval(retryDelay * 5))

        XCTAssertEqual(fetchCount, 1)
        // TODO BUG why is main tab bar not receiving the updates? XCTAssertEqual failed: ("0") is not equal to ("1")
        XCTAssertEqual(mainTabBarController.updates.count, 1)
    }
    
    func testSyncCompletionNotifiesDelegateWithStoredManager() {
        let harness = OfflineModeTestHarness()
        harness.dogStore.dogManager = DogManager()
        let delegate = OfflineModeDelegateStub()
        harness.manager.delegate = delegate
        
        harness.manager.didGetNoResponse(type: .userRequestUpdate)
        harness.manager.startMonitoring()
        
        guard let updateCompletion = expectDequeue(&harness.network.updateUserCompletions) else { return }
        updateCompletion(.successResponse, nil)
        
        XCTAssertEqual(delegate.updates.count, 1)
        guard let updatedManager = delegate.updates.first else {
            XCTFail("Expected delegate to receive updated manager")
            return
        }
        XCTAssertTrue(updatedManager === harness.dogStore.dogManager)
    }
    
    func testStartMonitoringNotifiesDelegateAfterDogManagerFetch() {
        let harness = OfflineModeTestHarness()
        let storedManager = DogManager()
        harness.dogStore.dogManager = storedManager
        
        harness.manager.didGetNoResponse(type: .dogManagerGet)
        
        let delegate = OfflineModeDelegateStub()
        harness.manager.delegate = delegate
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.first, .getDogManager)
        guard let completion = expectDequeue(&harness.network.getDogManagerCompletions) else { return }
        let fetchedManager = DogManager()
        completion(fetchedManager, .successResponse, nil)
        
        XCTAssertEqual(harness.network.calls, [.getDogManager])
        XCTAssertEqual(delegate.updates.count, 2)
        XCTAssertTrue(delegate.updates.first === fetchedManager)
        XCTAssertTrue(delegate.updates.last === storedManager)
        XCTAssertFalse(harness.manager.isSyncInProgress)
    }
    
    func testGetDogManagerHandlesNilResponse() {
        let harness = OfflineModeTestHarness()
        let storedManager = DogManager()
        harness.dogStore.dogManager = storedManager
        
        harness.manager.didGetNoResponse(type: .dogManagerGet)
        
        let delegate = OfflineModeDelegateStub()
        harness.manager.delegate = delegate
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.first, .getDogManager)
        guard let completion = expectDequeue(&harness.network.getDogManagerCompletions) else { return }
        completion(nil, .successResponse, nil)
        
        XCTAssertEqual(harness.network.calls, [.getDogManager])
        XCTAssertEqual(delegate.updates.count, 1)
        XCTAssertTrue(delegate.updates.first === storedManager)
        XCTAssertFalse(harness.manager.isSyncInProgress)
        XCTAssertFalse(harness.manager.hasActiveOrPendingSync)
    }
    
    func testDeletedDogRemovesAssociatedObjects() {
        let harness = OfflineModeTestHarness()
        let dogUUID = UUID()
        let deletedDog = OfflineModeDeletedDog(dogUUID: dogUUID, deletedDate: Date())
        let deletedReminder = OfflineModeDeletedReminder(dogUUID: dogUUID, reminderUUID: UUID(), deletedDate: Date())
        let deletedLog = OfflineModeDeletedLog(dogUUID: dogUUID, logUUID: UUID(), deletedDate: Date())
        harness.manager.addDeletedObjectToQueue(object: deletedReminder)
        harness.manager.addDeletedObjectToQueue(object: deletedLog)
        harness.manager.addDeletedObjectToQueue(object: deletedDog)
        
        let dogManager = DogManager()
        let dog = Dog(dogUUID: dogUUID)
        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager
        
        harness.manager.startMonitoring()
        XCTAssertEqual(harness.network.calls, [.deleteDog(dogUUID)])
        
        guard let deleteCompletion = expectDequeue(&harness.network.deleteDogCompletions) else { return }
        deleteCompletion(.successResponse, nil)
        
        XCTAssertEqual(harness.network.calls.count, 1)
        XCTAssertNil(harness.dogStore.dogManager?.findDog(dogUUID: dogUUID))
        XCTAssertTrue(harness.manager.offlineModeDeletedObjects.isEmpty)
    }
    
    func testDeletedRemindersBatchPerDog() {
        let harness = OfflineModeTestHarness()
        let dogUUID = UUID()
        let uuidOne = UUID()
        let uuidTwo = UUID()
        let first = OfflineModeDeletedReminder(dogUUID: dogUUID, reminderUUID: uuidOne, deletedDate: Date(timeIntervalSince1970: 1))
        let second = OfflineModeDeletedReminder(dogUUID: dogUUID, reminderUUID: uuidTwo, deletedDate: Date(timeIntervalSince1970: 2))
        harness.manager.addDeletedObjectToQueue(object: second)
        harness.manager.addDeletedObjectToQueue(object: first)
        
        harness.dogStore.dogManager = DogManager()
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls, [.deleteReminders(dogUUID, [uuidOne, uuidTwo])])
        guard let completion = expectDequeue(&harness.network.deleteRemindersCompletions) else { return }
        completion(.successResponse, nil)
        harness.manager.startMonitoring()
        XCTAssertEqual(harness.network.calls, [.deleteReminders(dogUUID, [uuidOne, uuidTwo])])
    }
    
    func testAddDeletedObjectToQueueSkipsDuplicates() {
        let harness = OfflineModeTestHarness()
        let dogUUID = UUID()
        let reminderUUID = UUID()
        let deletedDate = Date(timeIntervalSince1970: 3)
        
        let deletion = OfflineModeDeletedReminder(
            dogUUID: dogUUID,
            reminderUUID: reminderUUID,
            deletedDate: deletedDate
        )
        
        harness.manager.addDeletedObjectToQueue(object: deletion)
        harness.manager.addDeletedObjectToQueue(
            object: OfflineModeDeletedReminder(
                dogUUID: dogUUID,
                reminderUUID: reminderUUID,
                deletedDate: deletedDate
            )
        )
        
        XCTAssertEqual(harness.manager.offlineModeDeletedObjects.count, 1)
        XCTAssertTrue(harness.manager.offlineModeDeletedObjects.first === deletion)
    }
    
    func testGetDogManagerSkipsWhenNoLocalData() {
        let harness = OfflineModeTestHarness()
        harness.dogStore.dogManager = nil
        let dogUUID = UUID()
        let reminderUUID = UUID()
        
        harness.manager.didGetNoResponse(type: .dogManagerGet)
        harness.manager.addDeletedObjectToQueue(
            object: OfflineModeDeletedReminder(dogUUID: dogUUID, reminderUUID: reminderUUID, deletedDate: Date())
        )
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.count, 1)
        XCTAssertEqual(harness.network.calls.first, .deleteReminders(dogUUID, [reminderUUID]))
        XCTAssertFalse(harness.network.calls.contains(.getDogManager))
        
        guard let completion = expectDequeue(&harness.network.deleteRemindersCompletions) else { return }
        completion(.successResponse, nil)
    }
    
    func testDeletedLogsRemoveFromDog() {
        let harness = OfflineModeTestHarness()
        let dogUUID = UUID()
        let firstLog = Log(logId: nil, logActionTypeId: 1)
        let secondLog = Log(logId: nil, logActionTypeId: 2)
        let dog = Dog(dogUUID: dogUUID)
        dog.logManager.addLogs(logs: [firstLog, secondLog], invokeDogTriggers: false)
        
        let manager = DogManager()
        manager.addDog(dog: dog)
        harness.dogStore.dogManager = manager
        
        let deletionOne = OfflineModeDeletedLog(
            dogUUID: dogUUID,
            logUUID: firstLog.logUUID,
            deletedDate: Date(timeIntervalSince1970: 1)
        )
        let deletionTwo = OfflineModeDeletedLog(
            dogUUID: dogUUID,
            logUUID: secondLog.logUUID,
            deletedDate: Date(timeIntervalSince1970: 2)
        )
        
        harness.manager.addDeletedObjectToQueue(object: deletionTwo)
        harness.manager.addDeletedObjectToQueue(object: deletionOne)
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(
            harness.network.calls.first,
            .deleteLogs(dogUUID, [firstLog.logUUID, secondLog.logUUID])
        )
        
        guard let completion = expectDequeue(&harness.network.deleteLogsCompletions) else { return }
        completion(.successResponse, nil)
        
        XCTAssertTrue(dog.logManager.dogLogs.isEmpty)
    }
    
    func testDeletedTriggersRemoveFromDog() {
        let harness = OfflineModeTestHarness()
        let dogUUID = UUID()
        let firstTrigger = Trigger(triggerType: .timeDelay)
        let secondTrigger = Trigger(triggerType: .timeDelay)
        let dog = Dog(dogUUID: dogUUID)
        dog.triggerManager.addTriggers(dogTriggers: [firstTrigger, secondTrigger])
        
        let manager = DogManager()
        manager.addDog(dog: dog)
        harness.dogStore.dogManager = manager
        
        let deletionOne = OfflineModeDeletedTrigger(
            dogUUID: dogUUID,
            triggerUUID: firstTrigger.triggerUUID,
            deletedDate: Date(timeIntervalSince1970: 1)
        )
        let deletionTwo = OfflineModeDeletedTrigger(
            dogUUID: dogUUID,
            triggerUUID: secondTrigger.triggerUUID,
            deletedDate: Date(timeIntervalSince1970: 2)
        )
        
        harness.manager.addDeletedObjectToQueue(object: deletionTwo)
        harness.manager.addDeletedObjectToQueue(object: deletionOne)
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(
            harness.network.calls.first,
            .deleteTriggers(dogUUID, [firstTrigger.triggerUUID, secondTrigger.triggerUUID])
        )
        
        guard let completion = expectDequeue(&harness.network.deleteTriggersCompletions) else { return }
        completion(.successResponse, nil)
        
        XCTAssertTrue(dog.triggerManager.dogTriggers.isEmpty)
    }
    
    func testDeletedContactsRemoveFromDog() {
        let harness = OfflineModeTestHarness()
        let dogUUID = UUID()
        let firstContact = DogContact()
        let secondContact = DogContact()
        let dog = Dog(dogUUID: dogUUID)
        dog.contactManager.addContacts(contacts: [firstContact, secondContact])
        
        let manager = DogManager()
        manager.addDog(dog: dog)
        harness.dogStore.dogManager = manager
        
        let deletionOne = OfflineModeDeletedDogContact(
            dogUUID: dogUUID,
            contactUUID: firstContact.contactUUID,
            deletedDate: Date(timeIntervalSince1970: 1)
        )
        let deletionTwo = OfflineModeDeletedDogContact(
            dogUUID: dogUUID,
            contactUUID: secondContact.contactUUID,
            deletedDate: Date(timeIntervalSince1970: 2)
        )
        
        harness.manager.addDeletedObjectToQueue(object: deletionTwo)
        harness.manager.addDeletedObjectToQueue(object: deletionOne)
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(
            harness.network.calls.first,
            .deleteContacts(dogUUID, [firstContact.contactUUID, secondContact.contactUUID])
        )
        
        guard let completion = expectDequeue(&harness.network.deleteContactsCompletions) else { return }
        completion(.successResponse, nil)
        
        XCTAssertTrue(dog.contactManager.dogContacts.isEmpty)
    }
    
    func testUpdateDogMergesExistingSubManagers() {
        let harness = OfflineModeTestHarness()
        let dogUUID = UUID()
        let dog = Dog(dogUUID: dogUUID)
        dog.dogId = 7
        dog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        
        let reminder = Reminder(reminderId: nil)
        dog.reminderManager.addReminders(reminders: [reminder])
        
        let trigger = Trigger(triggerType: .timeDelay)
        dog.triggerManager.addTriggers(dogTriggers: [trigger])
        
        let contact = DogContact()
        dog.contactManager.addContacts(contacts: [contact])
        
        let log = Log(logId: nil, logActionTypeId: 1)
        dog.logManager.addLogs(logs: [log], invokeDogTriggers: false)
        
        let manager = DogManager()
        manager.addDog(dog: dog)
        harness.dogStore.dogManager = manager
        
        harness.manager.startMonitoring()
        
        guard let updateCompletion = expectDequeue(&harness.network.updateDogCompletions) else { return }
        let serverDog = Dog(dogUUID: dogUUID)
        serverDog.dogId = dog.dogId
        updateCompletion(serverDog, .successResponse, nil)
        
        guard let storedDog = harness.dogStore.dogManager?.findDog(dogUUID: dogUUID) else {
            XCTFail("Expected dog to persist in store")
            return
        }
        
        XCTAssertEqual(storedDog.reminderManager.dogReminders.map { $0.reminderUUID }, [reminder.reminderUUID])
        XCTAssertEqual(storedDog.triggerManager.dogTriggers.map { $0.triggerUUID }, [trigger.triggerUUID])
        XCTAssertEqual(storedDog.contactManager.dogContacts.map { $0.contactUUID }, [contact.contactUUID])
        XCTAssertEqual(storedDog.logManager.dogLogs.map { $0.logUUID }, [log.logUUID])
        XCTAssertEqual(harness.network.calls, [.updateDog(dogUUID)])
    }
    
    func testDogUpdateSuccessWithNilResponseMarksLocalAsSynced() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 9)
        dog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.first, .updateDog(dog.dogUUID))
        guard let updateCompletion = expectDequeue(&harness.network.updateDogCompletions) else { return }
        updateCompletion(nil, .successResponse, nil)
        
        XCTAssertFalse(dog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertFalse(harness.manager.hasActiveOrPendingSync)
        XCTAssertEqual(harness.network.calls, [.updateDog(dog.dogUUID)])
        XCTAssertTrue(harness.dogStore.dogManager?.findDog(dogUUID: dog.dogUUID) === dog)
    }
    
    func testDogCreateSyncsDogAndUpdatesStore() {
        let harness = OfflineModeTestHarness()
        let dogUUID = UUID()
        let dog = Dog(dogUUID: dogUUID)
        dog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        
        let manager = DogManager()
        manager.addDog(dog: dog)
        harness.dogStore.dogManager = manager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.first, .createDog(dogUUID))
        guard let createCompletion = expectDequeue(&harness.network.createDogCompletions) else { return }
        
        let serverDog = Dog(dogUUID: dogUUID)
        serverDog.dogId = 42
        createCompletion(serverDog, .successResponse, nil)
        
        XCTAssertEqual(harness.network.calls, [.createDog(dogUUID)])
        XCTAssertFalse(dog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertFalse(serverDog.offlineModeComponents.needsSyncedWithHoundServer)
        guard let storedDog = harness.dogStore.dogManager?.findDog(dogUUID: dogUUID) else {
            XCTFail("Expected created dog to persist in store")
            return
        }
        XCTAssertTrue(storedDog === serverDog)
        XCTAssertEqual(storedDog.dogId, 42)
        XCTAssertFalse(harness.manager.hasActiveOrPendingSync)
    }
    
    func testDogCreateSuccessWithNilResponseMarksLocalDogSynced() {
        let harness = OfflineModeTestHarness()
        let dogUUID = UUID()
        let dog = Dog(dogUUID: dogUUID)
        dog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        
        let manager = DogManager()
        manager.addDog(dog: dog)
        harness.dogStore.dogManager = manager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.first, .createDog(dogUUID))
        guard let createCompletion = expectDequeue(&harness.network.createDogCompletions) else { return }
        createCompletion(nil, .successResponse, nil)
        
        XCTAssertEqual(harness.network.calls, [.createDog(dogUUID)])
        XCTAssertFalse(dog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertTrue(harness.dogStore.dogManager?.findDog(dogUUID: dogUUID) === dog)
        XCTAssertFalse(harness.manager.hasActiveOrPendingSync)
    }
    
    func testDogCreateDoesntRetriesIfServerDoesntReturnDog() {
        let harness = OfflineModeTestHarness()
        let dogUUID = UUID()
        let dog = Dog(dogUUID: dogUUID)
        dog.changeDogName(dogName: "Offline Pup")
        dog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        
        let manager = DogManager()
        manager.addDog(dog: dog)
        harness.dogStore.dogManager = manager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.first, .createDog(dogUUID))
        guard let firstCompletion = expectDequeue(&harness.network.createDogCompletions) else { return }
        
        firstCompletion(nil, .successResponse, nil)
        
        XCTAssertEqual(harness.network.calls.count, 1)
        XCTAssertEqual(harness.network.calls.last, .createDog(dogUUID))
        XCTAssertFalse(dog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(harness.network.createDogCompletions.count, 0)
    }
    
    func testDogSyncProcessesMultipleDogsInOrder() {
        let harness = OfflineModeTestHarness()
        
        let firstDog = Dog(dogUUID: UUID())
        firstDog.changeDogName(dogName: "First Local")
        firstDog.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 1)
        )
        
        let secondDog = Dog(dogUUID: UUID())
        secondDog.dogId = 7
        secondDog.changeDogName(dogName: "Second Local")
        secondDog.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 2)
        )
        
        let manager = DogManager()
        manager.addDog(dog: firstDog)
        manager.addDog(dog: secondDog)
        harness.dogStore.dogManager = manager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.first, .createDog(firstDog.dogUUID))
        guard let createCompletion = expectDequeue(&harness.network.createDogCompletions) else { return }
        
        let serverDog = Dog(dogUUID: firstDog.dogUUID)
        serverDog.dogId = 21
        serverDog.changeDogName(dogName: "First Server")
        createCompletion(serverDog, .successResponse, nil)
        
        XCTAssertEqual(harness.network.calls[1], .updateDog(secondDog.dogUUID))
        guard let updateCompletion = expectDequeue(&harness.network.updateDogCompletions) else { return }
        
        let updatedDog = Dog(dogUUID: secondDog.dogUUID)
        updatedDog.dogId = secondDog.dogId
        updatedDog.changeDogName(dogName: "Second Server")
        updateCompletion(updatedDog, .successResponse, nil)
        
        XCTAssertEqual(
            harness.network.calls,
            [
                .createDog(firstDog.dogUUID),
                .updateDog(secondDog.dogUUID)
            ]
        )
        XCTAssertFalse(firstDog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertFalse(secondDog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(harness.dogStore.dogManager?.findDog(dogUUID: firstDog.dogUUID)?.dogId, 21)
        XCTAssertEqual(harness.dogStore.dogManager?.findDog(dogUUID: secondDog.dogUUID)?.dogName, "Second Server")
    }
    
    func testDogSyncSkipsDogsWithoutPendingChanges() {
           let harness = OfflineModeTestHarness()

           let upToDateDog = Dog(dogUUID: UUID())
           upToDateDog.dogId = 11

           let dogNeedingSync = Dog(dogUUID: UUID())
           dogNeedingSync.changeDogName(dogName: "Offline Scout")
           dogNeedingSync.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())

           let manager = DogManager()
           manager.addDog(dog: upToDateDog)
           manager.addDog(dog: dogNeedingSync)
           harness.dogStore.dogManager = manager

           harness.manager.startMonitoring()

           XCTAssertEqual(harness.network.calls.first, .createDog(dogNeedingSync.dogUUID))

           guard let createCompletion = expectDequeue(&harness.network.createDogCompletions) else { return }
           createCompletion(nil, .successResponse, nil)

           XCTAssertEqual(harness.network.calls, [.createDog(dogNeedingSync.dogUUID)])
           XCTAssertFalse(dogNeedingSync.offlineModeComponents.needsSyncedWithHoundServer)
           XCTAssertFalse(upToDateDog.offlineModeComponents.needsSyncedWithHoundServer)
       }
    
    func testCreateDogAppliesServerResponse1() {
        let harness = OfflineModeTestHarness()
        let manager = DogManager()
        let dog = Dog()
        dog.changeDogName(dogName: "Scout")
        dog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        
        let contact = DogContact()
        contact.contactName = "Vet"
        dog.contactManager.addContacts(contacts: [contact])
        
        manager.addDog(dog: dog)
        harness.dogStore.dogManager = manager
        
        let delegate = OfflineModeDelegateStub()
        harness.manager.delegate = delegate
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.first, .createDog(dog.dogUUID))
        
        guard let completion = expectDequeue(&harness.network.createDogCompletions) else { return }
        let serverDog = Dog(dogUUID: dog.dogUUID)
        serverDog.dogId = 42
        completion(serverDog, .successResponse, nil)
        
        guard let storedDog = harness.dogStore.dogManager?.findDog(dogUUID: dog.dogUUID) else {
            XCTFail("Expected dog to persist after creation")
            return
        }
        
        XCTAssertEqual(storedDog.dogId, 42)
        XCTAssertFalse(storedDog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(storedDog.contactManager.dogContacts.map { $0.contactUUID }, [contact.contactUUID])
        XCTAssertEqual(harness.network.calls, [.createDog(dog.dogUUID)])
        XCTAssertFalse(delegate.updates.isEmpty)
        XCTAssertTrue(delegate.updates.last === harness.dogStore.dogManager)
    }
    
    func testCreateDogAppliesServerResponse2() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogUUID: UUID())
        dog.changeDogName(dogName: "Local")
        dog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.first, .createDog(dog.dogUUID))
        guard let createDog = expectDequeue(&harness.network.createDogCompletions) else { return }
        let serverDog = Dog(dogUUID: dog.dogUUID)
        serverDog.dogId = 321
        serverDog.changeDogName(dogName: "Server")
        createDog(serverDog, .successResponse, nil)
        
        guard let storedDog = harness.dogStore.dogManager?.findDog(dogUUID: dog.dogUUID) else {
            XCTFail("Expected created dog to persist in store")
            return
        }
        
        XCTAssertTrue(storedDog === serverDog)
        XCTAssertEqual(storedDog.dogId, serverDog.dogId)
        XCTAssertEqual(storedDog.dogName, "Server")
        XCTAssertFalse(storedDog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertFalse(dog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(harness.network.calls, [.createDog(dog.dogUUID)])
    }
    
    func testSyncProcessesDogsThroughLogs() {
        let harness = OfflineModeTestHarness()
        let manager = DogManager()
        let dog = Dog(dogId: 5)
        dog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        
        let reminderCreate = Reminder(reminderId: nil)
        reminderCreate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        let reminderUpdate = Reminder(reminderId: 3)
        reminderUpdate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date(timeIntervalSince1970: 1))
        dog.reminderManager.addReminders(reminders: [reminderCreate, reminderUpdate])
        
        let triggerCreate = Trigger(triggerType: .timeDelay)
        triggerCreate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        let triggerUpdate = Trigger(triggerType: .timeDelay)
        triggerUpdate.triggerId = 8
        triggerUpdate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date(timeIntervalSince1970: 2))
        dog.triggerManager.addTriggers(dogTriggers: [triggerCreate, triggerUpdate])
        
        let contactCreate = DogContact()
        contactCreate.contactName = "New"
        contactCreate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        let contactUpdate = DogContact()
        contactUpdate.contactName = "Existing"
        contactUpdate.contactId = 4
        contactUpdate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date(timeIntervalSince1970: 3))
        dog.contactManager.addContacts(contacts: [contactCreate, contactUpdate])
        
        let logCreate = Log(logId: nil, logActionTypeId: 1)
        logCreate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        let logUpdate = Log(logId: 6, logActionTypeId: 2)
        logUpdate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date(timeIntervalSince1970: 4))
        dog.logManager.addLogs(logs: [logCreate, logUpdate], invokeDogTriggers: false)
        
        manager.addDog(dog: dog)
        harness.dogStore.dogManager = manager
        
        harness.manager.startMonitoring()
        
        guard let updateDog = expectDequeue(&harness.network.updateDogCompletions) else { return }
        updateDog(dog, .successResponse, nil)
        
        guard let createReminders = expectDequeue(&harness.network.createRemindersCompletions) else { return }
        createReminders([reminderCreate], .successResponse, nil)
        guard let updateReminders = expectDequeue(&harness.network.updateRemindersCompletions) else { return }
        updateReminders([reminderUpdate], .successResponse, nil)
        
        guard let createTriggers = expectDequeue(&harness.network.createTriggersCompletions) else { return }
        createTriggers([triggerCreate], .successResponse, nil)
        guard let updateTriggers = expectDequeue(&harness.network.updateTriggersCompletions) else { return }
        updateTriggers([triggerUpdate], .successResponse, nil)
        
        guard let createContacts = expectDequeue(&harness.network.createContactsCompletions) else { return }
        createContacts([contactCreate], .successResponse, nil)
        guard let updateContacts = expectDequeue(&harness.network.updateContactsCompletions) else { return }
        updateContacts([contactUpdate], .successResponse, nil)
        
        guard let createLogs = expectDequeue(&harness.network.createLogsCompletions) else { return }
        createLogs([logCreate], .successResponse, nil)
        guard let updateLogs = expectDequeue(&harness.network.updateLogsCompletions) else { return }
        updateLogs([logUpdate], .successResponse, nil)
        
        XCTAssertEqual(
            harness.network.calls,
            [
                .updateDog(dog.dogUUID),
                .createReminders(dog.dogUUID, [reminderCreate.reminderUUID]),
                .updateReminders(dog.dogUUID, [reminderUpdate.reminderUUID]),
                .createTriggers(dog.dogUUID, [triggerCreate.triggerUUID]),
                .updateTriggers(dog.dogUUID, [triggerUpdate.triggerUUID]),
                .createContacts(dog.dogUUID, [contactCreate.contactUUID]),
                .updateContacts(dog.dogUUID, [contactUpdate.contactUUID]),
                .createLogs(dog.dogUUID, [logCreate.logUUID]),
                .updateLogs(dog.dogUUID, [logUpdate.logUUID])
            ]
        )
    }
    
    func testReminderSyncPrioritizesOldestAttemptAcrossDogs() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        
        let firstDog = Dog(dogId: 101)
        let laterReminder = Reminder(reminderId: nil)
        laterReminder.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 2)
        )
        firstDog.reminderManager.addReminders(reminders: [laterReminder])
        
        let secondDog = Dog(dogId: 202)
        let earlierReminder = Reminder(reminderId: nil)
        earlierReminder.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 1)
        )
        secondDog.reminderManager.addReminders(reminders: [earlierReminder])
        
        dogManager.addDog(dog: firstDog)
        dogManager.addDog(dog: secondDog)
        harness.dogStore.dogManager = dogManager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(
            harness.network.calls.first,
            .createReminders(secondDog.dogUUID, [earlierReminder.reminderUUID])
        )
        
        guard let firstCompletion = expectDequeue(&harness.network.createRemindersCompletions) else { return }
        let serverEarlierReminder = Reminder(reminderId: 501, reminderUUID: earlierReminder.reminderUUID)
        firstCompletion([serverEarlierReminder], .successResponse, nil)
        
        XCTAssertEqual(
            harness.network.calls[1],
            .createReminders(firstDog.dogUUID, [laterReminder.reminderUUID])
        )
        
        guard let secondCompletion = expectDequeue(&harness.network.createRemindersCompletions) else { return }
        let serverLaterReminder = Reminder(reminderId: 502, reminderUUID: laterReminder.reminderUUID)
        secondCompletion([serverLaterReminder], .successResponse, nil)
        
        XCTAssertEqual(harness.network.calls.count, 2)
        XCTAssertFalse(earlierReminder.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertFalse(laterReminder.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertTrue(harness.network.createRemindersCompletions.isEmpty)
    }
    
    func testReminderCreateWithEmptyResponseSkipsUnneededUpdate() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 11)
        
        let reminder = Reminder(reminderId: nil)
        reminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        dog.reminderManager.addReminders(reminders: [reminder])
        
        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager
        
        let delegate = OfflineModeDelegateStub()
        harness.manager.delegate = delegate
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.first, .createReminders(dog.dogUUID, [reminder.reminderUUID]))
        
        guard let completion = expectDequeue(&harness.network.createRemindersCompletions) else { return }
        completion([], .successResponse, nil)
        
        XCTAssertEqual(delegate.updates.count, 0)
        XCTAssertEqual(harness.network.calls.count, 2)
        XCTAssertEqual(harness.network.calls.last, .createReminders(dog.dogUUID, [reminder.reminderUUID]))
        XCTAssertEqual(harness.network.createRemindersCompletions.count, 1)
    }
    
    func testReminderUpdateWithPartialResponseRetriesRemaining() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 19)
        
        let firstReminder = Reminder(reminderId: 101)
        firstReminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date(timeIntervalSince1970: 1))
        let secondReminder = Reminder(reminderId: 202)
        secondReminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date(timeIntervalSince1970: 2))
        dog.reminderManager.addReminders(reminders: [firstReminder, secondReminder])
        
        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(
            harness.network.calls.first,
            .updateReminders(dog.dogUUID, [firstReminder.reminderUUID, secondReminder.reminderUUID])
        )
        
        guard let firstCompletion = expectDequeue(&harness.network.updateRemindersCompletions) else { return }
        firstCompletion([firstReminder], .successResponse, nil)
        
        XCTAssertFalse(firstReminder.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertTrue(secondReminder.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(harness.network.calls.count, 2)
        XCTAssertEqual(harness.network.updateRemindersCompletions.count, 1)
        XCTAssertEqual(harness.network.calls.last, .updateReminders(dog.dogUUID, [secondReminder.reminderUUID]))
        
        guard let secondCompletion = expectDequeue(&harness.network.updateRemindersCompletions) else { return }
        secondCompletion([secondReminder], .successResponse, nil)
        
        XCTAssertFalse(secondReminder.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(
            harness.network.calls,
            [
                .updateReminders(dog.dogUUID, [firstReminder.reminderUUID, secondReminder.reminderUUID]),
                .updateReminders(dog.dogUUID, [secondReminder.reminderUUID])
            ]
        )
        XCTAssertTrue(harness.network.updateRemindersCompletions.isEmpty)
        XCTAssertFalse(harness.manager.hasActiveOrPendingSync)
    }
    
    func testReminderCreateRetriesUnmatchedResults() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 12)
        
        let firstReminder = Reminder(reminderId: nil)
        firstReminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date(timeIntervalSince1970: 1))
        let secondReminder = Reminder(reminderId: nil)
        secondReminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date(timeIntervalSince1970: 2))
        dog.reminderManager.addReminders(reminders: [firstReminder, secondReminder])
        
        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(
            harness.network.calls.first,
            .createReminders(dog.dogUUID, [firstReminder.reminderUUID, secondReminder.reminderUUID])
        )
        
        guard let firstCompletion = expectDequeue(&harness.network.createRemindersCompletions) else { return }
        firstCompletion([firstReminder], .successResponse, nil)
        
        XCTAssertEqual(harness.network.calls.count, 2)
        XCTAssertEqual(harness.network.calls[1], .createReminders(dog.dogUUID, [secondReminder.reminderUUID]))
        XCTAssertFalse(firstReminder.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertTrue(secondReminder.offlineModeComponents.needsSyncedWithHoundServer)
        
        guard let secondCompletion = expectDequeue(&harness.network.createRemindersCompletions) else { return }
        secondCompletion([secondReminder], .successResponse, nil)
        
        XCTAssertFalse(secondReminder.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(
            harness.network.calls,
            [
                .createReminders(dog.dogUUID, [firstReminder.reminderUUID, secondReminder.reminderUUID]),
                .createReminders(dog.dogUUID, [secondReminder.reminderUUID])
            ]
        )
    }
    
    func testReminderUpdateRetriesUnmatchedResults() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 22)
        
        let firstReminder = Reminder(reminderId: 5)
        firstReminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date(timeIntervalSince1970: 1))
        let secondReminder = Reminder(reminderId: 6)
        secondReminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date(timeIntervalSince1970: 2))
        dog.reminderManager.addReminders(reminders: [firstReminder, secondReminder])
        
        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(
            harness.network.calls.first,
            .updateReminders(dog.dogUUID, [firstReminder.reminderUUID, secondReminder.reminderUUID])
        )
        
        guard let firstCompletion = expectDequeue(&harness.network.updateRemindersCompletions) else { return }
        firstCompletion([firstReminder], .successResponse, nil)
        
        XCTAssertEqual(harness.network.calls.count, 2)
        XCTAssertEqual(harness.network.calls[1], .updateReminders(dog.dogUUID, [secondReminder.reminderUUID]))
        XCTAssertFalse(firstReminder.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertTrue(secondReminder.offlineModeComponents.needsSyncedWithHoundServer)
        
        guard let secondCompletion = expectDequeue(&harness.network.updateRemindersCompletions) else { return }
        secondCompletion([secondReminder], .successResponse, nil)
        
        XCTAssertFalse(secondReminder.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(
            harness.network.calls,
            [
                .updateReminders(dog.dogUUID, [firstReminder.reminderUUID, secondReminder.reminderUUID]),
                .updateReminders(dog.dogUUID, [secondReminder.reminderUUID])
            ]
        )
    }
    
    func testReminderCreateRetriesForPartialServerResponse() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 12)
        
        let firstReminder = Reminder(reminderId: nil)
        firstReminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date(timeIntervalSince1970: 1))
        let secondReminder = Reminder(reminderId: nil)
        secondReminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date(timeIntervalSince1970: 2))
        dog.reminderManager.addReminders(reminders: [firstReminder, secondReminder])
        
        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(
            harness.network.calls.first,
            .createReminders(dog.dogUUID, [firstReminder.reminderUUID, secondReminder.reminderUUID])
        )
        
        guard let firstCompletion = expectDequeue(&harness.network.createRemindersCompletions) else { return }
        firstCompletion([firstReminder], .successResponse, nil)
        
        XCTAssertEqual(harness.network.calls.count, 2)
        XCTAssertEqual(harness.network.calls[1], .createReminders(dog.dogUUID, [secondReminder.reminderUUID]))
        
        guard let secondCompletion = expectDequeue(&harness.network.createRemindersCompletions) else { return }
        secondCompletion([secondReminder], .successResponse, nil)
        
        XCTAssertFalse(firstReminder.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertFalse(secondReminder.offlineModeComponents.needsSyncedWithHoundServer)
    }
    
    func testReminderUpdateWithEmptyResponseMarksSynced() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 21)
        
        let reminder = Reminder(reminderId: 9)
        reminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        dog.reminderManager.addReminders(reminders: [reminder])
        
        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.first, .updateReminders(dog.dogUUID, [reminder.reminderUUID]))
        
        guard let completion = expectDequeue(&harness.network.updateRemindersCompletions) else { return }
        completion([], .successResponse, nil)
        
        XCTAssertEqual(harness.network.calls, [.updateReminders(dog.dogUUID, [reminder.reminderUUID])])
        XCTAssertTrue(harness.network.updateRemindersCompletions.isEmpty)
        XCTAssertFalse(reminder.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertFalse(harness.manager.isSyncInProgress)
    }
    
    func testLogCreateRetriesUnmatchedResults() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 44)

        let firstLog = Log(logId: nil, logActionTypeId: 1)
        firstLog.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 1)
        )
        let secondLog = Log(logId: nil, logActionTypeId: 2)
        secondLog.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 2)
        )
        dog.logManager.addLogs(logs: [firstLog, secondLog], invokeDogTriggers: false)
        
        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(
            harness.network.calls.first,
            .createLogs(dog.dogUUID, [firstLog.logUUID, secondLog.logUUID])
        )
        
        guard let firstCompletion = expectDequeue(&harness.network.createLogsCompletions) else { return }
        let serverFirstLog = Log(logId: 301, logUUID: firstLog.logUUID)
        firstCompletion([serverFirstLog], .successResponse, nil)
        
        XCTAssertFalse(firstLog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertTrue(secondLog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(harness.network.calls.count, 2)
        XCTAssertEqual(harness.network.calls[1], .createLogs(dog.dogUUID, [secondLog.logUUID]))
        XCTAssertEqual(harness.network.createLogsCompletions.count, 1)
        
        guard let secondCompletion = expectDequeue(&harness.network.createLogsCompletions) else { return }
        let serverSecondLog = Log(logId: 302, logUUID: secondLog.logUUID)
        secondCompletion([serverSecondLog], .successResponse, nil)
        
        XCTAssertFalse(secondLog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(
            harness.network.calls,
            [
                .createLogs(dog.dogUUID, [firstLog.logUUID, secondLog.logUUID]),
                .createLogs(dog.dogUUID, [secondLog.logUUID])
            ]
        )
        XCTAssertTrue(harness.network.createLogsCompletions.isEmpty)
        XCTAssertFalse(harness.manager.hasActiveOrPendingSync)
    }

    func testLogUpdateRetriesUnmatchedResults() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 45)

        let firstLog = Log(logId: 201, logActionTypeId: 1)
        firstLog.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 1)
        )
        let secondLog = Log(logId: 202, logActionTypeId: 2)
        secondLog.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 2)
        )
        dog.logManager.addLogs(logs: [firstLog, secondLog], invokeDogTriggers: false)

        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager

        harness.manager.startMonitoring()

        XCTAssertEqual(
            harness.network.calls.first,
            .updateLogs(dog.dogUUID, [firstLog.logUUID, secondLog.logUUID])
        )

        guard let firstCompletion = expectDequeue(&harness.network.updateLogsCompletions) else { return }
        let serverFirstLog = Log(logId: firstLog.logId, logUUID: firstLog.logUUID)
        firstCompletion([serverFirstLog], .successResponse, nil)

        XCTAssertFalse(firstLog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertTrue(secondLog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(
            harness.network.calls[1],
            .updateLogs(dog.dogUUID, [secondLog.logUUID])
        )

        guard let secondCompletion = expectDequeue(&harness.network.updateLogsCompletions) else { return }
        let serverSecondLog = Log(logId: secondLog.logId, logUUID: secondLog.logUUID)
        secondCompletion([serverSecondLog], .successResponse, nil)

        XCTAssertFalse(secondLog.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(
            harness.network.calls,
            [
                .updateLogs(dog.dogUUID, [firstLog.logUUID, secondLog.logUUID]),
                .updateLogs(dog.dogUUID, [secondLog.logUUID])
            ]
        )
        XCTAssertTrue(harness.network.updateLogsCompletions.isEmpty)
    }

    func testLogUpdateWithEmptyResponseMarksSynced() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 31)

        let log = Log(logId: 13, logActionTypeId: 1)
        log.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        dog.logManager.addLogs(logs: [log], invokeDogTriggers: false)
        
        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.first, .updateLogs(dog.dogUUID, [log.logUUID]))
        
        guard let completion = expectDequeue(&harness.network.updateLogsCompletions) else { return }
        completion([], .successResponse, nil)
        
        XCTAssertEqual(harness.network.calls, [.updateLogs(dog.dogUUID, [log.logUUID])])
        XCTAssertTrue(harness.network.updateLogsCompletions.isEmpty)
        XCTAssertFalse(log.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertFalse(harness.manager.isSyncInProgress)
    }
    
    func testTriggerCreateRetriesUnmatchedResults() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 46)

        let firstTrigger = Trigger(triggerType: .timeDelay)
        firstTrigger.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 1)
        )
        let secondTrigger = Trigger(triggerType: .timeDelay)
        secondTrigger.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 2)
        )
        dog.triggerManager.addTriggers(dogTriggers: [firstTrigger, secondTrigger])

        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager

        harness.manager.startMonitoring()

        XCTAssertEqual(
            harness.network.calls.first,
            .createTriggers(dog.dogUUID, [firstTrigger.triggerUUID, secondTrigger.triggerUUID])
        )

        guard let firstCompletion = expectDequeue(&harness.network.createTriggersCompletions) else { return }
        guard let serverFirstTrigger = firstTrigger.copy() as? Trigger else {
            XCTFail("Expected to duplicate trigger for server response")
            return
        }
        serverFirstTrigger.triggerId = 301
        firstCompletion([serverFirstTrigger], .successResponse, nil)

        XCTAssertFalse(firstTrigger.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertTrue(secondTrigger.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(
            harness.network.calls[1],
            .createTriggers(dog.dogUUID, [secondTrigger.triggerUUID])
        )

        guard let secondCompletion = expectDequeue(&harness.network.createTriggersCompletions) else { return }
        guard let serverSecondTrigger = secondTrigger.copy() as? Trigger else {
            XCTFail("Expected to duplicate trigger for server response")
            return
        }
        serverSecondTrigger.triggerId = 302
        secondCompletion([serverSecondTrigger], .successResponse, nil)

        XCTAssertFalse(secondTrigger.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(
            harness.network.calls,
            [
                .createTriggers(dog.dogUUID, [firstTrigger.triggerUUID, secondTrigger.triggerUUID]),
                .createTriggers(dog.dogUUID, [secondTrigger.triggerUUID])
            ]
        )
        XCTAssertTrue(harness.network.createTriggersCompletions.isEmpty)
    }

    func testTriggerUpdateRetriesUnmatchedResults() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 47)

        let firstTrigger = Trigger(triggerType: .timeDelay)
        firstTrigger.triggerId = 401
        firstTrigger.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 1)
        )
        let secondTrigger = Trigger(triggerType: .timeDelay)
        secondTrigger.triggerId = 402
        secondTrigger.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 2)
        )
        dog.triggerManager.addTriggers(dogTriggers: [firstTrigger, secondTrigger])

        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager

        harness.manager.startMonitoring()

        XCTAssertEqual(
            harness.network.calls.first,
            .updateTriggers(dog.dogUUID, [firstTrigger.triggerUUID, secondTrigger.triggerUUID])
        )

        guard let firstCompletion = expectDequeue(&harness.network.updateTriggersCompletions) else { return }
        guard let serverFirstTrigger = firstTrigger.copy() as? Trigger else {
            XCTFail("Expected to duplicate trigger for server response")
            return
        }
        firstCompletion([serverFirstTrigger], .successResponse, nil)

        XCTAssertFalse(firstTrigger.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertTrue(secondTrigger.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(
            harness.network.calls[1],
            .updateTriggers(dog.dogUUID, [secondTrigger.triggerUUID])
        )

        guard let secondCompletion = expectDequeue(&harness.network.updateTriggersCompletions) else { return }
        guard let serverSecondTrigger = secondTrigger.copy() as? Trigger else {
            XCTFail("Expected to duplicate trigger for server response")
            return
        }
        secondCompletion([serverSecondTrigger], .successResponse, nil)

        XCTAssertFalse(secondTrigger.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(
            harness.network.calls,
            [
                .updateTriggers(dog.dogUUID, [firstTrigger.triggerUUID, secondTrigger.triggerUUID]),
                .updateTriggers(dog.dogUUID, [secondTrigger.triggerUUID])
            ]
        )
        XCTAssertTrue(harness.network.updateTriggersCompletions.isEmpty)
    }

    func testTriggerUpdateWithEmptyResponseMarksSynced() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 41)

        let trigger = Trigger(triggerType: .timeDelay)
        trigger.triggerId = 17
        trigger.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        dog.triggerManager.addTriggers(dogTriggers: [trigger])
        
        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.first, .updateTriggers(dog.dogUUID, [trigger.triggerUUID]))
        
        guard let completion = expectDequeue(&harness.network.updateTriggersCompletions) else { return }
        completion([], .successResponse, nil)
        
        XCTAssertEqual(harness.network.calls, [.updateTriggers(dog.dogUUID, [trigger.triggerUUID])])
        XCTAssertTrue(harness.network.updateTriggersCompletions.isEmpty)
        XCTAssertFalse(trigger.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertFalse(harness.manager.isSyncInProgress)
    }
    
    func testContactCreateRetriesUnmatchedResults() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 52)

        let firstContact = DogContact()
        firstContact.contactName = "Primary"
        firstContact.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 1)
        )
        let secondContact = DogContact()
        secondContact.contactName = "Secondary"
        secondContact.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 2)
        )
        dog.contactManager.addContacts(contacts: [firstContact, secondContact])

        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager

        harness.manager.startMonitoring()

        XCTAssertEqual(
            harness.network.calls.first,
            .createContacts(dog.dogUUID, [firstContact.contactUUID, secondContact.contactUUID])
        )

        guard let firstCompletion = expectDequeue(&harness.network.createContactsCompletions) else { return }
        guard let serverFirstContact = firstContact.copy() as? DogContact else {
            XCTFail("Expected to duplicate contact for server response")
            return
        }
        serverFirstContact.contactId = 601
        firstCompletion([serverFirstContact], .successResponse, nil)

        XCTAssertFalse(firstContact.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertTrue(secondContact.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(
            harness.network.calls[1],
            .createContacts(dog.dogUUID, [secondContact.contactUUID])
        )

        guard let secondCompletion = expectDequeue(&harness.network.createContactsCompletions) else { return }
        guard let serverSecondContact = secondContact.copy() as? DogContact else {
            XCTFail("Expected to duplicate contact for server response")
            return
        }
        serverSecondContact.contactId = 602
        secondCompletion([serverSecondContact], .successResponse, nil)

        XCTAssertFalse(secondContact.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(
            harness.network.calls,
            [
                .createContacts(dog.dogUUID, [firstContact.contactUUID, secondContact.contactUUID]),
                .createContacts(dog.dogUUID, [secondContact.contactUUID])
            ]
        )
        XCTAssertTrue(harness.network.createContactsCompletions.isEmpty)
    }

    func testContactUpdateRetriesUnmatchedResults() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 53)

        let firstContact = DogContact()
        firstContact.contactName = "Primary"
        firstContact.contactId = 611
        firstContact.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 1)
        )
        let secondContact = DogContact()
        secondContact.contactName = "Secondary"
        secondContact.contactId = 612
        secondContact.offlineModeComponents.updateInitialAttemptedSyncDate(
            initialAttemptedSyncDate: Date(timeIntervalSince1970: 2)
        )
        dog.contactManager.addContacts(contacts: [firstContact, secondContact])

        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager

        harness.manager.startMonitoring()

        XCTAssertEqual(
            harness.network.calls.first,
            .updateContacts(dog.dogUUID, [firstContact.contactUUID, secondContact.contactUUID])
        )

        guard let firstCompletion = expectDequeue(&harness.network.updateContactsCompletions) else { return }
        guard let serverFirstContact = firstContact.copy() as? DogContact else {
            XCTFail("Expected to duplicate contact for server response")
            return
        }
        firstCompletion([serverFirstContact], .successResponse, nil)

        XCTAssertFalse(firstContact.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertTrue(secondContact.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(
            harness.network.calls[1],
            .updateContacts(dog.dogUUID, [secondContact.contactUUID])
        )

        guard let secondCompletion = expectDequeue(&harness.network.updateContactsCompletions) else { return }
        guard let serverSecondContact = secondContact.copy() as? DogContact else {
            XCTFail("Expected to duplicate contact for server response")
            return
        }
        secondCompletion([serverSecondContact], .successResponse, nil)

        XCTAssertFalse(secondContact.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertEqual(
            harness.network.calls,
            [
                .updateContacts(dog.dogUUID, [firstContact.contactUUID, secondContact.contactUUID]),
                .updateContacts(dog.dogUUID, [secondContact.contactUUID])
            ]
        )
        XCTAssertTrue(harness.network.updateContactsCompletions.isEmpty)
    }

    func testContactUpdateWithEmptyResponseMarksSynced() {
        let harness = OfflineModeTestHarness()
        let dogManager = DogManager()
        let dog = Dog(dogId: 51)

        let contact = DogContact()
        contact.contactId = 25
        contact.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date())
        dog.contactManager.addContacts(contacts: [contact])
        
        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager
        
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls.first, .updateContacts(dog.dogUUID, [contact.contactUUID]))
        
        guard let completion = expectDequeue(&harness.network.updateContactsCompletions) else { return }
        completion([], .successResponse, nil)
        
        XCTAssertEqual(harness.network.calls, [.updateContacts(dog.dogUUID, [contact.contactUUID])])
        XCTAssertTrue(harness.network.updateContactsCompletions.isEmpty)
        XCTAssertFalse(contact.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertFalse(harness.manager.isSyncInProgress)
    }
    
    func testAddDeletedObjectToQueueDeduplicates() {
        let harness = OfflineModeTestHarness()
        let dogUUID = UUID()
        let reminderUUID = UUID()
        let deletion = OfflineModeDeletedReminder(dogUUID: dogUUID, reminderUUID: reminderUUID, deletedDate: Date())
        harness.manager.addDeletedObjectToQueue(object: deletion)
        harness.manager.addDeletedObjectToQueue(object: deletion)
        
        harness.dogStore.dogManager = DogManager()
        harness.manager.startMonitoring()
        XCTAssertEqual(harness.network.calls, [.deleteReminders(dogUUID, [reminderUUID])])
        guard let completion = expectDequeue(&harness.network.deleteRemindersCompletions) else { return }
        completion(.successResponse, nil)
        harness.manager.startMonitoring()
        XCTAssertEqual(harness.network.calls, [.deleteReminders(dogUUID, [reminderUUID])])
    }
    
    func testAddDeletedObjectQueueSortsByDateWithinType() {
        let harness = OfflineModeTestHarness()
        let dogUUID = UUID()
        
        let middleDate = Date(timeIntervalSince1970: 2)
        let latestDate = Date(timeIntervalSince1970: 3)
        let earliestDate = Date(timeIntervalSince1970: 1)
        
        let middleDeletion = OfflineModeDeletedReminder(
            dogUUID: dogUUID,
            reminderUUID: UUID(),
            deletedDate: middleDate
        )
        let latestDeletion = OfflineModeDeletedReminder(
            dogUUID: dogUUID,
            reminderUUID: UUID(),
            deletedDate: latestDate
        )
        let earliestDeletion = OfflineModeDeletedReminder(
            dogUUID: dogUUID,
            reminderUUID: UUID(),
            deletedDate: earliestDate
        )
        
        harness.manager.addDeletedObjectToQueue(object: middleDeletion)
        harness.manager.addDeletedObjectToQueue(object: latestDeletion)
        harness.manager.addDeletedObjectToQueue(object: earliestDeletion)
        
        let reminders = harness.manager.offlineModeDeletedObjects.compactMap { $0 as? OfflineModeDeletedReminder }
        XCTAssertEqual(reminders.map(\.reminderUUID), [earliestDeletion.reminderUUID, middleDeletion.reminderUUID, latestDeletion.reminderUUID])
        XCTAssertEqual(
            reminders.map { $0.deletedDate.timeIntervalSince1970 },
            [earliestDate.timeIntervalSince1970, middleDate.timeIntervalSince1970, latestDate.timeIntervalSince1970]
        )
    }
    
    func testUnknownDeletedObjectIsSkipped() {
        let harness = OfflineModeTestHarness()
        let unknown = UnknownDeletedObject(deletedDate: Date(timeIntervalSince1970: 5))
        
        harness.manager.addDeletedObjectToQueue(object: unknown)
        harness.manager.startMonitoring()
        
        XCTAssertTrue(harness.manager.offlineModeDeletedObjects.isEmpty)
        XCTAssertTrue(harness.network.calls.isEmpty)
        XCTAssertFalse(harness.manager.isSyncInProgress)
        
        let dogUUID = UUID()
        let dog = Dog(dogUUID: dogUUID)
        let reminder = Reminder(reminderId: nil)
        dog.reminderManager.addReminders(reminders: [reminder])
        
        let dogManager = DogManager()
        dogManager.addDog(dog: dog)
        harness.dogStore.dogManager = dogManager
        
        let reminderDeletion = OfflineModeDeletedReminder(
            dogUUID: dogUUID,
            reminderUUID: reminder.reminderUUID,
            deletedDate: Date(timeIntervalSince1970: 6)
        )
        
        harness.manager.addDeletedObjectToQueue(object: reminderDeletion)
        harness.manager.startMonitoring()
        
        XCTAssertEqual(harness.network.calls, [.deleteReminders(dogUUID, [reminder.reminderUUID])])
        guard let completion = expectDequeue(&harness.network.deleteRemindersCompletions) else { return }
        completion(.successResponse, nil)
        
        XCTAssertTrue(harness.manager.offlineModeDeletedObjects.isEmpty)
        XCTAssertTrue(dog.reminderManager.dogReminders.isEmpty)
    }
    
    func testDeletedObjectsProcessInTypeOrder() {
        let harness = OfflineModeTestHarness()
        harness.dogStore.dogManager = DogManager()
        
        let dogDeletion = OfflineModeDeletedDog(dogUUID: UUID(), deletedDate: Date(timeIntervalSince1970: 5))
        let reminderDeletion = OfflineModeDeletedReminder(
            dogUUID: UUID(),
            reminderUUID: UUID(),
            deletedDate: Date(timeIntervalSince1970: 4)
        )
        let logDeletion = OfflineModeDeletedLog(
            dogUUID: UUID(),
            logUUID: UUID(),
            deletedDate: Date(timeIntervalSince1970: 3)
        )
        let triggerDeletion = OfflineModeDeletedTrigger(
            dogUUID: UUID(),
            triggerUUID: UUID(),
            deletedDate: Date(timeIntervalSince1970: 2)
        )
        let contactDeletion = OfflineModeDeletedDogContact(
            dogUUID: UUID(),
            contactUUID: UUID(),
            deletedDate: Date(timeIntervalSince1970: 1)
        )
        
        harness.manager.addDeletedObjectToQueue(object: contactDeletion)
        harness.manager.addDeletedObjectToQueue(object: triggerDeletion)
        harness.manager.addDeletedObjectToQueue(object: logDeletion)
        harness.manager.addDeletedObjectToQueue(object: reminderDeletion)
        harness.manager.addDeletedObjectToQueue(object: dogDeletion)
        
        harness.manager.startMonitoring()
        
        guard let deleteDog = expectDequeue(&harness.network.deleteDogCompletions) else { return }
        deleteDog(.successResponse, nil)
        
        guard let deleteReminders = expectDequeue(&harness.network.deleteRemindersCompletions) else { return }
        deleteReminders(.successResponse, nil)
        
        guard let deleteLogs = expectDequeue(&harness.network.deleteLogsCompletions) else { return }
        deleteLogs(.successResponse, nil)
        
        guard let deleteTriggers = expectDequeue(&harness.network.deleteTriggersCompletions) else { return }
        deleteTriggers(.successResponse, nil)
        
        guard let deleteContacts = expectDequeue(&harness.network.deleteContactsCompletions) else { return }
        deleteContacts(.successResponse, nil)
        
        XCTAssertEqual(
            harness.network.calls,
            [
                .deleteDog(dogDeletion.dogUUID),
                .deleteReminders(reminderDeletion.dogUUID, [reminderDeletion.reminderUUID]),
                .deleteLogs(logDeletion.dogUUID, [logDeletion.logUUID]),
                .deleteTriggers(triggerDeletion.dogUUID, [triggerDeletion.triggerUUID]),
                .deleteContacts(contactDeletion.dogUUID, [contactDeletion.contactUUID])
            ]
        )
    }
    
    func testUnknownDeletedObjectSkipsDuringSync() {
        let harness = OfflineModeTestHarness()
        
        harness.manager.addDeletedObjectToQueue(object: UnknownDeletedObject(deletedDate: Date()))
        
        harness.manager.startMonitoring()
        
        XCTAssertTrue(harness.network.calls.isEmpty)
        XCTAssertTrue(harness.manager.offlineModeDeletedObjects.isEmpty)
        XCTAssertFalse(harness.manager.hasActiveOrPendingSync)
    }
}

final class OfflineModeManagerSyncUtilitiesTests: XCTestCase {
    
    func testApplySyncedDogMergesExistingSubManagers() {
        let harness = OfflineModeTestHarness()
        let storedManager = DogManager()
        harness.dogStore.dogManager = storedManager
        
        let delegate = OfflineModeDelegateStub()
        harness.manager.delegate = delegate
        
        let dogUUID = UUID()
        let existingDogId = 7
        let existingDogName = "Existing Scout"
        let existingDog = Dog(dogUUID: dogUUID)
        existingDog.dogId = existingDogId
        _ = existingDog.changeDogName(dogName: existingDogName)
        
        let initialSyncTimestamp: TimeInterval = 100
        let initialSyncDate = Date(timeIntervalSince1970: initialSyncTimestamp)
        
        let existingReminderUUID = UUID()
        let existingReminder = Reminder(reminderUUID: existingReminderUUID)
        existingReminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: initialSyncDate)
        existingDog.reminderManager.addReminders(reminders: [existingReminder])
        
        let existingLogUUID = UUID()
        let existingLogActionTypeId = 2
        let existingLog = Log(logUUID: existingLogUUID, logActionTypeId: existingLogActionTypeId)
        existingLog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: initialSyncDate)
        existingDog.logManager.addLogs(logs: [existingLog], invokeDogTriggers: false)
        
        let existingTriggerUUID = UUID()
        let existingTrigger = Trigger(triggerUUID: existingTriggerUUID)
        existingTrigger.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: initialSyncDate)
        existingDog.triggerManager.addTriggers(dogTriggers: [existingTrigger])
        
        let existingContactUUID = UUID()
        let existingContactName = "Emergency Vet"
        let existingContact = DogContact(
            contactId: nil,
            contactUUID: existingContactUUID,
            contactTypeId: DogContact.Default.contactTypeId,
            contactName: existingContactName,
            contactPolicyNumber: nil,
            contactAddress1: nil,
            contactAddress2: nil,
            contactCity: nil,
            contactState: nil,
            contactZip: nil,
            contactPhone: nil,
            contactEmail: nil,
            contactWebsite: nil,
            contactNotes: nil,
            contactCreated: nil,
            contactCreatedBy: nil,
            contactLastModified: nil,
            contactLastModifiedBy: nil,
            offlineModeComponents: nil
        )
        existingContact.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: initialSyncDate)
        existingDog.contactManager.addContacts(contacts: [existingContact])
        
        storedManager.addDog(dog: existingDog)
        
        let syncedDogName = "Synced Scout"
        let syncedDogId = 8
        let syncedDog = Dog(dogUUID: dogUUID)
        syncedDog.dogId = syncedDogId
        _ = syncedDog.changeDogName(dogName: syncedDogName)
        
        let syncedReminderUUID = UUID()
        let syncedReminder = Reminder(reminderUUID: syncedReminderUUID)
        syncedDog.reminderManager.addReminders(reminders: [syncedReminder])
        
        let syncedLogUUID = UUID()
        let syncedLogActionTypeId = 4
        let syncedLog = Log(logUUID: syncedLogUUID, logActionTypeId: syncedLogActionTypeId)
        syncedDog.logManager.addLogs(logs: [syncedLog], invokeDogTriggers: false)
        
        let syncedTriggerUUID = UUID()
        let syncedTrigger = Trigger(triggerUUID: syncedTriggerUUID)
        syncedDog.triggerManager.addTriggers(dogTriggers: [syncedTrigger])
        
        let syncedContactUUID = UUID()
        let syncedContactName = "Primary Vet"
        let syncedContact = DogContact(
            contactId: nil,
            contactUUID: syncedContactUUID,
            contactTypeId: DogContact.Default.contactTypeId,
            contactName: syncedContactName,
            contactPolicyNumber: nil,
            contactAddress1: nil,
            contactAddress2: nil,
            contactCity: nil,
            contactState: nil,
            contactZip: nil,
            contactPhone: nil,
            contactEmail: nil,
            contactWebsite: nil,
            contactNotes: nil,
            contactCreated: nil,
            contactCreatedBy: nil,
            contactLastModified: nil,
            contactLastModifiedBy: nil,
            offlineModeComponents: nil
        )
        syncedDog.contactManager.addContacts(contacts: [syncedContact])
        
        harness.manager.applySyncedDog(syncedDog)
        
        XCTAssertEqual(delegate.updates.count, 1)
        XCTAssertTrue(delegate.updates.first === storedManager)
        
        guard let storedDog = storedManager.findDog(dogUUID: dogUUID) else {
            XCTFail("Expected merged dog to exist in store")
            return
        }
        
        XCTAssertTrue(storedDog === syncedDog)
        XCTAssertEqual(storedManager.dogs.count, 1)
        
        let reminderUUIDs = Set(storedDog.reminderManager.dogReminders.map(\.reminderUUID))
        XCTAssertTrue(reminderUUIDs.contains(existingReminderUUID))
        XCTAssertTrue(reminderUUIDs.contains(syncedReminderUUID))
        XCTAssertTrue(storedDog.reminderManager.dogReminders.contains { $0 === existingReminder })
        XCTAssertTrue(existingReminder.offlineModeComponents.needsSyncedWithHoundServer)
        
        let logUUIDs = Set(storedDog.logManager.dogLogs.map(\.logUUID))
        XCTAssertTrue(logUUIDs.contains(existingLogUUID))
        XCTAssertTrue(logUUIDs.contains(syncedLogUUID))
        XCTAssertTrue(storedDog.logManager.dogLogs.contains { $0 === existingLog })
        XCTAssertTrue(existingLog.offlineModeComponents.needsSyncedWithHoundServer)
        
        let triggerUUIDs = Set(storedDog.triggerManager.dogTriggers.map(\.triggerUUID))
        XCTAssertTrue(triggerUUIDs.contains(existingTriggerUUID))
        XCTAssertTrue(triggerUUIDs.contains(syncedTriggerUUID))
        XCTAssertTrue(storedDog.triggerManager.dogTriggers.contains { $0 === existingTrigger })
        XCTAssertTrue(existingTrigger.offlineModeComponents.needsSyncedWithHoundServer)
        
        let contactUUIDs = Set(storedDog.contactManager.dogContacts.map(\.contactUUID))
        XCTAssertTrue(contactUUIDs.contains(existingContactUUID))
        XCTAssertTrue(contactUUIDs.contains(syncedContactUUID))
        XCTAssertTrue(storedDog.contactManager.dogContacts.contains { $0 === existingContact })
        XCTAssertTrue(existingContact.offlineModeComponents.needsSyncedWithHoundServer)
    }
    
    func testUpdateStoredDogAppliesChangeAndNotifies() {
        let harness = OfflineModeTestHarness()
        let storedManager = DogManager()
        harness.dogStore.dogManager = storedManager
        
        let delegate = OfflineModeDelegateStub()
        harness.manager.delegate = delegate
        
        let dogUUID = UUID()
        let originalDogName = "Ranger"
        let updatedDogName = "Updated Ranger"
        let dog = Dog(dogUUID: dogUUID)
        _ = dog.changeDogName(dogName: originalDogName)
        storedManager.addDog(dog: dog)
        
        harness.manager.updateStoredDog(for: dogUUID) { storedDog in
            return storedDog.changeDogName(dogName: updatedDogName)
        }
        
        XCTAssertEqual(delegate.updates.count, 1)
        XCTAssertTrue(delegate.updates.first === storedManager)
        XCTAssertEqual(storedManager.findDog(dogUUID: dogUUID)?.dogName, updatedDogName)
    }
    
    func testUpdateStoredDogNoopSkipsNotification() {
        let harness = OfflineModeTestHarness()
        let storedManager = DogManager()
        harness.dogStore.dogManager = storedManager
        
        let delegate = OfflineModeDelegateStub()
        harness.manager.delegate = delegate
        
        let dogUUID = UUID()
        let dog = Dog(dogUUID: dogUUID)
        storedManager.addDog(dog: dog)
        
        harness.manager.updateStoredDog(for: dogUUID) { _ in
            return false
        }
        
        XCTAssertTrue(delegate.updates.isEmpty)
    }
    
    func testUpdateStoredDogMissingDogDoesNothing() {
        let harness = OfflineModeTestHarness()
        harness.dogStore.dogManager = DogManager()
        
        let delegate = OfflineModeDelegateStub()
        harness.manager.delegate = delegate
        
        harness.manager.updateStoredDog(for: UUID()) { _ in
            XCTFail("Closure should not be invoked when dog is missing")
            return true
        }
        
        XCTAssertTrue(delegate.updates.isEmpty)
    }
    
    func testRemoveDogFromStoreRemovesAndNotifies() {
        let harness = OfflineModeTestHarness()
        let storedManager = DogManager()
        harness.dogStore.dogManager = storedManager
        
        let delegate = OfflineModeDelegateStub()
        harness.manager.delegate = delegate
        
        let dogUUID = UUID()
        let dog = Dog(dogUUID: dogUUID)
        storedManager.addDog(dog: dog)
        
        harness.manager.removeDogFromStore(dogUUID: dogUUID)
        
        XCTAssertTrue(storedManager.dogs.isEmpty)
        XCTAssertEqual(delegate.updates.count, 1)
        XCTAssertTrue(delegate.updates.first === storedManager)
    }
    
    func testRemoveDogFromStoreSkipsWhenMissing() {
        let harness = OfflineModeTestHarness()
        harness.dogStore.dogManager = DogManager()
        
        let delegate = OfflineModeDelegateStub()
        harness.manager.delegate = delegate
        
        harness.manager.removeDogFromStore(dogUUID: UUID())
        
        XCTAssertTrue(delegate.updates.isEmpty)
    }
    
    func testMarkRequestedObjectsAsSyncedMarksMatches() {
        let harness = OfflineModeTestHarness()
        
        let markMatchesTimestamp: TimeInterval = 200
        let syncDate = Date(timeIntervalSince1970: markMatchesTimestamp)
        
        let firstReminderUUID = UUID()
        let secondReminderUUID = UUID()
        let thirdReminderUUID = UUID()
        
        let firstRequested = Reminder(reminderUUID: firstReminderUUID)
        firstRequested.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: syncDate)
        let secondRequested = Reminder(reminderUUID: secondReminderUUID)
        secondRequested.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: syncDate)
        let thirdRequested = Reminder(reminderUUID: thirdReminderUUID)
        thirdRequested.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: syncDate)
        
        let requestedReminders = [firstRequested, secondRequested, thirdRequested]
        
        let returnedFirst = Reminder(reminderUUID: firstReminderUUID)
        let returnedThird = Reminder(reminderUUID: thirdReminderUUID)
        let returnedReminders = [returnedFirst, returnedThird]
        
        var markedReminders: [Reminder] = []
        
        harness.manager.markRequestedObjectsAsSynced(
            requestedReminders,
            using: returnedReminders,
            identifier: \Reminder.reminderUUID,
            marker: { reminders in
                markedReminders.append(contentsOf: reminders)
                self.markRemindersAsSyncedForTest(reminders)
            }
        )
        
        XCTAssertEqual(markedReminders.count, 2)
        XCTAssertTrue(markedReminders.contains(where: { $0 === firstRequested }))
        XCTAssertTrue(markedReminders.contains(where: { $0 === thirdRequested }))
        XCTAssertFalse(markedReminders.contains(where: { $0 === secondRequested }))
        
        XCTAssertFalse(firstRequested.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertTrue(secondRequested.offlineModeComponents.needsSyncedWithHoundServer)
        XCTAssertFalse(thirdRequested.offlineModeComponents.needsSyncedWithHoundServer)
    }
    
    func testMarkRequestedObjectsAsSyncedSkipsWithoutMatches() {
        let harness = OfflineModeTestHarness()
        
        let skipMatchesTimestamp: TimeInterval = 300
        let syncDate = Date(timeIntervalSince1970: skipMatchesTimestamp)
        
        let requestedReminder = Reminder(reminderUUID: UUID())
        requestedReminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: syncDate)
        
        let returnedReminder = Reminder(reminderUUID: UUID())
        
        var markerInvocations = 0
        
        harness.manager.markRequestedObjectsAsSynced(
            [requestedReminder],
            using: [returnedReminder],
            identifier: \Reminder.reminderUUID,
            marker: { _ in
                markerInvocations += 1
            }
        )
        
        XCTAssertEqual(markerInvocations, 0)
        XCTAssertTrue(requestedReminder.offlineModeComponents.needsSyncedWithHoundServer)
    }
    
    private func markRemindersAsSyncedForTest(_ reminders: [Reminder]) {
        for reminder in reminders {
            reminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: nil)
        }
    }
}
