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

@available(iOS 16.1, *)
public struct HoundLiveActivityAttributes: ActivityAttributes {
    public struct ActivityContentState: Codable, Hashable {
        public let startDate: Date

        public init(startDate: Date) {
            self.startDate = startDate
        }
    }

    public typealias ContentState = ActivityContentState

    public let logActionTypeId: Int
    public let logActionTypeName: String

    public init(logActionTypeId: Int, logActionTypeName: String) {
        self.logActionTypeId = logActionTypeId
        self.logActionTypeName = logActionTypeName
    }
}
#endif
