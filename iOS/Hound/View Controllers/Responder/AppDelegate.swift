//
//  AppDelegate.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/4/20.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

// import FBSDKCoreKit
import GoogleSignIn
import NotificationBannerSwift
import os.log
import UIKit
import UserNotifications

@UIApplicationMain

final class AppDelegate: UIResponder, UIApplicationDelegate, UNUserNotificationCenterDelegate {

//    private enum LocalConstant {
//        static let facebookGraphAPIVersion = "v19.0"
//        static let isFacebookAdvertiserIDCollectionEnabled = false
//        static let isFacebookAutoLogAppEventsEnabled = false
//    }

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Override point for customization after application launch.
        HoundLogger.lifecycle.debug("Application Did Finish Launching with Options")

//        configureFacebookSDK()
//        ApplicationDelegate.shared.application(application, didFinishLaunchingWithOptions: launchOptions)
        
        // MARK: Log Launch

        HoundLogger.App.configuration.debug("\n-----Device Info-----\n Model: \(UIDevice.current.model) \n Name: \(UIDevice.current.name) \n System Name: \(UIDevice.current.systemName) \n System Version: \(UIDevice.current.systemVersion)")
        
        // MARK: Log Development Constants
        HoundLogger.App.configuration.debug(
            "\n-----Development Constants-----" +
                "\n isProductionEnvironment: \(Constant.Development.isProductionEnvironment)" +
                "\n isProductionServer: \(Constant.Development.isProductionServer)" +
                "\n isProductionDatabase: \(Constant.Development.isProductionDatabase)" +
                "\n url: \(Constant.Development.url)" +
                "\n minuteInterval: \(Constant.Development.minuteInterval)" +
                "\n googleClientID: \(Constant.Development.googleClientID)" +
                "\n googleServerClientID: \(Constant.Development.googleServerClientID)" // +
//                "\n facebookAppID: \(Constant.Development.facebookAppID)" +
//                "\n facebookClientToken: \(Constant.Development.facebookClientToken)"
        )

        // MUST come first, as other things might rely on user defaults
        PersistenceManager.loadAllUserDefaults()

        HoundManager.shared.initialize(for: .appLaunch)

        UNUserNotificationCenter.current().delegate = self

