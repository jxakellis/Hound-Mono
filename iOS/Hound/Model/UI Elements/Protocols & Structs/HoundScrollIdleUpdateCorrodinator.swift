//
//  HoundScrollIdleUpdateCorrodinator.swift
//  Hound
//
//  Created by Jonathan Xakellis on 10/5/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

/// Coordinates updates that should be deferred until a scroll view settles.
/// Requests can be coalesced while scrolling, and once the scroll view becomes
/// idle the coordinator executes the accumulated work using the strongest
/// animation requirement that was requested.
final class HoundScrollIdleUpdateCoordinator {
    // MARK: - Nested Types

    private struct PendingUpdate {
        let shouldAnimate: Bool
    }

    private final class IdleObserver {
        private var displayLink: CADisplayLink?
        private let isStillScrolling: () -> Bool
        private let onIdle: () -> Void

        init(isStillScrolling: @escaping () -> Bool, onIdle: @escaping () -> Void) {
            self.isStillScrolling = isStillScrolling
            self.onIdle = onIdle
            let displayLink = CADisplayLink(target: self, selector: #selector(handleTick))
            displayLink.add(to: .main, forMode: .common)
            self.displayLink = displayLink
        }

        deinit {
            invalidate()
        }

        @objc
        private func handleTick() {
            guard isStillScrolling() == false else { return }
            invalidate()
            onIdle()
        }

        func invalidate() {
            displayLink?.invalidate()
            displayLink = nil
        }
    }

    // MARK: - Properties

    private let executor: (Bool) -> Void
    private var pendingUpdate: PendingUpdate?
    private var idleObserver: IdleObserver?

    var hasPendingUpdate: Bool {
        pendingUpdate != nil
    }

    // MARK: - Lifecycle

    init(executor: @escaping (Bool) -> Void) {
        self.executor = executor
    }

    deinit {
        idleObserver?.invalidate()
    }

    // MARK: - API

    /// Registers an update request.
    /// - Parameters:
    ///   - shouldAnimate: Indicates whether the caller prefers the update to animate.
    ///   - shouldDefer: When true the update is stored until the scroll view becomes idle or a manual flush occurs.
    ///   - allowIdleResolution: When true the coordinator uses a display link to automatically execute once the scroll view
    ///     reports it is no longer scrolling.
    ///   - isStillScrolling: Closure used to determine whether the scroll view remains active.
    func requestUpdate(
        shouldAnimate: Bool,
        shouldDefer: Bool,
        allowIdleResolution: Bool,
        isStillScrolling: @escaping () -> Bool
    ) {
        if shouldDefer {
            registerPendingUpdate(shouldAnimate: shouldAnimate)
            if allowIdleResolution {
                startIdleObserverIfNeeded(isStillScrolling: isStillScrolling)
            }
            else {
                idleObserver?.invalidate()
                idleObserver = nil
            }
            return
        }

        idleObserver?.invalidate()
        idleObserver = nil

        let combinedAnimation = mergedPendingAnimation(with: shouldAnimate)
        executor(combinedAnimation)
    }

    /// Executes any pending update immediately if one exists.
    func executePendingUpdateIfNeeded() {
        idleObserver?.invalidate()
        idleObserver = nil

        guard let pending = consumePendingUpdate() else { return }
        executor(pending.shouldAnimate)
    }

    // MARK: - Helpers

    private func startIdleObserverIfNeeded(isStillScrolling: @escaping () -> Bool) {
        if idleObserver != nil { return }

        idleObserver = IdleObserver(
            isStillScrolling: isStillScrolling,
            onIdle: { [weak self] in
                self?.executePendingUpdateIfNeeded()
            }
        )
    }

    private func registerPendingUpdate(shouldAnimate: Bool) {
        if let existing = pendingUpdate {
            let merged = existing.shouldAnimate || shouldAnimate
            pendingUpdate = PendingUpdate(shouldAnimate: merged)
        }
        else {
            pendingUpdate = PendingUpdate(shouldAnimate: shouldAnimate)
        }
    }

    private func mergedPendingAnimation(with immediateAnimation: Bool) -> Bool {
        let pendingAnimation = pendingUpdate?.shouldAnimate ?? false
        pendingUpdate = nil
        return pendingAnimation || immediateAnimation
    }

    private func consumePendingUpdate() -> PendingUpdate? {
        defer { pendingUpdate = nil }
        return pendingUpdate
    }
}
