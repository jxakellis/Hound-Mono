//
//  NotificationPermissionManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import UserNotifications
import XCTest

private final class NotificationAuthorizationCenterStub: NotificationAuthorizationCenter {
    struct RequestCall {
        let options: UNAuthorizationOptions
        let completionHandler: @Sendable (Bool, Error?) -> Void
    }

    private(set) var requestCalls: [RequestCall] = []
    private(set) var statusRequests: [@Sendable (UNAuthorizationStatus) -> Void] = []

    func requestAuthorization(options: UNAuthorizationOptions, completionHandler: @escaping @Sendable (Bool, Error?) -> Void) {
        requestCalls.append(RequestCall(options: options, completionHandler: completionHandler))
    }

    func getAuthorizationStatus(completionHandler: @escaping @Sendable (UNAuthorizationStatus) -> Void) {
        statusRequests.append(completionHandler)
    }
}

private final class NotificationRemoteRegistrationHandlerStub: NotificationRemoteRegistrationHandling {
    private(set) var registerCount: Int = 0
    
    func registerForRemoteNotifications() {
        registerCount += 1
    }
}

private final class NotificationAuthorizationStorageStub: NotificationAuthorizationStorage {
    var localIsNotificationAuthorized: Bool
    var isNotificationEnabled: Bool
    var isLoudNotificationEnabled: Bool
    
    init(localIsNotificationAuthorized: Bool, isNotificationEnabled: Bool, isLoudNotificationEnabled: Bool) {
        self.localIsNotificationAuthorized = localIsNotificationAuthorized
        self.isNotificationEnabled = isNotificationEnabled
        self.isLoudNotificationEnabled = isLoudNotificationEnabled
    }
}

private final class NotificationUserUpdaterStub: NotificationUserUpdating {
    struct Call {
        let body: JSONRequestBody
        let completionHandler: (RequestUtils.ResponseStatusType, HoundError?) -> Void
    }
    
    private(set) var calls: [Call] = []
    
    func update(body: JSONRequestBody, completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void) {
        calls.append(Call(body: body, completionHandler: completionHandler))
    }
}

private final class NotificationPermissionPromptStub: NotificationPermissionPrompting {
    struct Prompt {
        let enableAction: () -> Void
        let notNowAction: () -> Void
    }
    
    private(set) var prompts: [Prompt] = []
    
    func presentPermissionPrompt(enableAction: @escaping () -> Void, notNowAction: @escaping () -> Void) {
        prompts.append(Prompt(enableAction: enableAction, notNowAction: notNowAction))
    }
}

private final class NotificationPermissionMainQueueDispatcherStub: NotificationPermissionMainQueueDispatching {
    private(set) var enqueuedWork: [() -> Void] = []
    var executesImmediately: Bool

    init(executesImmediately: Bool = true) {
        self.executesImmediately = executesImmediately
    }

    func execute(_ work: @escaping () -> Void) {
        enqueuedWork.append(work)
        if executesImmediately {
            work()
        }
    }

    func runAll() {
        let workItems = enqueuedWork
        enqueuedWork.removeAll()
        workItems.forEach { $0() }
    }
}

private final class NotificationSettingsSynchronizationNotifierStub: NotificationSettingsSynchronizationNotifying {
    private(set) var callCount: Int = 0
    
    func didSynchronizeNotificationAuthorization() {
        callCount += 1
    }
}

private func assertBody(
    _ body: JSONRequestBody,
    bool expected: Bool,
    for key: String,
    file: StaticString = #filePath,
    line: UInt = #line
) {
    if case let .some(.bool(.some(actual))) = body[key] {
        XCTAssertEqual(actual, expected, file: file, line: line)
    }
    else {
        XCTFail("Expected bool value for key \(key)", file: file, line: line)
    }
}

