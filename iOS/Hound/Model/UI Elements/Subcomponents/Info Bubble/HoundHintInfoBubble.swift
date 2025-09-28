//
//  HoundHintInfoBubble.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/1/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

/// Small bubble style popover that can optionally display a directional arrow.
/// The bubble is designed to be lightweight and reusable across the app.
final class HoundHintBubble: HoundView {
    /// Direction the arrow protrudes from the bubble.
    enum ArrowDirection {
        case up
        case down
        case left
        case right
    }
    
    struct Style {
        let backgroundColor: UIColor
        let textColor: UIColor
        let borderColor: UIColor
        
        static let regular = Style(
            backgroundColor: UIColor.systemBackground,
            textColor: UIColor.label,
            borderColor: UIColor.label
        )
        
        static let blue = Style(
            backgroundColor: UIColor.systemBlue,
            textColor: UIColor.systemBackground,
            borderColor: UIColor.systemBlue
        )
    }

    // MARK: - Elements
    
    private let textLabel: HoundLabel = {
        let label = HoundLabel()
        label.numberOfLines = 0
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textAlignment = .center
        return label
    }()
    
    private let arrowView = ArrowView()
    
    // MARK: - Properties
    
    private let style: Style
    private(set) var direction: ArrowDirection
    private let contentInsets = UIEdgeInsets(
        top: Constant.Constraint.Spacing.absoluteVertInset,
        left: Constant.Constraint.Spacing.absoluteHoriInset,
        bottom: Constant.Constraint.Spacing.absoluteVertInset,
        right: Constant.Constraint.Spacing.absoluteHoriInset
    )
    private var arrowOffsetConstraint: Constraint?
    private var arrowOffset: CGFloat = 0
    
    private var arrowSizeUpDown: CGSize { .init(width: Constant.Visual.Layer.defaultCornerRadius * 2,
                                                height: Constant.Visual.Layer.defaultCornerRadius) }
    private var arrowSizeLeftRight: CGSize { .init(width: Constant.Visual.Layer.defaultCornerRadius,
                                                   height: Constant.Visual.Layer.defaultCornerRadius * 2) }
    
    /// Positions the arrow view relative to the bubble for the provided direction.
    /// The arrow slightly overlaps the bubble by the border width so that there
    /// is no visible gap between the two layers.
    private func applyArrowConstraints(for direction: ArrowDirection) {
        let borderWidth = CGFloat(self.borderWidth)
        arrowView.snp.remakeConstraints { make in
            switch direction {
            case .down:
                make.top.equalTo(self.snp.bottom).offset(-borderWidth)
                arrowOffsetConstraint = make.centerX.equalToSuperview().offset(arrowOffset).constraint
                make.size.equalTo(arrowSizeUpDown)
            case .up:
                make.bottom.equalTo(self.snp.top).offset(borderWidth)
                arrowOffsetConstraint = make.centerX.equalToSuperview().offset(arrowOffset).constraint
                make.size.equalTo(arrowSizeUpDown)
            case .left:
                make.right.equalTo(self.snp.left).offset(borderWidth)
                arrowOffsetConstraint = make.centerY.equalToSuperview().offset(arrowOffset).constraint
                make.size.equalTo(arrowSizeLeftRight)
            case .right:
                make.left.equalTo(self.snp.right).offset(-borderWidth)
                arrowOffsetConstraint = make.centerY.equalToSuperview().offset(arrowOffset).constraint
                make.size.equalTo(arrowSizeLeftRight)
            }
        }
    }
    
    // MARK: - Main
    
