//
//  HapticsManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/22/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class HapticsManager: HoundManagerProtocol {

    // MARK: - HoundManagerProtocol

    func initialize() {
        guard didInitialize == false else {
            HoundLogger.Features.deviceFeedback.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true
    }

    static let shared = HapticsManager()

    private var didInitialize = false

    private init() {}

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        shared.impact(style)
    }

    static func selectionChanged() {
        shared.selectionChanged()
    }

    static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        shared.notification(type)
    }

    private func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard UserConfiguration.isHapticsEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }

    private func selectionChanged() {
        guard UserConfiguration.isHapticsEnabled else { return }
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
    }

    private func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard UserConfiguration.isHapticsEnabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(type)
    }
}
