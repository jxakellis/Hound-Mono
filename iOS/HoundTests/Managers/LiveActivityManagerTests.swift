//
//  LiveActivityManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import Foundation
import XCTest

private final class LiveActivityDateProviderStub: LiveActivityDateProviding {
    private let dates: [Date]
    private var currentIndex = 0

    init(dates: [Date]) {
        self.dates = dates
    }

    func now() -> Date {
        guard currentIndex < dates.count else {
            return dates.last ?? Date(timeIntervalSince1970: 0)
        }
        let value = dates[currentIndex]
        currentIndex += 1
        return value
    }
}

private final class LiveActivityNotificationCenterStub: LiveActivityNotificationPosting {
    struct PostedNotification {
        let name: Notification.Name
        let object: Any?
        let userInfo: [AnyHashable: Any]?
    }

    private(set) var posted: [PostedNotification] = []

    func post(name: Notification.Name, object: Any?, userInfo: [AnyHashable: Any]?) {
        posted.append(PostedNotification(name: name, object: object, userInfo: userInfo))
    }
}

private final class LiveActivityUserDefaultsStub: LiveActivityUserDefaulting {
    struct SetCall {
        let key: String
        let value: Any?
    }

    struct RemoveCall {
        let key: String
    }

    private(set) var setCalls: [SetCall] = []
    private(set) var removeCalls: [RemoveCall] = []
    private var storage: [String: Any]

    init(storage: [String: Any] = [:]) {
        self.storage = storage
    }

    func set(_ value: Any?, forKey key: String) {
        setCalls.append(SetCall(key: key, value: value))
        storage[key] = value
    }

    func data(forKey key: String) -> Data? {
        return storage[key] as? Data
    }

    func removeObject(forKey key: String) {
        removeCalls.append(RemoveCall(key: key))
        storage.removeValue(forKey: key)
    }

    func rawValue(forKey key: String) -> Any? {
        return storage[key]
    }
}

private final class LiveActivityLocalConfigurationStub: LiveActivityLocalConfigManaging {
    var hasUsedLiveActivity = false
    private(set) var persistCallCount = 0

    func persistHasUsedLiveActivity() {
        persistCallCount += 1
    }
}

private final class LiveActivityLogActionTypeResolverStub: LiveActivityLogActionTypeResolving {
    var resolved: [Int: LogActionType]

    init(resolved: [Int: LogActionType]) {
        self.resolved = resolved
    }

    func find(logActionTypeId: Int) -> LogActionType {
        guard let resolvedType = resolved[logActionTypeId] else {
            preconditionFailure("Missing log action type for id \(logActionTypeId)")
        }
        return resolvedType
    }
}

private final class LiveActivityLogUnitTypeResolverStub: LiveActivityLogUnitTypeResolving {
    var resolved: [Int: LogUnitType]

    init(resolved: [Int: LogUnitType]) {
        self.resolved = resolved
    }

    func find(logUnitTypeId: Int) -> LogUnitType {
        guard let resolvedType = resolved[logUnitTypeId] else {
            preconditionFailure("Missing log unit type for id \(logUnitTypeId)")
        }
        return resolvedType
    }
}

final class LiveActivityManagerTests: XCTestCase {
    private func makeLogActionType(id: Int = 1) -> LogActionType {
        return LogActionType(
            logActionTypeId: id,
            internalValue: "walk_\(id)",
            readableValue: "Walk",
            emoji: "🐾",
            sortOrder: id,
            allowsCustom: true,
            supportsEndDate: true
        )
    }

    private func makeLogUnitType(id: Int = 10, symbol: String = "mi") -> LogUnitType {
        return LogUnitType(
            logUnitTypeId: id,
            unitSymbol: symbol,
            readableValue: "Miles",
            isImperial: true,
            isMetric: false,
            isUnitMass: false,
            isUnitVolume: false,
            isUnitLength: true,
            isUnitTemperature: false,
            sortOrder: id,
            supportsPlural: true
        )
    }

    private func makeDependencies(
        dateProvider: LiveActivityDateProviding,
        notificationCenter: LiveActivityNotificationCenterStub,
        userDefaults: LiveActivityUserDefaultsStub,
        localConfiguration: LiveActivityLocalConfigurationStub,
        logActionTypeResolver: LiveActivityLogActionTypeResolverStub,
        logUnitTypeResolver: LiveActivityLogUnitTypeResolverStub
    ) -> LiveActivityManagerDependencies {
        return LiveActivityManagerDependencies(
            dateProvider: dateProvider,
            notificationCenter: notificationCenter,
            userDefaults: userDefaults,
            makeEncoder: { JSONEncoder() },
            makeDecoder: { JSONDecoder() },
            localConfiguration: localConfiguration,
            logActionTypeResolver: logActionTypeResolver,
            logUnitTypeResolver: logUnitTypeResolver
        )
    }

