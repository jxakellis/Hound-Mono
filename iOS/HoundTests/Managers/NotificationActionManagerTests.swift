//
//  NotificationActionManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/15/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import UserNotifications
import XCTest

private final class NotificationCenterStub: NotificationCategoryRegistering {
    private(set) var capturedCategories: Set<UNNotificationCategory> = []
    
    func setNotificationCategories(_ categories: Set<UNNotificationCategory>) {
        capturedCategories = categories
    }
}

private final class NotificationActionHandlerStub: NotificationActionHandling {
    private(set) var handledReminderActions: [NotificationActionManager.NotificationAction] = []
    private(set) var handledReminderUserInfos: [[AnyHashable: Any]] = []
    private(set) var handledLikeLogUserInfos: [[AnyHashable: Any]] = []
    
    func handleReminder(
        action: NotificationActionManager.NotificationAction,
        context: NotificationActionManager.ActionContext,
        completionHandler: @escaping () -> Void
    ) {
        handledReminderActions.append(action)
        handledReminderUserInfos.append(context.userInfo)
        completionHandler()
    }
    
    func handleLikeLog(
        context: NotificationActionManager.ActionContext,
        completionHandler: @escaping () -> Void
    ) {
        handledLikeLogUserInfos.append(context.userInfo)
        completionHandler()
    }
}

private final class NotificationStub: UNNotification {
    private let stubRequest: UNNotificationRequest
    private let stubDate: Date

    override var request: UNNotificationRequest { stubRequest }
    override var date: Date { stubDate }

