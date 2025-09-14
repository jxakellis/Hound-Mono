//
//  NotificationActionManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/2/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit
import UserNotifications

final class NotificationActionManager: HoundManagerProtocol {

    // MARK: - HoundManagerProtocol
    
    func initialize() {
        configure()
    }
    
    static let shared = NotificationActionManager()

    private init() {}
    private enum NotificationAction: String {
        case reminderLogNow = "NOTIFICATION_ACTION_REMINDER_LOG_NOW"
        case reminderSnooze = "NOTIFICATION_ACTION_REMINDER_SNOOZE"
        case reminderDismiss = "NOTIFICATION_ACTION_REMINDER_DISMISS"
        case logLike = "NOTIFICATION_ACTION_LOG_LIKE"
    }
    private struct ActionDefinition {
        let action: NotificationAction
        let title: String
        let options: UNNotificationActionOptions
        let handler: (UNNotificationResponse, @escaping () -> Void) -> Void
    }

    private struct CategoryDefinition {
        /// Notification category represented by this definition. The category's
        /// `allIdentifiers` are used so that we register both the new
        /// hierarchical identifier and any legacy identifiers expected by older
        /// clients.
        let category: NotificationCategory
        let actions: [ActionDefinition]
    }

    private var handlers: [NotificationAction: (UNNotificationResponse, @escaping () -> Void) -> Void] = [:]

    private var categoryDefinitions: [CategoryDefinition] {
        [
            CategoryDefinition(
                category: .reminder(.alarm),
                actions: [
                    ActionDefinition(action: .reminderLogNow, title: "Log Now", options: [.foreground]) { [weak self] response, completion in
                        self?.handleReminderAction(.reminderLogNow, response: response, completionHandler: completion)
                    },
                    ActionDefinition(action: .reminderSnooze, title: "Snooze", options: []) { [weak self] response, completion in
                        self?.handleReminderAction(.reminderSnooze, response: response, completionHandler: completion)
                    },
                    ActionDefinition(action: .reminderDismiss, title: "Dismiss", options: [.destructive]) { [weak self] response, completion in
                        self?.handleReminderAction(.reminderDismiss, response: response, completionHandler: completion)
                    }
                ]
            ),
            CategoryDefinition(
                category: .log(.created),
                actions: [
                    ActionDefinition(action: .logLike, title: "Like ❤️", options: [], handler: { [weak self] response, completion in
                        self?.handleLikeLog(response: response, completionHandler: completion)
                    })
                ]
            )
        ]
    }

    func configure() {
        var categories: [UNNotificationCategory] = []
        handlers.removeAll()

        for categoryDefinition in categoryDefinitions {
            let actions = categoryDefinition.actions.map { definition -> UNNotificationAction in
                handlers[definition.action] = definition.handler
                return UNNotificationAction(
                    identifier: definition.action.rawValue,
                    title: definition.title,
                    options: definition.options
                )
            }

            for identifier in categoryDefinition.category.allIdentifiers {
                categories.append(
                    UNNotificationCategory(
                        identifier: identifier,
                        actions: actions,
                        intentIdentifiers: [],
                        options: []
                    )
                )
            }
        }

        UNUserNotificationCenter.current().setNotificationCategories(Set(categories))
    }

    func handle(response: UNNotificationResponse, completionHandler: @escaping () -> Void) {
        guard let action = NotificationAction(rawValue: response.actionIdentifier), let handler = handlers[action] else {
            completionHandler()
            return
        }
        handler(response, completionHandler)
    }