    func testStartStoresSessionAndNotifies() {
        let startDate = Date(timeIntervalSince1970: 100)
        let dateProvider = LiveActivityDateProviderStub(dates: [startDate])
        let notificationCenter = LiveActivityNotificationCenterStub()
        let userDefaults = LiveActivityUserDefaultsStub()
        let localConfiguration = LiveActivityLocalConfigurationStub()

        let logActionType = makeLogActionType()
        let logUnitType = makeLogUnitType()
        let logActionResolver = LiveActivityLogActionTypeResolverStub(resolved: [logActionType.logActionTypeId: logActionType])
        let logUnitResolver = LiveActivityLogUnitTypeResolverStub(resolved: [logUnitType.logUnitTypeId: logUnitType])

        let dependencies = makeDependencies(
            dateProvider: dateProvider,
            notificationCenter: notificationCenter,
            userDefaults: userDefaults,
            localConfiguration: localConfiguration,
            logActionTypeResolver: logActionResolver,
            logUnitTypeResolver: logUnitResolver
        )

        let manager = LiveActivityManager(dependencies: dependencies)

        let dogUUID = UUID()
        let customName = "Evening Walk"
        let numberOfUnits = 2.5
        let attributeSelections = [1: 10, 2: 20]
        let note = "Bring treats"

        manager.start(
            logActionType: logActionType,
            dogUUIDs: [dogUUID],
            logCustomActionName: customName,
            logUnitType: logUnitType,
            logNumberOfLogUnits: numberOfUnits,
            logAttributeOptionSelections: attributeSelections,
            logNote: note
        )

        XCTAssertTrue(manager.isActive)
        guard let session = manager.session else {
            return XCTFail("Expected session after start")
        }

        XCTAssertNil(session.activityIdentifier)
        XCTAssertEqual(session.startDate, startDate)
        XCTAssertEqual(session.dogUUIDs, [dogUUID])
        XCTAssertEqual(session.logCustomActionName, customName)
        XCTAssertTrue(session.logActionType === logActionType)
        XCTAssertTrue(session.logUnitType === logUnitType)
        XCTAssertEqual(session.logNumberOfLogUnits, numberOfUnits)
        XCTAssertEqual(session.logAttributeOptionSelections, attributeSelections)
        XCTAssertEqual(session.logNote, note)

        XCTAssertTrue(localConfiguration.hasUsedLiveActivity)
        XCTAssertEqual(localConfiguration.persistCallCount, 1)

        XCTAssertEqual(notificationCenter.posted.count, 1)
        if let post = notificationCenter.posted.first {
            XCTAssertEqual(post.name, LiveActivityManager.didStartNotification)
            XCTAssertNil(post.object)
            XCTAssertNil(post.userInfo)
        }

        XCTAssertEqual(userDefaults.setCalls.count, 1)
        XCTAssertEqual(userDefaults.setCalls.first?.key, Constant.Key.liveActivityCurrentSession.rawValue)
        XCTAssertNotNil(userDefaults.data(forKey: Constant.Key.liveActivityCurrentSession.rawValue))
    }

