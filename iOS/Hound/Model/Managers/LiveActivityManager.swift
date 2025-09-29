//
//  LiveActivityManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/12/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

#if canImport(ActivityKit)
    import ActivityKit
#endif

// MARK: - Manager Dependencies

struct LiveActivityManagerDependencies {
    let dateProvider: LiveActivityDateProviding
    let notificationCenter: LiveActivityNotificationPosting
    let userDefaults: LiveActivityUserDefaulting
    let makeEncoder: () -> JSONEncoder
    let makeDecoder: () -> JSONDecoder
    var localConfiguration: LiveActivityLocalConfigManaging
    let logActionTypeResolver: LiveActivityLogActionTypeResolving
    let logUnitTypeResolver: LiveActivityLogUnitTypeResolving
}

extension LiveActivityManagerDependencies {
    static let live = LiveActivityManagerDependencies(
        dateProvider: LiveActivityDateProvider(),
        notificationCenter: LiveActivityNotificationCenterAdapter(),
        userDefaults: LiveActivityUserDefaultsAdapter(),
        makeEncoder: { JSONEncoder() },
        makeDecoder: { JSONDecoder() },
        localConfiguration: LiveActivityLocalConfigurationAdapter(),
        logActionTypeResolver: LiveActivityLogActionTypeResolver(),
        logUnitTypeResolver: LiveActivityLogUnitTypeResolver()
    )
}

// MARK: - Dependency Protocols

protocol LiveActivityDateProviding {
    func now() -> Date
}

struct LiveActivityDateProvider: LiveActivityDateProviding {
    func now() -> Date {
        return Date()
    }
}

protocol LiveActivityNotificationPosting {
    func post(name: Notification.Name, object: Any?, userInfo: [AnyHashable: Any]?)
}

struct LiveActivityNotificationCenterAdapter: LiveActivityNotificationPosting {
    func post(name: Notification.Name, object: Any?, userInfo: [AnyHashable: Any]?) {
        NotificationCenter.default.post(name: name, object: object, userInfo: userInfo)
    }
}

protocol LiveActivityUserDefaulting {
    func set(_ value: Any?, forKey: String)
    func data(forKey: String) -> Data?
    func removeObject(forKey: String)
}

struct LiveActivityUserDefaultsAdapter: LiveActivityUserDefaulting {
    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    func set(_ value: Any?, forKey key: String) {
        userDefaults.set(value, forKey: key)
    }

    func data(forKey key: String) -> Data? {
        return userDefaults.data(forKey: key)
    }

    func removeObject(forKey key: String) {
        userDefaults.removeObject(forKey: key)
    }
}

protocol LiveActivityLocalConfigManaging {
    var hasUsedLiveActivity: Bool { get set }
    func persistHasUsedLiveActivity()
}

struct LiveActivityLocalConfigurationAdapter: LiveActivityLocalConfigManaging {
    var hasUsedLiveActivity: Bool {
        get { LocalConfiguration.localHasUsedLiveActivity }
        set { LocalConfiguration.localHasUsedLiveActivity = newValue }
    }

    func persistHasUsedLiveActivity() {
        LocalConfiguration.persistLocalHasUsedLiveActivity()
    }
}

protocol LiveActivityLogActionTypeResolving {
    func find(logActionTypeId: Int) -> LogActionType
}

struct LiveActivityLogActionTypeResolver: LiveActivityLogActionTypeResolving {
    func find(logActionTypeId: Int) -> LogActionType {
        return GlobalTypes.shared.findLogActionType(logActionTypeId: logActionTypeId)
    }
}

protocol LiveActivityLogUnitTypeResolving {
    func find(logUnitTypeId: Int) -> LogUnitType
}

struct LiveActivityLogUnitTypeResolver: LiveActivityLogUnitTypeResolving {
    func find(logUnitTypeId: Int) -> LogUnitType {
        return GlobalTypes.shared.findLogUnitType(logUnitTypeId: logUnitTypeId)
    }
}

final class LiveActivityManager: HoundManagerProtocol {
    // MARK: - HoundManagerProtocol

    func initialize() {
        guard didInitialize == false else {
            HoundLogger.Features.liveActivities.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true

        restorePersistedSessions()

        #if canImport(ActivityKit)
            if #available(iOS 16.2, *) {
                rebindExistingActivityIfNeeded()
            }
        #endif
    }

    // MARK: - Initialization

    static let shared = LiveActivityManager()

    private var didInitialize = false
    private var dependencies: LiveActivityManagerDependencies

    private init() {
        dependencies = .live
    }

    init(dependencies: LiveActivityManagerDependencies) {
        self.dependencies = dependencies
    }

