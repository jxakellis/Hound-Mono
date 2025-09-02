//
//  PersistenceManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/16/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import KeychainSwift
import StoreKit
import UIKit

enum PersistenceManager {
    
    /// Sometimes when the app is launchniong, it calls didEnterBackground, which causes us to save our UserDefaults even before we've loaded them
    private static var hasLoadedUserDefault: Bool = false
    /// Called by App or Scene Delegate when setting up in didFinishLaunchingWithOptions, can be either the first time setup or a recurring setup (i.e. not the app isnt being opened for the first time)
    static func loadAllUserDefaults() {
        // MARK: Log Launch

        HoundLogger.general.debug("\n-----Device Info-----\n Model: \(UIDevice.current.model) \n Name: \(UIDevice.current.name) \n System Name: \(UIDevice.current.systemName) \n System Version: \(UIDevice.current.systemVersion)")

        // MARK: Save App State Values

        if let stored = UserDefaults.standard.object(forKey: Constant.Key.localAppVersion.rawValue).decodeAsString() {
            AppVersion.previousAppVersion = AppVersion(from: stored)
        }
        else {
            AppVersion.previousAppVersion = nil
        }
        
        HoundLogger.general.debug("App Version: \(AppVersion.current.rawValue), Previous App Version: \(AppVersion.previousAppVersion?.rawValue ?? "nil")")

        // If the previousAppVersion is less than the oldestCompatibleAppVersion, the user's data is no longer compatible and therefore should be redownloaded.
        if !AppVersion.isCompatible(previous: AppVersion.previousAppVersion) {
            HoundLogger.general.debug("App version \(AppVersion.previousAppVersion?.rawValue ?? "nil") is no longer compatible with this version of Hound (\(AppVersion.current.rawValue)). Clearing storage to re-download data.")
            if (AppVersion.previousAppVersion ?? .v4_1_0) < AppVersion.v4_2_0 {
                // account based changes in 4.2.0
                clearStorageToReloginToAccount()
            }
            LocalConfiguration.resetDogManager()
        }

        UserDefaults.standard.set(AppVersion.current.rawValue, forKey: Constant.Key.localAppVersion.rawValue)

        UserDefaults.standard.set(true, forKey: "_UIConstraintBasedLayoutLogUnsatisfiable")

        // MARK: Load App Information

        // GlobalTypes MUST come first, as otherwise other classes (e.g. dog/logs/reminder) that reference it will crash when they get a null reference for GlobalTypes.shared!
        GlobalTypes.retrieve()
        AuthManager.retrieve()
        UserInformation.retrieve()
        FamilyInformation.retrieve()
        UserConfiguration.retrieve()
        LocalConfiguration.retrieve()
        OfflineModeManager.retrieve()
        hasLoadedUserDefault = true
    }
    
    private static var mostRecentPersist: Date?
    static func persistAllUserDefaults() {
        guard hasLoadedUserDefault else {
            return
        }
        if let mostRecentPersist = mostRecentPersist, mostRecentPersist.distance(to: Date()) <= 1 {
            // don't save more than once per second
            return
        }
        mostRecentPersist = Date()
        
        GlobalTypes.persist()
        AuthManager.persist()
        UserInformation.persist()
        FamilyInformation.persist()
        UserConfiguration.persist()
        LocalConfiguration.persist()
        OfflineModeManager.persist()
    }
    
    /// Called by App or Scene Delegate when entering the background, used to save information, can be called when terminating for a slightly modifed case.
    static func didEnterBackground(isTerminating: Bool) {
        guard hasLoadedUserDefault else {
            return
        }
       
        // Check to see if the user is eligible for loud notifications
        // Don't check for enabled reminders, as client could be out of sync with server
        if UserConfiguration.isNotificationEnabled, UserConfiguration.isLoudNotificationEnabled {
            if isTerminating == true {
                // Send notification to user that their loud notifications won't work
                AlertRequest.create(errorAlert: .automaticallyAlertForNone, completionHandler: { _, _ in
                })
            }
            else {
                // app isn't terminating so add background silence
                AudioManager.stopAudio()
                AudioManager.playSilenceAudio()
            }
        }

        persistAllUserDefaults()
    }
    
    

    static func didBecomeActive() {
        // Scene must be active for synchronizeReminderAlarmQueueIfNeeded to work
        ReminderAlarmManager.synchronizeReminderAlarmQueueIfNeeded()

        // If the app hasn't refreshed the dogManager for a given amount of time, then refresh the data.
        if let previousDogManagerSynchronization = LocalConfiguration.previousDogManagerSynchronization, previousDogManagerSynchronization.distance(to: Date()) >= 1 {
            MainTabBarController.shouldSilentlyRefreshDogManager = true
            MainTabBarController.shouldSilentlyRefreshFamily = true
        }
        else if LocalConfiguration.previousDogManagerSynchronization == nil {
            MainTabBarController.shouldSilentlyRefreshDogManager = true
            MainTabBarController.shouldSilentlyRefreshFamily = true
        }
    }

    static func willEnterForeground() {
        // Invocation of synchronizeNotificationAuthorization from willEnterForeground will only be accurate in conjuction with invocation of synchronizeNotificationAuthorization in viewIsAppearing of MainTabBarController. This makes it so every time Hound is opened, either from the background or from terminated, notifications are properly synced.
        // 1. Hound entering foreground from being terminated. willEnterForeground called upon initial launch of Hound although UserConfiguration (and notification settings) aren't loaded from the server, but viewIsAppearing MainTabBarController will catch as it's invoked once ServerSyncVC is done loading (and notification settings are loaded
        // 2. Hound entering foreground after entering background. viewIsAppearing MainTabBarController won't catch as MainTabBarController's view isn't appearing anymore but willEnterForeground will catch any imbalance as it's called once app is loaded to foreground
        NotificationPermissionsManager.synchronizeNotificationAuthorization()

        // stop any loud notifications that may have occured
        AudioManager.stopAudio()

        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
    }

    /// It is important to persist this value to memory immediately. Apple keeps track of when we ask the user for a rate review and we must keep accurate track. But, if Hound crashes before we can save an updated value of localPreviousDatesUserReviewRequested, then our value and Apple's true value is mismatched.
    static func persistRateReviewRequestedDates() {
        UserDefaults.standard.set(LocalConfiguration.localPreviousDatesUserReviewRequested, forKey: Constant.Key.localPreviousDatesUserReviewRequested.rawValue)
    }

    /// Removes values stored in the keychain and UserDefaults for userId. Additionally, invokes clearStorageToRejoinFamily().
    static func clearStorageToReloginToAccount() {
        UserInformation.reset()
        UserConfiguration.reset()
        AuthManager.reset()

        clearStorageToRejoinFamily()
    }

    /// Removes values stored in the keychain and UserDefaults for localHasCompletedHoundIntroductionViewController, localHasCompletedRemindersIntroductionViewController, localHasCompletedFamilyUpgradeIntroductionViewController, previousDogManagerSynchronization, and dogManager.
    static func clearStorageToRejoinFamily() {
        FamilyInformation.reset()
        LocalConfiguration.reset()
        LocalConfiguration.resetDogManager()
    }
}
