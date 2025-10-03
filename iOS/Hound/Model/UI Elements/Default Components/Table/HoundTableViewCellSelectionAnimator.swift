//
//  HoundTableViewCellSelectionAnimator.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/28/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class HoundTableViewCellSelectionAnimator {
    enum SelectionHighlightBehavior {
        case ignoresSystemSelection
        case followsSystemSelection
    }

    struct Configuration {
        let overlayInsets: UIEdgeInsets
        let highlightColor: UIColor
        let highlightedAlpha: CGFloat
        let animationDuration: TimeInterval
        let minimumHighlightedDuration: TimeInterval
        let cornerRadius: CGFloat?
        let usesContinuousCorners: Bool
        let selectionHighlightBehavior: SelectionHighlightBehavior

        static var `default`: Configuration {
            Configuration(
                overlayInsets: .zero,
                highlightColor: UIColor.label,
                highlightedAlpha: 0.08,
                animationDuration: 0.225,
                minimumHighlightedDuration: Constant.Visual.Animation.selectSingleElement,
                cornerRadius: nil,
                usesContinuousCorners: true,
                selectionHighlightBehavior: .ignoresSystemSelection
            )
        }
    }

    private enum AnimationConstant {
        static let minimumAlphaDifference: CGFloat = 0.001
    }

    private weak var displayView: UIView?
    private let overlayView: HoundView = {
        let view = HoundView()
        view.isUserInteractionEnabled = false
        return view
    }()
    private let configuration: Configuration

    private var isCurrentlyHighlighted = false
    private var isSystemHighlighted = false
    private var isSystemSelected = false
    private var isCustomHighlighted = false
    private var highlightAnimator: UIViewPropertyAnimator?
    private var currentAnimationTargetAlpha: CGFloat?
    private var highlightBeganAt: Date?

    init(displayView: UIView, configuration: Configuration) {
        self.displayView = displayView
        self.configuration = configuration

        overlayView.alpha = 0.0
        overlayView.backgroundColor = configuration.highlightColor
        overlayView.translatesAutoresizingMaskIntoConstraints = false

        displayView.insertSubview(overlayView, at: 0)
        overlayView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(configuration.overlayInsets)
        }

        updateCornerRadius()
    }

    func tearDown() {
        if let animator = highlightAnimator {
            animator.stopAnimation(true)
            animator.finishAnimation(at: .current)
        }
        highlightAnimator = nil
        currentAnimationTargetAlpha = nil
        highlightBeganAt = nil
        overlayView.removeFromSuperview()
    }

    func updateLayout() {
        updateCornerRadius()
    }

    private func updateCornerRadius() {
        guard let displayView else { return }

        let targetCornerRadius = configuration.cornerRadius ?? displayView.layer.cornerRadius
        overlayView.staticCornerRadius = targetCornerRadius
        overlayView.roundedCorners = targetCornerRadius > 0 ? .all : .noCorners
        overlayView.layer.cornerCurve = configuration.usesContinuousCorners ? .continuous : .circular
    }

    func setHighlighted(_ highlighted: Bool, animated: Bool) {
        isSystemHighlighted = highlighted
        updateHighlight(animated: animated)
    }

    func setSelected(_ selected: Bool, animated: Bool) {
        isSystemSelected = selected
        if configuration.selectionHighlightBehavior == .followsSystemSelection || selected == false {
            updateHighlight(animated: animated)
        }
    }

    func reset(animated: Bool) {
        isSystemHighlighted = false
        isSystemSelected = false
        isCustomHighlighted = false
        updateHighlight(animated: animated, forceImmediateUpdate: true)
    }

    func setCustomHighlighted(_ highlighted: Bool, animated: Bool) {
        guard highlighted != isCustomHighlighted else { return }

        isCustomHighlighted = highlighted
        updateHighlight(animated: animated, forceImmediateUpdate: animated == false)
    }

    private func updateHighlight(animated: Bool, forceImmediateUpdate: Bool = false) {
        let shouldHighlight: Bool
        switch configuration.selectionHighlightBehavior {
        case .ignoresSystemSelection:
            shouldHighlight = isSystemHighlighted || isCustomHighlighted
        case .followsSystemSelection:
            shouldHighlight = isSystemHighlighted || isSystemSelected || isCustomHighlighted
        }

        let targetAlpha = shouldHighlight ? configuration.highlightedAlpha : 0.0
        let alphaDifference = abs(overlayView.alpha - targetAlpha)

        guard shouldHighlight != isCurrentlyHighlighted || alphaDifference > AnimationConstant.minimumAlphaDifference else {
            return
        }

        isCurrentlyHighlighted = shouldHighlight

        if shouldHighlight {
            highlightBeganAt = Date()
        }

        animateOverlayAlpha(
            to: targetAlpha,
            animated: animated,
            enforceMinimumVisibleDuration: shouldHighlight == false,
            forceImmediateUpdate: forceImmediateUpdate
        )
    }

    private func animateOverlayAlpha(
        to targetAlpha: CGFloat,
        animated: Bool,
        enforceMinimumVisibleDuration: Bool,
        forceImmediateUpdate: Bool
    ) {
        let shouldAnimate = animated || (enforceMinimumVisibleDuration && forceImmediateUpdate == false)

        if shouldAnimate == false,
           forceImmediateUpdate == false,
           let existingTargetAlpha = currentAnimationTargetAlpha,
           abs(existingTargetAlpha - targetAlpha) <= AnimationConstant.minimumAlphaDifference,
           highlightAnimator != nil {
            return
        }

        if let animator = highlightAnimator {
            animator.stopAnimation(true)
            animator.finishAnimation(at: .current)
        }
        highlightAnimator = nil
        currentAnimationTargetAlpha = nil

        guard shouldAnimate else {
            overlayView.alpha = targetAlpha
            if targetAlpha == 0.0 {
                highlightBeganAt = nil
            }
            return
        }

        let delay = enforceMinimumVisibleDuration ? highlightFadeOutDelay() : 0.0

        let animator = UIViewPropertyAnimator(duration: configuration.animationDuration,
                                              curve: .easeInOut) { [weak self] in
            guard let self else { return }
            self.overlayView.alpha = targetAlpha
        }
        animator.addCompletion { [weak self] _ in
            guard let self else { return }
            if targetAlpha == 0.0 {
                self.highlightBeganAt = nil
            }
            self.highlightAnimator = nil
            self.currentAnimationTargetAlpha = nil
        }

        highlightAnimator = animator
        currentAnimationTargetAlpha = targetAlpha

        if delay > 0.0 {
            animator.startAnimation(afterDelay: delay)
        }
        else {
            animator.startAnimation()
        }
    }

    private func highlightFadeOutDelay() -> TimeInterval {
        guard let highlightBeganAt else { return 0.0 }

        let elapsed = Date().timeIntervalSince(highlightBeganAt)
        let minimumDuration = configuration.minimumHighlightedDuration

        return max(0.0, minimumDuration - elapsed)
    }
}