    func testUpdateMutatesSessionAndPersists() {
        let startDate = Date(timeIntervalSince1970: 200)
        let dateProvider = LiveActivityDateProviderStub(dates: [startDate])
        let notificationCenter = LiveActivityNotificationCenterStub()
        let userDefaults = LiveActivityUserDefaultsStub()
        let localConfiguration = LiveActivityLocalConfigurationStub()

        let logActionType = makeLogActionType(id: 2)
        let logUnitType = makeLogUnitType(id: 20, symbol: "km")
        let logActionResolver = LiveActivityLogActionTypeResolverStub(resolved: [logActionType.logActionTypeId: logActionType])
        let logUnitResolver = LiveActivityLogUnitTypeResolverStub(resolved: [logUnitType.logUnitTypeId: logUnitType])

        let dependencies = makeDependencies(
            dateProvider: dateProvider,
            notificationCenter: notificationCenter,
            userDefaults: userDefaults,
            localConfiguration: localConfiguration,
            logActionTypeResolver: logActionResolver,
            logUnitTypeResolver: logUnitResolver
        )

        let manager = LiveActivityManager(dependencies: dependencies)
        let initialDog = UUID()

        manager.start(
            logActionType: logActionType,
            dogUUIDs: [initialDog],
            logCustomActionName: "Morning Run",
            logUnitType: logUnitType,
            logNumberOfLogUnits: 1.0,
            logAttributeOptionSelections: [:],
            logNote: nil
        )

        let updatedDog = UUID()
        let updatedSelections = [3: 30]
        let updatedNote = "Faster pace"

        manager.update(
            dogUUIDs: [updatedDog],
            logCustomActionName: "Sunset Run",
            logUnitType: logUnitType,
            logNumberOfLogUnits: 3.5,
            logAttributeOptionSelections: updatedSelections,
            logNote: updatedNote
        )

        guard let session = manager.session else {
            return XCTFail("Expected session after update")
        }

        XCTAssertEqual(session.dogUUIDs, [updatedDog])
        XCTAssertEqual(session.logCustomActionName, "Sunset Run")
        XCTAssertEqual(session.logNumberOfLogUnits, 3.5)
        XCTAssertEqual(session.logAttributeOptionSelections, updatedSelections)
        XCTAssertEqual(session.logNote, updatedNote)

        XCTAssertEqual(userDefaults.setCalls.count, 2)
        XCTAssertEqual(userDefaults.setCalls.last?.key, Constant.Key.liveActivityCurrentSession.rawValue)
        XCTAssertEqual(notificationCenter.posted.count, 1)
    }

    func testStopMovesSessionToLastCompletedAndPostsStopNotification() {
        let startDate = Date(timeIntervalSince1970: 300)
        let stopDate = Date(timeIntervalSince1970: 400)
        let dateProvider = LiveActivityDateProviderStub(dates: [startDate, stopDate])
        let notificationCenter = LiveActivityNotificationCenterStub()
        let userDefaults = LiveActivityUserDefaultsStub()
        let localConfiguration = LiveActivityLocalConfigurationStub()

        let logActionType = makeLogActionType(id: 3)
        let logUnitType = makeLogUnitType(id: 30)
        let logActionResolver = LiveActivityLogActionTypeResolverStub(resolved: [logActionType.logActionTypeId: logActionType])
        let logUnitResolver = LiveActivityLogUnitTypeResolverStub(resolved: [logUnitType.logUnitTypeId: logUnitType])

        let dependencies = makeDependencies(
            dateProvider: dateProvider,
            notificationCenter: notificationCenter,
            userDefaults: userDefaults,
            localConfiguration: localConfiguration,
            logActionTypeResolver: logActionResolver,
            logUnitTypeResolver: logUnitResolver
        )

        let manager = LiveActivityManager(dependencies: dependencies)
        manager.start(
            logActionType: logActionType,
            dogUUIDs: [UUID()],
            logCustomActionName: nil,
            logUnitType: logUnitType,
            logNumberOfLogUnits: nil,
            logAttributeOptionSelections: [:],
            logNote: nil
        )

        guard let stopped = manager.stop() else {
            return XCTFail("Expected stop to return session data")
        }

        XCTAssertEqual(stopped.startDate, startDate)
        XCTAssertEqual(stopped.endDate, stopDate)
        XCTAssertFalse(manager.isActive)
        XCTAssertNil(manager.session)

        XCTAssertEqual(userDefaults.removeCalls.count, 1)
        XCTAssertEqual(userDefaults.removeCalls.first?.key, Constant.Key.liveActivityCurrentSession.rawValue)
        XCTAssertEqual(userDefaults.setCalls.count, 2)
        XCTAssertEqual(userDefaults.setCalls.last?.key, Constant.Key.liveActivityLastCompletedSession.rawValue)

        XCTAssertEqual(notificationCenter.posted.count, 2)
        if let post = notificationCenter.posted.last {
            XCTAssertEqual(post.name, LiveActivityManager.didStopNotification)
            XCTAssertNil(post.object)
            guard let payload = post.userInfo?["data"] as? LiveActivityManager.LiveActivityData else {
                return XCTFail("Expected data payload in stop notification")
            }
            XCTAssertEqual(payload.endDate, stopDate)
        }
    }

