//
//  HoundLiveActivityAttributes.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/13/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

#if canImport(ActivityKit) && !canImport(UIKit)
import ActivityKit
import Foundation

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