    struct LiveActivityData {
        var activityIdentifier: String?
        var logActionType: LogActionType
        let startDate: Date
        var endDate: Date?
        var dogUUIDs: [UUID]
        var logCustomActionName: String?
        var logUnitType: LogUnitType?
        var logNumberOfLogUnits: Double?
        var logAttributeOptionTypeSelections: [Int: Int]
        var logNote: String?
    }

    private struct PersistedLiveActivityData: Codable {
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

        init(data: LiveActivityData) {
            activityIdentifier = data.activityIdentifier
            logActionTypeId = data.logActionType.logActionTypeId
            startDate = data.startDate
            endDate = data.endDate
            dogUUIDs = data.dogUUIDs
            logCustomActionName = data.logCustomActionName
            logUnitTypeId = data.logUnitType?.logUnitTypeId
            logNumberOfLogUnits = data.logNumberOfLogUnits
            logAttributeOptionTypeSelections = data.logAttributeOptionTypeSelections
            logNote = data.logNote
        }

        func convertToLiveActivityData(
            logActionTypeResolver: LiveActivityLogActionTypeResolving,
            logUnitTypeResolver: LiveActivityLogUnitTypeResolving
        ) -> LiveActivityData {
            let logActionType = logActionTypeResolver.find(logActionTypeId: logActionTypeId)
            let logUnitType = logUnitTypeId.map { logUnitTypeResolver.find(logUnitTypeId: $0) }
            return LiveActivityData(
                activityIdentifier: activityIdentifier,
                logActionType: logActionType,
                startDate: startDate,
                endDate: endDate,
                dogUUIDs: dogUUIDs,
                logCustomActionName: logCustomActionName,
                logUnitType: logUnitType,
                logNumberOfLogUnits: logNumberOfLogUnits,
                logAttributeOptionTypeSelections: logAttributeOptionTypeSelections,
                logNote: logNote
            )
        }
    }

    static let didStartNotification = Notification.Name("LiveActivityManagerDidStart")
    static let didStopNotification = Notification.Name("LiveActivityManagerDidStop")

    private var current: LiveActivityData?
    private var lastCompleted: LiveActivityData?

    private enum StartFailureReason {
        case unsupportedOSVersion
        case activitiesDisabled
        case generic
    }

    private func makeLiveActivityLogName(logActionType: LogActionType, logCustomActionName: String?) -> String {
        return logActionType.convertToReadableName(
            customActionName: logCustomActionName,
            includeMatchingEmoji: true
        )
    }

    private static func presentStartFailureBanner(reason: StartFailureReason) {
        let content: (title: String, subtitle: String?)
        switch reason {
        case .unsupportedOSVersion:
            content = (
                Constant.Visual.BannerText.liveActivitiesUnsupportedOsTitle,
                Constant.Visual.BannerText.liveActivitiesUnsupportedOsSubtitle
            )
        case .activitiesDisabled:
            content = (
                Constant.Visual.BannerText.liveActivitiesDisabledTitle,
                Constant.Visual.BannerText.liveActivitiesDisabledSubtitle
            )
        case .generic:
            content = (
                Constant.Visual.BannerText.liveActivitiesUnavailableTitle,
                Constant.Visual.BannerText.liveActivitiesUnavailableSubtitle
            )
        }
        PresentationManager.enqueueBanner(
            title: content.title,
            subtitle: content.subtitle,
            style: .danger
        )
    }

    #if canImport(ActivityKit)
        // Stored as `Any` so manager compiles on iOS versions without ActivityKit
        private var activity: Any?
    #endif

    var isActive: Bool { current != nil }

    var session: LiveActivityData? { current }

    func consumeLastCompletedSession() -> LiveActivityData? {
        defer {
            lastCompleted = nil
            persistLastCompletedSession()
        }
        return lastCompleted
    }

