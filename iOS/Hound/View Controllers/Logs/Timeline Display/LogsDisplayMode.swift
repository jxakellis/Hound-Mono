//
//  LogsDisplayMode.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/27/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

// TODO if a user swipes left/right on the week/month display component, go to the previous/next week/month
// TODO if the user clicks on the title for the week/month display, toggle between week/month
// TODO if the user swipes left/right on logsvc, it should go to the next/previous day (if in week/month mode)

/// Modes available for presenting logs to the user.
enum LogsDisplayMode: String, CaseIterable {
    case chronological
    case week
    case month
    
    /// Human readable title for the mode.
    var title: String {
        switch self {
        case .chronological:
            return "Chronological"
        case .week:
            return "Week"
        case .month:
            return "Month"
        }
    }
    
    /// SFSymbol name representing the mode.
    var systemImageName: String {
        switch self {
        case .chronological:
            return "list.bullet.rectangle"
        case .week:
            return "calendar"
        case .month:
            return "calendar.badge.clock"
        }
    }
    
    /// Returns the next mode in the user-facing cycle order.
    func nextMode() -> LogsDisplayMode {
        switch self {
        case .chronological:
            return .week
        case .week:
            return .month
        case .month:
            return .chronological
        }
    }
}