    func testConsumeLastCompletedSessionClearsStoredData() {
        let startDate = Date(timeIntervalSince1970: 500)
        let stopDate = Date(timeIntervalSince1970: 600)
        let dateProvider = LiveActivityDateProviderStub(dates: [startDate, stopDate])
        let notificationCenter = LiveActivityNotificationCenterStub()
        let userDefaults = LiveActivityUserDefaultsStub()
        let localConfiguration = LiveActivityLocalConfigurationStub()

        let logActionType = makeLogActionType(id: 4)
        let logUnitType = makeLogUnitType(id: 40)
        let logActionResolver = LiveActivityLogActionTypeResolverStub(resolved: [logActionType.logActionTypeId: logActionType])
        let logUnitResolver = LiveActivityLogUnitTypeResolverStub(resolved: [logUnitType.logUnitTypeId: logUnitType])

        let dependencies = makeDependencies(
            dateProvider: dateProvider,
            notificationCenter: notificationCenter,
            userDefaults: userDefaults,
            localConfiguration: localConfiguration,
            logActionTypeResolver: logActionResolver,
            logUnitTypeResolver: logUnitResolver
        )

        let manager = LiveActivityManager(dependencies: dependencies)
        manager.start(
            logActionType: logActionType,
            dogUUIDs: [UUID()],
            logCustomActionName: nil,
            logUnitType: logUnitType,
            logNumberOfLogUnits: nil,
            logAttributeOptionSelections: [:],
            logNote: nil
        )

        _ = manager.stop()

        XCTAssertEqual(userDefaults.removeCalls.count, 1)
        XCTAssertEqual(userDefaults.removeCalls.first?.key, Constant.Key.liveActivityCurrentSession.rawValue)

        guard let consumed = manager.consumeLastCompletedSession() else {
            return XCTFail("Expected to consume last completed session")
        }

        XCTAssertEqual(consumed.startDate, startDate)
        XCTAssertEqual(consumed.endDate, stopDate)
        XCTAssertEqual(userDefaults.removeCalls.count, 2)
        XCTAssertEqual(userDefaults.removeCalls.last?.key, Constant.Key.liveActivityLastCompletedSession.rawValue)

        XCTAssertNil(manager.consumeLastCompletedSession())
    }

    func testCancelClearsSessionWithoutPersistingLastCompleted() {
        let startDate = Date(timeIntervalSince1970: 700)
        let dateProvider = LiveActivityDateProviderStub(dates: [startDate])
        let notificationCenter = LiveActivityNotificationCenterStub()
        let userDefaults = LiveActivityUserDefaultsStub()
        let localConfiguration = LiveActivityLocalConfigurationStub()

        let logActionType = makeLogActionType(id: 5)
        let logUnitType = makeLogUnitType(id: 50)
        let logActionResolver = LiveActivityLogActionTypeResolverStub(resolved: [logActionType.logActionTypeId: logActionType])
        let logUnitResolver = LiveActivityLogUnitTypeResolverStub(resolved: [logUnitType.logUnitTypeId: logUnitType])

        let dependencies = makeDependencies(
            dateProvider: dateProvider,
            notificationCenter: notificationCenter,
            userDefaults: userDefaults,
            localConfiguration: localConfiguration,
            logActionTypeResolver: logActionResolver,
            logUnitTypeResolver: logUnitResolver
        )

        let manager = LiveActivityManager(dependencies: dependencies)
        manager.start(
            logActionType: logActionType,
            dogUUIDs: [UUID()],
            logCustomActionName: nil,
            logUnitType: logUnitType,
            logNumberOfLogUnits: nil,
            logAttributeOptionSelections: [:],
            logNote: nil
        )

        manager.cancel()

        XCTAssertFalse(manager.isActive)
        XCTAssertNil(manager.session)
        XCTAssertEqual(userDefaults.removeCalls.count, 2)
        XCTAssertEqual(userDefaults.removeCalls.map { $0.key }.sorted(), [
            Constant.Key.liveActivityCurrentSession.rawValue,
            Constant.Key.liveActivityLastCompletedSession.rawValue
        ])
        XCTAssertEqual(userDefaults.setCalls.count, 1)
        XCTAssertEqual(notificationCenter.posted.count, 2)
    }

