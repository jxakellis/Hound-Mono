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
        static let iconDimension: CGFloat = 32.0
        static let accentHeight: CGFloat = 4.0
        static let accentWidthMultiplier: CGFloat = 0.55
        static let titleBackgroundAlpha: CGFloat = 0.12
        static let titleBorderWidth: Double = 1.0
    }

    enum Color {
        static var titleText: UIColor { UIColor.systemBlue }
        static var titleBackground: UIColor { UIColor.systemBlue.withAlphaComponent(Layout.titleBackgroundAlpha) }
        static var titleBorder: UIColor { UIColor.systemBlue.withAlphaComponent(0.25) }
        static var subtitleText: UIColor { UIColor.secondaryLabel }
        static var iconTint: UIColor { UIColor.systemBlue }
        static var accentGradientStart: UIColor { UIColor.systemBlue }
        static var accentGradientEnd: UIColor { UIColor.houndYellow }
    }

    enum Icon {
        static let defaultSystemName = "pencil.circle.fill"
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

    private let titleIconImageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(systemName: LocalConstant.Icon.defaultSystemName))
        imageView.tintColor = LocalConstant.Color.iconTint
        imageView.contentMode = .scaleAspectFit
        imageView.setContentHuggingPriority(.required, for: .horizontal)
        imageView.setContentCompressionResistancePriority(.required, for: .horizontal)
        return imageView
    }()

    private let titleContentStackView: HoundStackView = {
        let stackView = HoundStackView(huggingPriority: 500, compressionResistancePriority: 500)
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.spacing = Constant.Constraint.Spacing.contentIntraHori
        stackView.isLayoutMarginsRelativeArrangement = true
        stackView.layoutMargins = LocalConstant.Layout.titleContentInsets
        return stackView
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

    private let contentStackView: HoundStackView = {
        let stackView = HoundStackView(huggingPriority: 480, compressionResistancePriority: 480)
        stackView.axis = .vertical
        stackView.alignment = .center
        stackView.spacing = Constant.Constraint.Spacing.contentIntraVert
        return stackView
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

    private var customIconTintColor: UIColor?

    /// Controls if the leading button should be visible.
    var isLeadingButtonEnabled: Bool {
        get { !leadingButton.isHidden }
        set {
            leadingButton.isHidden = !newValue
            updateContentStackConstraints()
        }
    }

    /// Controls if the trailing button should be visible.
    var isTrailingButtonEnabled: Bool {
        get { !trailingButton.isHidden }
        set {
            trailingButton.isHidden = !newValue
            updateContentStackConstraints()
        }
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()

        addSubview(leadingButton)
        addSubview(trailingButton)
        addSubview(contentStackView)

        titleContentStackView.addArrangedSubview(titleIconImageView)
        titleContentStackView.addArrangedSubview(titleLabel)

        titleContainerView.addSubview(titleContentStackView)

        contentStackView.addArrangedSubview(titleContainerView)
        contentStackView.addArrangedSubview(accentUnderlineView)
        contentStackView.addArrangedSubview(subtitleLabel)

        accentUnderlineView.layer.addSublayer(accentGradientLayer)

        contentStackView.setCustomSpacing(Constant.Constraint.Spacing.contentTightIntraVert, after: titleContainerView)
        contentStackView.setCustomSpacing(Constant.Constraint.Spacing.contentTightIntraVert, after: accentUnderlineView)

        updateAccentGradientColors()
        updateTitleContainerColors()
    }

    private func updateContentStackConstraints() {
        contentStackView.snp.remakeConstraints { make in
            make.bottom.equalTo(self.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)

            if leadingButton.isHidden, trailingButton.isHidden {
                make.top.equalTo(self.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
                make.leading.equalTo(self.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
                make.trailing.equalTo(self.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            }
            else {
                make.top.greaterThanOrEqualTo(self.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
                if !leadingButton.isHidden {
                    make.centerY.equalTo(leadingButton.snp.centerY)
                }
                else {
                    make.centerY.equalTo(trailingButton.snp.centerY)
                }
                make.leading.equalTo(leadingButton.snp.trailing).offset(Constant.Constraint.Spacing.contentIntraHori)
                make.trailing.equalTo(trailingButton.snp.leading).inset(-Constant.Constraint.Spacing.contentIntraHori)
            }
        }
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

        titleContentStackView.snp.makeConstraints { make in
            make.edges.equalTo(titleContainerView.snp.edges)
        }

        accentUnderlineView.snp.makeConstraints { make in
            make.height.equalTo(LocalConstant.Layout.accentHeight)
            make.width.equalTo(titleContainerView.snp.width).multipliedBy(LocalConstant.Layout.accentWidthMultiplier)
        }

        titleIconImageView.snp.makeConstraints { make in
            make.width.equalTo(LocalConstant.Layout.iconDimension)
            make.height.equalTo(LocalConstant.Layout.iconDimension)
        }

        subtitleLabel.snp.makeConstraints { make in
            make.leading.equalTo(contentStackView.snp.leading)
            make.trailing.equalTo(contentStackView.snp.trailing)
        }

        updateContentStackConstraints()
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
        titleIconImageView.tintColor = customIconTintColor ?? LocalConstant.Color.iconTint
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
            return
        }

        subtitleLabel.text = subtitle
        subtitleLabel.isHidden = false
    }

    /// Sets the icon that accompanies the title. Passing `nil` hides the icon.
    func setIcon(_ image: UIImage?, tintColor: UIColor? = nil) {
        titleIconImageView.image = image
        titleIconImageView.isHidden = image == nil
        customIconTintColor = tintColor
        titleIconImageView.tintColor = tintColor ?? LocalConstant.Color.iconTint
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateAccentGradientColors()
        updateTitleContainerColors()
        if titleIconImageView.image == nil {
            titleIconImageView.isHidden = true
        }
        else {
            titleIconImageView.isHidden = false
        }
    }
}