    func start(logActionType: LogActionType,
               dogUUIDs: [UUID],
               logCustomActionName: String?,
               logUnitType: LogUnitType?,
               logNumberOfLogUnits: Double?,
               logAttributeOptionTypeSelections: [Int: Int],
               logNote: String?) {
        guard current == nil else {
            HoundLogger.Features.liveActivities.error("LiveActivityManager.start: activity already active")
            return
        }
        let start = dependencies.dateProvider.now()
        var liveActivityIdentifier: String?

        #if canImport(ActivityKit)
            if #available(iOS 16.2, *) {
                if ActivityAuthorizationInfo().areActivitiesEnabled {
                    let logName = makeLiveActivityLogName(
                        logActionType: logActionType,
                        logCustomActionName: logCustomActionName
                    )
                    let attributes = HoundLiveActivityAttributes(
                        logActionTypeId: logActionType.logActionTypeId,
                        logName: logName
                    )
                    let content = HoundLiveActivityAttributes.ContentState(
                        logActionTypeId: logActionType.logActionTypeId,
                        logName: logName,
                        startDate: start
                    )

                    do {
                        HoundLogger.Features.liveActivities.debug("LiveActivityManager.start: requesting activity")
                        let requestedActivity = try Activity<HoundLiveActivityAttributes>.request(
                            attributes: attributes,
                            contentState: content
                        )
                        activity = requestedActivity
                        liveActivityIdentifier = requestedActivity.id
                        HoundLogger.Features.liveActivities.debug("LiveActivityManager.start: started activity")
                    }
                    catch {
                        HoundLogger.Features.liveActivities.error(
                            "LiveActivityManager.start: failed to start activity: \(error.localizedDescription)"
                        )
                        Self.presentStartFailureBanner(reason: .generic)
                    }
                }
                else {
                    HoundLogger.Features.liveActivities.error("LiveActivityManager.start: activities are disabled")
                    Self.presentStartFailureBanner(reason: .activitiesDisabled)
                }
            }
            else {
                HoundLogger.Features.liveActivities.error("LiveActivityManager.start: ActivityKit unavailable")
                Self.presentStartFailureBanner(reason: .unsupportedOSVersion)
            }
        #else
            HoundLogger.Features.liveActivities.error("LiveActivityManager.start: ActivityKit framework unavailable")
            Self.presentStartFailureBanner(reason: .unsupportedOSVersion)
        #endif

        current = LiveActivityData(
            activityIdentifier: liveActivityIdentifier,
            logActionType: logActionType,
            startDate: start,
            endDate: nil,
            dogUUIDs: dogUUIDs,
            logCustomActionName: logCustomActionName,
            logUnitType: logUnitType,
            logNumberOfLogUnits: logNumberOfLogUnits,
            logAttributeOptionTypeSelections: logAttributeOptionTypeSelections,
            logNote: logNote
        )

        persistCurrentSession()

        dependencies.localConfiguration.hasUsedLiveActivity = true
        dependencies.localConfiguration.persistHasUsedLiveActivity()