    private func handleReminderAction(_ action: NotificationAction, response: UNNotificationResponse, completionHandler: @escaping () -> Void) {
        let userInfo = response.notification.request.content.userInfo

        guard let dogUUIDString = userInfo[Constant.Key.dogUUID.rawValue].decodeAsString(),
              let reminderUUIDString = userInfo[Constant.Key.reminderUUID.rawValue].decodeAsString(),
              let dogUUID = UUID(uuidString: dogUUIDString),
              let reminderUUID = UUID(uuidString: reminderUUIDString),
              let dog = LocalConfiguration.globalDogManager?.findDog(dogUUID: dogUUID) else {
            HoundLogger.general.error("NotificationActionManager.handleReminderAction: Unable to process notification action due to missing or invalid dogUUID \(userInfo[Constant.Key.dogUUID.rawValue] ?? Constant.Visual.Text.unknownText) or reminderUUID \(userInfo[Constant.Key.reminderUUID.rawValue] ?? Constant.Visual.Text.unknownText)")
            completionHandler()
            return
        }

        let reminder = dog.reminderManager.findReminder(reminderUUID: reminderUUID)

        AppReadyManager.shared.performWhenReady(requireActive: false) {
            let backgroundTask: UIBackgroundTaskIdentifier =
                (UIApplication.shared.applicationState != .active)
                ? UIApplication.shared.beginBackgroundTask(withName: "NotificationAction", expirationHandler: {
                    HoundLogger.general.error("NotificationActionManager.handleReminderAction: Background task expired before completion")
                })
                : .invalid

            let reminderToGet = reminder ?? Reminder(reminderUUID: reminderUUID)

            RemindersRequest.get(errorAlert: .automaticallyAlertForNone, dogUUID: dogUUID, reminder: reminderToGet) { fetchedReminder, responseStatus, _ in
                guard responseStatus != .failureResponse, let fetchedReminder = fetchedReminder else {
                    completionHandler()
                    if backgroundTask != .invalid { UIApplication.shared.endBackgroundTask(backgroundTask) }
                    return
                }

                if reminder == nil {
                    dog.reminderManager.addReminder(reminder: fetchedReminder)
                }

                switch action {
                case .reminderLogNow:
                    ReminderAlarmManager.shared.userSelectedPrepareToLogAlarm(dogUUID: dogUUID, reminder: fetchedReminder)
                    ReminderTimingManager.shared.didCompleteForReminderTimer(reminderUUID: reminderUUID, type: .alarmTimer)

                    if let dogManager = LocalConfiguration.globalDogManager,
                       let mainTBC = MainTabBarController.mainTabBarController,
                       let logActionType = fetchedReminder.reminderActionType.associatedLogActionTypes.first {
                        let vc = LogsAddLogVC()
                        vc.setup(delegate: mainTBC, dogManager: dogManager, dogUUIDToUpdate: nil, logToUpdate: nil)
                        vc.prefill(reminderUUID: fetchedReminder.reminderUUID, dogUUID: dogUUID, logActionType: logActionType, logStartDate: Date())
                        PresentationManager.enqueueViewController(vc, forceToFront: true)
                    }
                case .reminderSnooze:
                    ReminderAlarmManager.shared.userSelectedSnoozeAlarm(dogUUID: dogUUID, reminder: fetchedReminder)
                    ReminderTimingManager.shared.didCompleteForReminderTimer(reminderUUID: reminderUUID, type: .alarmTimer)
                case .reminderDismiss:
                    ReminderAlarmManager.shared.userSelectedDismissAlarm(dogUUID: dogUUID, reminder: fetchedReminder)
                    ReminderTimingManager.shared.didCompleteForReminderTimer(reminderUUID: reminderUUID, type: .alarmTimer)
                default:
                    break
                }
                
                // If the app remains in the background after this action, persist any
                // changes made to models (e.g. dogManager) so they are not lost when
                // the process is suspended by the system
                if UIApplication.shared.applicationState != .active {
                    PersistenceManager.persistAllUserDefaults()
                }

                completionHandler()
                if backgroundTask != .invalid { UIApplication.shared.endBackgroundTask(backgroundTask) }
            }
        }
    }

    private func handleLikeLog(response: UNNotificationResponse, completionHandler: @escaping () -> Void) {
        let userInfo = response.notification.request.content.userInfo
        guard let dogUUIDString = userInfo[Constant.Key.dogUUID.rawValue].decodeAsString(),
              let logUUIDString = userInfo[Constant.Key.logUUID.rawValue].decodeAsString(),
              let dogUUID = UUID(uuidString: dogUUIDString),
              let logUUID = UUID(uuidString: logUUIDString) else {
            HoundLogger.general.error("NotificationActionManager.handleLikeLog: Unable to process notification action due to missing or invalid dogUUID \(userInfo[Constant.Key.dogUUID.rawValue] ?? Constant.Visual.Text.unknownText) or logUUID \(userInfo[Constant.Key.logUUID.rawValue] ?? Constant.Visual.Text.unknownText)")
            completionHandler()
            return
        }

        AppReadyManager.shared.performWhenReady(requireActive: false) {
            let backgroundTask: UIBackgroundTaskIdentifier =
                (UIApplication.shared.applicationState != .active)
                ? UIApplication.shared.beginBackgroundTask(withName: "NotificationAction", expirationHandler: {
                    HoundLogger.general.error("NotificationActionManager.handleLikeLog: Background task expired before completion")
                })
                : .invalid

            let tempLog = Log(logUUID: logUUID)
            LogsRequest.get(errorAlert: .automaticallyAlertForNone, dogUUID: dogUUID, log: tempLog) { fetchedLog, responseStatus, _ in
                guard responseStatus != .failureResponse, let fetchedLog = fetchedLog, let userId = UserInformation.userId else {
                    completionHandler()
                    if backgroundTask != .invalid { UIApplication.shared.endBackgroundTask(backgroundTask) }
                    return
                }
                
                guard !fetchedLog.likedByUserIds.contains(userId) else {
                    completionHandler()
                    if backgroundTask != .invalid { UIApplication.shared.endBackgroundTask(backgroundTask) }
                    return
                }

                fetchedLog.setLogLike(true)
                LogsRequest.update(errorAlert: .automaticallyAlertForNone, dogUUID: dogUUID, dogLogs: [fetchedLog]) { _, _, _ in
                    AppRefreshManager.shared.requestDogManagerRefresh()
                    completionHandler()
                    if backgroundTask != .invalid { UIApplication.shared.endBackgroundTask(backgroundTask) }
                }
            }
        }
    }
}
