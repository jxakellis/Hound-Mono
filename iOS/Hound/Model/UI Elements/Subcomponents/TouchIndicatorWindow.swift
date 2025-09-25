//
//  TouchIndicatorWindow.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/24/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

#if DEBUG
import UIKit

final class TouchIndicatorWindow: UIWindow {
    // MARK: - Constant

    private enum LocalConstant {
        static let indicatorDiameter: CGFloat = 72
        static let indicatorBorderWidth: CGFloat = 2
        static let indicatorInitialScale: CGFloat = 0.7
        static let indicatorFinalScale: CGFloat = 1.4
        static let indicatorFadeDuration: TimeInterval = 0.35
        static let indicatorFillColor = UIColor.systemGray.withAlphaComponent(0.18)
        static let indicatorBorderColor = UIColor.systemGray
    }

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

        let indicator = TouchIndicatorView(configuration: TouchIndicatorWindow.configuration)
        indicator.center = point
        indicatorContainerView.addSubview(indicator)
        indicator.animate(
            duration: TouchIndicatorWindow.configuration.indicatorFadeDuration,
            finalScale: TouchIndicatorWindow.configuration.indicatorFinalScale
        )
    }
}

// MARK: - TouchIndicatorContainerView

private final class TouchIndicatorContainerView: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = UIColor.clear
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        isUserInteractionEnabled = false
        backgroundColor = UIColor.clear
    }

    override func point(inside _: CGPoint, with _: UIEvent?) -> Bool {
        return false
    }
}

// MARK: - TouchIndicatorView

private final class TouchIndicatorView: UIView {
    init(configuration: TouchIndicatorWindow.Configuration) {
        let size = CGSize(width: configuration.indicatorDiameter, height: configuration.indicatorDiameter)
        super.init(frame: CGRect(origin: .zero, size: size))
        isUserInteractionEnabled = false
        backgroundColor = configuration.indicatorFillColor
        layer.cornerRadius = configuration.indicatorDiameter / 2
        layer.borderWidth = configuration.indicatorBorderWidth
        layer.borderColor = configuration.indicatorBorderColor.cgColor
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
        alpha = 1
        UIView.animate(withDuration: duration,
                       delay: 0,
                       options: [.allowUserInteraction, .curveEaseOut]) {
            self.alpha = 0
            self.transform = CGAffineTransform(scaleX: finalScale, y: finalScale)
        } completion: { _ in
            self.removeFromSuperview()
        }
    }
}
#endif
