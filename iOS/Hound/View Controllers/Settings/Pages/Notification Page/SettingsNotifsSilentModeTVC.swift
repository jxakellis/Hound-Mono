//
//  SettingsNotifsSilentModeTVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/24/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class SettingsNotifsSilentModeTVC: HoundTableViewCell {
    // MARK: - Elements

    private let headerLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 290, compressionResistancePriority: 300)
        label.text = "Silent Hours"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private lazy var isSilentModeEnabledSwitch: HoundSwitch = {
        let uiSwitch = HoundSwitch(huggingPriority: 300, compressionResistancePriority: 300)
        uiSwitch.isOn = UserConfiguration.isSilentModeEnabled
        uiSwitch.addTarget(self, action: #selector(didToggleIsSilentModeEnabled), for: .valueChanged)
        return uiSwitch
    }()

    private lazy var silentModeStartHoursDatePicker: HoundDatePicker = {
        let datePicker = HoundDatePicker.makePrewarmedPicker(
            style: .compact,
            mode: .time,
            huggingPriority: 280,
            compressionResistancePriority: 280
        )
        datePicker.datePickerMode = .time
        datePicker.minuteInterval = Constant.Development.minuteInterval
        datePicker.preferredDatePickerStyle = .compact
        datePicker.timeZone = Calendar.user.timeZone
        datePicker.addTarget(self, action: #selector(didUpdateSilentModeStartHours), for: .valueChanged)
        return datePicker
    }()

    private lazy var silentModeEndHoursDatePicker: HoundDatePicker = {
        let datePicker = HoundDatePicker.makePrewarmedPicker(
            style: .compact,
            mode: .time,
            huggingPriority: 270,
            compressionResistancePriority: 270
        )
        datePicker.datePickerMode = .time
        datePicker.minuteInterval = Constant.Development.minuteInterval
        datePicker.preferredDatePickerStyle = .compact
        datePicker.timeZone = Calendar.user.timeZone
        datePicker.addTarget(self, action: #selector(didUpdateSilentModeEndHours), for: .valueChanged)
        return datePicker
    }()

    private let timeRangeToLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 280, compressionResistancePriority: 280)
        label.text = "to"
        label.font = Constant.Visual.Font.primaryRegularLabel
        return label
    }()

    private let descriptionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 260, compressionResistancePriority: 260)
        label.text = "Configure a time range where you won't recieve alarm notifications (you'll still receive other types of notifications)"
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.secondaryColorDescLabel
        label.textColor = UIColor.secondaryLabel
        return label
    }()

    private lazy var disabledTapGesture: UITapGestureRecognizer = {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(showDisabledBanner))
        gesture.cancelsTouchesInView = false
        return gesture
    }()

    @objc private func showDisabledBanner(_: Any) {
        guard UserConfiguration.isNotificationEnabled == false else { return }
        PresentationManager.enqueueBanner(
            title: Constant.Visual.BannerText.noEditNotificationSettingsTitle,
            subtitle: Constant.Visual.BannerText.noEditNotificationSettingsSubtitle,
            style: .warning
        )
    }

    @objc private func didToggleIsSilentModeEnabled(_: Any) {
        let beforeUpdateIsSilentModeEnabled = UserConfiguration.isSilentModeEnabled

        UserConfiguration.isSilentModeEnabled = isSilentModeEnabledSwitch.isOn

        let body: JSONRequestBody = [Constant.Key.userConfigurationIsSilentModeEnabled.rawValue: .bool(UserConfiguration.isSilentModeEnabled)]

        // cant choose silent mode time when silent mode is disabled
        synchronizeDatePickers(animated: true)

        UserRequest.update(
            body: body,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { responseStatus, _ in
            guard responseStatus != .failureResponse else {
                // Revert local values to previous state due to an error
                UserConfiguration.isSilentModeEnabled = beforeUpdateIsSilentModeEnabled
                self.synchronizeValues(animated: true)
                return
            }
        }
    }

    @objc private func didUpdateSilentModeStartHours(_: Any) {
        let beforeUpdateSilentModeStartHour = UserConfiguration.silentModeStartHour
        let beforeUpdateSilentModeStartMinute = UserConfiguration.silentModeStartMinute

        let calendar = Calendar.user
        UserConfiguration.silentModeStartHour = calendar.component(.hour, from: silentModeStartHoursDatePicker.date)
        UserConfiguration.silentModeStartMinute = calendar.component(.minute, from: silentModeStartHoursDatePicker.date)

        let body: JSONRequestBody = [
            Constant.Key.userConfigurationSilentModeStartHour.rawValue: .int(UserConfiguration.silentModeStartHour),
            Constant.Key.userConfigurationSilentModeStartMinute.rawValue: .int(UserConfiguration.silentModeStartMinute)
        ]

        UserRequest.update(
            body: body,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { responseStatus, _ in
            guard responseStatus != .failureResponse else {
                UserConfiguration.silentModeStartHour = beforeUpdateSilentModeStartHour
                UserConfiguration.silentModeStartMinute = beforeUpdateSilentModeStartMinute
                self.synchronizeValues(animated: true)
                return
            }
        }
    }

    @objc private func didUpdateSilentModeEndHours(_: Any) {
        let beforeUpdateSilentModeEndHour = UserConfiguration.silentModeEndHour
        let beforeUpdateSilentModeEndMinute = UserConfiguration.silentModeEndMinute

        let calendar = Calendar.user
        UserConfiguration.silentModeEndHour = calendar.component(.hour, from: silentModeEndHoursDatePicker.date)
        UserConfiguration.silentModeEndMinute = calendar.component(.minute, from: silentModeEndHoursDatePicker.date)

        let body: JSONRequestBody = [
            Constant.Key.userConfigurationSilentModeEndHour.rawValue: .int(UserConfiguration.silentModeEndHour),
            Constant.Key.userConfigurationSilentModeEndMinute.rawValue: .int(UserConfiguration.silentModeEndMinute)
        ]

        UserRequest.update(
            body: body,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { responseStatus, _ in
            guard responseStatus != .failureResponse else {
                UserConfiguration.silentModeEndHour = beforeUpdateSilentModeEndHour
                UserConfiguration.silentModeEndMinute = beforeUpdateSilentModeEndMinute
                self.synchronizeValues(animated: true)
                return
            }
        }
    }

    // MARK: - Properties

    static let reuseIdentifier = "SettingsNotifsSilentModeTVC"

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
        isSilentModeEnabledSwitch.isEnabled = UserConfiguration.isNotificationEnabled
        isSilentModeEnabledSwitch.setOn(UserConfiguration.isSilentModeEnabled, animated: animated)
        synchronizeDatePickers(animated: animated)
    }

    private func synchronizeDatePickers(animated: Bool) {
        silentModeStartHoursDatePicker.isEnabled = UserConfiguration.isNotificationEnabled && UserConfiguration.isSilentModeEnabled
        silentModeEndHoursDatePicker.isEnabled = UserConfiguration.isNotificationEnabled && UserConfiguration.isSilentModeEnabled

        let calendar = Calendar.user
        silentModeStartHoursDatePicker.setDate(
            calendar.date(
                bySettingHour: UserConfiguration.silentModeStartHour,
                minute: UserConfiguration.silentModeStartMinute,
                second: 0, of: Date()
            ) ?? Date(),
            animated: animated
        )
        silentModeEndHoursDatePicker.setDate(
            calendar.date(
                bySettingHour: UserConfiguration.silentModeEndHour,
                minute: UserConfiguration.silentModeEndMinute,
                second: 0, of: Date()
            ) ?? Date(),
            animated: animated
        )
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(headerLabel)
        contentView.addSubview(isSilentModeEnabledSwitch)
        contentView.addSubview(silentModeStartHoursDatePicker)
        contentView.addSubview(timeRangeToLabel)
        contentView.addSubview(silentModeEndHoursDatePicker)
        contentView.addSubview(descriptionLabel)
        contentView.addGestureRecognizer(disabledTapGesture)
    }

    override func setupConstraints() {
        super.setupConstraints()

        headerLabel.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        isSilentModeEnabledSwitch.snp.makeConstraints { make in
            make.centerY.equalTo(headerLabel.snp.centerY)
            make.leading.equalTo(headerLabel.snp.trailing).offset(Constant.Constraint.Spacing.contentIntraHori)
            make.trailing.equalTo(contentView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset * 2.0)
        }

        silentModeStartHoursDatePicker.snp.makeConstraints { make in
            make.top.equalTo(headerLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.height.equalTo(contentView.snp.width).multipliedBy(Constant.Constraint.Input.segmentedHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.segmentedMaxHeight)
            make.width.equalTo(silentModeStartHoursDatePicker.snp.height).multipliedBy(2.75)
        }

        timeRangeToLabel.snp.makeConstraints { make in
            make.leading.equalTo(silentModeStartHoursDatePicker.snp.trailing).offset(Constant.Constraint.Spacing.contentIntraHori)
            make.centerY.equalTo(silentModeStartHoursDatePicker.snp.centerY)
            make.height.equalTo(silentModeStartHoursDatePicker.snp.height)
        }

        silentModeEndHoursDatePicker.snp.makeConstraints { make in
            make.leading.equalTo(timeRangeToLabel.snp.trailing).offset(Constant.Constraint.Spacing.contentIntraHori)
            make.trailing.lessThanOrEqualTo(contentView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.centerY.equalTo(silentModeStartHoursDatePicker.snp.centerY)
            make.height.equalTo(silentModeStartHoursDatePicker.snp.height)
            make.width.equalTo(silentModeStartHoursDatePicker.snp.width)
        }

        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(silentModeStartHoursDatePicker.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(contentView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(contentView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
        }
    }
}
