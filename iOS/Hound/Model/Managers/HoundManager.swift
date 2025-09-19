//
//  HoundManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/13/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

/// Protocol that all managers should conform to for standardized initialization.
protocol HoundManagerProtocol {
    /// Perform any setup required before the manager is used.
    func initialize()
}

final class HoundManager {
    static let shared = HoundManager()
    
    private init() {
        managers = [
            InAppPurchaseManager.shared,
            ConnectivityManager.shared,
            ConnectivityQueueManager.shared,
            AppStateQueueManager.shared,
            RateLimitQueueManager.shared,
            OfflineModeManager.shared,
            TimeZoneManager.shared,
            NotificationActionManager.shared,
            PresentationManager.shared,
            LiveActivityManager.shared,
            DogIconManager.shared,
            NotificationPermissionsManager.shared,
            ReminderAlarmManager.shared,
            ReminderTimingManager.shared,
            AudioManager.shared,
            AppRefreshManager.shared,
            ExportActivityViewManager.shared,
            HapticsManager.shared,
            ShowBonusInformationManager.shared,
            HintBubbleManager.shared
        ]
    }
    
    private let managers: [HoundManagerProtocol]
    
    // MARK: - Functions
    
    /// Calls initialize on all registered managers to ensure consistent startup behavior.
    func initialize() {
        managers.forEach { $0.initialize() }
    }
}