final class NotificationPermissionsManagerTests: XCTestCase {
    func testRequestAuthorizationAlreadyAuthorized() {
        let authorizationCenter = NotificationAuthorizationCenterStub()
        let remoteHandler = NotificationRemoteRegistrationHandlerStub()
        let storage = NotificationAuthorizationStorageStub(localIsNotificationAuthorized: true, isNotificationEnabled: true, isLoudNotificationEnabled: true)
        let userUpdater = NotificationUserUpdaterStub()
        let prompt = NotificationPermissionPromptStub()
        let mainQueue = NotificationPermissionMainQueueDispatcherStub()
        let notifier = NotificationSettingsSynchronizationNotifierStub()
        
        let manager = NotificationPermissionsManager(
            authorizationCenter: authorizationCenter,
            remoteRegistrationHandler: remoteHandler,
            authorizationStorage: storage,
            userUpdater: userUpdater,
            permissionPrompt: prompt,
            mainQueue: mainQueue,
            settingsNotifier: notifier
        )
        
        var completionCalled = false
        manager.requestNotificationAuthorization(shouldAdviseUserBeforeRequestingNotifications: false) {
            completionCalled = true
        }
        
        XCTAssertTrue(completionCalled)
        XCTAssertEqual(remoteHandler.registerCount, 1)
        XCTAssertTrue(authorizationCenter.requestCalls.isEmpty)
        XCTAssertTrue(prompt.prompts.isEmpty)
        XCTAssertTrue(userUpdater.calls.isEmpty)
        XCTAssertTrue(storage.localIsNotificationAuthorized)
        XCTAssertTrue(storage.isNotificationEnabled)
        XCTAssertTrue(storage.isLoudNotificationEnabled)
    }
    
    func testRequestAuthorizationPerformsRequestAndUpdatesState() {
        let authorizationCenter = NotificationAuthorizationCenterStub()
        let remoteHandler = NotificationRemoteRegistrationHandlerStub()
        let storage = NotificationAuthorizationStorageStub(localIsNotificationAuthorized: false, isNotificationEnabled: false, isLoudNotificationEnabled: false)
        let userUpdater = NotificationUserUpdaterStub()
        let prompt = NotificationPermissionPromptStub()
        let mainQueue = NotificationPermissionMainQueueDispatcherStub()
        let notifier = NotificationSettingsSynchronizationNotifierStub()
        
        let manager = NotificationPermissionsManager(
            authorizationCenter: authorizationCenter,
            remoteRegistrationHandler: remoteHandler,
            authorizationStorage: storage,
            userUpdater: userUpdater,
            permissionPrompt: prompt,
            mainQueue: mainQueue,
            settingsNotifier: notifier
        )
        
        var completionCalled = false
        manager.requestNotificationAuthorization(shouldAdviseUserBeforeRequestingNotifications: false) {
            completionCalled = true
        }
        
        XCTAssertEqual(authorizationCenter.requestCalls.count, 1)
        guard let request = authorizationCenter.requestCalls.first else {
            return XCTFail("Expected request authorization call")
        }
        
        request.completionHandler(true, nil)
        XCTAssertTrue(storage.localIsNotificationAuthorized)
        XCTAssertTrue(storage.isNotificationEnabled)
        XCTAssertTrue(storage.isLoudNotificationEnabled)
        XCTAssertEqual(remoteHandler.registerCount, 1)
        XCTAssertEqual(userUpdater.calls.count, 1)
        
        let body = userUpdater.calls[0].body
        assertBody(body, bool: true, for: Constant.Key.userConfigurationIsNotificationEnabled.rawValue)
        assertBody(body, bool: true, for: Constant.Key.userConfigurationIsLoudNotificationEnabled.rawValue)
        
        userUpdater.calls[0].completionHandler(.successResponse, nil)
        XCTAssertTrue(completionCalled)
    }

    func testRequestAuthorizationDeniedUpdatesState() {
        let authorizationCenter = NotificationAuthorizationCenterStub()
        let remoteHandler = NotificationRemoteRegistrationHandlerStub()
        let storage = NotificationAuthorizationStorageStub(localIsNotificationAuthorized: false, isNotificationEnabled: true, isLoudNotificationEnabled: true)
        let userUpdater = NotificationUserUpdaterStub()
        let prompt = NotificationPermissionPromptStub()
        let mainQueue = NotificationPermissionMainQueueDispatcherStub()
        let notifier = NotificationSettingsSynchronizationNotifierStub()

        let manager = NotificationPermissionsManager(
            authorizationCenter: authorizationCenter,
            remoteRegistrationHandler: remoteHandler,
            authorizationStorage: storage,
            userUpdater: userUpdater,
            permissionPrompt: prompt,
            mainQueue: mainQueue,
            settingsNotifier: notifier
        )

        var completionCalled = false
        manager.requestNotificationAuthorization(shouldAdviseUserBeforeRequestingNotifications: false) {
            completionCalled = true
        }

        XCTAssertEqual(authorizationCenter.requestCalls.count, 1)
        guard let request = authorizationCenter.requestCalls.first else {
            return XCTFail("Expected request authorization call")
        }

        request.completionHandler(false, nil)

        XCTAssertFalse(storage.localIsNotificationAuthorized)
        XCTAssertFalse(storage.isNotificationEnabled)
        XCTAssertFalse(storage.isLoudNotificationEnabled)
        XCTAssertEqual(userUpdater.calls.count, 1)
        XCTAssertEqual(remoteHandler.registerCount, 0)

        let body = userUpdater.calls[0].body
        assertBody(body, bool: false, for: Constant.Key.userConfigurationIsNotificationEnabled.rawValue)
        assertBody(body, bool: false, for: Constant.Key.userConfigurationIsLoudNotificationEnabled.rawValue)

        XCTAssertFalse(completionCalled)
        userUpdater.calls[0].completionHandler(.successResponse, nil)
        XCTAssertTrue(completionCalled)
    }