    init(userInfo: [AnyHashable: Any]) {
        let content = UNMutableNotificationContent()
        content.userInfo = userInfo
        stubRequest = UNNotificationRequest(identifier: "test", content: content, trigger: nil)
        stubDate = Date()
        super.init()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

private final class NotificationResponseStub: UNNotificationResponse {
    private let stubActionIdentifier: String
    private let stubNotification: UNNotification

    override var actionIdentifier: String { stubActionIdentifier }
    override var notification: UNNotification { stubNotification }

    init(actionIdentifier: String, userInfo: [AnyHashable: Any]) {
        self.stubActionIdentifier = actionIdentifier
        self.stubNotification = NotificationStub(userInfo: userInfo)
        super.init()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

final class NotificationActionManagerTests: XCTestCase {
    private enum TestConstant {
        static let sampleDogUUID = UUID()
        static let sampleReminderUUID = UUID()
        static let sampleLogUUID = UUID()
    }
    
    func testConfigureRegistersAllCategoriesAndActions() {
        let notificationCenter = NotificationCenterStub()
        let actionHandler = NotificationActionHandlerStub()
        let manager = NotificationActionManager(notificationCenter: notificationCenter, actionHandler: actionHandler)
        
        manager.configure()
        
        let categories = notificationCenter.capturedCategories
        XCTAssertEqual(categories.count, 5)
        
        let identifiers = Set(categories.map { $0.identifier })
        XCTAssertEqual(
            identifiers,
            Set(
                NotificationCategory.reminder(.alarm).allIdentifiers +
                NotificationCategory.log(.created).allIdentifiers
            )
        )
        
        let categoriesByIdentifier = Dictionary(uniqueKeysWithValues: categories.map { ($0.identifier, $0) })
        
        let reminderIdentifiers = NotificationCategory.reminder(.alarm).allIdentifiers
        for identifier in reminderIdentifiers {
            guard let category = categoriesByIdentifier[identifier] else {
                XCTFail("Expected reminder category for identifier \(identifier)")
                continue
            }
            
            XCTAssertEqual(category.actions.count, 3)
            let actionsByIdentifier = Dictionary(uniqueKeysWithValues: category.actions.map { ($0.identifier, $0) })
            
            guard let logNowAction = actionsByIdentifier[NotificationActionManager.NotificationAction.reminderLogNow.rawValue] else {
                XCTFail("Expected log now action for identifier \(identifier)")
                continue
            }
            XCTAssertEqual(logNowAction.title, "Log Now")
            XCTAssertTrue(logNowAction.options.contains(.foreground))
            
            guard let snoozeAction = actionsByIdentifier[NotificationActionManager.NotificationAction.reminderSnooze.rawValue] else {
                XCTFail("Expected snooze action for identifier \(identifier)")
                continue
            }
            XCTAssertEqual(snoozeAction.title, "Snooze")
            XCTAssertTrue(snoozeAction.options.isEmpty)
            
            guard let dismissAction = actionsByIdentifier[NotificationActionManager.NotificationAction.reminderDismiss.rawValue] else {
                XCTFail("Expected dismiss action for identifier \(identifier)")
                continue
            }
            XCTAssertEqual(dismissAction.title, "Dismiss")
            XCTAssertTrue(dismissAction.options.contains(.destructive))
        }
        
        let logIdentifiers = NotificationCategory.log(.created).allIdentifiers
        for identifier in logIdentifiers {
            guard let category = categoriesByIdentifier[identifier] else {
                XCTFail("Expected log category for identifier \(identifier)")
                continue
            }
            
            XCTAssertEqual(category.actions.count, 1)
            guard let likeAction = category.actions.first else {
                XCTFail("Expected like action")
                continue
            }
            
            XCTAssertEqual(likeAction.identifier, NotificationActionManager.NotificationAction.logLike.rawValue)
            XCTAssertEqual(likeAction.title, "Like ❤️")
            XCTAssertTrue(likeAction.options.isEmpty)
        }
    }
    
    func testHandleRoutesReminderActionsToHandler() {
        let notificationCenter = NotificationCenterStub()
        let actionHandler = NotificationActionHandlerStub()
        let manager = NotificationActionManager(notificationCenter: notificationCenter, actionHandler: actionHandler)
        manager.configure()
        
        let context = NotificationActionManager.ActionContext(
            userInfo: [
                Constant.Key.dogUUID.rawValue: TestConstant.sampleDogUUID.uuidString,
                Constant.Key.reminderUUID.rawValue: TestConstant.sampleReminderUUID.uuidString
            ],
            response: nil
        )
        
        let reminderActions: [NotificationActionManager.NotificationAction] = [.reminderLogNow, .reminderSnooze, .reminderDismiss]
        var completionCount = 0
        
        for action in reminderActions {
            manager.handle(actionIdentifier: action.rawValue, context: context) {
                completionCount += 1
            }
        }
        
        XCTAssertEqual(actionHandler.handledReminderActions, reminderActions)
        XCTAssertEqual(actionHandler.handledReminderUserInfos.count, reminderActions.count)
        for userInfo in actionHandler.handledReminderUserInfos {
            XCTAssertEqual(userInfo[Constant.Key.dogUUID.rawValue] as? String, TestConstant.sampleDogUUID.uuidString)
            XCTAssertEqual(userInfo[Constant.Key.reminderUUID.rawValue] as? String, TestConstant.sampleReminderUUID.uuidString)
        }
        XCTAssertEqual(completionCount, reminderActions.count)
        XCTAssertTrue(actionHandler.handledLikeLogUserInfos.isEmpty)
    }
    
    func testHandleRoutesLogLikeActionToHandler() {
        let notificationCenter = NotificationCenterStub()
        let actionHandler = NotificationActionHandlerStub()
        let manager = NotificationActionManager(notificationCenter: notificationCenter, actionHandler: actionHandler)
        manager.configure()
        
        let context = NotificationActionManager.ActionContext(
            userInfo: [
                Constant.Key.dogUUID.rawValue: TestConstant.sampleDogUUID.uuidString,
                Constant.Key.logUUID.rawValue: TestConstant.sampleLogUUID.uuidString
            ],
            response: nil
        )
        
        var completionCount = 0
        manager.handle(actionIdentifier: NotificationActionManager.NotificationAction.logLike.rawValue, context: context) {
            completionCount += 1
        }
        
        XCTAssertTrue(actionHandler.handledReminderActions.isEmpty)
        XCTAssertEqual(actionHandler.handledLikeLogUserInfos.count, 1)
        XCTAssertEqual(actionHandler.handledLikeLogUserInfos.first?[Constant.Key.logUUID.rawValue] as? String, TestConstant.sampleLogUUID.uuidString)
        XCTAssertEqual(completionCount, 1)
    }
    
    func testHandleUnknownActionCompletesImmediately() {
        let notificationCenter = NotificationCenterStub()
        let actionHandler = NotificationActionHandlerStub()
        let manager = NotificationActionManager(notificationCenter: notificationCenter, actionHandler: actionHandler)
        manager.configure()
        
        let context = NotificationActionManager.ActionContext(userInfo: [:], response: nil)
        
        var completionCount = 0
        manager.handle(actionIdentifier: "UNKNOWN", context: context) {
            completionCount += 1
        }
        
        XCTAssertTrue(actionHandler.handledReminderActions.isEmpty)
        XCTAssertTrue(actionHandler.handledReminderUserInfos.isEmpty)
        XCTAssertTrue(actionHandler.handledLikeLogUserInfos.isEmpty)
        XCTAssertEqual(completionCount, 1)
    }

    func testHandleResponseRoutesThroughHandle() {
        let notificationCenter = NotificationCenterStub()
        let actionHandler = NotificationActionHandlerStub()
        let manager = NotificationActionManager(notificationCenter: notificationCenter, actionHandler: actionHandler)
        manager.configure()

        let userInfo: [AnyHashable: Any] = [
            Constant.Key.dogUUID.rawValue: TestConstant.sampleDogUUID.uuidString,
            Constant.Key.reminderUUID.rawValue: TestConstant.sampleReminderUUID.uuidString,
        ]
        let response = NotificationResponseStub(
            actionIdentifier: NotificationActionManager.NotificationAction.reminderLogNow.rawValue,
            userInfo: userInfo
        )

        var completionCount = 0
        manager.handle(response: response) {
            completionCount += 1
        }

        XCTAssertEqual(actionHandler.handledReminderActions, [.reminderLogNow])
        XCTAssertEqual(actionHandler.handledReminderUserInfos.count, 1)
        XCTAssertEqual(
            actionHandler.handledReminderUserInfos.first?[Constant.Key.dogUUID.rawValue] as? String,
            TestConstant.sampleDogUUID.uuidString
        )
        XCTAssertEqual(completionCount, 1)
    }
}

final class NotificationCategoryParsingTests: XCTestCase {
    func testInitializerParsesHierarchicalIdentifiers() {
        XCTAssertEqual(NotificationCategory(identifier: "log.created"), .log(.created))
        XCTAssertEqual(NotificationCategory(identifier: "REMINDER.ALARM"), .reminder(.alarm))
    }
    
    func testInitializerParsesLegacyReminderIdentifiers() {
        XCTAssertEqual(NotificationCategory(identifier: "NOTIFICATION_CATEGORY_REMINDER"), .reminder(.alarm))
        XCTAssertEqual(NotificationCategory(identifier: "NOTIFICATION_CATEGORY_REMINDER_ALARM"), .reminder(.alarm))
        XCTAssertEqual(NotificationCategory(identifier: "notification_category_reminder"), .reminder(.alarm))
    }
    
    func testInitializerReturnsNilForUnknownIdentifiers() {
        XCTAssertNil(NotificationCategory(identifier: "UNKNOWN"))
        XCTAssertNil(NotificationCategory(identifier: "notification_category_unknown_value"))
    }
}
