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
    
    enum InitializationCategory {
        /// Managers that must be prepared as soon as the app launches.
        case appLaunch
        /// Managers that depend on the main tab bar being visible.
        case mainTabBarAppeared
    }
    
    private typealias ManagerBuilder = () -> HoundManagerProtocol
    
    private let managersByCategory: [InitializationCategory: [ManagerBuilder]]
    private var initializedCategories: Set<InitializationCategory> = []
    
    private init() {
        managersByCategory = [
            .appLaunch: [
                { AppRefreshManager.shared },
                { AppStateQueueManager.shared },
                { AudioManager.shared },
                { ConnectivityManager.shared },
                { ConnectivityQueueManager.shared },
                { DogIconManager.shared },
                { ExportActivityViewManager.shared },
                { HapticsManager.shared },
                { HintBubbleManager.shared },
                { LiveActivityManager.shared },
                { NotificationActionManager.shared },
                { NotificationPermissionsManager.shared },
                { OfflineModeManager.shared },
                { RateLimitQueueManager.shared },
                { ReminderAlarmManager.shared }
                
            ],
            .mainTabBarAppeared: [
                { InAppPurchaseManager.shared },
                { NotificationTokenManager.shared },
                { ReminderTimingManager.shared },
                { ShowBonusInformationManager.shared },
                { TimeZoneManager.shared }
            ]
        ]
    }
    
    
    // MARK: - Functions
    
    /// Calls initialize on all managers associated with a specific category. Each category is executed at most once.
    func initialize(for category: InitializationCategory) {
        guard initializedCategories.contains(category) == false else {
            return
        }
        
        initializedCategories.insert(category)
        
        HoundLogger.general.debug(
            "\(String(describing: type(of: self))).initialize(for:): Initializing all managers for \(category)"
        )
        
        let managers = managersByCategory[category] ?? []
        managers.forEach { $0().initialize() }
    }
}
