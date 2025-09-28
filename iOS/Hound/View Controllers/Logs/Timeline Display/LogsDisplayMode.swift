//
//  LogsDisplayMode.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/27/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

enum LogsDisplayMode: String, CaseIterable {
    case chronological
    case week
    case month
    
    var title: String {
        switch self {
        case .chronological:
            return "Latest"
        case .week:
            return "Week"
        case .month:
            return "Month"
        }
    }
    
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
