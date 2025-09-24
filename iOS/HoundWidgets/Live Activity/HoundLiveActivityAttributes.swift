//
//  HoundLiveActivityAttributes.swift
//  HoundWidgets
//
//  Created by Jonathan Xakellis on 9/133/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

#if canImport(ActivityKit)
import ActivityKit
import Foundation

@available(iOS 16.2, *)
public struct HoundLiveActivityAttributes: ActivityAttributes {
    public struct ActivityContentState: Codable, Hashable {
        public let logActionTypeId: Int
        public let logName: String
        public let startDate: Date

        public init(logActionTypeId: Int, logName: String, startDate: Date) {
            self.logActionTypeId = logActionTypeId
            self.logName = logName
            self.startDate = startDate
        }
    }

    public typealias ContentState = ActivityContentState

    public let logActionTypeId: Int
    public let logName: String

    public init(logActionTypeId: Int, logName: String) {
        self.logActionTypeId = logActionTypeId
        self.logName = logName
    }
}
#endif
