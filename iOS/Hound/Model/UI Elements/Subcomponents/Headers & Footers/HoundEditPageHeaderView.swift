//
//  HoundEditPageHeaderView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/6/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

private enum LocalConstant {
    enum Layout {
        static let titleContentInsets = UIEdgeInsets(
            top: Constant.Constraint.Spacing.contentIntraVert,
            left: Constant.Constraint.Spacing.contentIntraHori * 2.0,
            bottom: Constant.Constraint.Spacing.contentIntraVert,
            right: Constant.Constraint.Spacing.contentIntraHori * 2.0
        )
        static let accentHeight: CGFloat = 4.0
        static let titleBackgroundAlpha: CGFloat = 0.12
        static let titleBorderWidth: Double = 1.0
    }

    enum Color {
        static var titleText: UIColor { UIColor.systemBlue }
        static var titleBackground: UIColor { UIColor.systemBlue.withAlphaComponent(Layout.titleBackgroundAlpha) }
        static var titleBorder: UIColor { UIColor.systemBlue.withAlphaComponent(0.25) }
        static var subtitleText: UIColor { UIColor.secondaryLabel }
        static var accentGradientStart: UIColor { UIColor.systemBlue }
        static var accentGradientEnd: UIColor { UIColor.houndYellow }
    }
}

final class HoundEditPageHeaderView: HoundView {
    // MARK: - Elements

    private let titleLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 500, compressionResistancePriority: 500)
        label.textAlignment = .center
        label.text = "Default Edit Page Header"
        label.font = Constant.Visual.Font.primaryHeaderLabel
        label.textColor = LocalConstant.Color.titleText
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.accessibilityTraits.insert(.header)
        return label
    }()

    private let titleContainerView: HoundView = {
        let view = HoundView(huggingPriority: 500, compressionResistancePriority: 500)
        view.backgroundColor = LocalConstant.Color.titleBackground
        view.borderWidth = LocalConstant.Layout.titleBorderWidth
        view.borderColor = LocalConstant.Color.titleBorder
        view.staticCornerRadius = Constant.Visual.Layer.defaultCornerRadius
        view.shouldRoundCorners = true
        return view
    }()

    private let accentContainerView: HoundView = {
        let view = HoundView(huggingPriority: 480, compressionResistancePriority: 480)
        view.isUserInteractionEnabled = false
        return view
    }()

    private let accentUnderlineView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = .clear
        view.layer.cornerRadius = LocalConstant.Layout.accentHeight / 2.0
        view.layer.masksToBounds = true
        return view
    }()

    private let subtitleLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 480, compressionResistancePriority: 480)
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textAlignment = .center
        label.textColor = LocalConstant.Color.subtitleText
        label.numberOfLines = 0
        label.isHidden = true
        label.adjustsFontSizeToFitWidth = false
        return label
    }()

    private let accentGradientLayer: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.startPoint = CGPoint(x: 0.0, y: 0.5)
        layer.endPoint = CGPoint(x: 1.0, y: 0.5)
        layer.locations = [0.0, 1.0]
        return layer
    }()

    let leadingButton: HoundButton = {
        let button = HoundButton(huggingPriority: 490, compressionResistancePriority: 490)
        button.tintColor = UIColor.systemBlue
        button.isHidden = true
        return button
    }()

    let trailingButton: HoundButton = {
        let button = HoundButton(huggingPriority: 490, compressionResistancePriority: 490)
        button.tintColor = UIColor.systemBlue
        button.isHidden = true
        return button
    }()

    // MARK: - Properties

    private var accentBottomConstraint: Constraint?
    private var subtitleBottomConstraint: Constraint?

    /// Controls if the leading button should be visible.
    var isLeadingButtonEnabled: Bool {
        get { !leadingButton.isHidden }
        set { leadingButton.isHidden = !newValue }
    }

    /// Controls if the trailing button should be visible.
    var isTrailingButtonEnabled: Bool {
        get { !trailingButton.isHidden }
        set { trailingButton.isHidden = !newValue }
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()

        addSubview(titleContainerView)
        addSubview(accentContainerView)
        addSubview(subtitleLabel)
        addSubview(leadingButton)
        addSubview(trailingButton)

        titleContainerView.addSubview(titleLabel)
        accentContainerView.addSubview(accentUnderlineView)

        accentUnderlineView.layer.addSublayer(accentGradientLayer)

        updateAccentGradientColors()
        updateTitleContainerColors()
    }

    override func setupConstraints() {
        super.setupConstraints()

        leadingButton.snp.makeConstraints { make in
            make.top.equalTo(self.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.leading.equalTo(self.snp.leading).offset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            make.width.equalTo(leadingButton.snp.height)
        }

        trailingButton.snp.makeConstraints { make in
            make.top.equalTo(self.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.trailing.equalTo(self.snp.trailing).inset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            make.width.equalTo(trailingButton.snp.height)
        }

        titleContainerView.snp.makeConstraints { make in
            make.top.equalTo(self.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.leading.equalTo(self.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(self.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        titleLabel.snp.makeConstraints { make in
            make.edges.equalTo(titleContainerView.snp.edges).inset(LocalConstant.Layout.titleContentInsets)
        }

        accentContainerView.snp.makeConstraints { make in
            make.top.equalTo(titleContainerView.snp.bottom).offset(Constant.Constraint.Spacing.contentTightIntraVert)
            make.leading.equalTo(self.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(self.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        accentUnderlineView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
            make.height.equalTo(LocalConstant.Layout.accentHeight)
        }

        accentContainerView.snp.makeConstraints { make in
            accentBottomConstraint = make.bottom.equalTo(self.snp.bottom)
                .inset(Constant.Constraint.Spacing.absoluteVertInset)
                .constraint
        }
        accentBottomConstraint?.activate()

        subtitleLabel.snp.makeConstraints { make in
            make.top.equalTo(accentContainerView.snp.bottom).offset(Constant.Constraint.Spacing.contentTightIntraVert)
            make.leading.equalTo(self.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(self.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            subtitleBottomConstraint = make.bottom.equalTo(self.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset).constraint
        }
        subtitleBottomConstraint?.deactivate()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        accentGradientLayer.frame = accentUnderlineView.bounds
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            updateAccentGradientColors()
            updateTitleContainerColors()
        }
    }

    private func updateAccentGradientColors() {
        accentGradientLayer.colors = [
            LocalConstant.Color.accentGradientStart.cgColor,
            LocalConstant.Color.accentGradientEnd.cgColor
        ]
    }

    private func updateTitleContainerColors() {
        titleContainerView.backgroundColor = LocalConstant.Color.titleBackground
        titleContainerView.borderColor = LocalConstant.Color.titleBorder
        titleLabel.textColor = LocalConstant.Color.titleText
        subtitleLabel.textColor = LocalConstant.Color.subtitleText
    }

    // MARK: - Functions

    /// Sets the header title text.
    func setTitle(_ title: String) {
        titleLabel.text = title
    }

    /// Sets the header subtitle text. Passing `nil` hides the subtitle.
    func setSubtitle(_ subtitle: String?) {
        guard let subtitle, !subtitle.isEmpty else {
            subtitleLabel.text = nil
            subtitleLabel.isHidden = true
            subtitleBottomConstraint?.deactivate()
            accentBottomConstraint?.activate()
            return
        }

        subtitleLabel.text = subtitle
        subtitleLabel.isHidden = false
        accentBottomConstraint?.deactivate()
        subtitleBottomConstraint?.activate()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateAccentGradientColors()
        updateTitleContainerColors()
    }
}
