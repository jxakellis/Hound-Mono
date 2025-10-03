//
//  LiveActivityManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
@testable import Hound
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

private struct StoredLiveActivityData: Codable {
    let activityIdentifier: String?
    let logActionTypeId: Int
    let startDate: Date
    let endDate: Date?
    let dogUUIDs: [UUID]
    let logCustomActionName: String?
    let logUnitTypeId: Int?
    let logNumberOfLogUnits: Double?
    let logAttributeOptionTypeSelections: [Int: Int]
    let logNote: String?

    init(
        activityIdentifier: String?,
        logActionTypeId: Int,
        startDate: Date,
        endDate: Date?,
        dogUUIDs: [UUID],
        logCustomActionName: String?,
        logUnitTypeId: Int?,
        logNumberOfLogUnits: Double?,
        logAttributeOptionTypeSelections: [Int: Int],
        logNote: String?
    ) {
        self.activityIdentifier = activityIdentifier
        self.logActionTypeId = logActionTypeId
        self.startDate = startDate
        self.endDate = endDate
        self.dogUUIDs = dogUUIDs
        self.logCustomActionName = logCustomActionName
        self.logUnitTypeId = logUnitTypeId
        self.logNumberOfLogUnits = logNumberOfLogUnits
        self.logAttributeOptionTypeSelections = logAttributeOptionTypeSelections
        self.logNote = logNote
    }
}

private final class ThrowingJSONEncoder: JSONEncoder, @unchecked Sendable {
    enum EncodingFailure: Error {
        case forced
    }

    private(set) var encodeCallCount = 0

    override func encode<T>(_ value: T) throws -> Data where T: Encodable {
        _ = value
        encodeCallCount += 1
        throw EncodingFailure.forced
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
            supportsEndDate: true,
            lightModeColorHex: "#123456",
            darkModeColorHex: "#654321"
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
        logUnitTypeResolver: LiveActivityLogUnitTypeResolverStub,
        makeEncoder: @escaping () -> JSONEncoder = { JSONEncoder() },
        makeDecoder: @escaping () -> JSONDecoder = { JSONDecoder() }
    ) -> LiveActivityManagerDependencies {
        return LiveActivityManagerDependencies(
            dateProvider: dateProvider,
            notificationCenter: notificationCenter,
            userDefaults: userDefaults,
            makeEncoder: makeEncoder,
            makeDecoder: makeDecoder,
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
            logAttributeOptionTypeSelections: attributeSelections,
            logNote: note
        )

        XCTAssertTrue(manager.isActive)
        guard let session = manager.session else {
            return XCTFail("Expected session after start")
        }

        let activityIdentifier = session.activityIdentifier
        XCTAssertEqual(session.startDate, startDate)
        XCTAssertEqual(session.dogUUIDs, [dogUUID])
        XCTAssertEqual(session.logCustomActionName, customName)
        XCTAssertTrue(session.logActionType === logActionType)
        XCTAssertTrue(session.logUnitType === logUnitType)
        guard let storedUnits = session.logNumberOfLogUnits else {
            return XCTFail("Expected number of log units in session")
        }
        XCTAssertEqual(storedUnits, numberOfUnits)
        XCTAssertEqual(session.logAttributeOptionTypeSelections, attributeSelections)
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
        XCTAssertTrue(userDefaults.removeCalls.isEmpty)

        guard let stored = userDefaults.data(forKey: Constant.Key.liveActivityCurrentSession.rawValue) else {
            return XCTFail("Expected persisted current session payload")
        }

        do {
            let decoded = try JSONDecoder().decode(StoredLiveActivityData.self, from: stored)
            XCTAssertEqual(decoded.activityIdentifier, activityIdentifier)
            XCTAssertEqual(decoded.logActionTypeId, logActionType.logActionTypeId)
            XCTAssertEqual(decoded.startDate, startDate)
            XCTAssertNil(decoded.endDate)
            XCTAssertEqual(decoded.dogUUIDs, [dogUUID])
            XCTAssertEqual(decoded.logCustomActionName, customName)
            guard let decodedUnitTypeId = decoded.logUnitTypeId else {
                return XCTFail("Expected persisted log unit type identifier")
            }
            XCTAssertEqual(decodedUnitTypeId, logUnitType.logUnitTypeId)
            guard let decodedUnits = decoded.logNumberOfLogUnits else {
                return XCTFail("Expected persisted number of log units")
            }
            XCTAssertEqual(decodedUnits, numberOfUnits)
            XCTAssertEqual(decoded.logAttributeOptionTypeSelections, attributeSelections)
            XCTAssertEqual(decoded.logNote, note)
        } catch {
            return XCTFail("Expected to decode persisted current session payload: \(error)")
        }
    }