    func testInitializeRestoresPersistedSessions() {
        let startDate = Date(timeIntervalSince1970: 800)
        let stopDate = Date(timeIntervalSince1970: 900)

        let logActionType = makeLogActionType(id: 6)
        let logUnitType = makeLogUnitType(id: 60)
        let dogUUID = UUID()
        let customName = "Trail Walk"
        let numberOfUnits = 4.0
        let selections = [7: 70]
        let note = "Sunny"

        let primingUserDefaults = LiveActivityUserDefaultsStub()
        let primingNotification = LiveActivityNotificationCenterStub()
        let primingDateProvider = LiveActivityDateProviderStub(dates: [startDate, stopDate])
        let primingLocalConfiguration = LiveActivityLocalConfigurationStub()
        let logActionResolver = LiveActivityLogActionTypeResolverStub(resolved: [logActionType.logActionTypeId: logActionType])
        let logUnitResolver = LiveActivityLogUnitTypeResolverStub(resolved: [logUnitType.logUnitTypeId: logUnitType])

        let primingDependencies = makeDependencies(
            dateProvider: primingDateProvider,
            notificationCenter: primingNotification,
            userDefaults: primingUserDefaults,
            localConfiguration: primingLocalConfiguration,
            logActionTypeResolver: logActionResolver,
            logUnitTypeResolver: logUnitResolver
        )

        let primingManager = LiveActivityManager(dependencies: primingDependencies)
        primingManager.start(
            logActionType: logActionType,
            dogUUIDs: [dogUUID],
            logCustomActionName: customName,
            logUnitType: logUnitType,
            logNumberOfLogUnits: numberOfUnits,
            logAttributeOptionSelections: selections,
            logNote: note
        )

        guard let currentData = primingUserDefaults.data(forKey: Constant.Key.liveActivityCurrentSession.rawValue) else {
            return XCTFail("Expected persisted current session data")
        }

        _ = primingManager.stop()

        guard let lastData = primingUserDefaults.data(forKey: Constant.Key.liveActivityLastCompletedSession.rawValue) else {
            return XCTFail("Expected persisted last session data")
        }

        let restoredUserDefaults = LiveActivityUserDefaultsStub(
            storage: [
                Constant.Key.liveActivityCurrentSession.rawValue: currentData,
                Constant.Key.liveActivityLastCompletedSession.rawValue: lastData
            ]
        )

        let restoreNotification = LiveActivityNotificationCenterStub()
        let restoreDateProvider = LiveActivityDateProviderStub(dates: [])
        let restoreLocalConfiguration = LiveActivityLocalConfigurationStub()

        let restoreDependencies = makeDependencies(
            dateProvider: restoreDateProvider,
            notificationCenter: restoreNotification,
            userDefaults: restoredUserDefaults,
            localConfiguration: restoreLocalConfiguration,
            logActionTypeResolver: logActionResolver,
            logUnitTypeResolver: logUnitResolver
        )

        let restoredManager = LiveActivityManager(dependencies: restoreDependencies)
        restoredManager.initialize()

        XCTAssertTrue(restoredManager.isActive)
        guard let restoredSession = restoredManager.session else {
            return XCTFail("Expected restored session")
        }

        XCTAssertEqual(restoredSession.startDate, startDate)
        XCTAssertNil(restoredSession.endDate)
        XCTAssertEqual(restoredSession.dogUUIDs, [dogUUID])
        XCTAssertEqual(restoredSession.logCustomActionName, customName)
        XCTAssertTrue(restoredSession.logActionType === logActionType)
        XCTAssertTrue(restoredSession.logUnitType === logUnitType)
        XCTAssertEqual(restoredSession.logNumberOfLogUnits, numberOfUnits)
        XCTAssertEqual(restoredSession.logAttributeOptionSelections, selections)
        XCTAssertEqual(restoredSession.logNote, note)

        XCTAssertTrue(restoreNotification.posted.isEmpty)
        XCTAssertFalse(restoreLocalConfiguration.hasUsedLiveActivity)
        XCTAssertEqual(restoreLocalConfiguration.persistCallCount, 0)

        guard let restoredLast = restoredManager.consumeLastCompletedSession() else {
            return XCTFail("Expected restored last completed session")
        }

        XCTAssertEqual(restoredLast.startDate, startDate)
        XCTAssertEqual(restoredLast.endDate, stopDate)
        XCTAssertEqual(restoredLast.dogUUIDs, [dogUUID])
        XCTAssertEqual(restoredLast.logCustomActionName, customName)
        XCTAssertTrue(restoredLast.logActionType === logActionType)
        XCTAssertTrue(restoredLast.logUnitType === logUnitType)
        XCTAssertEqual(restoredLast.logNumberOfLogUnits, numberOfUnits)
        XCTAssertEqual(restoredLast.logAttributeOptionSelections, selections)
        XCTAssertEqual(restoredLast.logNote, note)

        XCTAssertEqual(restoredUserDefaults.removeCalls.count, 1)
        XCTAssertEqual(restoredUserDefaults.removeCalls.first?.key, Constant.Key.liveActivityLastCompletedSession.rawValue)
    }
}
