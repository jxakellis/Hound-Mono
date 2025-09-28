//
//  SettingsNotifsCategoriesReminderTVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/24/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class SettingsNotifsCategoriesReminderTVC: HoundTableViewCell {
    // MARK: - Elements

    private let headerLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Reminder"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private let descriptionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 230, compressionResistancePriority: 230)
        label.font = Constant.Visual.Font.secondaryColorDescLabel
        label.textColor = UIColor.secondaryLabel
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false

        label.attributedText = {
            let message = NSMutableAttributedString(
                string: "Recieve notifications about any of your family's reminders. ",
                attributes: [.font: Constant.Visual.Font.secondaryColorDescLabel]
            )

            message.append(NSAttributedString(
                string: "Notifications are also customizable for each individual reminder",
                attributes: [.font: Constant.Visual.Font.emphasizedSecondaryColorDescLabel]
            )
            )

            message.append(NSAttributedString(
                string: " Examples include: a reminder's alarm sounding",
                attributes: [.font: Constant.Visual.Font.secondaryColorDescLabel]
            )
            )

            return message
        }()

        return label
    }()

    private lazy var isReminderNotificationEnabledSwitch: HoundSwitch = {
        let uiSwitch = HoundSwitch(huggingPriority: 255, compressionResistancePriority: 255)
        uiSwitch.isOn = true
        uiSwitch.addTarget(self, action: #selector(didToggleIsReminderNotificationEnabled), for: .valueChanged)
        return uiSwitch
    }()

    private lazy var disabledTapGesture: UITapGestureRecognizer = {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(showDisabledBanner))
        gesture.cancelsTouchesInView = false
        return gesture
    }()

    @objc private func didToggleIsReminderNotificationEnabled(_: Any) {
        let beforeUpdatesReminderNotificationEnabled = UserConfiguration.isReminderNotificationEnabled

        UserConfiguration.isReminderNotificationEnabled = isReminderNotificationEnabledSwitch.isOn

        let body: JSONRequestBody = [Constant.Key.userConfigurationIsReminderNotificationEnabled.rawValue: .bool(UserConfiguration.isReminderNotificationEnabled)]

        UserRequest.update(
            body: body,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { [weak self] responseStatus, _ in
            // Capture weak self so the cell isn't held in memory if the request outlives it
            guard responseStatus != .failureResponse else {
                // Revert local values to previous state due to an error
                UserConfiguration.isReminderNotificationEnabled = beforeUpdatesReminderNotificationEnabled
                self?.synchronizeValues(animated: true)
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

    static let reuseIdentifier = "SettingsNotifsCategoriesReminderTVC"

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
        isReminderNotificationEnabledSwitch.isEnabled = UserConfiguration.isNotificationEnabled

        isReminderNotificationEnabledSwitch.setOn(UserConfiguration.isReminderNotificationEnabled, animated: animated)
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(headerLabel)
        contentView.addSubview(isReminderNotificationEnabledSwitch)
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

        // isReminderNotificationEnabledSwitch
        isReminderNotificationEnabledSwitch.snp.makeConstraints { make in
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
