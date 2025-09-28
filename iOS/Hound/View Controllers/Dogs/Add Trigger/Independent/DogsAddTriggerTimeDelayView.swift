//
//  DogsAddTriggerTimeDelayView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/8/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol DogsAddTriggerTimeDelayViewDelegate: AnyObject {
    func willDismissKeyboard()
    func didUpdateDescriptionLabel()
}

final class DogsAddTriggerTimeDelayView: HoundView {
    // MARK: - Elements

    private lazy var countdownDatePicker: HoundDatePicker = {
        let datePicker = HoundDatePicker.makePrewarmedPicker(
            mode: .countDownTimer,
            huggingPriority: 240,
            compressionResistancePriority: 240
        )
        datePicker.datePickerMode = .countDownTimer
        datePicker.minuteInterval = Constant.Development.minuteInterval
        datePicker.countDownDuration = TriggerTimeDelayComponents.Default.triggerTimeDelay
        datePicker.addTarget(self, action: #selector(didUpdateCountdown), for: .valueChanged)
        return datePicker
    }()

    @objc private func didUpdateCountdown(_: Any) {
        errorMessage = nil
        delegate?.willDismissKeyboard()
        delegate?.didUpdateDescriptionLabel()
    }

    // MARK: - Properties

    private weak var delegate: DogsAddTriggerTimeDelayViewDelegate?

    var currentComponent: TriggerTimeDelayComponents {
        TriggerTimeDelayComponents(triggerTimeDelay: countdownDatePicker.countDownDuration)
    }

    // MARK: - Setup

    func setup(
        delegate: DogsAddTriggerTimeDelayViewDelegate,
        components: TriggerTimeDelayComponents?
    ) {
        self.delegate = delegate
        if let delay = components?.triggerTimeDelay {
            countdownDatePicker.countDownDuration = delay
        }

        delegate.didUpdateDescriptionLabel()
    }

    // MARK: - Functions

    var descriptionLabelText: String {
        "Reminder will be sent \(countdownDatePicker.countDownDuration.readable(capitalizeWords: false, abbreviationLevel: .long)) after the log is added"
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        addSubview(countdownDatePicker)
    }

    override func setupConstraints() {
        super.setupConstraints()

        countdownDatePicker.snp.makeConstraints { make in
            make.top.equalToSuperview()
            make.horizontalEdges.equalToSuperview().inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalToSuperview()
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Input.megaDatePickerHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.megaDatePickerMaxHeight)
        }
    }
}
