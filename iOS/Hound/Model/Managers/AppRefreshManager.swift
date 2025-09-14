//
//  AppRefreshManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/13/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class AppRefreshManager: HoundManagerProtocol {

    // MARK: - HoundManagerProtocol

    func initialize() {}

    static let shared = AppRefreshManager()

    private init() {}

    private var shouldRefreshDogManager: Bool = false
    private var shouldRefreshFamily: Bool = false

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
            guard UIApplication.shared.applicationState != .background else { return }
            guard let mainTBC = mainTabBarController,
                  let dogManager = dogManager,
                  mainTBC.viewIfLoaded?.window != nil else {
                return
            }
            DogsRequest.get(
                errorAlert: .automaticallyAlertForNone,
                dogManager: dogManager
            ) { fetchedDogManager, _, _ in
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
