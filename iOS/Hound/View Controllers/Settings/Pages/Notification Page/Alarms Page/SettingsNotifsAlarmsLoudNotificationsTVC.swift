//
//  SettingsNotifsAlarmsLoudNotificationsTVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/24/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class SettingsNotifsAlarmsLoudNotificationsTVC: HoundTableViewCell {
    // MARK: - Elements

    private let headerLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Loud Alarms"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private lazy var isLoudNotificationEnabledSwitch: HoundSwitch = {
        let uiSwitch = HoundSwitch(huggingPriority: 255, compressionResistancePriority: 255)
        uiSwitch.isOn = UserConfiguration.isNotificationEnabled
        uiSwitch.addTarget(self, action: #selector(didToggleIsLoudNotificationEnabled), for: .valueChanged)
        return uiSwitch
    }()

    private lazy var disabledTapGesture: UITapGestureRecognizer = {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(showDisabledBanner))
        gesture.cancelsTouchesInView = false
        return gesture
    }()

    private let descriptionLabel: HoundLabel = {
        let label = HoundLabel()
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.secondaryColorDescLabel
        label.textColor = UIColor.secondaryLabel

        label.attributedText = {
            let message = NSMutableAttributedString(
                string: "Alarms will ring and repeatedly vibrate despite your phone being silenced, locked, or in focus mode. ",
                attributes: [.font: Constant.Visual.Font.secondaryColorDescLabel]
            )

            message.append(NSAttributedString(
                string: "If Hound is terminated, Loud Alarms will not work properly",
                attributes: [.font: Constant.Visual.Font.emphasizedSecondaryColorDescLabel]
            )
            )

            return message
        }()
        return label
    }()

    @objc private func didToggleIsLoudNotificationEnabled(_: Any) {
        let beforeUpdateIsLoudNotificationEnabled = UserConfiguration.isLoudNotificationEnabled

        UserConfiguration.isLoudNotificationEnabled = isLoudNotificationEnabledSwitch.isOn

        let body: JSONRequestBody = [Constant.Key.userConfigurationIsLoudNotificationEnabled.rawValue: .bool(UserConfiguration.isLoudNotificationEnabled)]

        UserRequest.update(
            body: body,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { responseStatus, _ in
            guard responseStatus != .failureResponse else {
                // Revert local values to previous state due to an error
                UserConfiguration.isLoudNotificationEnabled = beforeUpdateIsLoudNotificationEnabled
                self.synchronizeValues(animated: true)
                return
            }
        }
    }

    @objc private func showDisabledBanner(_: Any) {
        guard UserConfiguration.isNotificationEnabled == false else { return }
        PresentationManager.enqueueBanner(
            title: Constant.Visual.BannerText.noEditNotificationSettingsTitle,
            subtitle: Constant.Visual.BannerText.noEditNotificationSettingsSubtitle,
            style: .warning
        )
    }

    // MARK: - Properties

    static let reuseIdentifier = "SettingsNotifsAlarmsLoudNotificationsTVC"

    // MARK: - Main

    override func prepareForReuse() {
        super.prepareForReuse()
        synchronizeValues(animated: false)
    }

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        synchronizeValues(animated: false)
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    // MARK: - Functions

    /// Updates the displayed values to reflect the values stored.
    private func synchronizeValues(animated: Bool) {
        isLoudNotificationEnabledSwitch.isEnabled = UserConfiguration.isNotificationEnabled

        isLoudNotificationEnabledSwitch.setOn(UserConfiguration.isLoudNotificationEnabled, animated: animated)
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(headerLabel)
        contentView.addSubview(isLoudNotificationEnabledSwitch)
        contentView.addSubview(descriptionLabel)
        contentView.addGestureRecognizer(disabledTapGesture)
    }

    override func setupConstraints() {
        super.setupConstraints()

        // headerLabel
        headerLabel.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        // isLoudNotificationEnabledSwitch
        isLoudNotificationEnabledSwitch.snp.makeConstraints { make in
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
