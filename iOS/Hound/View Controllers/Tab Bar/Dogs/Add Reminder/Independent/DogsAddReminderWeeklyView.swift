//
//  DogsAddReminderWeeklyView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/28/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol DogsAddReminderWeeklyViewDelegate: AnyObject {
    func willDismissKeyboard()
}

final class DogsAddReminderWeeklyView: HoundView {
    // MARK: - Elements

    lazy var weekdayStack: HoundStackView = {
        let stack = HoundStackView()
        for button in weekdayButtons {
            stack.addArrangedSubview(button)
        }
        stack.axis = .horizontal
        stack.alignment = .center
        stack.distribution = .equalSpacing
        return stack
    }()

    private lazy var sundayButton: HoundButton = {
        let button = HoundButton()
        button.staticCornerRadius = nil
        button.setImage(UIImage(systemName: "s.circle.fill"), for: .normal)
        applyWeekdayButtonStyle(button)
        return button
    }()

    private lazy var mondayButton: HoundButton = {
        let button = HoundButton()
        button.staticCornerRadius = nil
        button.setImage(UIImage(systemName: "m.circle.fill"), for: .normal)
        applyWeekdayButtonStyle(button)
        return button
    }()

    private lazy var tuesdayButton: HoundButton = {
        let button = HoundButton()
        button.staticCornerRadius = nil
        button.setImage(UIImage(systemName: "t.circle.fill"), for: .normal)
        applyWeekdayButtonStyle(button)
        return button
    }()

    private lazy var wednesdayButton: HoundButton = {
        let button = HoundButton()
        button.staticCornerRadius = nil
        button.setImage(UIImage(systemName: "w.circle.fill"), for: .normal)
        applyWeekdayButtonStyle(button)
        return button
    }()

    private lazy var thursdayButton: HoundButton = {
        let button = HoundButton()
        button.staticCornerRadius = nil
        button.setImage(UIImage(systemName: "t.circle.fill"), for: .normal)
        applyWeekdayButtonStyle(button)
        return button
    }()

    private lazy var fridayButton: HoundButton = {
        let button = HoundButton()
        button.staticCornerRadius = nil
        button.setImage(UIImage(systemName: "f.circle.fill"), for: .normal)
        applyWeekdayButtonStyle(button)
        return button
    }()

    private lazy var saturdayButton: HoundButton = {
        let button = HoundButton()
        button.staticCornerRadius = nil
        button.setImage(UIImage(systemName: "s.circle.fill"), for: .normal)
        applyWeekdayButtonStyle(button)
        return button
    }()