    /// Creates a bubble with configurable content and arrow direction.
    init(text: String, style: Style, direction: ArrowDirection = .down) {
        self.style = style
        self.direction = direction
        super.init()
        
        backgroundColor = style.backgroundColor
        borderWidth = HoundBorderStyle.borderLabel.borderWidth
        borderColor = style.borderColor
        layer.cornerRadius = Constant.Visual.Layer.defaultCornerRadius
        layer.cornerCurve = .continuous
        clipsToBounds = false
        textLabel.text = text
        textLabel.textColor = style.textColor
        arrowView.fillColor = style.backgroundColor
        arrowView.borderColor = style.borderColor
        arrowView.direction = direction
        
        // Updating the border width after the initial setupGeneratedViews call in
        // `HoundView` means the arrow constraints were created using the default
        // border width of `0`. Re‑apply the arrow constraints so the arrow is
        // positioned correctly relative to the new border.
        applyArrowConstraints(for: direction)
    }
    
    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }
    
    // MARK: - Functions
    
    /// Changes the arrow direction and updates constraints accordingly.
    /// Safe to call after the view is added; preserves arrow offset anchor axis.
    func setDirection(_ newDirection: ArrowDirection) {
        guard direction != newDirection else { return }
        direction = newDirection
        arrowView.direction = newDirection
        applyArrowConstraints(for: newDirection)
        layoutIfNeeded()
    }
    
    /// Removes the bubble from its superview, optionally animating the fade out.
    func hide(animated: Bool = true) {
        let removal: () -> Void = { [weak self] in self?.removeFromSuperview() }
        guard animated else { removal(); return }

        let undershootScale = Constant.Visual.Animation.defaultUndershootScale

        UIView.animate(
            withDuration: Constant.Visual.Animation.showOrHideSingleElement,
            delay: 0,
            options: [.curveEaseIn, .beginFromCurrentState],
            animations: { [weak self] in
                guard let self else { return }
                self.alpha = 0
                self.transform = CGAffineTransform(scaleX: undershootScale, y: undershootScale)
            },
            completion: { _ in
                removal()
            }
        )
    }
    
    // MARK: - Setup Elements
    
    override func addSubViews() {
        super.addSubViews()
        addSubview(textLabel)
        addSubview(arrowView)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        textLabel.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(contentInsets)
        }
        
        applyArrowConstraints(for: direction)
    }
    
    // MARK: - Sizing Helpers
    
    /// Returns the total height for the bubble given a desired width.
    /// Accounts for content insets and the arrow direction.
    private func contentHeight(forWidth width: CGFloat) -> CGFloat {
        let labelWidth = width - contentInsets.left - contentInsets.right
        let labelSize = textLabel.sizeThatFits(CGSize(width: labelWidth, height: .greatestFiniteMagnitude))
        var height = labelSize.height + contentInsets.top + contentInsets.bottom
        switch direction {
        case .up, .down:
            height += Constant.Visual.Layer.defaultCornerRadius
        case .left, .right:
            break
        }
        return height
    }
    
    /// Returns the width required to display the text without wrapping.
    private func contentWidth() -> CGFloat {
        let labelSize = textLabel.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude))
        var width = labelSize.width + contentInsets.left + contentInsets.right
        switch direction {
        case .left, .right:
            width += Constant.Visual.Layer.defaultCornerRadius
        case .up, .down:
            break
        }
        return width
    }
    
    /// Calculates a size for the bubble that fits the provided constraints while
    /// attempting to respect an aspect ratio of width to height. The resulting
    /// width will always fall within the passed in min and max bounds.
    func sizeFitting(maxWidth: CGFloat, minWidth: CGFloat, aspectRatio: CGFloat) -> CGSize {
        var width = min(maxWidth, contentWidth())
        width = max(width, minWidth)
        
        var height = contentHeight(forWidth: width)
        while width / height > aspectRatio && width > minWidth {
            width = max(minWidth, width - 10.0)
            height = contentHeight(forWidth: width)
        }
        return CGSize(width: width, height: height)
    }
    
    /// Adjusts the horizontal/vertical offset for the arrow while keeping it
    /// inside the bounds of the bubble.
    func setArrowOffset(_ offset: CGFloat) {
        let maxOffset: CGFloat
        switch direction {
        case .up, .down:
            maxOffset = (bounds.width / 2) - Constant.Visual.Layer.defaultCornerRadius
        case .left, .right:
            maxOffset = (bounds.height / 2) - Constant.Visual.Layer.defaultCornerRadius
        }
        let clampedOffset = max(-maxOffset, min(maxOffset, offset))
        arrowOffset = clampedOffset
        arrowOffsetConstraint?.update(offset: clampedOffset)
    }
}

// MARK: - ArrowView

/// Simple view backed by a `CAShapeLayer` that draws the triangular arrow.
private final class ArrowView: HoundView {
    var direction: HoundHintBubble.ArrowDirection = .down {
        didSet { setNeedsLayout() }
    }
    
    var fillColor: UIColor = UIColor.systemBackground {
        didSet { arrowLayer.fillColor = fillColor.cgColor }
    }
    
    override var borderColor: UIColor? {
        didSet {
            arrowLayer.strokeColor = borderColor?.cgColor
        }
    }
    
    override var borderWidth: Double {
        get { Double(arrowLayer.lineWidth) }
        set {
            arrowLayer.lineWidth = CGFloat(newValue)
        }
    }
    
    private let arrowLayer = CAShapeLayer()
    
    override init() {
        super.init()
        backgroundColor = .clear
        layer.addSublayer(arrowLayer)
        // Use a miter join so the arrow's stroke joins cleanly with the bubble's
        // border without leaving rounded gaps.
        arrowLayer.lineJoin = .miter
        borderWidth = HoundBorderStyle.borderLabel.borderWidth
        borderColor = HoundBorderStyle.borderLabel.borderColor
    }
    
    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        arrowLayer.frame = bounds
        arrowLayer.fillColor = fillColor.cgColor
        if let borderColor {
            arrowLayer.strokeColor = borderColor.cgColor
        }
        arrowLayer.path = path(for: direction).cgPath
    }
    
    private func path(for direction: HoundHintBubble.ArrowDirection) -> UIBezierPath {
        switch direction {
        case .down:
            // Arrow tip points downward with base along the top edge
            let path = UIBezierPath()
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: bounds.width / 2, y: bounds.height))
            path.addLine(to: CGPoint(x: bounds.width, y: 0))
            path.close()
            return path
        case .up:
            // Arrow tip points upward with base along the bottom edge
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 0, y: bounds.height))
            path.addLine(to: CGPoint(x: bounds.width / 2, y: 0))
            path.addLine(to: CGPoint(x: bounds.width, y: bounds.height))
            path.close()
            return path
        case .left:
            // Arrow tip points to the left with base along the right edge
            let path = UIBezierPath()
            path.move(to: CGPoint(x: bounds.width, y: 0))
            path.addLine(to: CGPoint(x: 0, y: bounds.height / 2))
            path.addLine(to: CGPoint(x: bounds.width, y: bounds.height))
            path.close()
            return path
        case .right:
            // Arrow tip points to the right with base along the left edge
            let path = UIBezierPath()
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: bounds.width, y: bounds.height / 2))
            path.addLine(to: CGPoint(x: 0, y: bounds.height))
            path.close()
            return path
        }
    }
}
