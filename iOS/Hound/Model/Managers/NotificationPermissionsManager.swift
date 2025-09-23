//
//  NotificationPermissionsManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/31/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit
import UserNotifications

protocol NotificationAuthorizationCenter {
    func requestAuthorization(options: UNAuthorizationOptions, completionHandler: @escaping @Sendable (Bool, Error?) -> Void)
    func getAuthorizationStatus(completionHandler: @escaping @Sendable (UNAuthorizationStatus) -> Void)
}

extension UNUserNotificationCenter: NotificationAuthorizationCenter {
    func getAuthorizationStatus(completionHandler: @escaping @Sendable (UNAuthorizationStatus) -> Void) {
        getNotificationSettings { settings in
            completionHandler(settings.authorizationStatus)
        }
    }
}

protocol NotificationRemoteRegistrationHandling {
    func registerForRemoteNotifications()
}

struct NotificationRemoteRegistrationHandler: NotificationRemoteRegistrationHandling {
    func registerForRemoteNotifications() {
        UIApplication.shared.registerForRemoteNotifications()
    }
}

protocol NotificationAuthorizationStorage {
    var localIsNotificationAuthorized: Bool { get set }
    var isNotificationEnabled: Bool { get set }
    var isLoudNotificationEnabled: Bool { get set }
}

struct NotificationAuthorizationStore: NotificationAuthorizationStorage {
    var localIsNotificationAuthorized: Bool {
        get { LocalConfiguration.localIsNotificationAuthorized }
        set { LocalConfiguration.localIsNotificationAuthorized = newValue }
    }

    var isNotificationEnabled: Bool {
        get { UserConfiguration.isNotificationEnabled }
        set { UserConfiguration.isNotificationEnabled = newValue }
    }

    var isLoudNotificationEnabled: Bool {
        get { UserConfiguration.isLoudNotificationEnabled }
        set { UserConfiguration.isLoudNotificationEnabled = newValue }
    }
}

protocol NotificationUserUpdating {
    func update(body: JSONRequestBody, completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void)
}

struct NotificationUserUpdater: NotificationUserUpdating {
    func update(body: JSONRequestBody, completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void) {
        UserRequest.update(
            body: body,
            errorAlert: .automaticallyAlertOnlyForFailure,
            completionHandler: completionHandler
        )
    }
}

protocol NotificationPermissionPrompting {
    func presentPermissionPrompt(enableAction: @escaping () -> Void, notNowAction: @escaping () -> Void)
}

struct NotificationPermissionPrompt: NotificationPermissionPrompting {
    func presentPermissionPrompt(enableAction: @escaping () -> Void, notNowAction: @escaping () -> Void) {
        let askUserAlertController = HoundAlertController(
            title: "Turn On Notifications",
            message: "Don't miss important events like your dog needing help or a family member adding a log"
        )

        let turnOnNotificationsAlertAction = HoundAlertController.Action(title: "Enable", style: .default) { _ in
            enableAction()
        }

        let notNowAlertAction = HoundAlertController.Action(title: "Not Now", style: .cancel) { _ in
            notNowAction()
        }

        askUserAlertController.addAction(turnOnNotificationsAlertAction)
        askUserAlertController.addAction(notNowAlertAction)

        PresentationManager.enqueueViewController(askUserAlertController)
    }
}

protocol NotificationPermissionMainQueueDispatching {
    func execute(_ work: @escaping () -> Void)
}

struct NotificationPermissionMainQueueDispatcher: NotificationPermissionMainQueueDispatching {
    func execute(_ work: @escaping () -> Void) {
        DispatchQueue.main.async(execute: work)
    }
}

protocol NotificationSettingsSynchronizationNotifying {
    func didSynchronizeNotificationAuthorization()
}

struct NotificationSettingsSynchronizationNotifier: NotificationSettingsSynchronizationNotifying {
    func didSynchronizeNotificationAuthorization() {
        Task { @MainActor in
            SettingsNotifsVC.didSynchronizeNotificationAuthorization()
        }
    }
}

final class NotificationPermissionsManager: HoundManagerProtocol {

    // MARK: - HoundManagerProtocol

