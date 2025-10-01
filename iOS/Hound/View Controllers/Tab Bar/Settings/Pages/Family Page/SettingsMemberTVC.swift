//
//  SettingsMemberTVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/5/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class SettingsFamilyMemberTVC: HoundTableViewCell {
    // MARK: - Elements

    let containerView: HoundView = {
        let view = HoundView()
        view.backgroundColor = UIColor.systemBackground
        return view
    }()

    private let displayFullNameLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 280, compressionResistancePriority: 280)
        label.font = Constant.Visual.Font.emphasizedSecondaryHeaderLabel
        return label
    }()

    private var chevronLeadingConstraint: Constraint?
    private var chevronTrailingConstraint: Constraint?
    private let chevronSpacing: CGFloat = Constant.Constraint.Spacing.contentIntraHori
    private let chevronImageView: HoundImageView = {
        let imageView = HoundImageView(huggingPriority: 300, compressionResistancePriority: 300)

        imageView.alpha = 0.75
        imageView.image = UIImage(systemName: "chevron.right")
        imageView.tintColor = UIColor.systemGray4

        return imageView
    }()

    private let iconView: HoundImageView = {
        let imageView = HoundImageView(huggingPriority: 290, compressionResistancePriority: 290)

        imageView.image = UIImage(systemName: "person.fill")
        imageView.tintColor = UIColor.label

        return imageView
    }()

    // MARK: - Properties

    static let reuseIdentifier = "SettingsFamilyMemberTVC"

    // MARK: - Setup

    func setup(displayFullName: String) {
        displayFullNameLabel.text = displayFullName

        // if the user is not the family head, that means the cell should not be selectable nor should we show the chevron that indicates selectability
        isUserInteractionEnabled = UserInformation.isUserFamilyHead

        if UserInformation.isUserFamilyHead {
            chevronImageView.isHidden = false
            chevronLeadingConstraint?.update(offset: chevronSpacing)
            chevronTrailingConstraint?.update(offset: -chevronSpacing)
        }
        else {
            chevronImageView.isHidden = true
            chevronLeadingConstraint?.update(offset: 0.0)
            chevronTrailingConstraint?.update(offset: 0.0)
        }
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        contentView.backgroundColor = UIColor.secondarySystemBackground

        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(containerView)
        setSelectionAnimationDisplayView(containerView)
        containerView.addSubview(iconView)
        containerView.addSubview(chevronImageView)
        containerView.addSubview(displayFullNameLabel)
    }

    override func setupConstraints() {
        super.setupConstraints()

        let iconSize: CGFloat = 30

        // containerView
        containerView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        // iconView
        iconView.snp.makeConstraints { make in
            make.verticalEdges.equalToSuperview().inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.leading.equalToSuperview().offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.width.equalTo(iconView.snp.height)
            make.height.equalTo(iconSize)
        }

        // displayFullNameLabel
        displayFullNameLabel.snp.makeConstraints { make in
            make.centerY.equalTo(iconView.snp.centerY)
            make.height.equalTo(iconView.snp.height)
            make.leading.equalTo(iconView.snp.trailing).offset(Constant.Constraint.Spacing.contentIntraHori)
        }

        // chevronImageView
        chevronImageView.snp.makeConstraints { make in
            chevronLeadingConstraint = make.leading.equalTo(displayFullNameLabel.snp.trailing)
                .offset(chevronSpacing)
                .constraint
            chevronTrailingConstraint = make.trailing.equalToSuperview()
                .offset(-chevronSpacing)
                .constraint
            make.centerY.equalToSuperview()
            make.width.equalTo(chevronImageView.snp.height)
                .multipliedBy(Constant.Constraint.Button.chevronAspectRatio)
            make.height.equalTo(contentView.snp.width)
                .multipliedBy(Constant.Constraint.Button.chevronHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.chevronMaxHeight)
        }
    }
}
