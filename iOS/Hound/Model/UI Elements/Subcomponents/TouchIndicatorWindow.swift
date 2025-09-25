//
//  TouchIndicatorWindow.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/24/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

#if DEBUG
import UIKit

private enum LocalConstant {
    static let indicatorDiameter: CGFloat = 72
    static let indicatorBorderWidth: CGFloat = 2
    static let indicatorInitialScale: CGFloat = 0.7
    static let indicatorFinalScale: CGFloat = 1.4
    static let indicatorFadeDuration: TimeInterval = 0.35
    static let indicatorFillColor = UIColor.systemGray.withAlphaComponent(0.18)
    static let indicatorBorderColor = UIColor.systemGray
    static let indicatorShadowOpacity: Float = 0.24
    static let indicatorShadowRadius: CGFloat = 18
    static let indicatorShadowOffset = CGSize(width: 0, height: 10)
    static let indicatorShadowColorAlpha: CGFloat = 0.6
    static let indicatorCoreScale: CGFloat = 0.32
    static let indicatorCoreInitialScale: CGFloat = 0.85
    static let indicatorCoreFinalScale: CGFloat = 1.25
    static let indicatorCoreInitialAlpha: CGFloat = 0.9
    static let indicatorCoreFinalAlpha: CGFloat = 0
    static let indicatorCoreBackgroundAlpha: CGFloat = 0.2
    static let indicatorAnimationDampingRatio: CGFloat = 0.75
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
    private let coreView = UIView()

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
        setupCoreView(configuration: configuration)

        alpha = 0
        transform = CGAffineTransform(scaleX: configuration.indicatorInitialScale,
                                      y: configuration.indicatorInitialScale)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("init(coder:) has not been implemented")
    }

    func animate(duration: TimeInterval, finalScale: CGFloat) {
        animator?.stopAnimation(true)

        alpha = 1
        ringView.alpha = 1
        ringView.transform = .identity
        coreView.alpha = LocalConstant.indicatorCoreInitialAlpha
        coreView.transform = CGAffineTransform(scaleX: LocalConstant.indicatorCoreInitialScale,
                                               y: LocalConstant.indicatorCoreInitialScale)

        let animator = UIViewPropertyAnimator(duration: duration,
                                              dampingRatio: LocalConstant.indicatorAnimationDampingRatio) {
            self.alpha = 0
            self.transform = CGAffineTransform(scaleX: finalScale, y: finalScale)
            self.layer.shadowOpacity = 0
            self.ringView.alpha = 0
            self.coreView.alpha = LocalConstant.indicatorCoreFinalAlpha
            self.coreView.transform = CGAffineTransform(scaleX: LocalConstant.indicatorCoreFinalScale,
                                                        y: LocalConstant.indicatorCoreFinalScale)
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
        coreView.layer.cornerRadius = coreView.bounds.width / 2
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

    private func setupCoreView(configuration: TouchIndicatorWindow.Configuration) {
        coreView.translatesAutoresizingMaskIntoConstraints = false
        coreView.backgroundColor = configuration.indicatorBorderColor
            .withAlphaComponent(LocalConstant.indicatorCoreBackgroundAlpha)
        coreView.layer.cornerRadius = configuration.indicatorDiameter * LocalConstant.indicatorCoreScale / 2
        coreView.clipsToBounds = true

        ringView.addSubview(coreView)
        NSLayoutConstraint.activate([
            coreView.centerXAnchor.constraint(equalTo: ringView.centerXAnchor),
            coreView.centerYAnchor.constraint(equalTo: ringView.centerYAnchor),
            coreView.widthAnchor.constraint(equalTo: ringView.widthAnchor, multiplier: LocalConstant.indicatorCoreScale),
            coreView.heightAnchor.constraint(equalTo: ringView.heightAnchor, multiplier: LocalConstant.indicatorCoreScale)
        ])
    }
}
#endif