    func initialize() {
        guard didInitialize == false else {
            HoundLogger.general.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true
    }

    static let shared = NotificationPermissionsManager()

    private var didInitialize = false

    private let authorizationCenter: NotificationAuthorizationCenter
    private let remoteRegistrationHandler: NotificationRemoteRegistrationHandling
    private var authorizationStorage: NotificationAuthorizationStorage
    private let userUpdater: NotificationUserUpdating
    private let permissionPrompt: NotificationPermissionPrompting
    private let mainQueue: NotificationPermissionMainQueueDispatching
    private let settingsNotifier: NotificationSettingsSynchronizationNotifying

    init(
        authorizationCenter: NotificationAuthorizationCenter = UNUserNotificationCenter.current(),
        remoteRegistrationHandler: NotificationRemoteRegistrationHandling = NotificationRemoteRegistrationHandler(),
        authorizationStorage: NotificationAuthorizationStorage = NotificationAuthorizationStore(),
        userUpdater: NotificationUserUpdating = NotificationUserUpdater(),
        permissionPrompt: NotificationPermissionPrompting = NotificationPermissionPrompt(),
        mainQueue: NotificationPermissionMainQueueDispatching = NotificationPermissionMainQueueDispatcher(),
        settingsNotifier: NotificationSettingsSynchronizationNotifying = NotificationSettingsSynchronizationNotifier()
    ) {
        self.authorizationCenter = authorizationCenter
        self.remoteRegistrationHandler = remoteRegistrationHandler
        self.authorizationStorage = authorizationStorage
        self.userUpdater = userUpdater
        self.permissionPrompt = permissionPrompt
        self.mainQueue = mainQueue
        self.settingsNotifier = settingsNotifier
    }

    /**
     If localIsNotificationAuthorized == true && isNotificationEnabled == true, invokes registerForRemoteNotifications then the completionHandler.
     If shouldAdviseUserBeforeRequestingNotifications == false && localIsNotificationAuthorized == true, invokes registerForRemoteNotifications then the completionHandler.
     If shouldAdviseUserBeforeRequestingNotifications == false && localIsNotificationAuthorized == false, invokes performNotificationAuthorizationRequest().
     If shouldAdviseUserBeforeRequestingNotifications == true, presents alert controller that asks the user if they want to turn on notifications. If they say yes, invokes performNotificationAuthorizationRequest(), otherwise invokes registerForRemoteNotifications then the completionHandler.

     performNotificationAuthorizationRequest() uses Apple's requestAuthorization to show the classic "Turn On Notifications" message. If they say yes, then we are able to send the user notifications, if they say no, then we are unable to send the user notifications. Regardless of the result, we update LocalConfiguration and contact the Hound server.
     */
    func requestNotificationAuthorization(shouldAdviseUserBeforeRequestingNotifications: Bool, completionHandler: (() -> Void)?) {
        guard authorizationStorage.localIsNotificationAuthorized == false || authorizationStorage.isNotificationEnabled == false else {
            registerForRemoteNotificationsIfAuthorized()
            completionHandler?()
            return
        }

        guard shouldAdviseUserBeforeRequestingNotifications == true else {
            if authorizationStorage.localIsNotificationAuthorized == true {
                registerForRemoteNotificationsIfAuthorized()
                completionHandler?()
            }
            else {
                performNotificationAuthorizationRequest(completionHandler: completionHandler)
            }
            return
        }

        permissionPrompt.presentPermissionPrompt(
            enableAction: { [weak self] in
                self?.performNotificationAuthorizationRequest(completionHandler: completionHandler)
            },
            notNowAction: { [weak self] in
                guard let self else { return }
                self.registerForRemoteNotificationsIfAuthorized()
                completionHandler?()
            }
        )
    }

    private func performNotificationAuthorizationRequest(completionHandler: (() -> Void)?) {
        let beforeUpdateIsNotificationEnabled = authorizationStorage.isNotificationEnabled
        let beforeUpdateIsLoudNotificationEnabled = authorizationStorage.isLoudNotificationEnabled

        authorizationCenter.requestAuthorization(options: [.alert, .sound, .badge, .carPlay]) { [weak self] isGranted, _ in
            guard let self else { return }

            authorizationStorage.localIsNotificationAuthorized = isGranted
            registerForRemoteNotificationsIfAuthorized()

            authorizationStorage.isNotificationEnabled = isGranted
            authorizationStorage.isLoudNotificationEnabled = isGranted

            let body: JSONRequestBody = [
                Constant.Key.userConfigurationIsNotificationEnabled.rawValue: .bool(authorizationStorage.isNotificationEnabled),
                Constant.Key.userConfigurationIsLoudNotificationEnabled.rawValue: .bool(authorizationStorage.isLoudNotificationEnabled)
            ]

            userUpdater.update(body: body) { [weak self] responseStatus, _ in
                guard let self else { return }

                guard responseStatus != .failureResponse else {
                    authorizationStorage.isNotificationEnabled = beforeUpdateIsNotificationEnabled
                    authorizationStorage.isLoudNotificationEnabled = beforeUpdateIsLoudNotificationEnabled
                    return
                }

                mainQueue.execute {
                    completionHandler?()
                }
            }
        }
    }

    private func registerForRemoteNotificationsIfAuthorized() {
        guard authorizationStorage.localIsNotificationAuthorized == true else { return }

        mainQueue.execute { [remoteRegistrationHandler] in
            remoteRegistrationHandler.registerForRemoteNotifications()
        }
    }

    /// Checks to see that the status of localIsNotificationAuthorized matches the status of other notification settings. If there is an imbalance in notification settings or a change has occured, then updates the local settings and server settings to fix the issue
    func synchronizeNotificationAuthorization() {
        let beforeUpdateIsNotificationEnabled = authorizationStorage.isNotificationEnabled
        let beforeUpdateIsLoudNotificationEnabled = authorizationStorage.isLoudNotificationEnabled

        authorizationCenter.getAuthorizationStatus { [weak self] status in
            guard let self else { return }

            switch status {
            case .authorized, .provisional, .ephemeral:
                authorizeNotifications()
            case .denied, .notDetermined:
                denyNotifications(
                    beforeUpdateIsNotificationEnabled: beforeUpdateIsNotificationEnabled,
                    beforeUpdateIsLoudNotificationEnabled: beforeUpdateIsLoudNotificationEnabled
                )
            @unknown default:
                denyNotifications(
                    beforeUpdateIsNotificationEnabled: beforeUpdateIsNotificationEnabled,
                    beforeUpdateIsLoudNotificationEnabled: beforeUpdateIsLoudNotificationEnabled
                )
            }
        }
    }

    private func authorizeNotifications() {
        authorizationStorage.localIsNotificationAuthorized = true
        registerForRemoteNotificationsIfAuthorized()
    }

    private func denyNotifications(
        beforeUpdateIsNotificationEnabled: Bool,
        beforeUpdateIsLoudNotificationEnabled: Bool
    ) {
        authorizationStorage.localIsNotificationAuthorized = false

        guard authorizationStorage.isNotificationEnabled == true || authorizationStorage.isLoudNotificationEnabled == true else {
            return
        }

        authorizationStorage.isNotificationEnabled = false
        authorizationStorage.isLoudNotificationEnabled = false
        settingsNotifier.didSynchronizeNotificationAuthorization()

        var body: JSONRequestBody = [:]
        if authorizationStorage.isNotificationEnabled != beforeUpdateIsNotificationEnabled {
            body[Constant.Key.userConfigurationIsNotificationEnabled.rawValue] = .bool(authorizationStorage.isNotificationEnabled)
        }
        if authorizationStorage.isLoudNotificationEnabled != beforeUpdateIsLoudNotificationEnabled {
            body[Constant.Key.userConfigurationIsLoudNotificationEnabled.rawValue] = .bool(authorizationStorage.isLoudNotificationEnabled)
        }

        guard body.keys.isEmpty == false else {
            return
        }

        userUpdater.update(body: body) { [weak self] responseStatus, _ in
            guard let self else { return }

            guard responseStatus != .failureResponse else {
                authorizationStorage.isNotificationEnabled = beforeUpdateIsNotificationEnabled
                authorizationStorage.isLoudNotificationEnabled = beforeUpdateIsLoudNotificationEnabled
                settingsNotifier.didSynchronizeNotificationAuthorization()
                return
            }
        }
    }
}
