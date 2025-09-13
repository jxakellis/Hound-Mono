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

enum LiveActivityManager {
    struct LiveActivityData {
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

    static let didStartNotification = Notification.Name("LiveActivityManagerDidStart")
    static let didStopNotification = Notification.Name("LiveActivityManagerDidStop")

    private static var current: LiveActivityData?
    private static var lastCompleted: LiveActivityData?

    #if canImport(ActivityKit)
    @available(iOS 16.1, *)
    private static var activity: Activity<HoundLiveActivityAttributes>?
    #endif

    static var isActive: Bool { current != nil }

    static var session: LiveActivityData? { current }

    static func consumeLastCompletedSession() -> LiveActivityData? {
        defer { lastCompleted = nil }
        return lastCompleted
    }

    static func start(logActionType: LogActionType,
                      dogUUIDs: [UUID],
                      logCustomActionName: String?,
                      logUnitType: LogUnitType?,
                      logNumberOfLogUnits: Double?,
                      logAttributeOptionSelections: [Int: Int],
                      logNote: String?) {
        guard current == nil else { return }
        let start = Date()
        current = LiveActivityData(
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

        #if canImport(ActivityKit)
        if #available(iOS 16.1, *) {
            guard ActivityAuthorizationInfo().areActivitiesEnabled else {
                HoundLogger.general.error("LiveActivityManager.start: activities are disabled")
                return
            }

            let attributes = HoundLiveActivityAttributes(
                logActionTypeId: logActionType.logActionTypeId,
                logActionTypeName: logActionType.readableValue
            )
            let content = HoundLiveActivityAttributes.ContentState(startDate: start)

            do {
                activity = try Activity<HoundLiveActivityAttributes>.request(
                    attributes: attributes,
                    contentState: content
                )
            }
            catch {
                HoundLogger.general.error("LiveActivityManager.start: failed to start activity: \(error.localizedDescription)")
            }
        }
        #endif

        NotificationCenter.default.post(name: didStartNotification, object: nil)
    }

    static func update(dogUUIDs: [UUID],
                       logCustomActionName: String?,
                       logUnitType: LogUnitType?,
                       logNumberOfLogUnits: Double?,
                       logAttributeOptionSelections: [Int: Int],
                       logNote: String?) {
        guard var data = current else { return }
        data.dogUUIDs = dogUUIDs
        data.logCustomActionName = logCustomActionName
        data.logUnitType = logUnitType
        data.logNumberOfLogUnits = logNumberOfLogUnits
        data.logAttributeOptionSelections = logAttributeOptionSelections
        data.logNote = logNote
        current = data
    }

    @discardableResult
    static func stop() -> LiveActivityData? {
        guard var data = current else { return nil }
        data.endDate = Date()

        #if canImport(ActivityKit)
        if #available(iOS 16.1, *) {
            let endingActivity = activity
            Task {
                await endingActivity?.end(dismissalPolicy: .immediate)
            }
            activity = nil
        }
        #endif

        current = nil
        lastCompleted = data
        NotificationCenter.default.post(name: didStopNotification, object: nil, userInfo: ["data": data])
        return data
    }
}
