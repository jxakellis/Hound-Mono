//
//  TouchIndicatorWindow.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/24/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

private enum LocalConstant {
    static let indicatorDiameter: CGFloat = 56
    static let indicatorBorderWidth: CGFloat = 1.75
    static let indicatorInitialScale: CGFloat = 0.88
    static let indicatorFinalScale: CGFloat = 1.18
    static let indicatorFadeDuration: TimeInterval = 0.55
    static let indicatorFillColor = UIColor.systemBlue.withAlphaComponent(0.16)
    static let indicatorBorderColor = UIColor.systemBlue.withAlphaComponent(0.72)
    static let indicatorShadowOpacity: Float = 0.18
    static let indicatorShadowRadius: CGFloat = 14
    static let indicatorShadowOffset = CGSize(width: 0, height: 6)
    static let indicatorShadowColorAlpha: CGFloat = 0.45
    static let indicatorAnimationDampingRatio: CGFloat = 0.82
    static let ringInitialAlpha: CGFloat = 1
    static let ringFinalAlpha: CGFloat = 0
}

final class TouchIndicatorWindow: UIWindow {
    // MARK: - Constant

    struct Configuration {
        var indicatorDiameter: CGFloat
        var indicatorBorderWidth: CGFloat
        var indicatorInitialScale: CGFloat
        var indicatorFinalScale: CGFloat
        var indicatorFadeDuration: TimeInterval
        var indicatorFillColor: UIColor
        var indicatorBorderColor: UIColor
    }

    static var configuration = Configuration(
        indicatorDiameter: LocalConstant.indicatorDiameter,
        indicatorBorderWidth: LocalConstant.indicatorBorderWidth,
        indicatorInitialScale: LocalConstant.indicatorInitialScale,
        indicatorFinalScale: LocalConstant.indicatorFinalScale,
        indicatorFadeDuration: LocalConstant.indicatorFadeDuration,
        indicatorFillColor: LocalConstant.indicatorFillColor,
        indicatorBorderColor: LocalConstant.indicatorBorderColor
    )

    // MARK: - Properties

    private let indicatorContainerView = TouchIndicatorContainerView()
    private var hasAttachedContainer = false

    // MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)
        attachIndicatorContainerIfNeeded()
    }

    override init(windowScene: UIWindowScene) {
        super.init(windowScene: windowScene)
        attachIndicatorContainerIfNeeded()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        attachIndicatorContainerIfNeeded()
    }

    // MARK: - Event Handling

    override func sendEvent(_ event: UIEvent) {
        super.sendEvent(event)
        guard let touches = event.allTouches else { return }

        for touch in touches where touch.type == .direct {
            switch touch.phase {
            case .began, .moved:
                let location = touch.location(in: indicatorContainerView)
                displayIndicator(at: location)
            default:
                continue
            }
        }
    }

    // MARK: - Private

    private func attachIndicatorContainerIfNeeded() {
        guard hasAttachedContainer == false else { return }
        hasAttachedContainer = true

        indicatorContainerView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(indicatorContainerView)
        NSLayoutConstraint.activate([
            indicatorContainerView.leadingAnchor.constraint(equalTo: leadingAnchor),
            indicatorContainerView.trailingAnchor.constraint(equalTo: trailingAnchor),
            indicatorContainerView.topAnchor.constraint(equalTo: topAnchor),
            indicatorContainerView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    private func displayIndicator(at point: CGPoint) {
        guard point.x.isFinite, point.y.isFinite else { return }

        bringIndicatorContainerToFrontIfNeeded()

        let indicator = TouchIndicatorView(configuration: TouchIndicatorWindow.configuration)
        indicator.center = point
        indicatorContainerView.addSubview(indicator)
        indicator.animate(
            duration: TouchIndicatorWindow.configuration.indicatorFadeDuration,
            finalScale: TouchIndicatorWindow.configuration.indicatorFinalScale
        )
    }

    private func bringIndicatorContainerToFrontIfNeeded() {
        guard indicatorContainerView.superview === self else { return }
        bringSubviewToFront(indicatorContainerView)
    }

    override func didAddSubview(_ subview: UIView) {
        super.didAddSubview(subview)
        guard subview !== indicatorContainerView else { return }
        bringIndicatorContainerToFrontIfNeeded()
    }
}

// MARK: - TouchIndicatorContainerView

private final class TouchIndicatorContainerView: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = UIColor.clear
        isOpaque = false
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        isUserInteractionEnabled = false
        backgroundColor = UIColor.clear
        isOpaque = false
    }

    override func point(inside _: CGPoint, with _: UIEvent?) -> Bool {
        return false
    }
}

// MARK: - TouchIndicatorView

private final class TouchIndicatorView: UIView {
    private let ringView = UIView()

    private var animator: UIViewPropertyAnimator?

    init(configuration: TouchIndicatorWindow.Configuration) {
        let size = CGSize(width: configuration.indicatorDiameter, height: configuration.indicatorDiameter)
        super.init(frame: CGRect(origin: .zero, size: size))
        isUserInteractionEnabled = false
        backgroundColor = UIColor.clear
        layer.cornerRadius = configuration.indicatorDiameter / 2
        layer.borderWidth = 0
        layer.borderColor = UIColor.clear.cgColor
        layer.shadowColor = configuration.indicatorBorderColor.withAlphaComponent(LocalConstant.indicatorShadowColorAlpha).cgColor
        layer.shadowOpacity = LocalConstant.indicatorShadowOpacity
        layer.shadowRadius = LocalConstant.indicatorShadowRadius
        layer.shadowOffset = LocalConstant.indicatorShadowOffset
        clipsToBounds = false

        setupRingView(configuration: configuration)

        alpha = 0
        transform = CGAffineTransform(scaleX: configuration.indicatorInitialScale,
                                      y: configuration.indicatorInitialScale)
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    func animate(duration: TimeInterval, finalScale: CGFloat) {
        animator?.stopAnimation(true)

        alpha = 1
        layer.shadowOpacity = LocalConstant.indicatorShadowOpacity
        ringView.alpha = LocalConstant.ringInitialAlpha
        ringView.transform = .identity

        let animator = UIViewPropertyAnimator(duration: duration,
                                              dampingRatio: LocalConstant.indicatorAnimationDampingRatio) {
            self.alpha = 0
            self.transform = CGAffineTransform(scaleX: finalScale, y: finalScale)
            self.layer.shadowOpacity = 0
            self.ringView.alpha = LocalConstant.ringFinalAlpha
        }
        animator.addCompletion { [weak self] _ in
            self?.animator = nil
            self?.removeFromSuperview()
        }
        animator.startAnimation()
        self.animator = animator
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.width / 2
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: bounds.width / 2).cgPath
        ringView.layer.cornerRadius = ringView.bounds.width / 2
    }

    private func setupRingView(configuration: TouchIndicatorWindow.Configuration) {
        ringView.translatesAutoresizingMaskIntoConstraints = false
        ringView.backgroundColor = configuration.indicatorFillColor
        ringView.layer.cornerRadius = configuration.indicatorDiameter / 2
        ringView.layer.borderWidth = configuration.indicatorBorderWidth
        ringView.layer.borderColor = configuration.indicatorBorderColor.cgColor
        ringView.clipsToBounds = true

        addSubview(ringView)
        NSLayoutConstraint.activate([
            ringView.leadingAnchor.constraint(equalTo: leadingAnchor),
            ringView.trailingAnchor.constraint(equalTo: trailingAnchor),
            ringView.topAnchor.constraint(equalTo: topAnchor),
            ringView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }
}
