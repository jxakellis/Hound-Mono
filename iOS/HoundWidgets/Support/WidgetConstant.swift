//
//  WidgetConstant.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
import HoundConstants

extension Constant {
    enum Widget {
        static let appGroupIdentifier = "group.com.example.Pupotty"
        static let maximumDisplayedAlarmCount = 2
        /// Persist enough upcoming alarms so the widget can continue rotating entries after several reminders fire.
        static let maximumPersistedAlarmCount = 16

        enum Kind {
            static let alarmsUpNext = "com.hound.widgets.alarmsUpNext"
        }

        enum Storage {
            static let alarmsUpNextSnapshotKey = "widget.alarmsUpNext.snapshot"
        }

        enum Timeline {
            static let minimumReloadInterval: TimeInterval = 60.0
            static let defaultReloadInterval: TimeInterval = 900.0
            static let noReminderReloadInterval: TimeInterval = 3600.0
            static let maximumReloadInterval: TimeInterval = 7200.0
            static let reloadGracePeriod: TimeInterval = 15.0
            static let staleSnapshotInterval: TimeInterval = 21600.0
        }
    }
}
