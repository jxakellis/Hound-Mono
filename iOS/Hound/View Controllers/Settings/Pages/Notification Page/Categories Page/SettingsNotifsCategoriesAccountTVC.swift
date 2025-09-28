//
//  SettingsNotifsCategoriesAccountTVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/24/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class SettingsNotifsCategoriesAccountTVC: HoundTableViewCell {
    // MARK: - Elements

    private let headerLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Account"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private let alwaysOnSwitch: HoundSwitch = {
        let uiSwitch = HoundSwitch(huggingPriority: 255, compressionResistancePriority: 255)
        uiSwitch.isEnabled = false
        uiSwitch.isOn = true
        return uiSwitch
    }()

    private let descriptionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 230, compressionResistancePriority: 230)
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.secondaryColorDescLabel
        label.textColor = UIColor.secondaryLabel

        label.attributedText = {
            let message = NSMutableAttributedString(
                string: "Receive notifications about your account. ",
                attributes: [.font: Constant.Visual.Font.secondaryColorDescLabel]
            )

            message.append(NSAttributedString(
                string: "This category cannot be turned off",
                attributes: [.font: Constant.Visual.Font.emphasizedSecondaryColorDescLabel]
            )
            )

            message.append(NSAttributedString(
                string: " Examples include: getting kicked from your Hound family, accidentally terminating Hound while Loud Alarms is enabled",
                attributes: [.font: Constant.Visual.Font.secondaryColorDescLabel]
            )
            )

            return message
        }()

        return label
    }()

    // MARK: - Properties

    static let reuseIdentifier = "SettingsNotifsCategoriesAccountTVC"

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(headerLabel)
        contentView.addSubview(alwaysOnSwitch)
        contentView.addSubview(descriptionLabel)
    }

    override func setupConstraints() {
        super.setupConstraints()

        // headerLabel
        headerLabel.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        // alwaysOnSwitch
        alwaysOnSwitch.snp.makeConstraints { make in
            make.centerY.equalTo(headerLabel.snp.centerY)
            make.leading.equalTo(headerLabel.snp.trailing).offset(Constant.Constraint.Spacing.contentIntraHori)
            make.trailing.equalTo(contentView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset * 2.0)
        }

        // descriptionLabel
        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(headerLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(contentView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(contentView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
        }
    }
}
