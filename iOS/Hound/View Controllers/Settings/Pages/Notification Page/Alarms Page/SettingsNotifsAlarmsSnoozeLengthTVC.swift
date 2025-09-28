//
//  SettingsNotifsAlarmsSnoozeLengthTVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/24/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class SettingsNotifsAlarmsSnoozeLengthTVC: HoundTableViewCell {
    // MARK: - Elements

    private let headerLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 290, compressionResistancePriority: 290)
        label.text = "Alarm Snooze"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private lazy var snoozeLengthDatePicker: HoundDatePicker = {
        let datePicker = HoundDatePicker.makePrewarmedPicker(
            mode: .countDownTimer,
            huggingPriority: 280,
            compressionResistancePriority: 280
        )
        datePicker.datePickerMode = .countDownTimer
        datePicker.addTarget(self, action: #selector(didUpdateSnoozeLength), for: .valueChanged)
        return datePicker
    }()

    private lazy var disabledTapGesture: UITapGestureRecognizer = {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(showDisabledBanner))
        gesture.cancelsTouchesInView = false
        return gesture
    }()

    private let descriptionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 270, compressionResistancePriority: 270)
        label.text = "If you snooze an alarm, this is the length of time until it sounds again"
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.secondaryColorDescLabel
        label.textColor = UIColor.secondaryLabel
        return label
    }()

    @objc private func didUpdateSnoozeLength(_: Any) {
        let beforeUpdateSnoozeLength = UserConfiguration.snoozeLength

        UserConfiguration.snoozeLength = snoozeLengthDatePicker.countDownDuration

        let body: JSONRequestBody = [Constant.Key.userConfigurationSnoozeLength.rawValue: .double(UserConfiguration.snoozeLength)]

        UserRequest.update(
            body: body,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { responseStatus, _ in
            guard responseStatus != .failureResponse else {
                // Revert local values to previous state due to an error
                UserConfiguration.snoozeLength = beforeUpdateSnoozeLength
                self.synchronizeValues(animated: true)
                return
            }
        }
    }

    // MARK: - Properties

    static let reuseIdentifier = "SettingsNotifsAlarmsSnoozeLengthTVC"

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
    private func synchronizeValues(animated _: Bool) {
        snoozeLengthDatePicker.isEnabled = UserConfiguration.isNotificationEnabled

        snoozeLengthDatePicker.countDownDuration = UserConfiguration.snoozeLength

        // fixes issue with first time datepicker updates not triggering function
        DispatchQueue.main.asyncAfter(deadline: .now()) { [weak self] in
            // Avoid retaining cell while waiting to update picker
            self?.snoozeLengthDatePicker.countDownDuration = UserConfiguration.snoozeLength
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

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(headerLabel)
        contentView.addSubview(snoozeLengthDatePicker)
        contentView.addSubview(descriptionLabel)
        contentView.addGestureRecognizer(disabledTapGesture)
    }

    override func setupConstraints() {
        super.setupConstraints()

        // headerLabel
        headerLabel.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(contentView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        // snoozeLengthDatePicker
        snoozeLengthDatePicker.snp.makeConstraints { make in
            make.top.equalTo(headerLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(contentView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.height.equalTo(contentView.snp.width).multipliedBy(Constant.Constraint.Input.datePickerHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.datePickerMaxHeight)
        }

        // descriptionLabel
        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(snoozeLengthDatePicker.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(contentView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(contentView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
        }
    }
}
