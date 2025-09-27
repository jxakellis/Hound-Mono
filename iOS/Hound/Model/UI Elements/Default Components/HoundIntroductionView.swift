//
//  HoundIntroductionView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/24/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

/// Modular introduction view with header, description, and content slot.
/// Designed for reuse across pages.
final class HoundIntroductionView: HoundView {
    private enum LocalConstant {
        static let whiteBackgroundOverlapSpacing = Constant.Constraint.Spacing.contentTallIntraVert
    }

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

    // MARK: - Constraints

    private var whiteBackgroundTopConstraint: Constraint?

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

        backgroundImageView.snp.makeConstraints { make in
            make.top.lessThanOrEqualToSuperview()
            make.leading.trailing.equalToSuperview()
            make.bottom.lessThanOrEqualTo(snp.centerY).priority(.high)
            make.height.equalTo(backgroundImageView.snp.width)
        }

        whiteBackgroundView.snp.makeConstraints { make in
            whiteBackgroundTopConstraint = make.top.equalTo(backgroundImageView.snp.bottom)
                .offset(-LocalConstant.whiteBackgroundOverlapSpacing)
                .constraint
            make.leading.trailing.bottom.equalToSuperview()
        }

        pageHeaderLabel.snp.makeConstraints { make in
            make.top.equalTo(whiteBackgroundView.snp.top).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.equalTo(whiteBackgroundView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(whiteBackgroundView.snp.trailing).offset(-Constant.Constraint.Spacing.absoluteHoriInset)
        }

        pageDescriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(pageHeaderLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.leading.equalTo(safeAreaLayoutGuide.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(safeAreaLayoutGuide.snp.trailing).offset(-Constant.Constraint.Spacing.absoluteHoriInset)
        }

        contentView.snp.makeConstraints { make in
            make.top.equalTo(pageDescriptionLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.equalTo(safeAreaLayoutGuide.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(safeAreaLayoutGuide.snp.trailing).offset(-Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(safeAreaLayoutGuide.snp.bottom).offset(-Constant.Constraint.Spacing.absoluteVertInset)
        }
    }

    // MARK: - Functions

    func updateWhiteBackgroundOffset(for translation: CGFloat) {
        let adjustedOffset = -LocalConstant.whiteBackgroundOverlapSpacing - translation
        whiteBackgroundTopConstraint?.update(offset: adjustedOffset)
    }
}