    func testRequestAuthorizationRevertsOnUpdateFailure() {
        let authorizationCenter = NotificationAuthorizationCenterStub()
        let remoteHandler = NotificationRemoteRegistrationHandlerStub()
        let storage = NotificationAuthorizationStorageStub(localIsNotificationAuthorized: false, isNotificationEnabled: false, isLoudNotificationEnabled: false)
        let userUpdater = NotificationUserUpdaterStub()
        let prompt = NotificationPermissionPromptStub()
        let mainQueue = NotificationPermissionMainQueueDispatcherStub()
        let notifier = NotificationSettingsSynchronizationNotifierStub()
        
        let manager = NotificationPermissionsManager(
            authorizationCenter: authorizationCenter,
            remoteRegistrationHandler: remoteHandler,
            authorizationStorage: storage,
            userUpdater: userUpdater,
            permissionPrompt: prompt,
            mainQueue: mainQueue,
            settingsNotifier: notifier
        )
        
        var completionCalled = false
        manager.requestNotificationAuthorization(shouldAdviseUserBeforeRequestingNotifications: false) {
            completionCalled = true
        }
        
        guard let request = authorizationCenter.requestCalls.first else {
            return XCTFail("Expected request authorization call")
        }
        
        request.completionHandler(true, nil)
        XCTAssertEqual(userUpdater.calls.count, 1)
        
        userUpdater.calls[0].completionHandler(.failureResponse, nil)
        XCTAssertFalse(storage.isNotificationEnabled)
        XCTAssertFalse(storage.isLoudNotificationEnabled)
        XCTAssertFalse(completionCalled)
    }

    func testRequestAuthorizationDefersRegisterAndCompletionToMainQueue() {
        let authorizationCenter = NotificationAuthorizationCenterStub()
        let remoteHandler = NotificationRemoteRegistrationHandlerStub()
        let storage = NotificationAuthorizationStorageStub(localIsNotificationAuthorized: false, isNotificationEnabled: false, isLoudNotificationEnabled: false)
        let userUpdater = NotificationUserUpdaterStub()
        let prompt = NotificationPermissionPromptStub()
        let mainQueue = NotificationPermissionMainQueueDispatcherStub(executesImmediately: false)
        let notifier = NotificationSettingsSynchronizationNotifierStub()

        let manager = NotificationPermissionsManager(
            authorizationCenter: authorizationCenter,
            remoteRegistrationHandler: remoteHandler,
            authorizationStorage: storage,
            userUpdater: userUpdater,
            permissionPrompt: prompt,
            mainQueue: mainQueue,
            settingsNotifier: notifier
        )

        var completionCalled = false
        manager.requestNotificationAuthorization(shouldAdviseUserBeforeRequestingNotifications: false) {
            completionCalled = true
        }

        guard let request = authorizationCenter.requestCalls.first else {
            return XCTFail("Expected request authorization call")
        }

        request.completionHandler(true, nil)

        XCTAssertEqual(mainQueue.enqueuedWork.count, 1)
        XCTAssertEqual(remoteHandler.registerCount, 0)
        XCTAssertTrue(storage.localIsNotificationAuthorized)
        XCTAssertTrue(storage.isNotificationEnabled)
        XCTAssertTrue(storage.isLoudNotificationEnabled)

        XCTAssertEqual(userUpdater.calls.count, 1)
        userUpdater.calls[0].completionHandler(.successResponse, nil)

        XCTAssertEqual(mainQueue.enqueuedWork.count, 2)
        XCTAssertFalse(completionCalled)
        XCTAssertEqual(remoteHandler.registerCount, 0)

        mainQueue.runAll()

        XCTAssertTrue(completionCalled)
        XCTAssertEqual(remoteHandler.registerCount, 1)
        XCTAssertTrue(mainQueue.enqueuedWork.isEmpty)
    }
    
