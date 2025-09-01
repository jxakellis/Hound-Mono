//
//  AppDelegate.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/4/20.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import GoogleSignIn
import os.log
import UIKit
import UserNotifications

@UIApplicationMain

final class AppDelegate: UIResponder, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    private enum NotificationAction: String {
        case logNow = "NOTIFICATION_ACTION_LOG_NOW"
        case snooze = "NOTIFICATION_ACTION_SNOOZE"
        case dismiss = "NOTIFICATION_ACTION_DISMISS"
    }
    
    func application(_: UIApplication, didFinishLaunchingWithOptions _: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Override point for customization after application launch.
        HoundLogger.lifecycle.debug("Application Did Finish Launching with Options")
        
        // MUST come first, as other things might rely on user defaults
        PersistenceManager.loadUserDefaults()
        
        // Get InAppPurchaseManager to pre-load products
        InAppPurchaseManager.initialize()
        // Trigger the initialization of NetworkManager and start monitoring
        _ = NetworkManager.shared
        // Monitor changes to the system time zone
        _ = TimeZoneMonitor.shared
        
        UNUserNotificationCenter.current().delegate = self
        configureNotificationActions()
        
        return true
    }
    
    // MARK: UISceneSession Lifecycle
    
    func application(_: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options _: UIScene.ConnectionOptions) -> UISceneConfiguration {
        // Called when a new scene session is being created.
        // Use this function to select a configuration to create the new scene with.
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }
    
    func application(_: UIApplication, didDiscardSceneSessions _: Set<UISceneSession>) {
        HoundLogger.lifecycle.debug("Application Did Discard Scene Sessions")
        // DO NOT CALL IMPORTANT LIFECYCLE OPERATIONS FROM HERE, IF ASSOCIATED SCENE OPERATION EXISTS (e.g. sceneDidEnterBackground), USE THAT INSTEAD. These function are inconsistent as should be only used as backups, as scene drive lifecycle takes precedence
        PersistenceManager.didEnterBackground(isTerminating: true)
    }
    
    func applicationWillEnterForeground(_: UIApplication) {
        HoundLogger.lifecycle.debug("Application Will Enter Foreground")
        // DO NOT CALL IMPORTANT LIFECYCLE OPERATIONS FROM HERE, IF ASSOCIATED SCENE OPERATION EXISTS (e.g. sceneDidEnterBackground), USE THAT INSTEAD. These function are inconsistent as should be only used as backups, as scene drive lifecycle takes precedence
    }
    
    func applicationDidEnterBackground(_: UIApplication) {
        HoundLogger.lifecycle.debug("Application Did Enter Background")
        // DO NOT CALL IMPORTANT LIFECYCLE OPERATIONS FROM HERE, IF ASSOCIATED SCENE OPERATION EXISTS (e.g. sceneDidEnterBackground), USE THAT INSTEAD. These function are inconsistent as should be only used as backups, as scene drive lifecycle takes precedence
    }
    
    func applicationWillTerminate(_: UIApplication) {
        HoundLogger.lifecycle.debug("Application Will Terminate")
        // DO NOT CALL IMPORTANT LIFECYCLE OPERATIONS FROM HERE, IF ASSOCIATED SCENE OPERATION EXISTS (e.g. sceneDidEnterBackground), USE THAT INSTEAD. These function are inconsistent as should be only used as backups, as scene drive lifecycle takes precedence
        PersistenceManager.didEnterBackground(isTerminating: true)
    }
    
    func application(_: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let tokenParts = deviceToken.map { data in String(format: "%02.2hhx", data) }
        let token = tokenParts.joined()
        
        HoundLogger.general.debug("AppDelegate.didRegisterForRemoteNotificationsWithDeviceToken: Registered for remote notifications for token: \(token)")
        
        // If the new deviceToken is different from the saved deviceToken (i.e. there is a new token or there was no token saved), then store it and attempt to update the server
        guard token != UserConfiguration.userNotificationToken else { return }
        
        UserConfiguration.userNotificationToken = token
        
        guard UserInformation.userId != nil, AuthManager.signInMethod != nil else {
            HoundLogger.general.error("AppDelegate.didRegisterForRemoteNotificationsWithDeviceToken: Unable to send token to server")
            return
        }
        
        let body: JSONRequestBody = [Constant.Key.userNotificationToken.rawValue: .string(token)]
        UserRequest.update(
            errorAlert: .automaticallyAlertForNone,
            body: body
        ) { responseStatus, _ in
            guard responseStatus != .failureResponse else {
                return
            }
        }
    }
    
    func application(_: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        HoundLogger.general.error("didFailToRegisterForRemoteNotificationsWithError: Failed to register for remote notifications with error: \(error.localizedDescription)")
    }
    
    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        // look for the aps body
        guard let aps = userInfo["aps"] as? [String: Any] else {
            completionHandler(.noData)
            return
        }
        
        guard let category = aps["category"].decodeAsString() else {
            completionHandler(.noData)
            return
        }
        
        if category.contains("NOTIFICATION_CATEGORY_USER_KICKED") {
            // user was kicked from their family so we should back them into the server sync meny
            PersistenceManager.clearStorageToRejoinFamily()
            PresentationManager.dismissToViewControllerIfNotPresentingOrQueued(target: ServerSyncVC.self, barrier: ServerFamilyIntroductionVC.self)
            completionHandler(.newData)
            return
        }
        else if category.contains("NOTIFICATION_CATEGORY_FAMILY") {
            // family was updated so we should refresh the family
            MainTabBarController.shouldSilentlyRefreshFamily = true
            completionHandler(.newData)
            return
        }
        // Always refresh the dog manager when we recieve a log notification, as that means another user logged something.
        // If we invoke on 'NOTIFICATION_CATEGORY_REMINDER' as well, then everytime a reminder triggers its alarm and a notification comes thru, it will cause a refresh. This will cause a weird interaction as we will be simultaneously showing an alert in app
        else if category.contains("NOTIFICATION_CATEGORY_LOG") {
            MainTabBarController.shouldSilentlyRefreshDogManager = true
            if application.applicationState == .active,
               category.contains("NOTIFICATION_CATEGORY_LOG_CREATED") || category.contains("NOTIFICATION_CATEGORY_LOG_LIKED"),
               let alert = aps["alert"] {
                var bannerTitle: String?
                var bannerSubtitle: String?
                if let alertString = alert as? String {
                    bannerTitle = alertString
                }
                else if let alertDict = alert as? [String: Any] {
                    bannerTitle = alertDict["title"].decodeAsString()
                    bannerSubtitle = alertDict["body"].decodeAsString()
                }
                if let bannerTitle = bannerTitle, bannerTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false {
                    PresentationManager.enqueueBanner(
                        title: bannerTitle,
                        subtitle: bannerSubtitle,
                        style: .info
                    )
                }
            }
            completionHandler(.newData)
            return
        }
        // if the notification is a reminder, then check to see if loud notification can be played
        else if category.contains("NOTIFICATION_CATEGORY_REMINDER") {
            // check to see if we have a reminderLastModified available to us
            if let reminderLastModifiedString = userInfo["reminderLastModified"].decodeAsString(), let reminderLastModified = reminderLastModifiedString.formatISO8601IntoDate() {
                if let previousDogManagerSynchronization = LocalConfiguration.previousDogManagerSynchronization, previousDogManagerSynchronization.distance(to: reminderLastModified) > 0 {
                    // If the reminder was modified after the last time we synced our whole dogManager, then that means our local reminder is out of date.
                    // This makes our local reminder untrustworthy. The server reminder could have been deleted (and we don't know), the server reminder could have been created (and we don't have it locally), or the server reminder could have had its timing changes (and our locally timing will be inaccurate).
                    // Therefore, we should refresh the dogManager to make sure we are up to date on important features of the reminder's state: create, delete, timing.
                    // Once everything is synced again, the alarm will be shown as expected.
                    
                    // Note: we also individually refresh a reminder before immediately constructing its alertController for its alarm. This ensure, even if the user has notifications turned off (meaning this piece of code right here won't be executed), that the reminder they are being show is up to date.
                    MainTabBarController.shouldSilentlyRefreshDogManager = true
                }
                else if LocalConfiguration.previousDogManagerSynchronization == nil {
                    MainTabBarController.shouldSilentlyRefreshDogManager = true
                }
            }
            
            AudioManager.playLoudNotification()
            
            completionHandler(.newData)
            return
        }
        
        completionHandler(.noData)
    }
    
    func userNotificationCenter(_: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        guard let action = NotificationAction(rawValue: response.actionIdentifier) else {
            completionHandler()
            return
        }
        
        let userInfo = response.notification.request.content.userInfo
        
        guard let dogUUIDString = userInfo[Constant.Key.dogUUID.rawValue].decodeAsString(),
              let reminderUUIDString = userInfo[Constant.Key.reminderUUID.rawValue].decodeAsString(),
              let dogUUID = UUID(uuidString: dogUUIDString),
              let reminderUUID = UUID(uuidString: reminderUUIDString),
              let dog = LocalConfiguration.globalDogManager?.findDog(dogUUID: dogUUID),
              let reminder = dog.dogReminders.findReminder(reminderUUID: reminderUUID)  else {
            HoundLogger.general.error("AppDelegate.userNotificationCenter: Unable to process notification action due to missing or invalid dogUUID \(userInfo[Constant.Key.dogUUID.rawValue] ?? "") or reminderUUID \(userInfo[Constant.Key.reminderUUID.rawValue] ?? "")")
            completionHandler()
            return
        }
        
        // Reminder data may have changed since the notification was scheduled, so
        // retrieve the latest reminder from the server before handling the action.
        AppReadyManager.performWhenReady(requireActive: false) {
            let backgroundTask: UIBackgroundTaskIdentifier =
            (UIApplication.shared.applicationState != .active)
            ? UIApplication.shared.beginBackgroundTask(withName: "NotificationAction", expirationHandler: {
                // Don’t capture the task id here; just log.
                HoundLogger.general.error("AppDelegate.userNotificationCenter: Background task expired before completion")
            })
            : .invalid
            
            RemindersRequest.get(errorAlert: .automaticallyAlertForNone, dogUUID: dogUUID, reminder: reminder) { fetchedReminder, responseStatus, _ in
                guard responseStatus != .failureResponse, let fetchedReminder = fetchedReminder else {
                    completionHandler()
                    if backgroundTask != .invalid { UIApplication.shared.endBackgroundTask(backgroundTask) }
                    return
                }
                
                switch action {
                case .logNow:
                    ReminderAlarmManager.userSelectedPrepareToLogAlarm(dogUUID: dogUUID, reminder: fetchedReminder)
                    ReminderTimingManager.didCompleteForReminderTimer(reminderUUID: reminderUUID, type: .alarmTimer)
                    
                    if let dogManager = LocalConfiguration.globalDogManager,
                       let mainTBC = MainTabBarController.mainTabBarController,
                       let logActionType = fetchedReminder.reminderActionType.associatedLogActionTypes.first {
                        let vc = LogsAddLogVC()
                        vc.setup(delegate: mainTBC, dogManager: dogManager, dogUUIDToUpdate: nil, logToUpdate: nil)
                        vc.prefill(reminderUUID: fetchedReminder.reminderUUID, dogUUID: dogUUID, logActionType: logActionType, logStartDate: Date())
                        PresentationManager.enqueueViewController(vc, forceToFront: true)
                    }
                case .snooze:
                    ReminderAlarmManager.userSelectedSnoozeAlarm(dogUUID: dogUUID, reminder: fetchedReminder)
                    ReminderTimingManager.didCompleteForReminderTimer(reminderUUID: reminderUUID, type: .alarmTimer)
                case .dismiss:
                    ReminderAlarmManager.userSelectedDismissAlarm(dogUUID: dogUUID, reminder: fetchedReminder)
                    ReminderTimingManager.didCompleteForReminderTimer(reminderUUID: reminderUUID, type: .alarmTimer)
                }
                
                completionHandler()
                if backgroundTask != .invalid { UIApplication.shared.endBackgroundTask(backgroundTask) }
            }
        }
    }
    
    private func configureNotificationActions() {
        let logAction = UNNotificationAction(
            identifier: NotificationAction.logNow.rawValue,
            title: "Log Now",
            options: [.foreground]
        )
        let snoozeAction = UNNotificationAction(
            identifier: NotificationAction.snooze.rawValue,
            title: "Snooze",
            options: []
        )
        let dismissAction = UNNotificationAction(
            identifier: NotificationAction.dismiss.rawValue,
            title: "Dismiss",
            options: [.destructive]
        )
        let reminderCategory = UNNotificationCategory(
            identifier: "NOTIFICATION_CATEGORY_REMINDER",
            actions: [logAction, snoozeAction, dismissAction],
            intentIdentifiers: [],
            options: []
        )
        UNUserNotificationCenter.current().setNotificationCategories([reminderCategory])
    }
    
    func application(_: UIApplication, supportedInterfaceOrientationsFor _: UIWindow?) -> UIInterfaceOrientationMask {
        return [.portrait]
    }
    
    func application(_: UIApplication, open url: URL,
                     options _: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        return GIDSignIn.sharedInstance.handle(url)
    }
}