        HoundLogger.Features.liveActivities.debug("LiveActivityManager.start: session data stored")
        dependencies.notificationCenter.post(name: Self.didStartNotification, object: nil, userInfo: nil)
    }

    func update(dogUUIDs: [UUID],
                logCustomActionName: String?,
                logUnitType: LogUnitType?,
                logNumberOfLogUnits: Double?,
                logAttributeOptionTypeSelections: [Int: Int],
                logNote: String?) {
        guard var data = current else {
            HoundLogger.Features.liveActivities.error("LiveActivityManager.update: no active session")
            return
        }
        data.dogUUIDs = dogUUIDs
        data.logCustomActionName = logCustomActionName
        data.logUnitType = logUnitType
        data.logNumberOfLogUnits = logNumberOfLogUnits
        data.logAttributeOptionTypeSelections = logAttributeOptionTypeSelections
        data.logNote = logNote
        current = data
        persistCurrentSession()
        updateActivityIfPossible(for: data)
        HoundLogger.Features.liveActivities.debug("LiveActivityManager.update: session data updated")
    }

    func update(logActionType: LogActionType, logCustomActionName: String?) {
        guard var data = current else {
            HoundLogger.Features.liveActivities.error("LiveActivityManager.updateLogActionType: no active session")
            return
        }
        data.logActionType = logActionType
        data.logCustomActionName = logCustomActionName
        current = data
        persistCurrentSession()
        updateActivityIfPossible(for: data)
        HoundLogger.Features.liveActivities.debug("LiveActivityManager.updateLogActionType: session log action type updated")
    }

    func cancel() {
        guard current != nil else {
            HoundLogger.Features.liveActivities.error("LiveActivityManager.cancel: no active session")
            return
        }

        let identifier = current?.activityIdentifier

        #if canImport(ActivityKit)
            if #available(iOS 16.2, *) {
                endActivityIfPossible(identifier: identifier)
            }
        #endif

        current = nil
        lastCompleted = nil
        persistCurrentSession()
        persistLastCompletedSession()
        dependencies.notificationCenter.post(name: Self.didStopNotification, object: nil, userInfo: nil)
        HoundLogger.Features.liveActivities.debug("LiveActivityManager.cancel: activity cancelled")
    }

    @discardableResult
    func stop() -> LiveActivityData? {
        guard var data = current else {
            HoundLogger.Features.liveActivities.error("LiveActivityManager.stop: no active session")
            return nil
        }
        let identifier = data.activityIdentifier
        data.endDate = dependencies.dateProvider.now()

        #if canImport(ActivityKit)
            if #available(iOS 16.2, *) {
                endActivityIfPossible(identifier: identifier)
            }
        #endif

        data.activityIdentifier = nil
        current = nil
        persistCurrentSession()
        lastCompleted = data
        persistLastCompletedSession()
        dependencies.notificationCenter.post(name: Self.didStopNotification, object: nil, userInfo: ["data": data])
        HoundLogger.Features.liveActivities.debug("LiveActivityManager.stop: activity stopped")
        return data
    }

    // MARK: - Persistence

    private func restorePersistedSessions() {
        if current == nil,
           let persistedCurrent = decodePersistedData(for: .liveActivityCurrentSession) {
            current = persistedCurrent.convertToLiveActivityData(
                logActionTypeResolver: dependencies.logActionTypeResolver,
                logUnitTypeResolver: dependencies.logUnitTypeResolver
            )
        }

        if let persistedLastCompleted = decodePersistedData(for: .liveActivityLastCompletedSession) {
            lastCompleted = persistedLastCompleted.convertToLiveActivityData(
                logActionTypeResolver: dependencies.logActionTypeResolver,
                logUnitTypeResolver: dependencies.logUnitTypeResolver
            )
        }
    }

    private func updateActivityIfPossible(for data: LiveActivityData) {
        #if canImport(ActivityKit)
            if #available(iOS 16.2, *),
               let updatingActivity = resolvedActivity(identifier: data.activityIdentifier) {
                let content = HoundLiveActivityAttributes.ContentState(
                    logActionTypeId: data.logActionType.logActionTypeId,
                    logName: makeLiveActivityLogName(
                        logActionType: data.logActionType,
                        logCustomActionName: data.logCustomActionName
                    ),
                    startDate: data.startDate
                )

                Task {
                    await updatingActivity.update(using: content)
                }
            }
        #endif
    }

    private func persistCurrentSession() {
        persist(data: current, key: .liveActivityCurrentSession)
    }

    private func persistLastCompletedSession() {
        persist(data: lastCompleted, key: .liveActivityLastCompletedSession)
    }

    private func persist(data: LiveActivityData?, key: Constant.Key) {
        guard let data else {
            dependencies.userDefaults.removeObject(forKey: key.rawValue)
            return
        }

        let persistedData = PersistedLiveActivityData(data: data)

        do {
            let encoder = dependencies.makeEncoder()
            let encoded = try encoder.encode(persistedData)
            dependencies.userDefaults.set(encoded, forKey: key.rawValue)
        }
        catch {
            HoundLogger.Features.liveActivities.error(
                "LiveActivityManager.persist: failed to encode \(key.rawValue): \(error.localizedDescription)"
            )
            dependencies.userDefaults.removeObject(forKey: key.rawValue)
        }
    }

    private func decodePersistedData(for key: Constant.Key) -> PersistedLiveActivityData? {
        guard let storedData = dependencies.userDefaults.data(forKey: key.rawValue) else { return nil }

        do {
            let decoder = dependencies.makeDecoder()
            return try decoder.decode(PersistedLiveActivityData.self, from: storedData)
        }
        catch {
            HoundLogger.Features.liveActivities.error(
                "LiveActivityManager.decodePersistedData: failed to decode \(key.rawValue): \(error.localizedDescription)"
            )
            dependencies.userDefaults.removeObject(forKey: key.rawValue)
            return nil
        }
    }

    #if canImport(ActivityKit)
        @available(iOS 16.2, *)
        private func rebindExistingActivityIfNeeded() {
            guard let identifier = current?.activityIdentifier else { return }

            if let reboundActivity = resolvedActivity(identifier: identifier) {
                activity = reboundActivity
            }
            else {
                HoundLogger.Features.liveActivities.warning(
                    "LiveActivityManager.rebindExistingActivityIfNeeded: unable to locate activity for identifier \(identifier)"
                )
            }
        }

        @available(iOS 16.2, *)
        private func resolvedActivity(identifier: String?) -> Activity<HoundLiveActivityAttributes>? {
            if let typedActivity = activity as? Activity<HoundLiveActivityAttributes> {
                if let identifier,
                   typedActivity.id == identifier {
                    return typedActivity
                }

                if identifier == nil {
                    return typedActivity
                }
            }

            let activeActivities = Activity<HoundLiveActivityAttributes>.activities

            if let identifier,
               let matchedActivity = activeActivities.first(where: { $0.id == identifier }) {
                activity = matchedActivity
                return matchedActivity
            }

            if let fallbackActivity = activeActivities.first {
                activity = fallbackActivity
                return fallbackActivity
            }

            if let typedActivity = activity as? Activity<HoundLiveActivityAttributes> {
                return typedActivity
            }

            return nil
        }

        @available(iOS 16.2, *)
        private func endActivityIfPossible(identifier: String?) {
            guard let endingActivity = resolvedActivity(identifier: identifier) else {
                let identifierDescription = identifier ?? "nil"
                HoundLogger.Features.liveActivities.error(
                    "LiveActivityManager.endActivityIfPossible: unable to locate active activity (identifier: \(identifierDescription))"
                )
                return
            }

            Task {
                await endingActivity.end(dismissalPolicy: .immediate)
            }

            activity = nil
        }
    #endif
}