    func testRequestAuthorizationAdvisoryNotNow() {
        let authorizationCenter = NotificationAuthorizationCenterStub()
        let remoteHandler = NotificationRemoteRegistrationHandlerStub()
        let storage = NotificationAuthorizationStorageStub(localIsNotificationAuthorized: false, isNotificationEnabled: true, isLoudNotificationEnabled: true)
        let userUpdater = NotificationUserUpdaterStub()
        let prompt = NotificationPermissionPromptStub()
        let mainQueue = NotificationPermissionMainQueueDispatcherStub()
        let notifier = NotificationSettingsSynchronizationNotifierStub()
        
        let manager = NotificationPermissionsManager(
            authorizationCenter: authorizationCenter,
            remoteRegistrationHandler: remoteHandler,
            authorizationStorage: storage,
            userUpdater: userUpdater,
            permissionPrompt: prompt,
            mainQueue: mainQueue,
            settingsNotifier: notifier
        )
        
        var completionCalled = false
        manager.requestNotificationAuthorization(shouldAdviseUserBeforeRequestingNotifications: true) {
            completionCalled = true
        }
        
        XCTAssertEqual(prompt.prompts.count, 1)
        XCTAssertTrue(authorizationCenter.requestCalls.isEmpty)
        
        prompt.prompts[0].notNowAction()
        XCTAssertTrue(completionCalled)
        XCTAssertEqual(remoteHandler.registerCount, 0)
        XCTAssertTrue(userUpdater.calls.isEmpty)
    }
    
    func testRequestAuthorizationAdvisoryEnableRequestsAuthorization() {
        let authorizationCenter = NotificationAuthorizationCenterStub()
        let remoteHandler = NotificationRemoteRegistrationHandlerStub()
        let storage = NotificationAuthorizationStorageStub(localIsNotificationAuthorized: false, isNotificationEnabled: false, isLoudNotificationEnabled: false)
        let userUpdater = NotificationUserUpdaterStub()
        let prompt = NotificationPermissionPromptStub()
        let mainQueue = NotificationPermissionMainQueueDispatcherStub()
        let notifier = NotificationSettingsSynchronizationNotifierStub()
        
        let manager = NotificationPermissionsManager(
            authorizationCenter: authorizationCenter,
            remoteRegistrationHandler: remoteHandler,
            authorizationStorage: storage,
            userUpdater: userUpdater,
            permissionPrompt: prompt,
            mainQueue: mainQueue,
            settingsNotifier: notifier
        )
        manager.requestNotificationAuthorization(shouldAdviseUserBeforeRequestingNotifications: true, completionHandler: nil)
        
        XCTAssertEqual(prompt.prompts.count, 1)
        prompt.prompts[0].enableAction()
        XCTAssertEqual(authorizationCenter.requestCalls.count, 1)
    }
    
    func testSynchronizeAuthorizationAuthorizedStatus() {
        let authorizationCenter = NotificationAuthorizationCenterStub()
        let remoteHandler = NotificationRemoteRegistrationHandlerStub()
        let storage = NotificationAuthorizationStorageStub(localIsNotificationAuthorized: false, isNotificationEnabled: false, isLoudNotificationEnabled: false)
        let userUpdater = NotificationUserUpdaterStub()
        let prompt = NotificationPermissionPromptStub()
        let mainQueue = NotificationPermissionMainQueueDispatcherStub()
        let notifier = NotificationSettingsSynchronizationNotifierStub()
        
        let manager = NotificationPermissionsManager(
            authorizationCenter: authorizationCenter,
            remoteRegistrationHandler: remoteHandler,
            authorizationStorage: storage,
            userUpdater: userUpdater,
            permissionPrompt: prompt,
            mainQueue: mainQueue,
            settingsNotifier: notifier
        )

        manager.synchronizeNotificationAuthorization()
        XCTAssertEqual(authorizationCenter.statusRequests.count, 1)
        authorizationCenter.statusRequests[0](.authorized)

        XCTAssertTrue(storage.localIsNotificationAuthorized)
        XCTAssertEqual(remoteHandler.registerCount, 1)
        XCTAssertTrue(userUpdater.calls.isEmpty)
        XCTAssertEqual(notifier.callCount, 0)
    }

