//
//  SettingsNotifsAlarmsNotificationSoundsTVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/24/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

enum SettingsNotifsAlarmsDropDownTypes: String, HoundDropDownType {
    case notificationSound = "DropDownNotificationSound"
}

final class SettingsNotifsAlarmsNotificationSoundsTVC: HoundTableViewCell {
    // MARK: - Properties

    private let headerLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 290, compressionResistancePriority: 290)
        label.text = "Alarm Sound"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private lazy var notificationSoundLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 260, compressionResistancePriority: 260)
        label.applyStyle(.borderThinGray)
        label.shouldInsetText = true
        label.isUserInteractionEnabled = true
        return label
    }()

    private lazy var disabledTapGesture: UITapGestureRecognizer = {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(showDisabledBanner))
        gesture.cancelsTouchesInView = false
        return gesture
    }()

    private let descriptionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 270, compressionResistancePriority: 270)
        label.text = "Changes the sound your alarms play. Tap on one of them to hear what it sounds like!"
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.secondaryColorDescLabel
        label.textColor = UIColor.secondaryLabel
        return label
    }()

    @objc private func showDisabledBanner(_: Any) {
        guard UserConfiguration.isNotificationEnabled == false else { return }
        PresentationManager.enqueueBanner(
            title: Constant.Visual.BannerText.noEditNotificationSettingsTitle,
            subtitle: Constant.Visual.BannerText.noEditNotificationSettingsSubtitle,
            style: .warning
        )
    }

    // MARK: - Properties

    static let reuseIdentifier = "SettingsNotifsAlarmsNotificationSoundsTVC"

    // MARK: - Setup

    func configure(dropDownManager: HoundDropDownManager<SettingsNotifsAlarmsDropDownTypes>, delegate: UIGestureRecognizerDelegate) {
        notificationSoundLabel.gestureRecognizers?.forEach { notificationSoundLabel.removeGestureRecognizer($0) }
        notificationSoundLabel.addGestureRecognizer(dropDownManager.showHideDropDownGesture(identifier: .notificationSound, delegate: delegate))
        dropDownManager.register(identifier: .notificationSound, label: notificationSoundLabel, direction: .up)
        notificationSoundLabel.text = UserConfiguration.notificationSound == .radar ? "Radar (Default)" : UserConfiguration.notificationSound.rawValue
        notificationSoundLabel.isEnabled = UserConfiguration.isNotificationEnabled
        notificationSoundLabel.isUserInteractionEnabled = UserConfiguration.isNotificationEnabled
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(headerLabel)
        contentView.addSubview(notificationSoundLabel)
        contentView.addSubview(descriptionLabel)
        contentView.addGestureRecognizer(disabledTapGesture)
    }

    override func setupConstraints() {
        super.setupConstraints()

        headerLabel.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(contentView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        notificationSoundLabel.snp.makeConstraints { make in
            make.top.equalTo(headerLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(contentView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.height.equalTo(contentView.snp.width)
                .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(notificationSoundLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(contentView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(contentView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
        }
    }
}
