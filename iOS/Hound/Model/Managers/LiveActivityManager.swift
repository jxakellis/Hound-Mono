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
    
    func initialize() {}
    
    static let shared = LiveActivityManager()
    
    private init() {}
    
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
        defer { lastCompleted = nil }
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
                    activity = try Activity<HoundLiveActivityAttributes>.request(
                        attributes: attributes,
                        contentState: content
                    )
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
        HoundLogger.general.debug("LiveActivityManager.update: session data updated")
    }
    
    func cancel() {
        guard current != nil else {
            HoundLogger.general.error("LiveActivityManager.cancel: no active session")
            return
        }
        
#if canImport(ActivityKit)
        if #available(iOS 16.2, *),
           let endingActivity = activity as? Activity<HoundLiveActivityAttributes> {
            // Casting avoids a hard ActivityKit dependency on older iOS versions
            Task {
                await endingActivity.end(dismissalPolicy: .immediate)
            }
            activity = nil
        }
#endif
        
        current = nil
        lastCompleted = nil
        NotificationCenter.default.post(name: Self.didStopNotification, object: nil)
        HoundLogger.general.debug("LiveActivityManager.cancel: activity cancelled")
    }
    
    @discardableResult
    func stop() -> LiveActivityData? {
        guard var data = current else {
            HoundLogger.general.error("LiveActivityManager.stop: no active session")
            return nil
        }
        data.endDate = Date()
        
#if canImport(ActivityKit)
        if #available(iOS 16.2, *),
           let endingActivity = activity as? Activity<HoundLiveActivityAttributes> {
            // Casting avoids a hard ActivityKit dependency on older iOS versions
            Task {
                await endingActivity.end(dismissalPolicy: .immediate)
            }
            activity = nil
        }
#endif
        
        current = nil
        lastCompleted = data
        NotificationCenter.default.post(name: Self.didStopNotification, object: nil, userInfo: ["data": data])
        HoundLogger.general.debug("LiveActivityManager.stop: activity stopped")
        return data
    }
}
