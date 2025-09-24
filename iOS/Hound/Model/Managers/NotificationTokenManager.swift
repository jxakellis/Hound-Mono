//
//  NotificationTokenManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/21/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

protocol NotificationTokenStoring {
    var userNotificationToken: String? { get set }
}

struct NotificationTokenStore: NotificationTokenStoring {
    var userNotificationToken: String? {
        get { UserConfiguration.userNotificationToken }
        set { UserConfiguration.userNotificationToken = newValue }
    }
}

protocol NotificationTokenAuthStateProviding {
    var canSynchronizeNotificationToken: Bool { get }
}

struct NotificationTokenAuthStateProvider: NotificationTokenAuthStateProviding {
    var canSynchronizeNotificationToken: Bool {
        UserInformation.userId != nil && AuthManager.signInMethod != nil
    }
}

protocol NotificationTokenUserUpdating {
    func update(body: JSONRequestBody, completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void)
}

struct NotificationTokenUserUpdater: NotificationTokenUserUpdating {
    func update(body: JSONRequestBody, completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void) {
        UserRequest.update(
            body: body,
            errorAlert: .automaticallyAlertForNone,
            completionHandler: completionHandler
        )
    }
}

final class NotificationTokenManager: HoundManagerProtocol {

    // MARK: - HoundManagerProtocol

    func initialize() {
        synchronizeTokenWithServer(shouldLogIfUnauthorized: false)
    }

    static let shared = NotificationTokenManager()

    private var tokenStore: NotificationTokenStoring
    private let authStateProvider: NotificationTokenAuthStateProviding
    private let userUpdater: NotificationTokenUserUpdating

    init(tokenStore: NotificationTokenStoring = NotificationTokenStore(),
         authStateProvider: NotificationTokenAuthStateProviding = NotificationTokenAuthStateProvider(),
         userUpdater: NotificationTokenUserUpdating = NotificationTokenUserUpdater()) {
        self.tokenStore = tokenStore
        self.authStateProvider = authStateProvider
        self.userUpdater = userUpdater
    }

    func didRegisterForRemoteNotifications(deviceToken: Data) {
        let tokenParts = deviceToken.map { data in String(format: "%02.2hhx", data) }
        let token = tokenParts.joined()

        HoundLogger.Features.Notifications.root.debug("NotificationTokenManager.didRegisterForRemoteNotifications: Registered remote notifications token: \(token)")

        updateTokenIfNeeded(token)
    }

    func updateTokenIfNeeded(_ token: String) {
        guard token != tokenStore.userNotificationToken else { return }

        tokenStore.userNotificationToken = token
        synchronizeTokenWithServer(shouldLogIfUnauthorized: true)
    }

    private func synchronizeTokenWithServer(shouldLogIfUnauthorized: Bool) {
        guard let token = tokenStore.userNotificationToken else { return }

        guard authStateProvider.canSynchronizeNotificationToken else {
            if shouldLogIfUnauthorized {
                HoundLogger.Features.Notifications.root.error("NotificationTokenManager.synchronizeTokenWithServer: Unable to send token to server")
            }
            return
        }

        let body: JSONRequestBody = [Constant.Key.userNotificationToken.rawValue: .string(token)]
        userUpdater.update(body: body) { responseStatus, _ in
            guard responseStatus != .failureResponse else {
                return
            }
        }
    }
}
