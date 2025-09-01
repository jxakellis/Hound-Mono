//
//  HoundIntroductionView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/24/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

/// Modular introduction view with header, description, and content slot.
/// Designed for reuse across pages.
final class HoundIntroductionView: HoundView {
    // MARK: - Elements

    let backgroundImageView: HoundImageView = {
        let imageView = HoundImageView(huggingPriority: 300, compressionResistancePriority: 300)
        imageView.image = UIImage(named: "darkGreenForestWithMountainsFamilyWalkingDog")
        return imageView
    }()

    let whiteBackgroundView: HoundView = {
        let view = HoundView(huggingPriority: 290, compressionResistancePriority: 290)
        view.backgroundColor = UIColor.systemBackground
        view.layer.cornerRadius = Constant.Visual.Layer.imageCoveringViewCornerRadius
        view.layer.cornerCurve = .continuous
        return view
    }()

    let pageHeaderLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 280, compressionResistancePriority: 280)
        label.textAlignment = .center
        label.numberOfLines = 0
        label.font = Constant.Visual.Font.primaryHeaderLabel
        return label
    }()

    let pageDescriptionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 270, compressionResistancePriority: 270)
        label.textAlignment = .center
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.primaryRegularLabel
        label.textColor = UIColor.secondaryLabel
        return label
    }()

    let contentView: HoundView = {
        let view = HoundView(huggingPriority: 260, compressionResistancePriority: 260)
        return view
    }()

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        backgroundColor = UIColor.systemBackground
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        addSubview(backgroundImageView)
        addSubview(whiteBackgroundView)
        addSubview(pageHeaderLabel)
        addSubview(pageDescriptionLabel)
        addSubview(contentView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        let overlap: CGFloat = 25.0

        // backgroundImageView
        NSLayoutConstraint.activate([
            backgroundImageView.topAnchor.constraint(lessThanOrEqualTo: topAnchor),
            backgroundImageView.bottomAnchor.constraint(lessThanOrEqualTo: centerYAnchor).withPriority(.defaultHigh),
            backgroundImageView.leadingAnchor.constraint(equalTo: leadingAnchor),
            backgroundImageView.trailingAnchor.constraint(equalTo: trailingAnchor),
            backgroundImageView.createSquareAspectRatio()
        ])

        // whiteBackgroundView
        NSLayoutConstraint.activate([
            whiteBackgroundView.topAnchor.constraint(equalTo: backgroundImageView.bottomAnchor, constant: -overlap),
            whiteBackgroundView.bottomAnchor.constraint(equalTo: bottomAnchor),
            whiteBackgroundView.leadingAnchor.constraint(equalTo: leadingAnchor),
            whiteBackgroundView.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])

        // pageHeaderLabel
        NSLayoutConstraint.activate([
            pageHeaderLabel.topAnchor.constraint(equalTo: whiteBackgroundView.topAnchor, constant: overlap),
            pageHeaderLabel.leadingAnchor.constraint(equalTo: whiteBackgroundView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            pageHeaderLabel.trailingAnchor.constraint(equalTo: whiteBackgroundView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset)
        ])

        // pageDescriptionLabel
        NSLayoutConstraint.activate([
            pageDescriptionLabel.topAnchor.constraint(equalTo: pageHeaderLabel.bottomAnchor, constant: Constant.Constraint.Spacing.contentIntraVert),
            pageDescriptionLabel.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            pageDescriptionLabel.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset)
        ])

        // contentView
        NSLayoutConstraint.activate([
            contentView.topAnchor.constraint(equalTo: pageDescriptionLabel.bottomAnchor, constant: Constant.Constraint.Spacing.contentTallIntraVert),
            contentView.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            contentView.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            contentView.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -Constant.Constraint.Spacing.absoluteVertInset)
        ])
    }
}