    private lazy var timeOfDayDatePicker: HoundDatePicker = {
        let datePicker = HoundDatePicker.makePrewarmedPicker(
            style: .wheels,
            mode: .time,
            huggingPriority: 240,
            compressionResistancePriority: 240
        )
        datePicker.datePickerMode = .time
        datePicker.minuteInterval = Constant.Development.minuteInterval
        datePicker.preferredDatePickerStyle = .wheels

        datePicker.date = Date.roundDate(targetDate: Date(), roundingInterval: Double(60 * datePicker.minuteInterval), roundingMethod: .up)

        datePicker.addTarget(self, action: #selector(didUpdateTimeOfDay), for: .valueChanged)

        return datePicker
    }()

    @objc private func didToggleWeekdayButton(_ sender: Any) {
        delegate?.willDismissKeyboard()

        guard let senderButton = sender as? HoundButton else { return }

        senderButton.isUserInteractionEnabled = false
        UIView.transition(
            with: senderButton,
            duration: Constant.Visual.Animation.selectSingleElement,
            options: .transitionCrossDissolve,
            animations: {
                if senderButton.tag == Constant.Visual.ViewTag.weekdayEnabled {
                    self.disableWeekdayButton(senderButton)
                }
                else {
                    self.enabledWeekdayButton(senderButton)
                }
            },
            completion: { _ in
                senderButton.isUserInteractionEnabled = true
            }
        )

        if !currentWeekdays.isEmpty {
            weekdayStack.errorMessage = nil
        }
    }

    @objc private func didUpdateTimeOfDay(_: Any) {
        delegate?.willDismissKeyboard()
    }

    // MARK: - Properties

    private weak var delegate: DogsAddReminderWeeklyViewDelegate?

    private(set) var currentTimeZone: TimeZone = .current

    private var weekdayButtons: [HoundButton] {
        return [sundayButton, mondayButton, tuesdayButton, wednesdayButton, thursdayButton, fridayButton, saturdayButton]
    }

    private var currentWeekdays: [Weekday] {
        var days: [Weekday] = []

        for button in weekdayButtons {
            guard button.tag == Constant.Visual.ViewTag.weekdayEnabled else {
                continue
            }

            days.append(valueForWeekdayButton(button))
        }

        return days
    }

    /// The weekly component represented by the current UI state.
    var currentComponent: WeeklyComponents? {
        guard !currentWeekdays.isEmpty else { return nil }
        let calendar = Calendar.fromZone(currentTimeZone)
        let comps = calendar.dateComponents([.hour, .minute], from: timeOfDayDatePicker.date)
        let hour = comps.hour ?? WeeklyComponents.Default.zonedHour
        let minute = comps.minute ?? WeeklyComponents.Default.zonedMinute

        let component = WeeklyComponents(zonedHour: hour, zonedMinute: minute)
        _ = component.setZonedWeekdays(currentWeekdays)
        return component
    }

    // MARK: - Setup

    func setup(
        delegate: DogsAddReminderWeeklyViewDelegate,
        components: WeeklyComponents?,
        timeZone: TimeZone
    ) {
        self.delegate = delegate
        currentTimeZone = timeZone
        timeOfDayDatePicker.timeZone = timeZone

        if let components {
            let calendar = Calendar.fromZone(currentTimeZone)
            var dateComponents = calendar.dateComponents([.year, .month, .day], from: Date())
            dateComponents.hour = components.zonedHour
            dateComponents.minute = components.zonedMinute
            dateComponents.second = 0
            dateComponents.timeZone = timeZone
            timeOfDayDatePicker.date = calendar.date(from: dateComponents) ?? timeOfDayDatePicker.date

            for button in weekdayButtons {
                let value = valueForWeekdayButton(button)
                if components.zonedWeekdays.contains(value) {
                    enabledWeekdayButton(button)
                }
                else {
                    disableWeekdayButton(button)
                }
            }
        }
        else {
            weekdayButtons.forEach { enabledWeekdayButton($0) }
        }
    }

    func updateDisplayedTimeZone(_ newTimeZone: TimeZone) {
        guard newTimeZone.identifier != currentTimeZone.identifier else { return }

        let calendar = Calendar.fromZone(currentTimeZone)
        let oldComps = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: timeOfDayDatePicker.date)
        let day = oldComps.day ?? 1
        let hour = oldComps.hour ?? 0
        let minute = oldComps.minute ?? 0

        let converted = currentTimeZone.convert(
            day: day,
            hour: hour,
            minute: minute,
            to: newTimeZone,
            referenceDate: timeOfDayDatePicker.date
        )

        var newComps = DateComponents()
        newComps.year = oldComps.year
        newComps.month = oldComps.month
        newComps.day = converted.day
        newComps.hour = converted.hour
        newComps.minute = converted.minute
        newComps.second = 0
        newComps.timeZone = newTimeZone

        if let newDate = calendar.date(from: newComps) {
            timeOfDayDatePicker.timeZone = newTimeZone
            timeOfDayDatePicker.date = newDate
        }

        let newWeekdays = currentTimeZone.convert(
            weekdays: currentWeekdays,
            hour: hour,
            minute: minute,
            to: newTimeZone,
            referenceDate: timeOfDayDatePicker.date
        )
        for button in weekdayButtons {
            let value = valueForWeekdayButton(button)
            if newWeekdays.contains(value) {
                enabledWeekdayButton(button)
            }
            else {
                disableWeekdayButton(button)
            }
        }

        currentTimeZone = newTimeZone
    }

    // MARK: - Functions

    private func applyWeekdayButtonStyle(_ button: HoundButton) {
        button.staticCornerRadius = nil
        disableWeekdayButton(button)
        button.addTarget(self, action: #selector(didToggleWeekdayButton), for: .touchUpInside)
    }

    private func enabledWeekdayButton(_ button: HoundButton) {
        button.tag = Constant.Visual.ViewTag.weekdayEnabled
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .systemBackground))
    }

    private func disableWeekdayButton(_ button: HoundButton) {
        button.tag = Constant.Visual.ViewTag.weekdayDisabled
        button.applyStyle(.icon(tintColor: .systemGray4, backgroundCircleTintColor: .systemBackground))
    }

    private func valueForWeekdayButton(_ button: HoundButton) -> Weekday {
        switch button {
        case sundayButton: return .sunday
        case mondayButton: return .monday
        case tuesdayButton: return .tuesday
        case wednesdayButton: return .wednesday
        case thursdayButton: return .thursday
        case fridayButton: return .friday
        case saturdayButton: return .saturday
        default:
            HoundLogger.UI.components.error("DogsAddReminderWeeklyView.valueForWeekdayButton: Unrecognized weekday button")
            return .sunday
        }
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        addSubview(weekdayStack)
        addSubview(timeOfDayDatePicker)
    }

    override func setupConstraints() {
        super.setupConstraints()

        weekdayStack.snp.makeConstraints { make in
            make.top.equalTo(self.snp.top)
            make.leading.equalTo(self.snp.leading)
            make.trailing.equalTo(self.snp.trailing)
        }

        for button in weekdayButtons {
            button.snp.makeConstraints { make in
                make.width.equalTo(button.snp.height)
                make.height.equalTo(self.snp.width)
                    .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                    .priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            }
        }

        timeOfDayDatePicker.snp.makeConstraints { make in
            make.top.equalTo(weekdayStack.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.bottom.equalTo(self.snp.bottom)
            make.leading.equalTo(self.snp.leading)
            make.trailing.equalTo(self.snp.trailing)
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Input.megaDatePickerHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.megaDatePickerMaxHeight)
        }
    }
}
