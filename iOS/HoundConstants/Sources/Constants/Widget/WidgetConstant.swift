//
//  WidgetConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/30/25.
//

import Foundation

extension Constant {
    public enum Widget {
        public static let appGroupIdentifier = "group.com.example.Pupotty"
        public static let maximumDisplayedAlarmCount = 2
        /// Persist enough upcoming alarms so the widget can continue rotating entries after several reminders fire.
        public static let maximumPersistedAlarmCount = 16
        
        public enum Kind {
            public static let alarmsUpNext = "com.hound.widgets.alarmsUpNext"
        }
        
        public enum Storage {
            public static let alarmsUpNextSnapshotKey = "widget.alarmsUpNext.snapshot"
        }
        
        public enum Timeline {
            public static let minimumReloadInterval: TimeInterval = 60.0
            public static let defaultReloadInterval: TimeInterval = 900.0
            public static let noReminderReloadInterval: TimeInterval = 3600.0
            public static let maximumReloadInterval: TimeInterval = 7200.0
            public static let reloadGracePeriod: TimeInterval = 15.0
            public static let staleSnapshotInterval: TimeInterval = 21600.0
            public static let entryRefreshCadence: TimeInterval = 60.0
            public static let maximumTimelineEntryCount = 120
        }
    }
}
