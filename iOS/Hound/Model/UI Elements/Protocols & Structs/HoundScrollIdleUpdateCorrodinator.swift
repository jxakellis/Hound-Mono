//
//  HoundScrollIdleUpdateCorrodinator.swift
//  Hound
//
//  Created by Jonathan Xakellis on 10/5/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

/// Coordinates updates that should be deferred until a scroll view settles.
/// When multiple requests arrive while scrolling, the coordinator merges them and
/// ensures the eventual execution respects the strongest animation requirement.
struct HoundScrollIdleUpdateCoordinator {
    // MARK: - Nested Types

    struct PendingUpdate {
        let shouldAnimate: Bool
    }

    enum Resolution {
        case execute(shouldAnimate: Bool)
        case deferExecution
    }

    // MARK: - Properties

    private var pendingUpdate: PendingUpdate?

    var hasPendingUpdate: Bool {
        pendingUpdate != nil
    }

    // MARK: - API

    mutating func resolveUpdateRequest(shouldAnimate: Bool, shouldDefer: Bool) -> Resolution {
        if shouldDefer {
            registerPendingUpdate(shouldAnimate: shouldAnimate)
            return .deferExecution
        }

        let combinedAnimation = mergedPendingAnimation(with: shouldAnimate)
        return .execute(shouldAnimate: combinedAnimation)
    }

    mutating func consumePendingUpdate() -> PendingUpdate? {
        defer { pendingUpdate = nil }
        return pendingUpdate
    }

    // MARK: - Helpers

    private mutating func registerPendingUpdate(shouldAnimate: Bool) {
        if let existing = pendingUpdate {
            let merged = existing.shouldAnimate || shouldAnimate
            pendingUpdate = PendingUpdate(shouldAnimate: merged)
        }
        else {
            pendingUpdate = PendingUpdate(shouldAnimate: shouldAnimate)
        }
    }

    private mutating func mergedPendingAnimation(with immediateAnimation: Bool) -> Bool {
        let pendingAnimation = pendingUpdate?.shouldAnimate ?? false
        pendingUpdate = nil
        return pendingAnimation || immediateAnimation
    }
}
