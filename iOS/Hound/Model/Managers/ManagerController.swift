//
//  ManagerController.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/13/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

/// Protocol that all managers should conform to for standardized initialization.
protocol HoundManager {
    /// Perform any setup required before the manager is used.
    func initialize()
}

final class ManagerController {
    static let shared = ManagerController()

    private init() {
        managers = [
            InAppPurchaseManager.shared,
            NetworkManager.shared,
            TimeZoneManager.shared,
            NotificationActionManager.shared
        ]
    }

    private let managers: [HoundManager]

    // MARK: - Functions

    /// Calls initialize on all registered managers to ensure consistent startup behavior.
    func initialize() {
        managers.forEach { $0.initialize() }
    }
}
