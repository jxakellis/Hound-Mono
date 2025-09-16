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

final class LiveActivityManager: HoundManagerProtocol {

    // MARK: - HoundManagerProtocol
    
    func initialize() {
        restorePersistedSessions()

#if canImport(ActivityKit)
        if #available(iOS 16.2, *) {
            rebindExistingActivityIfNeeded()
        }
#endif
    }
    
    static let shared = LiveActivityManager()
    
    private init() {}
    
    struct LiveActivityData {
        var activityIdentifier: String?
        let logActionType: LogActionType
        let startDate: Date
        var endDate: Date?
        var dogUUIDs: [UUID]
        var logCustomActionName: String?
        var logUnitType: LogUnitType?
        var logNumberOfLogUnits: Double?
        var logAttributeOptionSelections: [Int: Int]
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
        let logAttributeOptionSelections: [Int: Int]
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
            logAttributeOptionSelections = data.logAttributeOptionSelections
            logNote = data.logNote
        }

        func convertToLiveActivityData() -> LiveActivityData {
            let logActionType = LogActionType.find(logActionTypeId: logActionTypeId)
            let logUnitType = logUnitTypeId.map { LogUnitType.find(logUnitTypeId: $0) }
            return LiveActivityData(
                activityIdentifier: activityIdentifier,
                logActionType: logActionType,
                startDate: startDate,
                endDate: endDate,
                dogUUIDs: dogUUIDs,
                logCustomActionName: logCustomActionName,
                logUnitType: logUnitType,
                logNumberOfLogUnits: logNumberOfLogUnits,
                logAttributeOptionSelections: logAttributeOptionSelections,
                logNote: logNote
            )
        }
    }

    private enum ConstantLocal {
        static func encoder() -> JSONEncoder { JSONEncoder() }
        static func decoder() -> JSONDecoder { JSONDecoder() }
        static let userDefaults = UserDefaults.standard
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
               logAttributeOptionSelections: [Int: Int],
               logNote: String?) {
        guard current == nil else {
            HoundLogger.general.error("LiveActivityManager.start: activity already active")
            return
        }
        let start = Date()
        var liveActivityIdentifier: String?

#if canImport(ActivityKit)
        if #available(iOS 16.2, *) {
            if ActivityAuthorizationInfo().areActivitiesEnabled {
                let attributes = HoundLiveActivityAttributes(
                    logActionTypeId: logActionType.logActionTypeId,
                    logName: logActionType.convertToReadableName(
                        customActionName: logCustomActionName,
                        includeMatchingEmoji: true
                    )
                )
                let content = HoundLiveActivityAttributes.ContentState(startDate: start)

                do {
                    HoundLogger.general.debug("LiveActivityManager.start: requesting activity")
                    let requestedActivity = try Activity<HoundLiveActivityAttributes>.request(
                        attributes: attributes,
                        contentState: content
                    )
                    activity = requestedActivity
                    liveActivityIdentifier = requestedActivity.id
                    HoundLogger.general.debug("LiveActivityManager.start: started activity")
                }
                catch {
                    HoundLogger.general.error(
                        "LiveActivityManager.start: failed to start activity: \(error.localizedDescription)"
                    )
                    Self.presentStartFailureBanner(reason: .generic)
                }
            }
            else {
                HoundLogger.general.error("LiveActivityManager.start: activities are disabled")
                Self.presentStartFailureBanner(reason: .activitiesDisabled)
            }
        }
        else {
            HoundLogger.general.error("LiveActivityManager.start: ActivityKit unavailable")
            Self.presentStartFailureBanner(reason: .unsupportedOSVersion)
        }
#else
        HoundLogger.general.error("LiveActivityManager.start: ActivityKit framework unavailable")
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
            logAttributeOptionSelections: logAttributeOptionSelections,
            logNote: logNote
        )

        persistCurrentSession()

        LocalConfiguration.localHasUsedLiveActivity = true
        LocalConfiguration.persistLocalHasUsedLiveActivity()

        HoundLogger.general.debug("LiveActivityManager.start: session data stored")
        NotificationCenter.default.post(name: Self.didStartNotification, object: nil)
    }
    
    func update(dogUUIDs: [UUID],
                logCustomActionName: String?,
                logUnitType: LogUnitType?,
                logNumberOfLogUnits: Double?,
                logAttributeOptionSelections: [Int: Int],
                logNote: String?) {
        guard var data = current else {
            HoundLogger.general.error("LiveActivityManager.update: no active session")
            return
        }
        data.dogUUIDs = dogUUIDs
        data.logCustomActionName = logCustomActionName
        data.logUnitType = logUnitType
        data.logNumberOfLogUnits = logNumberOfLogUnits
        data.logAttributeOptionSelections = logAttributeOptionSelections
        data.logNote = logNote
        current = data
        persistCurrentSession()
        HoundLogger.general.debug("LiveActivityManager.update: session data updated")
    }
    
    func cancel() {
        guard current != nil else {
            HoundLogger.general.error("LiveActivityManager.cancel: no active session")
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
        NotificationCenter.default.post(name: Self.didStopNotification, object: nil)
        HoundLogger.general.debug("LiveActivityManager.cancel: activity cancelled")
    }
    
    @discardableResult
    func stop() -> LiveActivityData? {
        guard var data = current else {
            HoundLogger.general.error("LiveActivityManager.stop: no active session")
            return nil
        }
        let identifier = data.activityIdentifier
        data.endDate = Date()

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
        NotificationCenter.default.post(name: Self.didStopNotification, object: nil, userInfo: ["data": data])
        HoundLogger.general.debug("LiveActivityManager.stop: activity stopped")
        return data
    }

    // MARK: - Persistence

    private func restorePersistedSessions() {
        if current == nil,
           let persistedCurrent = decodePersistedData(for: .liveActivityCurrentSession) {
            current = persistedCurrent.convertToLiveActivityData()
        }

        if let persistedLastCompleted = decodePersistedData(for: .liveActivityLastCompletedSession) {
            lastCompleted = persistedLastCompleted.convertToLiveActivityData()
        }
    }

    private func persistCurrentSession() {
        persist(data: current, key: .liveActivityCurrentSession)
    }

    private func persistLastCompletedSession() {
        persist(data: lastCompleted, key: .liveActivityLastCompletedSession)
    }

    private func persist(data: LiveActivityData?, key: Constant.Key) {
        guard let data = data else {
            ConstantLocal.userDefaults.removeObject(forKey: key.rawValue)
            return
        }

        let persistedData = PersistedLiveActivityData(data: data)

        do {
            let encoded = try ConstantLocal.encoder().encode(persistedData)
            ConstantLocal.userDefaults.set(encoded, forKey: key.rawValue)
        }
        catch {
            HoundLogger.general.error(
                "LiveActivityManager.persist: failed to encode \(key.rawValue): \(error.localizedDescription)"
            )
        }
    }

    private func decodePersistedData(for key: Constant.Key) -> PersistedLiveActivityData? {
        guard let storedData = ConstantLocal.userDefaults.data(forKey: key.rawValue) else { return nil }

        do {
            return try ConstantLocal.decoder().decode(PersistedLiveActivityData.self, from: storedData)
        }
        catch {
            HoundLogger.general.error(
                "LiveActivityManager.decodePersistedData: failed to decode \(key.rawValue): \(error.localizedDescription)"
            )
            ConstantLocal.userDefaults.removeObject(forKey: key.rawValue)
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
            HoundLogger.general.warning(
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
            HoundLogger.general.error(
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
