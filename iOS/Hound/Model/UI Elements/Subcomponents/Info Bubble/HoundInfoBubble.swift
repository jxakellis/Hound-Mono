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

        static let light = Style(backgroundColor: UIColor.systemBackground, textColor: UIColor.label)
        static let dark = Style(backgroundColor: UIColor.systemBlue, textColor: UIColor.systemBackground)
    }

    // MARK: - Elements

    private let textLabel: HoundLabel = {
        let label = HoundLabel()
        label.numberOfLines = 0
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

    // MARK: - Main

    init(text: String, style: Style = .light, direction: ArrowDirection = .down) {
        self.style = style
        self.direction = direction
        super.init()

        backgroundColor = style.backgroundColor
        shouldRoundCorners = true
        staticCornerRadius = 8.0
        textLabel.text = text
        textLabel.textColor = style.textColor
        arrowView.fillColor = style.backgroundColor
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
            make.left.equalToSuperview().inset(contentInsets.left)
            make.right.equalToSuperview().inset(contentInsets.right)
            switch direction {
            case .down:
                make.top.equalToSuperview().inset(contentInsets.top + 8)
                make.bottom.equalToSuperview().inset(contentInsets.bottom)
            case .up:
                make.top.equalToSuperview().inset(contentInsets.top)
                make.bottom.equalToSuperview().inset(contentInsets.bottom + 8)
            case .left, .right:
                make.top.equalToSuperview().inset(contentInsets.top)
                make.bottom.equalToSuperview().inset(contentInsets.bottom)
            }
        }

        arrowView.snp.makeConstraints { make in
            switch direction {
            case .down:
                make.top.equalToSuperview()
                make.centerX.equalToSuperview()
                make.size.equalTo(CGSize(width: 16, height: 8))
            case .up:
                make.bottom.equalToSuperview()
                make.centerX.equalToSuperview()
                make.size.equalTo(CGSize(width: 16, height: 8))
            case .left:
                make.centerY.equalToSuperview()
                make.right.equalToSuperview()
                make.size.equalTo(CGSize(width: 8, height: 16))
            case .right:
                make.centerY.equalToSuperview()
                make.left.equalToSuperview()
                make.size.equalTo(CGSize(width: 8, height: 16))
            }
        }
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

    private let arrowLayer = CAShapeLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        layer.addSublayer(arrowLayer)
    }

    required init?(coder: NSCoder) {
        fatalError("NIB/Storyboard is not supported")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        arrowLayer.frame = bounds
        arrowLayer.fillColor = fillColor.cgColor
        arrowLayer.path = path(for: direction).cgPath
    }

    private func path(for direction: HoundInfoBubble.ArrowDirection) -> UIBezierPath {
        switch direction {
        case .down:
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 0, y: bounds.height))
            path.addLine(to: CGPoint(x: bounds.width / 2, y: 0))
            path.addLine(to: CGPoint(x: bounds.width, y: bounds.height))
            return path
        case .up:
            let path = UIBezierPath()
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: bounds.width / 2, y: bounds.height))
            path.addLine(to: CGPoint(x: bounds.width, y: 0))
            return path
        case .left:
            let path = UIBezierPath()
            path.move(to: CGPoint(x: bounds.width, y: 0))
            path.addLine(to: CGPoint(x: 0, y: bounds.height / 2))
            path.addLine(to: CGPoint(x: bounds.width, y: bounds.height))
            return path
        case .right:
            let path = UIBezierPath()
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: bounds.width, y: bounds.height / 2))
            path.addLine(to: CGPoint(x: 0, y: bounds.height))
            return path
        }
    }
}