    func testStartWhenAlreadyActiveDoesNotOverwriteSession() {
        let firstStart = Date(timeIntervalSince1970: 150)
        let secondStart = Date(timeIntervalSince1970: 250)
        let dateProvider = LiveActivityDateProviderStub(dates: [firstStart, secondStart])
        let notificationCenter = LiveActivityNotificationCenterStub()
        let userDefaults = LiveActivityUserDefaultsStub()
        let localConfiguration = LiveActivityLocalConfigurationStub()

        let firstAction = makeLogActionType(id: 11)
        let secondAction = makeLogActionType(id: 12)
        let firstUnit = makeLogUnitType(id: 21)
        let secondUnit = makeLogUnitType(id: 22, symbol: "km")
        let logActionResolver = LiveActivityLogActionTypeResolverStub(resolved: [
            firstAction.logActionTypeId: firstAction,
            secondAction.logActionTypeId: secondAction,
        ])
        let logUnitResolver = LiveActivityLogUnitTypeResolverStub(resolved: [
            firstUnit.logUnitTypeId: firstUnit,
            secondUnit.logUnitTypeId: secondUnit,
        ])

        let dependencies = makeDependencies(
            dateProvider: dateProvider,
            notificationCenter: notificationCenter,
            userDefaults: userDefaults,
            localConfiguration: localConfiguration,
            logActionTypeResolver: logActionResolver,
            logUnitTypeResolver: logUnitResolver
        )

        let manager = LiveActivityManager(dependencies: dependencies)
        let firstDog = UUID()

        manager.start(
            logActionType: firstAction,
            dogUUIDs: [firstDog],
            logCustomActionName: "First",
            logUnitType: firstUnit,
            logNumberOfLogUnits: 1.0,
            logAttributeOptionTypeSelections: [:],
            logNote: nil
        )

        let initialSession = manager.session

        manager.start(
            logActionType: secondAction,
            dogUUIDs: [UUID()],
            logCustomActionName: "Second",
            logUnitType: secondUnit,
            logNumberOfLogUnits: 2.0,
            logAttributeOptionTypeSelections: [5: 50],
            logNote: "Should not apply"
        )

        XCTAssertTrue(manager.isActive)
        guard let currentSession = manager.session, let originalSession = initialSession else {
            return XCTFail("Expected session to persist after duplicate start")
        }

        XCTAssertEqual(currentSession.startDate, originalSession.startDate)
        XCTAssertEqual(currentSession.startDate, firstStart)
        XCTAssertEqual(currentSession.dogUUIDs, [firstDog])
        XCTAssertEqual(currentSession.logCustomActionName, "First")
        XCTAssertTrue(currentSession.logActionType === firstAction)
        XCTAssertTrue(currentSession.logUnitType === firstUnit)
        guard let currentUnits = currentSession.logNumberOfLogUnits else {
            return XCTFail("Expected number of log units on current session")
        }
        XCTAssertEqual(currentUnits, 1.0)
        XCTAssertTrue(localConfiguration.hasUsedLiveActivity)
        XCTAssertEqual(localConfiguration.persistCallCount, 1)

        XCTAssertEqual(userDefaults.setCalls.count, 1)
        XCTAssertTrue(userDefaults.removeCalls.isEmpty)
        XCTAssertEqual(notificationCenter.posted.count, 1)
        XCTAssertEqual(notificationCenter.posted.first?.name, LiveActivityManager.didStartNotification)
    }

