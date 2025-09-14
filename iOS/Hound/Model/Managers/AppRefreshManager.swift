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

    // MARK: - Private Helpers

    private func attemptDogManagerRefresh(mainTabBarController: MainTabBarController? = MainTabBarController.mainTabBarController,
                                          dogManager: DogManager? = MainTabBarController.mainTabBarController?.dogManager) {
        guard shouldRefreshDogManager else { return }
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

    private func attemptFamilyRefresh() {
        guard shouldRefreshFamily else { return }
        guard MainTabBarController.mainTabBarController?.viewIfLoaded?.window != nil else {
            return
        }
        FamilyRequest.get(errorAlert: .automaticallyAlertForNone) { _, _ in
            self.shouldRefreshFamily = false
        }
    }
}
