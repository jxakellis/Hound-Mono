//
//  HoundInfoBubble.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/1/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class HoundInfoBubble: HoundView {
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
    private let direction: ArrowDirection
    private let contentInsets = UIEdgeInsets(
        top: Constant.Constraint.Spacing.absoluteVertInset,
        left: Constant.Constraint.Spacing.absoluteHoriInset,
        bottom: Constant.Constraint.Spacing.absoluteVertInset,
        right: Constant.Constraint.Spacing.absoluteHoriInset
    )
    private var arrowOffsetConstraint: Constraint?
    
    // MARK: - Main
    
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
        
        setupGeneratedViews()
    }
    
    required init?(coder: NSCoder) {
        fatalError("NIB/Storyboard is not supported")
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
        
        arrowView.snp.makeConstraints { make in
            switch direction {
            case .down:
                make.top.equalTo(self.snp.bottom)
                arrowOffsetConstraint = make.centerX.equalToSuperview().constraint
                make.size.equalTo(CGSize(width: Constant.Visual.Layer.defaultCornerRadius * 2, height: Constant.Visual.Layer.defaultCornerRadius))
            case .up:
                make.bottom.equalTo(self.snp.top)
                arrowOffsetConstraint = make.centerX.equalToSuperview().constraint
                make.size.equalTo(CGSize(width: Constant.Visual.Layer.defaultCornerRadius * 2, height: Constant.Visual.Layer.defaultCornerRadius))
            case .left:
                arrowOffsetConstraint = make.centerY.equalToSuperview().constraint
                make.right.equalTo(self.snp.left)
                make.size.equalTo(CGSize(width: Constant.Visual.Layer.defaultCornerRadius, height: Constant.Visual.Layer.defaultCornerRadius * 2))
            case .right:
                arrowOffsetConstraint = make.centerY.equalToSuperview().constraint
                make.left.equalTo(self.snp.right)
                make.size.equalTo(CGSize(width: Constant.Visual.Layer.defaultCornerRadius, height: Constant.Visual.Layer.defaultCornerRadius * 2))
            }
        }
    }
    
    // MARK: - Sizing Helpers
    
    /// Returns the total height for the bubble given a desired width.
    /// Accounts for content insets and the arrow direction.
    func contentHeight(forWidth width: CGFloat) -> CGFloat {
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
    func contentWidth() -> CGFloat {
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
    
    func setArrowOffset(_ offset: CGFloat) {
        arrowOffsetConstraint?.update(offset: offset)
    }
}

// MARK: - ArrowView

private final class ArrowView: HoundView {
    var direction: HoundInfoBubble.ArrowDirection = .down {
        didSet { setNeedsLayout() }
    }
    
    var fillColor: UIColor = UIColor.systemBackground {
        didSet { arrowLayer.fillColor = fillColor.cgColor }
    }
    
    override var borderColor: UIColor? {
        didSet {
            layer.borderColor = borderColor?.cgColor
            arrowLayer.strokeColor = borderColor?.cgColor
        }
    }
    
    override var borderWidth: Double {
        get { super.borderWidth }
        set {
            super.borderWidth = newValue
            arrowLayer.lineWidth = CGFloat(newValue)
        }
    }
    
    private let arrowLayer = CAShapeLayer()
    
    override init() {
        super.init()
        backgroundColor = .clear
        layer.addSublayer(arrowLayer)
        borderWidth = HoundBorderStyle.borderLabel.borderWidth
        borderColor = HoundBorderStyle.borderLabel.borderColor
    }
    
    required init?(coder: NSCoder) {
        fatalError("NIB/Storyboard is not supported")
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        arrowLayer.frame = bounds
        arrowLayer.fillColor = fillColor.cgColor
        if let borderColor = borderColor {
            arrowLayer.strokeColor = borderColor.cgColor
        }
        arrowLayer.path = path(for: direction).cgPath
    }
    
    private func path(for direction: HoundInfoBubble.ArrowDirection) -> UIBezierPath {
        switch direction {
        case .down:
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 0, y: bounds.height))
            path.addLine(to: CGPoint(x: bounds.width / 2, y: 0))
            path.addLine(to: CGPoint(x: bounds.width, y: bounds.height))
            path.close()
            return path
        case .up:
            let path = UIBezierPath()
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: bounds.width / 2, y: bounds.height))
            path.addLine(to: CGPoint(x: bounds.width, y: 0))
            path.close()
            return path
        case .left:
            let path = UIBezierPath()
            path.move(to: CGPoint(x: bounds.width, y: 0))
            path.addLine(to: CGPoint(x: 0, y: bounds.height / 2))
            path.addLine(to: CGPoint(x: bounds.width, y: bounds.height))
            path.close()
            return path
        case .right:
            let path = UIBezierPath()
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: bounds.width, y: bounds.height / 2))
            path.addLine(to: CGPoint(x: 0, y: bounds.height))
            path.close()
            return path
        }
    }
}
