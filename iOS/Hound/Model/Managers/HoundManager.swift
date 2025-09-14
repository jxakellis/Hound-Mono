//
//  HoundManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/13/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

final class HoundManager {
    static let shared = HoundManager()

    private init() {}

    // MARK: - Functions

    func initialize() {
        InAppPurchaseManager.shared.initialize()
        _ = NetworkManager.shared
        _ = TimeZoneManager.shared
        NotificationActionManager.shared.configure()
    }
}
