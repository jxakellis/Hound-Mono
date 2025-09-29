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
        let cornerRadius: CGFloat?
        let usesContinuousCorners: Bool
        let selectionHighlightBehavior: SelectionHighlightBehavior

        static var `default`: Configuration {
            Configuration(
                overlayInsets: .zero,
                highlightColor: UIColor.label,
                highlightedAlpha: 0.08,
                animationDuration: Constant.Visual.Animation.selectSingleElement,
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
    private let overlayView: UIView = {
        let view = UIView()
        view.isUserInteractionEnabled = false
        return view
    }()
    private let configuration: Configuration

    private var isCurrentlyHighlighted = false
    private var isSystemHighlighted = false
    private var isSystemSelected = false
    private var isCustomHighlighted = false

    init(displayView: UIView, configuration: Configuration) {
        self.displayView = displayView
        self.configuration = configuration

        overlayView.alpha = 0.0
        overlayView.backgroundColor = configuration.highlightColor
        overlayView.translatesAutoresizingMaskIntoConstraints = false

        if configuration.usesContinuousCorners {
            overlayView.layer.cornerCurve = .continuous
        }

        displayView.insertSubview(overlayView, at: 0)
        overlayView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(configuration.overlayInsets)
        }

        updateCornerRadius()
    }

    func tearDown() {
        overlayView.removeFromSuperview()
    }

    func updateLayout() {
        updateCornerRadius()
    }

    private func updateCornerRadius() {
        guard let displayView else { return }

        let targetCornerRadius = configuration.cornerRadius ?? displayView.layer.cornerRadius
        overlayView.layer.cornerRadius = targetCornerRadius
        overlayView.layer.masksToBounds = true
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
        updateHighlight(animated: animated)
    }

    func setCustomHighlighted(_ highlighted: Bool, animated: Bool) {
        guard highlighted != isCustomHighlighted else { return }

        isCustomHighlighted = highlighted
        updateHighlight(animated: animated)
    }

    private func updateHighlight(animated: Bool) {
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

        let animations = { [overlayView] in
            overlayView.alpha = targetAlpha
        }

        overlayView.layer.removeAllAnimations()

        guard animated else {
            animations()
            return
        }

        UIView.animate(
            withDuration: configuration.animationDuration,
            delay: 0.0,
            options: [.beginFromCurrentState, .allowUserInteraction],
            animations: animations,
            completion: nil
        )
    }
}