    func testSynchronizeAuthorizationAuthorizedDefersRegistrationToMainQueue() {
        let authorizationCenter = NotificationAuthorizationCenterStub()
        let remoteHandler = NotificationRemoteRegistrationHandlerStub()
        let storage = NotificationAuthorizationStorageStub(localIsNotificationAuthorized: false, isNotificationEnabled: false, isLoudNotificationEnabled: false)
        let userUpdater = NotificationUserUpdaterStub()
        let prompt = NotificationPermissionPromptStub()
        let mainQueue = NotificationPermissionMainQueueDispatcherStub(executesImmediately: false)
        let notifier = NotificationSettingsSynchronizationNotifierStub()

        let manager = NotificationPermissionsManager(
            authorizationCenter: authorizationCenter,
            remoteRegistrationHandler: remoteHandler,
            authorizationStorage: storage,
            userUpdater: userUpdater,
            permissionPrompt: prompt,
            mainQueue: mainQueue,
            settingsNotifier: notifier
        )

        manager.synchronizeNotificationAuthorization()
        XCTAssertEqual(authorizationCenter.statusRequests.count, 1)

        authorizationCenter.statusRequests[0](.authorized)

        XCTAssertEqual(remoteHandler.registerCount, 0)
        XCTAssertEqual(mainQueue.enqueuedWork.count, 1)

        mainQueue.runAll()

        XCTAssertEqual(remoteHandler.registerCount, 1)
        XCTAssertTrue(mainQueue.enqueuedWork.isEmpty)
    }
    
    func testSynchronizeAuthorizationDeniedUpdatesSettingsAndRevertsOnFailure() {
        let authorizationCenter = NotificationAuthorizationCenterStub()
        let remoteHandler = NotificationRemoteRegistrationHandlerStub()
        let storage = NotificationAuthorizationStorageStub(localIsNotificationAuthorized: true, isNotificationEnabled: true, isLoudNotificationEnabled: true)
        let userUpdater = NotificationUserUpdaterStub()
        let prompt = NotificationPermissionPromptStub()
        let mainQueue = NotificationPermissionMainQueueDispatcherStub()
        let notifier = NotificationSettingsSynchronizationNotifierStub()
        
        let manager = NotificationPermissionsManager(
            authorizationCenter: authorizationCenter,
            remoteRegistrationHandler: remoteHandler,
            authorizationStorage: storage,
            userUpdater: userUpdater,
            permissionPrompt: prompt,
            mainQueue: mainQueue,
            settingsNotifier: notifier
        )
        
        manager.synchronizeNotificationAuthorization()
        XCTAssertEqual(authorizationCenter.statusRequests.count, 1)
        authorizationCenter.statusRequests[0](.denied)
        
        XCTAssertFalse(storage.localIsNotificationAuthorized)
        XCTAssertFalse(storage.isNotificationEnabled)
        XCTAssertFalse(storage.isLoudNotificationEnabled)
        XCTAssertEqual(notifier.callCount, 1)
        XCTAssertEqual(userUpdater.calls.count, 1)
        
        userUpdater.calls[0].completionHandler(.failureResponse, nil)
        XCTAssertTrue(storage.isNotificationEnabled)
        XCTAssertTrue(storage.isLoudNotificationEnabled)
        XCTAssertEqual(notifier.callCount, 2)
        XCTAssertEqual(remoteHandler.registerCount, 0)
    }
    
    func testSynchronizeAuthorizationDeniedWithoutChangesSkipsUpdate() {
        let authorizationCenter = NotificationAuthorizationCenterStub()
        let remoteHandler = NotificationRemoteRegistrationHandlerStub()
        let storage = NotificationAuthorizationStorageStub(localIsNotificationAuthorized: true, isNotificationEnabled: false, isLoudNotificationEnabled: false)
        let userUpdater = NotificationUserUpdaterStub()
        let prompt = NotificationPermissionPromptStub()
        let mainQueue = NotificationPermissionMainQueueDispatcherStub()
        let notifier = NotificationSettingsSynchronizationNotifierStub()
        
        let manager = NotificationPermissionsManager(
            authorizationCenter: authorizationCenter,
            remoteRegistrationHandler: remoteHandler,
            authorizationStorage: storage,
            userUpdater: userUpdater,
            permissionPrompt: prompt,
            mainQueue: mainQueue,
            settingsNotifier: notifier
        )
        
        manager.synchronizeNotificationAuthorization()
        authorizationCenter.statusRequests[0](.denied)
        
        XCTAssertFalse(storage.localIsNotificationAuthorized)
        XCTAssertTrue(userUpdater.calls.isEmpty)
        XCTAssertEqual(notifier.callCount, 0)
    }
}