    func testStartPersistsSessionWhenEncoderThrows() {
        let startDate = Date(timeIntervalSince1970: 175)
        let dateProvider = LiveActivityDateProviderStub(dates: [startDate])
        let notificationCenter = LiveActivityNotificationCenterStub()
        let userDefaults = LiveActivityUserDefaultsStub()
        let localConfiguration = LiveActivityLocalConfigurationStub()

        let logActionType = makeLogActionType(id: 13)
        let logUnitType = makeLogUnitType(id: 23)
        let logActionResolver = LiveActivityLogActionTypeResolverStub(resolved: [logActionType.logActionTypeId: logActionType])
        let logUnitResolver = LiveActivityLogUnitTypeResolverStub(resolved: [logUnitType.logUnitTypeId: logUnitType])

        let encoder = ThrowingJSONEncoder()

        let dependencies = makeDependencies(
            dateProvider: dateProvider,
            notificationCenter: notificationCenter,
            userDefaults: userDefaults,
            localConfiguration: localConfiguration,
            logActionTypeResolver: logActionResolver,
            logUnitTypeResolver: logUnitResolver,
            makeEncoder: { encoder }
        )

        let manager = LiveActivityManager(dependencies: dependencies)
        manager.start(
            logActionType: logActionType,
            dogUUIDs: [UUID()],
            logCustomActionName: "Encoded",
            logUnitType: logUnitType,
            logNumberOfLogUnits: 3.0,
            logAttributeOptionTypeSelections: [2: 20],
            logNote: "Persistence"
        )

        XCTAssertTrue(manager.isActive)
        XCTAssertNotNil(manager.session)
        XCTAssertEqual(encoder.encodeCallCount, 1)
        XCTAssertEqual(userDefaults.setCalls.count, 0)
        XCTAssertEqual(userDefaults.removeCalls.count, 1)
        XCTAssertEqual(userDefaults.removeCalls.first?.key, Constant.Key.liveActivityCurrentSession.rawValue)
        XCTAssertNil(userDefaults.data(forKey: Constant.Key.liveActivityCurrentSession.rawValue))
        XCTAssertTrue(localConfiguration.hasUsedLiveActivity)
        XCTAssertEqual(localConfiguration.persistCallCount, 1)
        XCTAssertEqual(notificationCenter.posted.count, 1)
        XCTAssertEqual(notificationCenter.posted.first?.name, LiveActivityManager.didStartNotification)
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
            logAttributeOptionTypeSelections: [:],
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
            logAttributeOptionTypeSelections: updatedSelections,
            logNote: updatedNote
        )

        guard let session = manager.session else {
            return XCTFail("Expected session after update")
        }

        XCTAssertEqual(session.dogUUIDs, [updatedDog])
        XCTAssertEqual(session.logCustomActionName, "Sunset Run")
        guard let updatedUnits = session.logNumberOfLogUnits else {
            return XCTFail("Expected updated number of log units")
        }
        XCTAssertEqual(updatedUnits, 3.5)
        XCTAssertEqual(session.logAttributeOptionTypeSelections, updatedSelections)
        XCTAssertEqual(session.logNote, updatedNote)

