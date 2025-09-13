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

@available(iOS 16.1, *)
struct HoundLiveActivityAttributes: ActivityAttributes {
    struct ActivityContentState: Codable, Hashable {
        let startDate: Date
    }

    typealias ContentState = ActivityContentState

    let logActionTypeId: Int
    let logActionTypeName: String
}
#endif

#if canImport(ActivityKit)
import ActivityKit
#endif

enum LiveActivityManager {
    // TODO BUG "Cannot find type 'HoundLiveActivityAttributes' in scope"
    struct LiveActivityData {
        let logActionType: LogActionType
        let startDate: Date
        var endDate: Date?
    }

    static let didStartNotification = Notification.Name("LiveActivityManagerDidStart")
    static let didStopNotification = Notification.Name("LiveActivityManagerDidStop")

    private static var current: LiveActivityData?

    #if canImport(ActivityKit)
    @available(iOS 16.1, *)
    private static var activity: Activity<HoundLiveActivityAttributes>?
    #endif

    static var isActive: Bool { current != nil }

    static var session: LiveActivityData? { current }

    static func start(logActionType: LogActionType) {
        guard current == nil else { return }
        let start = Date()
        current = LiveActivityData(logActionType: logActionType, startDate: start, endDate: nil)

        #if canImport(ActivityKit)
        if #available(iOS 16.1, *) {
            let attributes = HoundLiveActivityAttributes(
                logActionTypeId: logActionType.logActionTypeId,
                logActionTypeName: logActionType.readableValue
            )
            let content = HoundLiveActivityAttributes.ContentState(startDate: start)
            activity = try? Activity<HoundLiveActivityAttributes>.request(attributes: attributes, contentState: content)
        }
        #endif

        NotificationCenter.default.post(name: didStartNotification, object: nil)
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
        NotificationCenter.default.post(name: didStopNotification, object: nil, userInfo: ["data": data])
        return data
    }
}
