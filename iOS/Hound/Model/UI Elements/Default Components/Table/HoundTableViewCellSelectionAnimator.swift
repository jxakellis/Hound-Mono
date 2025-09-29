//
//  Untitled.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/28/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class HoundTableViewCellSelectionAnimator {
    struct Configuration {
        let overlayInsets: UIEdgeInsets
        let highlightColor: UIColor
        let highlightedAlpha: CGFloat
        let animationDuration: TimeInterval
        let cornerRadius: CGFloat?
        let usesContinuousCorners: Bool

        static var `default`: Configuration {
            Configuration(
                overlayInsets: .zero,
                highlightColor: Appearance.defaultHighlightColor,
                highlightedAlpha: Appearance.defaultHighlightedAlpha,
                animationDuration: Constant.Visual.Animation.selectSingleElement,
                cornerRadius: nil,
                usesContinuousCorners: true
            )
        }

        private enum Appearance {
            static let defaultHighlightColor = UIColor.label
            static let defaultHighlightedAlpha: CGFloat = 0.08
        }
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
        updateHighlight(animated: animated)
    }

    func reset(animated: Bool) {
        isSystemHighlighted = false
        isSystemSelected = false
        updateHighlight(animated: animated)
    }

    private func updateHighlight(animated: Bool) {
        let shouldHighlight = isSystemHighlighted || isSystemSelected
        guard shouldHighlight != isCurrentlyHighlighted else { return }

        isCurrentlyHighlighted = shouldHighlight

        let targetAlpha = shouldHighlight ? configuration.highlightedAlpha : 0.0
        let animations = {
            self.overlayView.alpha = targetAlpha
        }

        guard animated else {
            animations()
            return
        }

        UIView.animate(withDuration: configuration.animationDuration, animations: animations)
    }
}