        DispatchQueue.global(qos: .userInitiated).async {
            TimeZone.prewarmHoundCaches()
        }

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
        NotificationTokenManager.shared.didRegisterForRemoteNotifications(deviceToken: deviceToken)
    }
    
    func application(_: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        HoundLogger.Features.Notifications.permissions.error("didFailToRegisterForRemoteNotificationsWithError: Failed to register for remote notifications with error: \(error.localizedDescription)")
    }
    
    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        // look for the aps body
        guard let aps = userInfo["aps"] as? [String: Any] else {
            completionHandler(.noData)
            return
        }
        
        guard let categoryString = aps["category"].decodeAsString(),
              let notificationCategory = NotificationCategory(identifier: categoryString) else {
            completionHandler(.noData)
            return
        }

        switch notificationCategory {
        case .user(.kicked):
            // user was kicked from their family so we should back them into the server sync meny
            PersistenceManager.clearStorageToRejoinFamily()
            PresentationManager.dismissToViewControllerIfNotPresentingOrQueued(target: ServerSyncVC.self, barrier: ServerFamilyIntroductionVC.self)
            completionHandler(.newData)
            return

        case .family:
            // family was updated so we should refresh the family
            AppRefreshManager.shared.requestFamilyRefresh()
            completionHandler(.newData)
            return

        case let .log(logAction):
            // Always refresh the dog manager when we recieve a log notification, as that means another user logged something.
            // If we invoke on 'NOTIFICATION_CATEGORY_REMINDER' as well, then everytime a reminder triggers its alarm and a notification comes thru, it will cause a refresh. This will cause a weird interaction as we will be simultaneously showing an alert in app
            AppRefreshManager.shared.requestDogManagerRefresh()
            if application.applicationState == .active,
               (logAction == .created || logAction == .liked),
               let alert = aps["alert"] {
                _ = presentBannerIfPossible(alert: alert, style: .info)
            }
            completionHandler(.newData)
            return

        case let .dog(dogAction):
            if dogAction == .birthday {
                if application.applicationState == .active,
                   let alert = aps["alert"] {
                    _ = presentBannerIfPossible(alert: alert, style: .info)
                }
                completionHandler(.newData)
                return
            }

        case .reminder:
            // if the notification is a reminder, then check to see if loud notification can be played
            if let reminderLastModifiedString = userInfo["reminderLastModified"].decodeAsString(), let reminderLastModified = reminderLastModifiedString.formatISO8601IntoDate() {
                if let previousDogManagerSynchronization = LocalConfiguration.previousDogManagerSynchronization, previousDogManagerSynchronization.distance(to: reminderLastModified) > 0 {
                    // If the reminder was modified after the last time we synced our whole dogManager, then that means our local reminder is out of date.
                    // This makes our local reminder untrustworthy. The server reminder could have been deleted (and we don't know), the server reminder could have been created (and we don't have it locally), or the server reminder could have had its timing changes (and our locally timing will be inaccurate).
                    // Therefore, we should refresh the dogManager to make sure we are up to date on important features of the reminder's state: create, delete, timing.
                    // Once everything is synced again, the alarm will be shown as expected.

                    // Note: we also individually refresh a reminder before immediately constructing its alertController for its alarm. This ensure, even if the user has notifications turned off (meaning this piece of code right here won't be executed), that the reminder they are being show is up to date.
                    AppRefreshManager.shared.requestDogManagerRefresh()
                }
                else if LocalConfiguration.previousDogManagerSynchronization == nil {
                    AppRefreshManager.shared.requestDogManagerRefresh()
                }
            }

            AudioManager.shared.playLoudNotification()

            completionHandler(.newData)
            return

        default:
            break
        }

        completionHandler(.noData)
    }
    
    func userNotificationCenter(_: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        NotificationActionManager.shared.handle(response: response, completionHandler: completionHandler)
    }
    
    func application(_: UIApplication, supportedInterfaceOrientationsFor _: UIWindow?) -> UIInterfaceOrientationMask {
        return [.portrait]
    }
    
    func application(_ application: UIApplication, open url: URL,
                     options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        return handle(url: url, options: options)
    }

    @discardableResult
    func handle(url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        if url == Constant.Link.stopLiveActivity {
            AppStateQueueManager.shared.enqueue(behavior: .requireAppActive) { [weak self] in
                self?.handleLiveActivityDeepLink(stopActivity: true)
            }
            return true
        }

        if url == Constant.Link.openLiveActivity {
            AppStateQueueManager.shared.enqueue(behavior: .requireAppActive) { [weak self] in
                self?.handleLiveActivityDeepLink(stopActivity: false)
            }
            return true
        }

//        if ApplicationDelegate.shared.application(UIApplication.shared, open: url, options: options) {
//            return true
//        }

        GIDSignIn.sharedInstance.configuration = GIDConfiguration(
            clientID: Constant.Development.googleClientID,
            serverClientID: Constant.Development.googleServerClientID
        )
        return GIDSignIn.sharedInstance.handle(url)
    }

    @discardableResult
    private func presentBannerIfPossible(alert: Any, style: BannerStyle = .info) -> Bool {
        var bannerTitle: String?
        var bannerSubtitle: String?

        if let alertString = alert as? String {
            bannerTitle = alertString
        }
        else if let alertDict = alert as? [String: Any] {
            bannerTitle = alertDict["title"].decodeAsString()
            bannerSubtitle = alertDict["body"].decodeAsString()
        }

        guard let bannerTitle, bannerTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false else {
            return false
        }

        let trimmedSubtitle = bannerSubtitle?.trimmingCharacters(in: .whitespacesAndNewlines)

        PresentationManager.enqueueBanner(
            title: bannerTitle,
            subtitle: trimmedSubtitle,
            style: style
        )

        return true
    }

    private func handleLiveActivityDeepLink(stopActivity: Bool) {
        if stopActivity {
            guard let mainTabBarController = MainTabBarController.mainTabBarController else {
                HoundLogger.Features.liveActivities.error("AppDelegate.handleLiveActivityDeepLink: main tab bar controller unavailable for stop action")
                return
            }

            mainTabBarController.prepareForLiveActivityStopDeepLink()

            guard let data = LiveActivityManager.shared.stop() else {
                HoundLogger.Features.liveActivities.error("AppDelegate.handleLiveActivityDeepLink: no active live activity to stop")
                mainTabBarController.cancelPreparedLiveActivityStopDeepLink()
                return
            }

            mainTabBarController.presentLiveActivityLog(
                liveActivityData: data,
                isStopping: true,
                ignoreUpcomingStopNotification: true
            )
            return
        }

        guard let session = LiveActivityManager.shared.session else {
            HoundLogger.Features.liveActivities.error("AppDelegate.handleLiveActivityDeepLink: no active live activity session to open")
            return
        }

        guard let mainTabBarController = MainTabBarController.mainTabBarController else {
            HoundLogger.Features.liveActivities.error("AppDelegate.handleLiveActivityDeepLink: main tab bar controller unavailable for open action")
            return
        }

        mainTabBarController.presentLiveActivityLog(
            liveActivityData: session,
            isStopping: false
        )
    }

    // MARK: - Facebook SDK

//    private func configureFacebookSDK() {
//        Settings.shared.appID = Constant.Development.facebookAppID
//        Settings.shared.clientToken = Constant.Development.facebookClientToken
//        Settings.shared.graphAPIVersion = LocalConstant.facebookGraphAPIVersion
//        Settings.shared.isAdvertiserIDCollectionEnabled = LocalConstant.isFacebookAdvertiserIDCollectionEnabled
//        Settings.shared.isAutoLogAppEventsEnabled = LocalConstant.isFacebookAutoLogAppEventsEnabled
//    }
}
