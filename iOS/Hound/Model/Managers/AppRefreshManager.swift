//
//  AppRefreshManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/13/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class AppRefreshManager: HoundManagerProtocol {

    enum Default {
        static let pendingOfflineRetryDelay: TimeInterval = 1.0
    }

    // MARK: - HoundManagerProtocol

    func initialize() {}

    static let shared = AppRefreshManager()

    private init() {}

    private var shouldRefreshDogManager: Bool = false
    private var shouldRefreshFamily: Bool = false
    private var pendingDogManagerRetry: DispatchWorkItem?

    // MARK: - Test Hooks

    var fetchDogManagerOverride: ((DogManager, @escaping (DogManager?) -> Void) -> Void)?
    var applicationStateOverride: UIApplication.State?
    var pendingOfflineRetryDelayOverride: TimeInterval?

    func requestDogManagerRefresh() {
        shouldRefreshDogManager = true
        attemptDogManagerRefresh()
    }

    func requestFamilyRefresh() {
        shouldRefreshFamily = true
        attemptFamilyRefresh()
    }

    func processPendingRefreshes(mainTabBarController: MainTabBarController,
                                 dogManager: DogManager) {
        attemptDogManagerRefresh(mainTabBarController: mainTabBarController,
                                 dogManager: dogManager)
        attemptFamilyRefresh()
    }
    
    func refreshOnMainAppearance() {
        NotificationPermissionsManager.shared.synchronizeNotificationAuthorization()
    }

    func setupOnMainAppearance(dogManager: DogManager) {
        
        ReminderTimingManager.shared.initializeReminderTimers(dogManager: dogManager)
        
        if UserInformation.isUserFamilyHead {
            InAppPurchaseManager.shared.showPriceConsentIfNeeded()
        }

        ShowBonusInformationManager.showOutdatedAppVersionBannerIfNeeded()
        ShowBonusInformationManager.showReleaseNotesBannerIfNeeded()

        if let token = UserConfiguration.userNotificationToken {
            let body: JSONRequestBody = [Constant.Key.userNotificationToken.rawValue: .string(token)]
            UserRequest.update(errorAlert: .automaticallyAlertForNone, body: body) { _, _ in }
        }

        TimeZoneManager.shared.updateDeviceTimeZoneOnServer()
    }

    // MARK: - Private Helpers

    private func attemptDogManagerRefresh(mainTabBarController: MainTabBarController? = MainTabBarController.mainTabBarController,
                                          dogManager: DogManager? = MainTabBarController.mainTabBarController?.dogManager) {
        DispatchQueue.main.async {
            guard self.shouldRefreshDogManager else { return }

            let applicationState = self.applicationStateOverride ?? UIApplication.shared.applicationState
            guard applicationState != .background else { return }

            guard let mainTBC = mainTabBarController,
                  let dogManager = dogManager,
                  mainTBC.viewIfLoaded?.window != nil else {
                return
            }

            guard OfflineModeManager.shared.hasActiveOrPendingSync == false else {
                self.scheduleDogManagerRetry(mainTabBarController: mainTBC, dogManager: dogManager)
                return
            }

            self.fetchDogManager(dogManager: dogManager) { fetchedDogManager in
                self.pendingDogManagerRetry?.cancel()
                self.pendingDogManagerRetry = nil
                self.shouldRefreshDogManager = false
                guard let fetchedDogManager = fetchedDogManager else { return }
                mainTBC.setDogManager(
                    sender: Sender(source: self, lastLocation: self),
                    dogManager: fetchedDogManager
                )
            }
        }
    }

    private func attemptFamilyRefresh() {
        DispatchQueue.main.async {
            guard self.shouldRefreshFamily else { return }
            guard UIApplication.shared.applicationState != .background else { return }
            guard MainTabBarController.mainTabBarController?.viewIfLoaded?.window != nil else {
                return
            }
            FamilyRequest.get(errorAlert: .automaticallyAlertForNone) { _, _ in
                self.shouldRefreshFamily = false
            }
        }
    }
}

private extension AppRefreshManager {
    func fetchDogManager(dogManager: DogManager, completion: @escaping (DogManager?) -> Void) {
        if let override = fetchDogManagerOverride {
            override(dogManager, completion)
            return
        }

        DogsRequest.get(
            errorAlert: .automaticallyAlertForNone,
            dogManager: dogManager
        ) { fetchedDogManager, _, _ in
            completion(fetchedDogManager)
        }
    }

    func scheduleDogManagerRetry(mainTabBarController: MainTabBarController, dogManager: DogManager) {
        pendingDogManagerRetry?.cancel()

        let delay = pendingOfflineRetryDelayOverride ?? Default.pendingOfflineRetryDelay
        let workItem = DispatchWorkItem { [weak self, weak mainTabBarController, weak dogManager] in
            guard let self else { return }
            guard let mainTabBarController = mainTabBarController,
                  let dogManager = dogManager else {
                return
            }
            self.attemptDogManagerRefresh(
                mainTabBarController: mainTabBarController,
                dogManager: dogManager
            )
        }
        pendingDogManagerRetry = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
    }
}
