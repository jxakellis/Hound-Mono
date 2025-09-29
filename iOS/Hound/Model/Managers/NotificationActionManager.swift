//
//  NotificationActionManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/2/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit
import UserNotifications

protocol NotificationCategoryRegistering {
    func setNotificationCategories(_ categories: Set<UNNotificationCategory>)
}

extension UNUserNotificationCenter: NotificationCategoryRegistering {}

protocol NotificationResponseLike {
    var actionIdentifier: String { get }
    var userInfo: [AnyHashable: Any] { get }
}

extension UNNotificationResponse: NotificationResponseLike {
    var userInfo: [AnyHashable: Any] { notification.request.content.userInfo }
}

protocol NotificationActionHandling {
    func handleReminder(
        action: NotificationActionManager.NotificationAction,
        context: NotificationActionManager.ActionContext,
        completionHandler: @escaping () -> Void
    )

    func handleLikeLog(
        context: NotificationActionManager.ActionContext,
        completionHandler: @escaping () -> Void
    )
}

final class NotificationActionManager: HoundManagerProtocol {
    // MARK: - HoundManagerProtocol

    func initialize() {
        guard didInitialize == false else {
            HoundLogger.Features.Notifications.actions.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true
        configure()
    }

    static let shared = NotificationActionManager()

    private var didInitialize = false

    enum NotificationAction: String {
        case reminderLogNow = "NOTIFICATION_ACTION_REMINDER_LOG_NOW"
        case reminderSnooze = "NOTIFICATION_ACTION_REMINDER_SNOOZE"
        case reminderDismiss = "NOTIFICATION_ACTION_REMINDER_DISMISS"
        case logLike = "NOTIFICATION_ACTION_LOG_LIKE"
    }

    struct ActionContext {
        let userInfo: [AnyHashable: Any]
        let response: NotificationResponseLike?
    }

    private struct ActionDefinition {
        let action: NotificationAction
        let title: String
        let options: UNNotificationActionOptions
        let handler: (ActionContext, @escaping () -> Void) -> Void
    }

    private struct CategoryDefinition {
        /// Notification category represented by this definition. The category's
        /// `allIdentifiers` are used so that we register both the new
        /// hierarchical identifier and any legacy identifiers expected by older
        /// clients.
        let category: NotificationCategory
        let actions: [ActionDefinition]
    }

    private let notificationCenter: NotificationCategoryRegistering
    private let actionHandler: NotificationActionHandling

    private var handlers: [NotificationAction: (ActionContext, @escaping () -> Void) -> Void] = [:]

    init(
        notificationCenter: NotificationCategoryRegistering = UNUserNotificationCenter.current(),
        actionHandler: NotificationActionHandling? = nil
    ) {
        self.notificationCenter = notificationCenter
        self.actionHandler = actionHandler ?? NotificationActionHandler()
    }

    private var categoryDefinitions: [CategoryDefinition] {
        [
            CategoryDefinition(
                category: .reminder(.alarm),
                actions: [
                    ActionDefinition(action: .reminderLogNow, title: "Log Now", options: [.foreground]) { [weak self] context, completion in
                        guard let self else {
                            completion()
                            return
                        }
                        self.actionHandler.handleReminder(action: .reminderLogNow, context: context, completionHandler: completion)
                    },
                    ActionDefinition(action: .reminderSnooze, title: "Snooze", options: []) { [weak self] context, completion in
                        guard let self else {
                            completion()
                            return
                        }
                        self.actionHandler.handleReminder(action: .reminderSnooze, context: context, completionHandler: completion)
                    },
                    ActionDefinition(action: .reminderDismiss, title: "Dismiss", options: [.destructive]) { [weak self] context, completion in
                        guard let self else {
                            completion()
                            return
                        }
                        self.actionHandler.handleReminder(action: .reminderDismiss, context: context, completionHandler: completion)
                    }
                ]
            ),
            CategoryDefinition(
                category: .log(.created),
                actions: [
                    ActionDefinition(action: .logLike, title: "Like ❤️", options: []) { [weak self] context, completion in
                        guard let self else {
                            completion()
                            return
                        }
                        self.actionHandler.handleLikeLog(context: context, completionHandler: completion)
                    }
                ]
            ),
            CategoryDefinition(
                category: .dog(.birthday),
                actions: []
            )
        ]
    }

    func configure() {
        var categories: [UNNotificationCategory] = []
        handlers.removeAll()

        for categoryDefinition in categoryDefinitions {
            guard categoryDefinition.actions.isEmpty == false else {
                continue
            }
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

        notificationCenter.setNotificationCategories(Set(categories))
    }

    func handle(response: NotificationResponseLike, completionHandler: @escaping () -> Void) {
        let context = ActionContext(userInfo: response.userInfo, response: response)
        handle(actionIdentifier: response.actionIdentifier, context: context, completionHandler: completionHandler)
    }

    func handle(actionIdentifier: String, context: ActionContext, completionHandler: @escaping () -> Void) {
        guard let action = NotificationAction(rawValue: actionIdentifier), let handler = handlers[action] else {
            HoundLogger.Features.Notifications.actions.warning(
                "NotificationActionManager.handle: Unsupported action identifier \(actionIdentifier)"
            )
            completionHandler()
            return
        }
        handler(context, completionHandler)
    }
}

struct NotificationActionHandler: NotificationActionHandling {
    private enum LocalConstant {
        static let backgroundTaskName = "NotificationAction"
        /// Notification responses processed while the app is backgrounded receive roughly thirty seconds
        /// of execution time. We stop waiting for connectivity slightly earlier so the system still has time
        /// to finish any outstanding work (and call the completion handler) before expiring the task.
        static let connectivityQueueTimeout: TimeInterval = 25.0
    }

    private static func beginBackgroundTaskIfNeeded(expirationLogContext: String) -> UIBackgroundTaskIdentifier {
        guard UIApplication.shared.applicationState != .active else { return .invalid }
        return UIApplication.shared.beginBackgroundTask(withName: LocalConstant.backgroundTaskName) {
            HoundLogger.Features.Notifications.actions.error("\(expirationLogContext): Background task expired before completion")
        }
    }

    private static func endBackgroundTaskIfNeeded(_ backgroundTask: UIBackgroundTaskIdentifier) {
        guard backgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTask)
    }

    func handleReminder(
        action: NotificationActionManager.NotificationAction,
        context: NotificationActionManager.ActionContext,
        completionHandler: @escaping () -> Void
    ) {
        let userInfo = context.userInfo

        guard let dogUUIDString = userInfo[Constant.Key.dogUUID.rawValue].decodeAsString(),
              let reminderUUIDString = userInfo[Constant.Key.reminderUUID.rawValue].decodeAsString(),
              let dogUUID = UUID(uuidString: dogUUIDString),
              let reminderUUID = UUID(uuidString: reminderUUIDString),
              let dog = LocalConfiguration.globalDogManager?.findDog(dogUUID: dogUUID)
        else {
            HoundLogger.Features.Notifications.actions.error("NotificationActionHandler.handleReminder: Unable to process notification action due to missing or invalid dogUUID \(userInfo[Constant.Key.dogUUID.rawValue] ?? Constant.Visual.Text.unknownText) or reminderUUID \(userInfo[Constant.Key.reminderUUID.rawValue] ?? Constant.Visual.Text.unknownText)")
            completionHandler()
            return
        }

        let reminder = dog.reminderManager.findReminder(reminderUUID: reminderUUID)

        ConnectivityQueueManager.shared.enqueue(
            connectivityBehavior: .waitForConnected,
            timeout: LocalConstant.connectivityQueueTimeout
        ) {
            // Start the background task only once we are ready to execute work so that we do not begin the
            // expiration countdown while still waiting for connectivity to return.
            let backgroundTask: UIBackgroundTaskIdentifier = Self.beginBackgroundTaskIfNeeded(
                expirationLogContext: "NotificationActionHandler.handleReminder"
            )

            let reminderToGet = reminder ?? Reminder(reminderUUID: reminderUUID)

            RemindersRequest.get(
                dogUUID: dogUUID,
                reminder: reminderToGet,
                errorAlert: .automaticallyAlertForNone
            ) { fetchedReminder, responseStatus, _ in
                guard responseStatus != .failureResponse, let fetchedReminder else {
                    HoundLogger.Features.Notifications.actions.warning(
                        "NotificationActionHandler.handleReminder: Failed to fetch reminder \(reminderUUID) for dog \(dogUUID) with status \(responseStatus)"
                    )
                    completionHandler()
                    Self.endBackgroundTaskIfNeeded(backgroundTask)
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
                case .logLike:
                    break
                }

                if UIApplication.shared.applicationState != .active {
                    PersistenceManager.persistAllUserDefaults()
                }

                completionHandler()
                Self.endBackgroundTaskIfNeeded(backgroundTask)
            }
        }
    }

    func handleLikeLog(
        context: NotificationActionManager.ActionContext,
        completionHandler: @escaping () -> Void
    ) {
        let userInfo = context.userInfo
        guard let dogUUIDString = userInfo[Constant.Key.dogUUID.rawValue].decodeAsString(),
              let logUUIDString = userInfo[Constant.Key.logUUID.rawValue].decodeAsString(),
              let dogUUID = UUID(uuidString: dogUUIDString),
              let logUUID = UUID(uuidString: logUUIDString)
        else {
            HoundLogger.Features.Notifications.actions.error("NotificationActionHandler.handleLikeLog: Unable to process notification action due to missing or invalid dogUUID \(userInfo[Constant.Key.dogUUID.rawValue] ?? Constant.Visual.Text.unknownText) or logUUID \(userInfo[Constant.Key.logUUID.rawValue] ?? Constant.Visual.Text.unknownText)")
            completionHandler()
            return
        }

        ConnectivityQueueManager.shared.enqueue(
            connectivityBehavior: .waitForConnected,
            timeout: LocalConstant.connectivityQueueTimeout
        ) {
            let backgroundTask: UIBackgroundTaskIdentifier = Self.beginBackgroundTaskIfNeeded(
                expirationLogContext: "NotificationActionHandler.handleLikeLog"
            )

            let tempLog = Log(logUUID: logUUID)
            LogsRequest.get(
                dogUUID: dogUUID,
                log: tempLog,
                errorAlert: .automaticallyAlertForNone
            ) { fetchedLog, responseStatus, _ in
                guard responseStatus != .failureResponse, let fetchedLog, let userId = UserInformation.userId else {
                    HoundLogger.Features.Notifications.actions.warning(
                        "NotificationActionHandler.handleLikeLog: Unable to fetch log \(logUUID) for dog \(dogUUID) with status \(responseStatus)"
                    )
                    completionHandler()
                    Self.endBackgroundTaskIfNeeded(backgroundTask)
                    return
                }

                guard !fetchedLog.likedByUserIds.contains(userId) else {
                    completionHandler()
                    Self.endBackgroundTaskIfNeeded(backgroundTask)
                    return
                }

                fetchedLog.setLogLike(true)
                LogsRequest.update(
                    dogUUID: dogUUID,
                    dogLogs: [fetchedLog],
                    errorAlert: .automaticallyAlertForNone
                ) { _, _, _ in
                    AppRefreshManager.shared.requestDogManagerRefresh()
                    completionHandler()
                    Self.endBackgroundTaskIfNeeded(backgroundTask)
                }
            }
        }
    }
}