        XCTAssertTrue(localConfiguration.hasUsedLiveActivity)
        XCTAssertEqual(localConfiguration.persistCallCount, 1)
        XCTAssertEqual(userDefaults.setCalls.count, 2)
        XCTAssertEqual(userDefaults.setCalls.last?.key, Constant.Key.liveActivityCurrentSession.rawValue)
        XCTAssertTrue(userDefaults.removeCalls.isEmpty)
        XCTAssertEqual(notificationCenter.posted.count, 1)
    }

    func testUpdateLogActionTypeMutatesSessionAndPersists() {
        let startDate = Date(timeIntervalSince1970: 210)
        let dateProvider = LiveActivityDateProviderStub(dates: [startDate])
        let notificationCenter = LiveActivityNotificationCenterStub()
        let userDefaults = LiveActivityUserDefaultsStub()
        let localConfiguration = LiveActivityLocalConfigurationStub()

        let initialAction = makeLogActionType(id: 5)
        let updatedAction = makeLogActionType(id: 9)
        let logUnitType = makeLogUnitType(id: 15)
        let logActionResolver = LiveActivityLogActionTypeResolverStub(resolved: [
            initialAction.logActionTypeId: initialAction,
            updatedAction.logActionTypeId: updatedAction,
        ])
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
            logActionType: initialAction,
            dogUUIDs: [UUID()],
            logCustomActionName: "Morning Walk",
            logUnitType: logUnitType,
            logNumberOfLogUnits: 1.0,
            logAttributeOptionTypeSelections: [:],
            logNote: nil
        )

        manager.update(
            logActionType: updatedAction,
            logCustomActionName: "Crate Time"
        )

        guard let session = manager.session else {
            return XCTFail("Expected session after updating log action type")
        }

        XCTAssertEqual(session.logActionType.logActionTypeId, updatedAction.logActionTypeId)
        XCTAssertEqual(session.logCustomActionName, "Crate Time")
        XCTAssertEqual(userDefaults.setCalls.count, 2)
        XCTAssertEqual(userDefaults.setCalls.last?.key, Constant.Key.liveActivityCurrentSession.rawValue)
    }

    func testUpdateWithoutActiveSessionDoesNotPersist() {
        let dateProvider = LiveActivityDateProviderStub(dates: [])
        let notificationCenter = LiveActivityNotificationCenterStub()
        let userDefaults = LiveActivityUserDefaultsStub()
        let localConfiguration = LiveActivityLocalConfigurationStub()

        let logActionType = makeLogActionType(id: 101)
        let logUnitType = makeLogUnitType(id: 201)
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

        manager.update(
            dogUUIDs: [UUID()],
            logCustomActionName: "Should noop",
            logUnitType: logUnitType,
            logNumberOfLogUnits: 4.0,
            logAttributeOptionTypeSelections: [9: 90],
            logNote: "Ignored"
        )

        XCTAssertFalse(manager.isActive)
        XCTAssertNil(manager.session)
        XCTAssertTrue(userDefaults.setCalls.isEmpty)
        XCTAssertTrue(userDefaults.removeCalls.isEmpty)
        XCTAssertTrue(notificationCenter.posted.isEmpty)
        XCTAssertFalse(localConfiguration.hasUsedLiveActivity)
        XCTAssertEqual(localConfiguration.persistCallCount, 0)
    }

    func testUpdateLogActionTypeWithoutActiveSessionDoesNotPersist() {
        let dateProvider = LiveActivityDateProviderStub(dates: [])
        let notificationCenter = LiveActivityNotificationCenterStub()
        let userDefaults = LiveActivityUserDefaultsStub()
        let localConfiguration = LiveActivityLocalConfigurationStub()

        let logActionType = makeLogActionType(id: 11)
        let logUnitType = makeLogUnitType(id: 21)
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

        manager.update(
            logActionType: logActionType,
            logCustomActionName: "Should noop"
        )

        XCTAssertFalse(manager.isActive)
        XCTAssertNil(manager.session)
        XCTAssertTrue(userDefaults.setCalls.isEmpty)
        XCTAssertTrue(userDefaults.removeCalls.isEmpty)
        XCTAssertTrue(notificationCenter.posted.isEmpty)
        XCTAssertFalse(localConfiguration.hasUsedLiveActivity)
        XCTAssertEqual(localConfiguration.persistCallCount, 0)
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
        let dogUUID = UUID()
        manager.start(
            logActionType: logActionType,
            dogUUIDs: [dogUUID],
            logCustomActionName: nil,
            logUnitType: logUnitType,
            logNumberOfLogUnits: nil,
            logAttributeOptionTypeSelections: [:],
            logNote: nil
        )

        guard let stopped = manager.stop() else {
            return XCTFail("Expected stop to return session data")
        }

        XCTAssertEqual(stopped.startDate, startDate)
        XCTAssertEqual(stopped.endDate, stopDate)
        XCTAssertNil(stopped.activityIdentifier)
        XCTAssertEqual(stopped.dogUUIDs, [dogUUID])
        XCTAssertTrue(stopped.logActionType === logActionType)
        XCTAssertTrue(stopped.logUnitType === logUnitType)
        XCTAssertEqual(stopped.logAttributeOptionTypeSelections, [:])
        XCTAssertNil(stopped.logNote)
        XCTAssertFalse(manager.isActive)
        XCTAssertNil(manager.session)

        XCTAssertTrue(localConfiguration.hasUsedLiveActivity)
        XCTAssertEqual(localConfiguration.persistCallCount, 1)
        XCTAssertEqual(userDefaults.removeCalls.count, 1)
        XCTAssertEqual(userDefaults.removeCalls.first?.key, Constant.Key.liveActivityCurrentSession.rawValue)
        XCTAssertEqual(userDefaults.setCalls.count, 2)
        XCTAssertEqual(userDefaults.setCalls.last?.key, Constant.Key.liveActivityLastCompletedSession.rawValue)
        XCTAssertNil(userDefaults.data(forKey: Constant.Key.liveActivityCurrentSession.rawValue))

        guard let persistedLast = userDefaults.data(forKey: Constant.Key.liveActivityLastCompletedSession.rawValue) else {
            return XCTFail("Expected persisted last completed session")
        }

        do {
            let decoded = try JSONDecoder().decode(StoredLiveActivityData.self, from: persistedLast)
            XCTAssertNil(decoded.activityIdentifier)
            XCTAssertEqual(decoded.logActionTypeId, logActionType.logActionTypeId)
            XCTAssertEqual(decoded.startDate, startDate)
            XCTAssertEqual(decoded.endDate, stopDate)
            XCTAssertEqual(decoded.dogUUIDs, [dogUUID])
            XCTAssertNil(decoded.logCustomActionName)
            guard let decodedUnitTypeId = decoded.logUnitTypeId else {
                return XCTFail("Expected persisted last log unit type identifier")
            }
            XCTAssertEqual(decodedUnitTypeId, logUnitType.logUnitTypeId)
            XCTAssertNil(decoded.logNumberOfLogUnits)
            XCTAssertEqual(decoded.logAttributeOptionTypeSelections, [:])
            XCTAssertNil(decoded.logNote)
        } catch {
            return XCTFail("Expected to decode persisted last session payload: \(error)")
        }

        XCTAssertEqual(notificationCenter.posted.count, 2)
        if let post = notificationCenter.posted.last {
            XCTAssertEqual(post.name, LiveActivityManager.didStopNotification)
            XCTAssertNil(post.object)
            guard let payload = post.userInfo?["data"] as? LiveActivityManager.LiveActivityData else {
                return XCTFail("Expected data payload in stop notification")
            }
            XCTAssertEqual(payload.endDate, stopDate)
            XCTAssertTrue(payload.logActionType === logActionType)
            XCTAssertTrue(payload.logUnitType === logUnitType)
            XCTAssertEqual(payload.dogUUIDs, [dogUUID])
        }
    }

    func testStopWithoutActiveSessionReturnsNil() {
        let dateProvider = LiveActivityDateProviderStub(dates: [])
        let notificationCenter = LiveActivityNotificationCenterStub()
        let userDefaults = LiveActivityUserDefaultsStub()
        let localConfiguration = LiveActivityLocalConfigurationStub()

        let logActionType = makeLogActionType(id: 302)
        let logUnitType = makeLogUnitType(id: 402)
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
        XCTAssertNil(manager.stop())

        XCTAssertFalse(manager.isActive)
        XCTAssertNil(manager.session)
        XCTAssertTrue(userDefaults.setCalls.isEmpty)
        XCTAssertTrue(userDefaults.removeCalls.isEmpty)
        XCTAssertTrue(notificationCenter.posted.isEmpty)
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
        let dogUUID = UUID()

        manager.start(
            logActionType: logActionType,
            dogUUIDs: [dogUUID],
            logCustomActionName: nil,
            logUnitType: logUnitType,
            logNumberOfLogUnits: nil,
            logAttributeOptionTypeSelections: [:],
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
        XCTAssertNil(consumed.activityIdentifier)
        XCTAssertEqual(consumed.dogUUIDs, [dogUUID])
        XCTAssertTrue(consumed.logActionType === logActionType)
        XCTAssertTrue(consumed.logUnitType === logUnitType)
        XCTAssertEqual(consumed.logAttributeOptionTypeSelections, [:])
        XCTAssertNil(consumed.logNote)
        XCTAssertEqual(userDefaults.removeCalls.count, 2)
        XCTAssertEqual(userDefaults.removeCalls.last?.key, Constant.Key.liveActivityLastCompletedSession.rawValue)
        XCTAssertNil(userDefaults.data(forKey: Constant.Key.liveActivityLastCompletedSession.rawValue))

        XCTAssertNil(manager.consumeLastCompletedSession())
    }

    func testConsumeWhenNoLastCompletedRemovesPersistedState() {
        let dateProvider = LiveActivityDateProviderStub(dates: [])
        let notificationCenter = LiveActivityNotificationCenterStub()
        let staleData = Data("stale".utf8)
        let userDefaults = LiveActivityUserDefaultsStub(storage: [
            Constant.Key.liveActivityLastCompletedSession.rawValue: staleData,
        ])
        let localConfiguration = LiveActivityLocalConfigurationStub()

        let logActionType = makeLogActionType(id: 701)
        let logUnitType = makeLogUnitType(id: 801)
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

        XCTAssertNil(manager.consumeLastCompletedSession())
        XCTAssertEqual(userDefaults.removeCalls.count, 1)
        XCTAssertEqual(userDefaults.removeCalls.first?.key, Constant.Key.liveActivityLastCompletedSession.rawValue)
        XCTAssertNil(userDefaults.rawValue(forKey: Constant.Key.liveActivityLastCompletedSession.rawValue))
        XCTAssertTrue(notificationCenter.posted.isEmpty)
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
        let dogUUID = UUID()

        manager.start(
            logActionType: logActionType,
            dogUUIDs: [dogUUID],
            logCustomActionName: nil,
            logUnitType: logUnitType,
            logNumberOfLogUnits: nil,
            logAttributeOptionTypeSelections: [:],
            logNote: nil
        )

        manager.cancel()

        XCTAssertFalse(manager.isActive)
        XCTAssertNil(manager.session)
        XCTAssertTrue(localConfiguration.hasUsedLiveActivity)
        XCTAssertEqual(localConfiguration.persistCallCount, 1)
        XCTAssertEqual(userDefaults.removeCalls.count, 2)
        XCTAssertEqual(userDefaults.removeCalls.map { $0.key }.sorted(), [
            Constant.Key.liveActivityCurrentSession.rawValue,
            Constant.Key.liveActivityLastCompletedSession.rawValue,
        ])
        XCTAssertEqual(userDefaults.setCalls.count, 1)
        XCTAssertNil(userDefaults.data(forKey: Constant.Key.liveActivityCurrentSession.rawValue))
        XCTAssertNil(userDefaults.data(forKey: Constant.Key.liveActivityLastCompletedSession.rawValue))
        XCTAssertEqual(notificationCenter.posted.count, 2)
        if let lastPost = notificationCenter.posted.last {
            XCTAssertEqual(lastPost.name, LiveActivityManager.didStopNotification)
            XCTAssertNil(lastPost.object)
            XCTAssertNil(lastPost.userInfo)
        }
    }

    func testCancelWithoutActiveSessionDoesNothing() {
        let dateProvider = LiveActivityDateProviderStub(dates: [])
        let notificationCenter = LiveActivityNotificationCenterStub()
        let userDefaults = LiveActivityUserDefaultsStub()
        let localConfiguration = LiveActivityLocalConfigurationStub()

        let logActionType = makeLogActionType(id: 801)
        let logUnitType = makeLogUnitType(id: 901)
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
        manager.cancel()

        XCTAssertFalse(manager.isActive)
        XCTAssertNil(manager.session)
        XCTAssertTrue(notificationCenter.posted.isEmpty)
        XCTAssertTrue(userDefaults.setCalls.isEmpty)
        XCTAssertTrue(userDefaults.removeCalls.isEmpty)
        XCTAssertFalse(localConfiguration.hasUsedLiveActivity)
        XCTAssertEqual(localConfiguration.persistCallCount, 0)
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
            logAttributeOptionTypeSelections: selections,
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
                Constant.Key.liveActivityLastCompletedSession.rawValue: lastData,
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

        XCTAssertTrue(restoredUserDefaults.setCalls.isEmpty)
        XCTAssertTrue(restoredUserDefaults.removeCalls.isEmpty)
        XCTAssertEqual(restoredSession.startDate, startDate)
        XCTAssertNil(restoredSession.endDate)
        XCTAssertEqual(restoredSession.dogUUIDs, [dogUUID])
        XCTAssertEqual(restoredSession.logCustomActionName, customName)
        XCTAssertTrue(restoredSession.logActionType === logActionType)
        XCTAssertTrue(restoredSession.logUnitType === logUnitType)
        guard let restoredUnits = restoredSession.logNumberOfLogUnits else {
            return XCTFail("Expected restored number of log units")
        }
        XCTAssertEqual(restoredUnits, numberOfUnits)
        XCTAssertEqual(restoredSession.logAttributeOptionTypeSelections, selections)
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
        guard let restoredLastUnits = restoredLast.logNumberOfLogUnits else {
            return XCTFail("Expected restored last number of log units")
        }
        XCTAssertEqual(restoredLastUnits, numberOfUnits)
        XCTAssertEqual(restoredLast.logAttributeOptionTypeSelections, selections)
        XCTAssertEqual(restoredLast.logNote, note)

        XCTAssertEqual(restoredUserDefaults.removeCalls.count, 1)
        XCTAssertEqual(restoredUserDefaults.removeCalls.first?.key, Constant.Key.liveActivityLastCompletedSession.rawValue)
    }

    func testInitializeDoesNotOverrideActiveSessionButRestoresLastCompleted() {
        let activeStartDate = Date(timeIntervalSince1970: 915)
        let dateProvider = LiveActivityDateProviderStub(dates: [activeStartDate])
        let notificationCenter = LiveActivityNotificationCenterStub()
        let userDefaults = LiveActivityUserDefaultsStub()
        let localConfiguration = LiveActivityLocalConfigurationStub()

        let firstAction = makeLogActionType(id: 1006)
        let secondAction = makeLogActionType(id: 1007)
        let firstUnit = makeLogUnitType(id: 2006)
        let secondUnit = makeLogUnitType(id: 2007)
        let logActionResolver = LiveActivityLogActionTypeResolverStub(resolved: [
            firstAction.logActionTypeId: firstAction,
            secondAction.logActionTypeId: secondAction,
        ])
        let logUnitResolver = LiveActivityLogUnitTypeResolverStub(resolved: [
            firstUnit.logUnitTypeId: firstUnit,
            secondUnit.logUnitTypeId: secondUnit,
        ])

        let dependencies = makeDependencies(
            dateProvider: dateProvider,
            notificationCenter: notificationCenter,
            userDefaults: userDefaults,
            localConfiguration: localConfiguration,
            logActionTypeResolver: logActionResolver,
            logUnitTypeResolver: logUnitResolver
        )

        let manager = LiveActivityManager(dependencies: dependencies)
        let activeDog = UUID()
        let activeSelections = [1: 10]

        manager.start(
            logActionType: firstAction,
            dogUUIDs: [activeDog],
            logCustomActionName: "Primary",
            logUnitType: firstUnit,
            logNumberOfLogUnits: 6.5,
            logAttributeOptionTypeSelections: activeSelections,
            logNote: "Active note"
        )

        guard let preexistingSession = manager.session else {
            return XCTFail("Expected active session before initialize")
        }

        let encoder = JSONEncoder()

        do {
            let overridingPayload = StoredLiveActivityData(
                activityIdentifier: "override",
                logActionTypeId: secondAction.logActionTypeId,
                startDate: Date(timeIntervalSince1970: 1000),
                endDate: nil,
                dogUUIDs: [UUID()],
                logCustomActionName: "Override",
                logUnitTypeId: secondUnit.logUnitTypeId,
                logNumberOfLogUnits: 9.0,
                logAttributeOptionTypeSelections: [8: 80],
                logNote: "Override note"
            )
            let overridingData = try encoder.encode(overridingPayload)
            userDefaults.set(overridingData, forKey: Constant.Key.liveActivityCurrentSession.rawValue)

            let lastStartDate = Date(timeIntervalSince1970: 920)
            let lastEndDate = Date(timeIntervalSince1970: 930)
            let lastDog = UUID()
            let lastSelections = [3: 30]
            let lastPayload = StoredLiveActivityData(
                activityIdentifier: nil,
                logActionTypeId: secondAction.logActionTypeId,
                startDate: lastStartDate,
                endDate: lastEndDate,
                dogUUIDs: [lastDog],
                logCustomActionName: "Recovered",
                logUnitTypeId: secondUnit.logUnitTypeId,
                logNumberOfLogUnits: 12.75,
                logAttributeOptionTypeSelections: lastSelections,
                logNote: "Recovered note"
            )
            let lastData = try encoder.encode(lastPayload)
            userDefaults.set(lastData, forKey: Constant.Key.liveActivityLastCompletedSession.rawValue)

            let initialSetCount = userDefaults.setCalls.count

            manager.initialize()

            XCTAssertEqual(userDefaults.setCalls.count, initialSetCount)
            XCTAssertEqual(notificationCenter.posted.count, 1)
            XCTAssertTrue(localConfiguration.hasUsedLiveActivity)
            XCTAssertEqual(localConfiguration.persistCallCount, 1)
            XCTAssertEqual(userDefaults.removeCalls.count, 0)

            guard let activeSession = manager.session else {
                return XCTFail("Expected active session after initialize")
            }

            XCTAssertEqual(activeSession.startDate, preexistingSession.startDate)
            XCTAssertEqual(activeSession.dogUUIDs, [activeDog])
            XCTAssertEqual(activeSession.logCustomActionName, "Primary")
            XCTAssertTrue(activeSession.logActionType === firstAction)
            XCTAssertTrue(activeSession.logUnitType === firstUnit)
            guard let activeUnits = activeSession.logNumberOfLogUnits else {
                return XCTFail("Expected active number of log units")
            }
            XCTAssertEqual(activeUnits, 6.5)
            XCTAssertEqual(activeSession.logAttributeOptionTypeSelections, activeSelections)
            XCTAssertEqual(activeSession.logNote, "Active note")

            guard let restoredLast = manager.consumeLastCompletedSession() else {
                return XCTFail("Expected to restore last completed session")
            }

            XCTAssertEqual(restoredLast.startDate, lastStartDate)
            XCTAssertEqual(restoredLast.endDate, lastEndDate)
            XCTAssertEqual(restoredLast.dogUUIDs, [lastDog])
            XCTAssertEqual(restoredLast.logCustomActionName, "Recovered")
            XCTAssertTrue(restoredLast.logActionType === secondAction)
            XCTAssertTrue(restoredLast.logUnitType === secondUnit)
            guard let lastUnits = restoredLast.logNumberOfLogUnits else {
                return XCTFail("Expected restored last number of log units")
            }
            XCTAssertEqual(lastUnits, 12.75)
            XCTAssertEqual(restoredLast.logAttributeOptionTypeSelections, lastSelections)
            XCTAssertEqual(restoredLast.logNote, "Recovered note")
            XCTAssertEqual(userDefaults.removeCalls.count, 1)
            XCTAssertEqual(userDefaults.removeCalls.first?.key, Constant.Key.liveActivityLastCompletedSession.rawValue)
        } catch {
            XCTFail("Expected to encode manual persisted payloads: \(error)")
        }
    }

    func testInitializeRemovesInvalidPersistedData() {
        let dateProvider = LiveActivityDateProviderStub(dates: [])
        let notificationCenter = LiveActivityNotificationCenterStub()
        let invalidData = Data("invalid".utf8)
        let userDefaults = LiveActivityUserDefaultsStub(storage: [
            Constant.Key.liveActivityCurrentSession.rawValue: invalidData,
            Constant.Key.liveActivityLastCompletedSession.rawValue: invalidData,
        ])
        let localConfiguration = LiveActivityLocalConfigurationStub()

        let logActionType = makeLogActionType(id: 2001)
        let logUnitType = makeLogUnitType(id: 3001)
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
        manager.initialize()

        XCTAssertFalse(manager.isActive)
        XCTAssertNil(manager.session)
        let removedKeys = Set(userDefaults.removeCalls.map { $0.key })
        XCTAssertEqual(removedKeys, Set([
            Constant.Key.liveActivityCurrentSession.rawValue,
            Constant.Key.liveActivityLastCompletedSession.rawValue,
        ]))
        XCTAssertNil(userDefaults.rawValue(forKey: Constant.Key.liveActivityCurrentSession.rawValue))
        XCTAssertNil(userDefaults.rawValue(forKey: Constant.Key.liveActivityLastCompletedSession.rawValue))
        XCTAssertTrue(notificationCenter.posted.isEmpty)

        let removalsAfterInitialize = userDefaults.removeCalls.count
        XCTAssertNil(manager.consumeLastCompletedSession())
        XCTAssertEqual(userDefaults.removeCalls.count, removalsAfterInitialize + 1)
        XCTAssertEqual(userDefaults.removeCalls.last?.key, Constant.Key.liveActivityLastCompletedSession.rawValue)
    }
}
