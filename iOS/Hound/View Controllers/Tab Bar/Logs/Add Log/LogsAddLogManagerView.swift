//
//  LogsAddLogManagerView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol LogsAddLogManagerViewDelegate: AnyObject {
    func scrollDescendantViewToVisibleIfNeeded(_ view: UIView)
    func prepareForLiveActivityStop()
}

enum LogsAddLogDropDownTypes: HoundDropDownType {
    case parentDog
    case logActionType
    case logUnit
    case logStartDate
    case logEndDate
    case logAttribute(logAttributeTypeId: Int)

    var rawValue: String {
        switch self {
        case .parentDog: return "DropDownParentDog"
        case .logActionType: return "DropDownLogAction"
        case .logUnit: return "DropDownLogUnit"
        case .logStartDate: return "DropDownLogStartDate"
        case .logEndDate: return "DropDownLogEndDate"
        case let .logAttribute(id):
            return "DropDownLogAttribute:\(id)"
        }
    }

    init?(rawValue: String) {
        switch true {
        case rawValue == "DropDownParentDog": self = .parentDog
        case rawValue == "DropDownLogAction": self = .logActionType
        case rawValue == "DropDownLogUnit": self = .logUnit
        case rawValue == "DropDownLogStartDate": self = .logStartDate
        case rawValue == "DropDownLogEndDate": self = .logEndDate
        default:
            // Parse dynamic attribute ids
            if rawValue.hasPrefix("DropDownLogAttribute:"),
               let id = Int(rawValue.split(separator: ":").last ?? "") {
                self = .logAttribute(logAttributeTypeId: id)
            }
            else {
                return nil
            }
        }
    }
}

final class LogsAddLogManagerView: HoundView,
    UIGestureRecognizerDelegate,
    UITextFieldDelegate,
    UITextViewDelegate,
    HoundDropDownDataSource,
    HoundDropDownManagerDelegate {
    // MARK: - UIGestureRecognizerDelegate

    func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        return true
    }

    // MARK: - UITextFieldDelegate

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField.isEqual(logCustomActionNameTextField) {
            showNextRequiredDropDown(animated: true)
        }
        dismissKeyboard()
        return false
    }

    func textFieldDidBeginEditing(_ textField: UITextField) {
        delegate?.scrollDescendantViewToVisibleIfNeeded(textField)
    }

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        if textField.isEqual(logCustomActionNameTextField) {
            return processLogCustomActionNameTextField(shouldChangeCharactersIn: range, replacementString: string)
        }
        else if textField.isEqual(logNumberOfLogUnitsTextField) {
            return processLogNumberOfLogUnitsTextField(shouldChangeCharactersIn: range, replacementString: string)
        }

        return false
    }

    private func processLogCustomActionNameTextField(shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        guard let currentText = logCustomActionNameTextField.text, let stringRange = Range(range, in: currentText) else {
            return true
        }

        let updatedText = currentText.replacingCharacters(in: stringRange, with: string)

        return updatedText.count <= Constant.Length.Log.customActionName
    }

    private func processLogNumberOfLogUnitsTextField(shouldChangeCharactersIn newRange: NSRange, replacementString newString: String) -> Bool {
        guard let previousText = logNumberOfLogUnitsTextField.text, let newStringRange = Range(newRange, in: previousText) else {
            return true
        }

        var updatedText = previousText.replacingCharacters(in: newStringRange, with: newString)

        // The user can delete whatever they want. We only want to check when they add a character
        guard updatedText.count > previousText.count else {
            return true
        }

        // when a user inputs number of logs, it should not have a grouping separator, e.g. 12,345.67 should just be 12345.67
        updatedText = updatedText.replacingOccurrences(of: Locale.current.groupingSeparator ?? ",", with: "")

        // number of logs units is a decimal so it can only contain 0-9 and a period (also technically a , for countries that use that instead of a .)
        let decimalSeparator: Character = Locale.current.decimalSeparator?.first ?? "."

        var acceptableCharacters = "0123456789"
        acceptableCharacters.append(decimalSeparator)

        var containsInvalidCharacter = false
        for character in updatedText where acceptableCharacters.firstIndex(of: character) == nil {
            containsInvalidCharacter = true
        }
        guard containsInvalidCharacter == false else {
            return false
        }

        // MARK: Verify period/command count

        let occurancesOfDecimalSeparator = {
            var count = 0
            for char in updatedText where char == decimalSeparator {
                count += 1
            }
            return count
        }()

        if occurancesOfDecimalSeparator > 1 {
            // If updated text has more than one period/comma, it will be an invalid decimal number
            return false
        }

        // MARK: Verify number of digits after period or comma

        let maxComponentsBeforeDecimalSeparator = 5
        let maxComponentsAfterDecimalSeparator = 2
        let splitText = updatedText.split(separator: decimalSeparator)

        if occurancesOfDecimalSeparator == 0, let component = splitText.first {
            // e.g. text is "xxx" with no separator
            if component.count > maxComponentsBeforeDecimalSeparator {
                return false
            }
        }
        else if splitText.count == 1, let component = splitText.first {
            // e.g. text is either "xx." or ".xx" with the separator at the exact from or end
            if updatedText.last == decimalSeparator {
                // e.g. text is "xx."
                if component.count > maxComponentsBeforeDecimalSeparator {
                    return false
                }
            }
            else if updatedText.first == decimalSeparator {
                // e.g. text is ".xx"
                if component.count > maxComponentsAfterDecimalSeparator {
                    return false
                }
            }
        }
        else if splitText.count == 2 {
            // e.g. text is "123.456" with separator in the middle
            if let componentBeforeDecimalSeparator = splitText[safe: 0] {
                // "123"
                // We only want to allow five numbers before the decimal place
                if componentBeforeDecimalSeparator.count > maxComponentsBeforeDecimalSeparator {
                    return false
                }
            }
            if let componentAfterDecimalSeparator = splitText[safe: 1] {
                // "456"
                if componentAfterDecimalSeparator.count > maxComponentsAfterDecimalSeparator {
                    return false
                }
            }
        }

        // At the end of the function, update the text field's text to the updated text
        // and manually trigger any listeners since returning false prevents the normal
        // editingChanged control event from firing. Without this, dynamic UI elements
        // such as the logUnitLabel would not update when characters are added.
        logNumberOfLogUnitsTextField.text = updatedText
        didUpdateLogNumberOfLogUnits()

        // Return false because we manually set the text field's text
        return false
    }

    // MARK: - UITextViewDelegate

    func textViewDidBeginEditing(_ textView: UITextView) {
        delegate?.scrollDescendantViewToVisibleIfNeeded(textView)
    }

    func textViewDidChange(_ textView: UITextView) {
        if textView.isEqual(logNoteTextView) {
            persistLiveActivityDataIfNeeded()
            scheduleDidUpdateInitialValuesIfNeeded()
        }
    }

    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        let currentText = textView.text ?? ""
        guard let stringRange = Range(range, in: currentText) else { return false }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: text)
        return updatedText.count <= Constant.Length.Log.note
    }

    // MARK: - Elements

    // MARK: familyMemberLabel

    private lazy var familyMemberHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Logged by"
        return label
    }()

    private lazy var familyMemberLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 285, compressionResistancePriority: 285)
        label.applyStyle(.borderThinGray)
        // only for showing family member, not actually editable
        label.isEnabled = false
        label.shouldInsetText = true
        return label
    }()

    private lazy var familyMemberDescriptionLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.secondaryColorDescLabel
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        return label
    }()

    private lazy var familyMemberStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(familyMemberHeaderLabel)
        stack.addArrangedSubview(familyMemberLabel)
        stack.addArrangedSubview(familyMemberDescriptionLabel)
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        return stack
    }()

    // MARK: parentDogLabel

    private lazy var parentDogHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        // label.text set in setup
        return label
    }()

    private lazy var parentDogLabel: HoundLabel = {
        let label = HoundLabel()
        label.applyStyle(.borderThinGray)
        label.placeholder = "Select a pet (or pets)..."
        label.shouldInsetText = true

        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(dropDownManager.showHideDropDownGesture(identifier: LogsAddLogDropDownTypes.parentDog, delegate: self))
        dropDownManager.register(identifier: .parentDog, label: label, autoscroll: .always)

        return label
    }()

    private lazy var parentDogStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(parentDogHeaderLabel)
        stack.addArrangedSubview(parentDogLabel)
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        return stack
    }()

    // MARK: logActionLabel

    private lazy var logActionHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "What action did you perform?"
        return label
    }()

    private lazy var logActionLabel: HoundLabel = {
        let label = HoundLabel()
        label.applyStyle(.borderThinGray)
        label.placeholder = "Select an action..."
        label.shouldInsetText = true
        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(dropDownManager.showHideDropDownGesture(identifier: .logActionType, delegate: self))
        dropDownManager.register(identifier: .logActionType, label: label, autoscroll: .always)

        return label
    }()

    private lazy var logActionStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(logActionHeaderLabel)
        stack.addArrangedSubview(logActionLabel)
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        return stack
    }()

    // MARK: logCustomActionNameTextField

    private lazy var logCustomActionNameHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "What would you like to call this action?"
        return label
    }()

    private lazy var logCustomActionNameTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.delegate = self
        textField.applyStyle(.borderThinGray)
        textField.placeholder = "Add a custom name... (optional)"
        textField.shouldInsetText = true
        textField.autocapitalizationType = .words
        textField.textContentType = .none
        textField.addTarget(self, action: #selector(didUpdateLogCustomActionName), for: .editingChanged)
        return textField
    }()

    private lazy var logCustomActionNameStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(logCustomActionNameHeaderLabel)
        stack.addArrangedSubview(logCustomActionNameTextField)
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        return stack
    }()

    // MARK: logStartDate

    private lazy var logStartDateHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "When did it happen?"
        return label
    }()

    private lazy var logStartDateLabel: HoundLabel = {
        let label = HoundLabel()
        label.applyStyle(.borderThinGray)
        label.placeholder = "Select a start date..."
        label.shouldInsetText = true
        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(dropDownManager.showHideDropDownGesture(identifier: .logStartDate, delegate: self))
        dropDownManager.register(identifier: .logStartDate, label: label, autoscroll: .always)

        return label
    }()

    private lazy var logStartDatePicker: HoundDatePicker = {
        let datePicker = HoundDatePicker.makePrewarmedPicker(style: .wheels)
        datePicker.datePickerMode = .dateAndTime
        datePicker.minuteInterval = 1
        datePicker.preferredDatePickerStyle = .wheels

        datePicker.addTarget(self, action: #selector(didUpdateLogStartDate), for: .valueChanged)

        return datePicker
    }()

    private lazy var liveActivityStartButton: HoundButton = {
        let button = HoundButton(huggingPriority: 300, compressionResistancePriority: 300)
        button.staticCornerRadius = nil

        // Configuration must be set before assigning an SF Symbol image so scaling logic in HoundButton can apply the correct
        // symbol size. Setting configuration afterward overrides the symbol configuration and causes oversized icons.
        var configuration = UIButton.Configuration.plain()
        configuration.contentInsets = .zero
        button.configuration = configuration

        button.setImage(UIImage(systemName: "stopwatch"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBackground, backgroundCircleTintColor: .systemBlue))
        button.addTarget(self, action: #selector(didTouchUpInsideStartLiveActivity), for: .touchUpInside)
        return button
    }()

    private lazy var logStartDateRowStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        stack.addArrangedSubview(logStartDateLabel)
        stack.addArrangedSubview(liveActivityStartButton)
        return stack
    }()

    private lazy var nestedLogStartDateStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(logStartDateRowStack)
        stack.addArrangedSubview(logStartDatePicker)
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        return stack
    }()

    private lazy var liveActivityView: LogsAddLogLiveActivityView = {
        let view = LogsAddLogLiveActivityView()
        view.isHidden = true
        view.onStop = { [weak self] in
            guard let self else { return }
            self.delegate?.prepareForLiveActivityStop()
            self.persistLiveActivityData()
            _ = LiveActivityManager.shared.stop()
        }
        return view
    }()

    private lazy var logStartDateAndLiveActivityStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(logStartDateHeaderLabel)
        stack.addArrangedSubview(liveActivityView)
        stack.addArrangedSubview(nestedLogStartDateStack)
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        return stack
    }()

    // MARK: skipMatchingReminders

    private lazy var skipMatchingRemindersHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Skip Upcoming Reminders"
        label.numberOfLines = 0
        return label
    }()

    private lazy var skipMatchingRemindersSwitch: HoundSwitch = {
        let uiSwitch = HoundSwitch(huggingPriority: 300, compressionResistancePriority: 300)
        uiSwitch.isOn = true
        uiSwitch.addTarget(self, action: #selector(didToggleSkipMatchingReminders), for: .valueChanged)
        return uiSwitch
    }()

    private lazy var skipMatchingRemindersRowStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = Constant.Constraint.Spacing.absoluteHoriInset
        stack.addArrangedSubview(skipMatchingRemindersHeaderLabel)

        let trailingPaddingView = HoundView()
        let paddedSwitchStack = HoundStackView(arrangedSubviews: [skipMatchingRemindersSwitch, trailingPaddingView])
        paddedSwitchStack.axis = .horizontal
        paddedSwitchStack.spacing = 0
        trailingPaddingView.snp.makeConstraints { make in
            make.width.equalTo(Constant.Constraint.Spacing.absoluteHoriInset)
            make.height.equalTo(skipMatchingRemindersSwitch.snp.height)
        }
        stack.addArrangedSubview(paddedSwitchStack)

        return stack
    }()

    private lazy var skipMatchingRemindersDescriptionLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.secondaryColorDescLabel
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.adjustsFontSizeToFitWidth = false
        return label
    }()

    private lazy var skipMatchingRemindersStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        stack.addArrangedSubview(skipMatchingRemindersRowStack)
        stack.addArrangedSubview(skipMatchingRemindersDescriptionLabel)
        stack.isHidden = true
        return stack
    }()

    // MARK: logEndDate

    private lazy var logEndDateHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "When did it end?"
        return label
    }()

    private lazy var logEndDateLabel: HoundLabel = {
        let label = HoundLabel()
        label.applyStyle(.borderThinGray)
        label.placeholder = "Select an end date... (optional)"
        label.shouldInsetText = true
        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(dropDownManager.showHideDropDownGesture(identifier: .logEndDate, delegate: self))
        dropDownManager.register(identifier: .logEndDate, label: label, autoscroll: .always)

        return label
    }()

    private lazy var logEndDatePicker: HoundDatePicker = {
        let datePicker = HoundDatePicker.makePrewarmedPicker(style: .wheels)
        datePicker.datePickerMode = .dateAndTime
        datePicker.minuteInterval = 1
        datePicker.preferredDatePickerStyle = .wheels

        datePicker.addTarget(self, action: #selector(didUpdateLogEndDate), for: .valueChanged)

        return datePicker
    }()

    private lazy var nestedLogEndDateStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(logEndDateLabel)
        stack.addArrangedSubview(logEndDatePicker)
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        return stack
    }()

    private lazy var logEndDateStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(logEndDateHeaderLabel)
        stack.addArrangedSubview(nestedLogEndDateStack)
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        return stack
    }()

    // MARK: logUnit

    private lazy var logUnitHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        return label
    }()

    private lazy var logNumberOfLogUnitsTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.delegate = self
        textField.applyStyle(.borderThinGray)
        textField.placeholder = "0" + (Locale.current.decimalSeparator ?? ".") + "0"

        textField.textAlignment = .center
        textField.keyboardType = .decimalPad

        textField.addTarget(self, action: #selector(didUpdateLogNumberOfLogUnits), for: .editingChanged)

        textField.autocapitalizationType = .none
        textField.textContentType = .none

        return textField
    }()

    private lazy var logUnitLabel: HoundLabel = {
        let label = HoundLabel()
        label.applyStyle(.borderThinGray)
        label.placeholder = "Select a unit... (optional)"
        label.shouldInsetText = true
        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(dropDownManager.showHideDropDownGesture(identifier: .logUnit, delegate: self))
        dropDownManager.register(identifier: .logUnit, label: label, autoscroll: .always)

        return label
    }()

    private lazy var nestedLogUnitStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(logNumberOfLogUnitsTextField)
        stack.addArrangedSubview(logUnitLabel)
        stack.axis = .horizontal
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        return stack
    }()

    private lazy var logUnitStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(logUnitHeaderLabel)
        stack.addArrangedSubview(nestedLogUnitStack)
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        return stack
    }()

    // MARK: logAttributeValue

    private struct LogAttributeUI {
        let stack: HoundStackView
        let label: HoundLabel
    }

    private var logAttributeUIByTypeId: [Int: LogAttributeUI] = [:]
    /// This holds each of the stacks for every logAttributeOptionType that is valid for the given log action type
    private lazy var logAttributesStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        stack.isHidden = true
        return stack
    }()

    // MARK: logNote

    private lazy var logNoteHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Anything else?"
        return label
    }()

    private lazy var logNoteTextView: HoundTextView = {
        let textView = HoundTextView()
        textView.delegate = self
        textView.textColor = UIColor.label
        textView.applyStyle(.borderThinGray)
        textView.placeholder = "Add any notes... (optional)"
        return textView
    }()

    private lazy var logNoteStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(logNoteHeaderLabel)
        stack.addArrangedSubview(logNoteTextView)
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        return stack
    }()

    private lazy var stackView: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(familyMemberStack)
        stack.addArrangedSubview(parentDogStack)
        stack.addArrangedSubview(logActionStack)
        stack.addArrangedSubview(logCustomActionNameStack)
        stack.addArrangedSubview(logStartDateAndLiveActivityStack)
        stack.addArrangedSubview(logEndDateStack)
        stack.addArrangedSubview(skipMatchingRemindersStack)
        stack.addArrangedSubview(logAttributesStack)
        stack.addArrangedSubview(logUnitStack)
        stack.addArrangedSubview(logNoteStack)
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        return stack
    }()

    private lazy var dropDownManager = HoundDropDownManager<LogsAddLogDropDownTypes>(rootView: self, dataSource: self, delegate: self)

    @objc private func didUpdateLogStartDate(_: Any) {
        // By updating selectedLogStartDate, it can invalidate the quick time select options in the open drop down.
        // If a user then selects an invalid option, it will lead to incorrect data or crashing.
        dropDownManager.hide(identifier: .logEndDate, animated: true)
        selectedLogStartDate = logStartDatePicker.date
        dismissKeyboard()
    }

    @objc private func didUpdateLogEndDate(_: Any) {
        // By updating selectedLogEndDate, it can invalidate the quick time select options in the open drop down.
        // If a user then selects an invalid option, it will lead to incorrect data or crashing.
        dropDownManager.hide(identifier: .logStartDate, animated: true)
        selectedLogEndDate = logEndDatePicker.date
        dismissKeyboard()
    }

    @objc func didUpdateLogNumberOfLogUnits() {
        // When the user enters a number into log units, it could update the plurality of the logUnitLabel
        // (e.g. no number but "pills" then the user enters 1 so "pills" should become "pill").
        // So by setting logUnitTypeSelected it updates logUnitLabel.
        updateDynamicUIElements()
        persistLiveActivityDataIfNeeded()
        notifyDidUpdateInitialValuesIfNeeded()
    }

    @objc private func didUpdateLogCustomActionName(_: Any) {
        persistLiveActivityDataIfNeeded()
        scheduleDidUpdateInitialValuesIfNeeded()
        updateMatchingReminders(shouldAnimateStack: true)
    }

    @objc private func didTouchUpInsideStartLiveActivity(_: Any) {
        guard let action = selectedLogAction, action.supportsEndDate else {
            HoundLogger.UI.logs.error("LogsAddLogManagerView.didTouchUpInsideStartLiveActivity: log action missing or does not support end date")
            return
        }
        let startLiveActivity = { [weak self] in
            guard let self else { return }
            self.beginLiveActivity(for: action)
        }

        if LiveActivityManager.shared.isActive {
            presentLiveActivityReplacementAlert(confirmHandler: startLiveActivity)
            return
        }

        startLiveActivity()
    }

    private func beginLiveActivity(for action: LogActionType) {
        HoundLogger.UI.logs.debug("LogsAddLogManagerView.beginLiveActivity: starting live activity for action \(action.logActionTypeId)")
        LiveActivityManager.shared.start(
            logActionType: action,
            dogUUIDs: selectedDogUUIDs,
            logCustomActionName: logCustomActionNameTextField.text,
            logUnitType: selectedLogUnitType,
            logNumberOfLogUnits: LogUnitType.convertStringToDouble(logNumberOfLogUnits: logNumberOfLogUnitsTextField.text),
            logAttributeOptionTypeSelections: selectedOptionIdByAttributeTypeId,
            logNote: logNoteTextView.text
        )
        setManagingLiveActivitySession(LiveActivityManager.shared.isActive)
    }

    private func presentLiveActivityReplacementAlert(confirmHandler: @escaping () -> Void) {
        let alertController = HoundConfirmationAlertController(
            style: .custom(
                defaultTitle: "Replace Live Activity?",
                defaultMessage: "You already have another live activity in progress. Starting a new live activity will remove the current one",
                confirmActionTitle: "Replace",
                confirmActionStyle: .destructive
            ),
            confirmHandler: {
                LiveActivityManager.shared.cancel()
                confirmHandler()
            }
        )

        PresentationManager.enqueueViewController(alertController)
    }

    private func handleLiveActivityLogActionSelectionChange(previousLogAction: LogActionType?, newLogAction: LogActionType) {
        guard previousLogAction?.logActionTypeId != newLogAction.logActionTypeId else { return }
        guard isApplyingLiveActivityData == false,
              isManagingLiveActivitySession,
              LiveActivityManager.shared.isActive
        else {
            return
        }

        if newLogAction.supportsEndDate == false {
            LiveActivityManager.shared.cancel()
            return
        }

        let customActionName = newLogAction.allowsCustom ? logCustomActionNameTextField.text : nil

        LiveActivityManager.shared.update(
            logActionType: newLogAction,
            logCustomActionName: customActionName
        )
    }

    @objc private func liveActivityDidStop(_ notification: Notification) {
        guard isManagingLiveActivitySession else {
            HoundLogger.UI.logs.debug("LogsAddLogManagerView.liveActivityDidStop: ignoring stop, not managing live activity session")
            return
        }

        guard let data = notification.userInfo?["data"] as? LiveActivityManager.LiveActivityData else {
            HoundLogger.UI.logs.debug("LogsAddLogManagerView.liveActivityDidStop: no data")
            setManagingLiveActivitySession(false)
            return
        }
        HoundLogger.UI.logs.debug("LogsAddLogManagerView.liveActivityDidStop: applying live activity data")
        applyLiveActivityData(data)
        setManagingLiveActivitySession(false)
    }

    func setManagingLiveActivitySession(_ isManaging: Bool) {
        isManagingLiveActivitySession = isManaging
        if isManaging {
            HoundLogger.UI.logs.debug("LogsAddLogManagerView.setManagingLiveActivitySession: binding to live activity session")
            configureForLiveActivityIfNeeded()
        }
        else {
            HoundLogger.UI.logs.debug("LogsAddLogManagerView.setManagingLiveActivitySession: unbinding from live activity session")
            toggleLiveActivityUI(isLive: false)
        }
    }

    func configureForLiveActivityIfNeeded() {
        guard isManagingLiveActivitySession else {
            HoundLogger.UI.logs.debug("LogsAddLogManagerView.configureForLiveActivityIfNeeded: not managing live activity session")
            toggleLiveActivityUI(isLive: false)
            return
        }

        if let session = LiveActivityManager.shared.session {
            HoundLogger.UI.logs.debug("LogsAddLogManagerView.configureForLiveActivityIfNeeded: active session")
            applyLiveActivityData(session)
            toggleLiveActivityUI(isLive: true)
        }
        else {
            HoundLogger.UI.logs.debug("LogsAddLogManagerView.configureForLiveActivityIfNeeded: no active session")
            toggleLiveActivityUI(isLive: false)
        }
    }

    func applyLiveActivityData(_ data: LiveActivityManager.LiveActivityData) {
        isApplyingLiveActivityData = true
        defer {
            isApplyingLiveActivityData = false
        }
        logCreatedFromReminder = nil
        selectedDogUUIDs = data.dogUUIDs
        selectedOptionIdByAttributeTypeId = data.logAttributeOptionTypeSelections
        selectedLogAction = data.logActionType
        logCustomActionNameTextField.text = data.logCustomActionName
        selectedLogUnitType = data.logUnitType
        if let num = data.logNumberOfLogUnits {
            logNumberOfLogUnitsTextField.text = LogUnitType.readableRoundedNumUnits(logNumberOfLogUnits: num)
        }
        else {
            logNumberOfLogUnitsTextField.text = nil
        }
        logNoteTextView.text = data.logNote
        selectedLogStartDate = data.startDate
        selectedLogEndDate = data.endDate
        updateDynamicUIElements()
        parentDogLabel.errorMessage = nil
        logActionLabel.errorMessage = nil
        logStartDateLabel.errorMessage = nil
        logStartDatePicker.errorMessage = nil
        logEndDateLabel.errorMessage = nil
        logEndDatePicker.errorMessage = nil
    }

    private func toggleLiveActivityUI(isLive: Bool) {
        isLiveActivityActive = isLive
        if isLive, let session = LiveActivityManager.shared.session {
            liveActivityView.configure(startDate: session.startDate)
        }
        updateDynamicUIElements()
    }

    func persistLiveActivityData() {
        guard isManagingLiveActivitySession, LiveActivityManager.shared.isActive else { return }
        LiveActivityManager.shared.update(
            dogUUIDs: selectedDogUUIDs,
            logCustomActionName: logCustomActionNameTextField.text,
            logUnitType: selectedLogUnitType,
            logNumberOfLogUnits: LogUnitType.convertStringToDouble(logNumberOfLogUnits: logNumberOfLogUnitsTextField.text),
            logAttributeOptionTypeSelections: selectedOptionIdByAttributeTypeId,
            logNote: logNoteTextView.text
        )
    }

    private func persistLiveActivityDataIfNeeded() {
        guard isApplyingLiveActivityData == false else { return }
        persistLiveActivityData()
    }

    // MARK: - Properties

    private weak var delegate: LogsAddLogManagerViewDelegate?

    private(set) var isManagingLiveActivitySession = false
    private var isLiveActivityActive = false
    private var dogManager: DogManager = .init()
    private var logToUpdate: Log?
    private var initialDogUUIDs: [UUID] = []
    private var initialLog: Log?
    private var logCreatedFromReminder: UUID?
    private var hasRegisteredLiveActivityStopObserver = false
    private var isApplyingLiveActivityData = false
    private var isSettingInitialValues: Bool = false

    var didUpdateInitialValuesHandler: (() -> Void)?

    private var familyHasAtLeastOneLog: Bool {
        dogManager.dogs.contains { !$0.logManager.dogLogs.isEmpty }
    }

    private(set) var matchingRemindersToSkip: [(UUID, Reminder)] = []

    var shouldSkipMatchingReminders: Bool {
        if logToUpdate != nil {
            return false
        }
        if logCreatedFromReminder != nil {
            return !matchingRemindersToSkip.isEmpty
        }
        guard !matchingRemindersToSkip.isEmpty else { return false }
        return skipMatchingRemindersSwitch.isOn
    }

    func constructLog(showErrorIfFailed: Bool) -> (log: Log, dogUUIDs: [UUID])? {
        guard let log: Log = logToUpdate != nil ? logToUpdate?.copy() as? Log : Log() else {
            return nil
        }

        if let logCreatedFromReminder {
            // important to track this for dog triggers
            log.logCreatedByReminderUUID = logCreatedFromReminder
        }

        guard selectedDogUUIDs.count >= 1 else {
            if showErrorIfFailed {
                HapticsManager.notification(.error)
                parentDogLabel.errorMessage = Constant.Error.LogError.parentDogMissing
            }
            return nil
        }

        guard let selectedLogAction else {
            if showErrorIfFailed {
                if !logActionLabel.isHiddenInStackHierarchy() {
                    HapticsManager.notification(.error)
                    logActionLabel.errorMessage = Constant.Error.LogError.logActionMissing
                }
            }
            return nil
        }
        log.setLogActionType(selectedLogAction.logActionTypeId)
        log.setLogCustomActionName(logCustomActionNameTextField.text)
        guard let selectedLogStartDate else {
            if showErrorIfFailed {
                if !logStartDateLabel.isHiddenInStackHierarchy() {
                    logStartDateLabel.errorMessage = Constant.Error.LogError.logStartDateMissing
                }
                if !logStartDatePicker.isHiddenInStackHierarchy() {
                    logStartDatePicker.errorMessage = Constant.Error.LogError.logStartDateMissing
                }
                HapticsManager.notification(.error)
            }
            return nil
        }

        if let selectedLogEndDate, selectedLogEndDate < selectedLogStartDate {
            if showErrorIfFailed {
                if !logStartDateLabel.isHiddenInStackHierarchy() {
                    logStartDateLabel.errorMessage = Constant.Error.LogError.logStartTooLate
                }
                if !logStartDatePicker.isHiddenInStackHierarchy() {
                    logStartDatePicker.errorMessage = Constant.Error.LogError.logStartTooLate
                }
                if !logEndDateLabel.isHiddenInStackHierarchy() {
                    logEndDateLabel.errorMessage = Constant.Error.LogError.logEndTooEarly
                }
                if !logEndDatePicker.isHiddenInStackHierarchy() {
                    logEndDatePicker.errorMessage = Constant.Error.LogError.logEndTooEarly
                }
                HapticsManager.notification(.error)
            }
            return nil
        }
        let endDateToUse = selectedLogAction.supportsEndDate ? selectedLogEndDate : nil
        log.setLogDate(logStartDate: selectedLogStartDate, logEndDate: endDateToUse)

        let logNumberOfUnits: Double? = {
            let rawLogUnitString = logNumberOfLogUnitsTextField.text
            let converted = LogUnitType.convertStringToDouble(logNumberOfLogUnits: rawLogUnitString)
            if selectedLogUnitType != nil {
                if let converted {
                    return converted
                }
                if rawLogUnitString?.isEmpty ?? true {
                    return 0.0
                }
                return nil
            }
            return converted
        }()
        log.setLogUnit(
            logUnitTypeId: selectedLogUnitType?.logUnitTypeId,
            logNumberOfLogUnits: logNumberOfUnits
        )

        let selectedAttributeValues: [LogAttributeValue] = selectedOptionIdByAttributeTypeId
            .sorted(by: { $0.key < $1.key })
            .map { typeId, optionId in
                let existingValue = log.attributeValues.first { $0.logAttributeTypeId == typeId && $0.valueType == .option && $0.logAttributeOptionTypeId == optionId }
                return LogAttributeValue(
                    attributeValueId: existingValue?.attributeValueId,
                    logAttributeTypeId: typeId,
                    valueType: .option,
                    logAttributeOptionTypeId: optionId
                )
            }
        log.setAttributeValues(selectedAttributeValues)
        log.setLogNote(logNoteTextView.text)

        return (log, selectedDogUUIDs)
    }

    var didUpdateInitialValues: Bool {
        guard let initialLog else {
            // creating new log right now, so return true
            return true
        }

        guard let newLog = constructLog(showErrorIfFailed: false) else {
            // new log has invalid settings so show warning abt exiting
            // we have an initialLog, so user HAS to be editing, and if newLog couldn't be saved then user input an invalid setting
            return false
        }

        if initialDogUUIDs != newLog.1 { return true }

        return initialLog != newLog.0
    }

    private var selectedDogUUIDs: [UUID] = [] {
        didSet {
            if !selectedDogUUIDs.isEmpty {
                parentDogLabel.errorMessage = nil
            }
            parentDogLabel.text = {
                guard !selectedDogUUIDs.isEmpty else {
                    // If no parent dog selected, leave text blank so placeholder displays
                    return nil
                }

                // If only one dog selected, show that dog's name
                if selectedDogUUIDs.count == 1,
                   let lastRemainingDogUUID = self.selectedDogUUIDs.first,
                   let lastRemainingDog = dogManager.dogs.first(where: { $0.dogUUID == lastRemainingDogUUID }) {
                    return lastRemainingDog.dogName
                }
                // If multiple but not all dogs selected, show "Multiple"
                else if selectedDogUUIDs.count > 1, selectedDogUUIDs.count < dogManager.dogs.count {
                    return "Multiple"
                }
                // If all dogs selected, show "All"
                else if selectedDogUUIDs.count == dogManager.dogs.count {
                    return "All"
                }

                return nil
            }()
            persistLiveActivityDataIfNeeded()
            notifyDidUpdateInitialValuesIfNeeded()
            updateMatchingReminders(shouldAnimateStack: !isSettingInitialValues)
        }
    }

    private var availableLogActions: [(LogActionType, String?)] = []
    private var selectedLogAction: LogActionType? {
        didSet {
            if selectedLogAction != nil {
                logActionLabel.errorMessage = nil
            }
            // READ ME BEFORE CHANGING CODE BELOW: this is for the label for the logActionType dropdown,
            // so we only want the names to be the defaults. I.e. if our log is "Custom" with "someCustomActionName",
            // the logActionLabel should only show "Custom" and then the logCustomActionNameTextField should be "someCustomActionName".
            logActionLabel.text = selectedLogAction?.convertToReadableName(customActionName: nil, includeMatchingEmoji: true)

            // If log action changed to something where the current logUnit is no longer valid, clear selectedLogUnitType
            if let selected = selectedLogAction {
                let validUnits = selected.associatedLogUnitTypes
                if let currentUnit = selectedLogUnitType, !validUnits.contains(currentUnit) {
                    selectedLogUnitType = nil
                }
            }
            else {
                selectedLogUnitType = nil
            }

            if selectedLogAction?.supportsEndDate == false {
                selectedLogEndDate = nil
                isShowingLogEndDatePicker = false
            }

            updateMatchingReminders(shouldAnimateStack: !isSettingInitialValues)
            rebuildLogAttributesUI()
            updateDynamicUIElements()
            persistLiveActivityDataIfNeeded()
            notifyDidUpdateInitialValuesIfNeeded()
        }
    }

    private var selectedLogUnitType: LogUnitType? {
        didSet {
            persistLiveActivityDataIfNeeded()
            notifyDidUpdateInitialValuesIfNeeded()
        }
    }

    private var availableLogStartDateOptions: [TimeAgoQuickSelect] = []
    private var selectedLogStartDate: Date? {
        didSet {
            defer {
                persistLiveActivityDataIfNeeded()
            }
            // If start date is after end date, update end date and clear errors
            if let start = selectedLogStartDate, let end = selectedLogEndDate, start > end {
                selectedLogEndDate = start
                updateLogStartEndDateErrors()
            }

            guard let start = selectedLogStartDate else {
                logStartDateLabel.text = nil
                notifyDidUpdateInitialValuesIfNeeded()
                return
            }
            updateLogStartEndDateErrors()

            logStartDateLabel.text = formatDateRelativeToNow(start, addExtraAtForToday: false)
            logStartDatePicker.date = start
            notifyDidUpdateInitialValuesIfNeeded()
        }
    }

    private var isShowingLogStartDatePicker = false {
        didSet {
            if isShowingLogStartDatePicker {
                if isShowingLogEndDatePicker {
                    isShowingLogEndDatePicker = false
                }
                logStartDatePicker.date = selectedLogStartDate
                    ?? Date.roundDate(
                        targetDate: Date(),
                        roundingInterval: Double(60 * logStartDatePicker.minuteInterval),
                        roundingMethod: .toNearestOrAwayFromZero
                    )
                selectedLogStartDate = logStartDatePicker.date
            }
            updateDynamicUIElements()
        }
    }

    private var availableLogEndDateOptions: [AfterTimeQuickSelect] = []
    private var selectedLogEndDate: Date? {
        didSet {
            defer {
                persistLiveActivityDataIfNeeded()
            }
            // Ensure end date is not before start date
            if let end = selectedLogEndDate, let start = selectedLogStartDate, end < start {
                selectedLogStartDate = end
                updateLogStartEndDateErrors()
            }
            guard let end = selectedLogEndDate else {
                logEndDateLabel.text = nil
                notifyDidUpdateInitialValuesIfNeeded()
                return
            }
            updateLogStartEndDateErrors()

            logEndDateLabel.text = formatDateRelativeToNow(end, addExtraAtForToday: false)
            logEndDatePicker.date = end
            notifyDidUpdateInitialValuesIfNeeded()
        }
    }

    private var isShowingLogEndDatePicker = false {
        didSet {
            if isShowingLogEndDatePicker {
                if isShowingLogStartDatePicker {
                    isShowingLogStartDatePicker = false
                }
                logEndDatePicker.date = selectedLogEndDate
                    ?? Date.roundDate(
                        targetDate: Date(),
                        roundingInterval: Double(60 * logEndDatePicker.minuteInterval),
                        roundingMethod: .toNearestOrAwayFromZero
                    )
                selectedLogEndDate = logEndDatePicker.date
            }
            updateDynamicUIElements()
        }
    }

    private var selectedOptionIdByAttributeTypeId: [Int: Int] = [:] {
        didSet {
            persistLiveActivityDataIfNeeded()
            notifyDidUpdateInitialValuesIfNeeded()
        }
    }

    private var didAutoOpenInitialDropdown = false

    // MARK: - Main

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Setup

    func setup(
        delegate: LogsAddLogManagerViewDelegate,
        dogManager: DogManager,
        dogUUIDToUpdate: UUID?,
        logToUpdate: Log?
    ) {
        isSettingInitialValues = true
        defer { isSettingInitialValues = false }

        self.delegate = delegate
        self.dogManager = dogManager
        self.logToUpdate = logToUpdate
        initialLog = logToUpdate?.copy() as? Log
        didAutoOpenInitialDropdown = false

        resetForNewConfiguration()
        setManagingLiveActivitySession(false)

        if hasRegisteredLiveActivityStopObserver == false {
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(liveActivityDidStop(_:)),
                name: LiveActivityManager.didStopNotification,
                object: nil
            )
            hasRegisteredLiveActivityStopObserver = true
        }

        if let dogUUIDToUpdate {
            selectedDogUUIDs = [dogUUIDToUpdate]
            initialDogUUIDs = [dogUUIDToUpdate]
            // parent dog is set once log is created
            parentDogLabel.isEnabled = false
        }
        else {
            // If the family only has one dog, then force the parent dog selected to be that single dog.
            // Otherwise, leave list empty so user must select.
            if dogManager.dogs.count == 1, let uuid = dogManager.dogs.first?.dogUUID {
                selectedDogUUIDs = [uuid]
                initialDogUUIDs = [uuid]
            }
            else {
                selectedDogUUIDs = []
                initialDogUUIDs = []
            }

            parentDogLabel.isEnabled = dogManager.dogs.count != 1
        }

        parentDogHeaderLabel.text = logToUpdate != nil ? "Pet taken care of"
            : dogManager.dogs.count <= 1
            ? "Which pet did you take care of?"
            : "Which pet(s) did you take care of?"

        familyMemberLabel.text = FamilyInformation.findFamilyMember(userId: logToUpdate?.logCreatedBy)?.displayFullName
        familyMemberDescriptionLabel.text = {
            guard let logToUpdate else {
                return ""
            }

            var text = "Logged \(formatDateRelativeToNow(logToUpdate.logCreated, addExtraAtForToday: true))"

            let modifiedDate = logToUpdate.logLastModified
            let modifiedBy = FamilyInformation.findFamilyMember(userId: logToUpdate.logLastModifiedBy)?.displayFullName

            if modifiedDate != nil || modifiedBy != nil {
                text += ". Last Modified"
                if let modifiedDate {
                    text += " \(formatDateRelativeToNow(modifiedDate, addExtraAtForToday: true))"
                }
                if let modifiedBy {
                    text += " by \(modifiedBy)"
                }
            }
            return text
        }()

        availableLogActions = {
            var options: [(LogActionType, String?)] = []
            for type in GlobalTypes.shared.logActionTypes {
                options.append((type, nil))
                let matching = LocalConfiguration.localPreviousLogCustomActionNames.filter { $0.logActionTypeId == type.logActionTypeId }
                for prev in matching {
                    options.append((type, prev.logCustomActionName))
                }
            }
            return options
        }()

        selectedLogAction = logToUpdate?.logActionType
        logCustomActionNameTextField.text = logToUpdate?.logCustomActionName

        let convertedLogUnits: (LogUnitType, Double)? = {
            guard let unitType = logToUpdate?.logUnitType,
                  let numberOfUnits = logToUpdate?.logNumberOfLogUnits
            else {
                return nil
            }
            return LogUnitTypeConverter.convert(
                logUnitType: unitType,
                numberOfLogUnits: numberOfUnits,
                toTargetSystem: UserConfiguration.measurementSystem
            )
        }()

        selectedLogUnitType = convertedLogUnits?.0
        logNumberOfLogUnitsTextField.text = LogUnitType.readableRoundedNumUnits(logNumberOfLogUnits: convertedLogUnits?.1)

        selectedLogStartDate = logToUpdate?.logStartDate
        availableLogStartDateOptions = {
            // If selectedLogEndDate is nil, all options are valid
            guard let endDate = selectedLogEndDate else {
                return TimeAgoQuickSelect.allCases
            }
            return TimeAgoQuickSelect.optionsOccurringBeforeDate(
                startingPoint: Date(),
                occurringOnOrBefore: endDate
            )
        }()

        selectedLogEndDate = {
            guard let logToUpdate, logToUpdate.logActionType.supportsEndDate else { return nil }
            return logToUpdate.logEndDate
        }()
        availableLogEndDateOptions = {
            // If selectedLogStartDate is nil, all options are valid
            guard let start = logToUpdate?.logStartDate else {
                return AfterTimeQuickSelect.allCases
            }
            return AfterTimeQuickSelect.optionsOccurringAfterDate(
                startingPoint: Date(),
                occurringOnOrAfter: start
            )
        }()

        if let existing = logToUpdate?.attributeValues {
            for value in existing where value.valueType == .option {
                selectedOptionIdByAttributeTypeId[value.logAttributeTypeId] = value.logAttributeOptionTypeId
            }
        }

        logNoteTextView.text = logToUpdate?.logNote

        rebuildLogAttributesUI()
        updateDynamicUIElements()
        refreshSkipMatchingReminderUI(shouldAnimate: false)
    }

    private func resetForNewConfiguration() {
        dropDownManager.hide(identifier: .parentDog, animated: false)
        dropDownManager.hide(identifier: .logActionType, animated: false)
        dropDownManager.hide(identifier: .logStartDate, animated: false)
        dropDownManager.hide(identifier: .logEndDate, animated: false)
        dropDownManager.hide(identifier: .logUnit, animated: false)

        logCreatedFromReminder = nil
        selectedOptionIdByAttributeTypeId = [:]
        selectedLogUnitType = nil
        selectedLogStartDate = nil
        selectedLogEndDate = nil
        availableLogStartDateOptions = TimeAgoQuickSelect.allCases
        availableLogEndDateOptions = AfterTimeQuickSelect.allCases
        let roundedNow = Date.roundDate(
            targetDate: Date(),
            roundingInterval: Double(60 * logStartDatePicker.minuteInterval),
            roundingMethod: .toNearestOrAwayFromZero
        )
        logStartDatePicker.date = roundedNow
        logEndDatePicker.date = roundedNow
        isShowingLogStartDatePicker = false
        isShowingLogEndDatePicker = false
        selectedDogUUIDs = []
        initialDogUUIDs = []
        selectedLogAction = nil
        logCustomActionNameTextField.text = nil
        logNumberOfLogUnitsTextField.text = nil
        logNoteTextView.text = nil

        skipMatchingRemindersSwitch.setOn(true, animated: false)
        matchingRemindersToSkip = []
        refreshSkipMatchingReminderUI(shouldAnimate: false)

        parentDogLabel.errorMessage = nil
        logActionLabel.errorMessage = nil
        logStartDateLabel.errorMessage = nil
        logStartDatePicker.errorMessage = nil
        logEndDateLabel.errorMessage = nil
        logEndDatePicker.errorMessage = nil
    }

    /// Prefill the view with initial values when creating a log from an alarm.
    func prefill(reminderUUID: UUID, dogUUID: UUID, logActionType: LogActionType, logStartDate: Date) {
        setManagingLiveActivitySession(false)
        logCreatedFromReminder = reminderUUID
        selectedDogUUIDs = [dogUUID]
        initialDogUUIDs = [dogUUID]
        selectedLogAction = logActionType
        selectedLogStartDate = logStartDate
        updateDynamicUIElements()
        updateMatchingReminders(shouldAnimateStack: false)
    }

    // MARK: - Functions

    private func updateDynamicUIElements() {
        let familyMemberIsHidden = logToUpdate == nil
        if familyMemberStack.isHidden != familyMemberIsHidden {
            familyMemberStack.isHidden = familyMemberIsHidden
            remakeFamilyMemberConstraints()
        }

        let customActionNameIsHidden = selectedLogAction == nil || !(selectedLogAction?.allowsCustom ?? false)
        if logCustomActionNameStack.isHidden != customActionNameIsHidden {
            logCustomActionNameStack.isHidden = customActionNameIsHidden
            remakeCustomActionNameConstraints()
        }

        var shouldRemakeStartConstraints = false
        var shouldRemakeEndConstraints = false

        let nestedStartHidden = isLiveActivityActive
        if nestedLogStartDateStack.isHidden != nestedStartHidden {
            nestedLogStartDateStack.isHidden = nestedStartHidden
            shouldRemakeStartConstraints = true
        }

        let liveActivityViewHidden = !isLiveActivityActive
        if liveActivityView.isHidden != liveActivityViewHidden {
            liveActivityView.isHidden = liveActivityViewHidden
            shouldRemakeStartConstraints = true
        }

        let liveStartButtonHidden = !(selectedLogAction?.supportsEndDate ?? false)
            || isLiveActivityActive
            || isShowingLogStartDatePicker
        if liveActivityStartButton.isHidden != liveStartButtonHidden {
            liveActivityStartButton.isHidden = liveStartButtonHidden
            shouldRemakeStartConstraints = true
        }

        if isLiveActivityActive {
            if !logStartDateLabel.isHidden || !logStartDatePicker.isHidden {
                logStartDateLabel.isHidden = true
                logStartDatePicker.isHidden = true
                shouldRemakeStartConstraints = true
            }
        }
        else if logStartDateLabel.isHidden != isShowingLogStartDatePicker || logStartDatePicker.isHidden != !isShowingLogStartDatePicker {
            logStartDateLabel.isHidden = isShowingLogStartDatePicker
            logStartDatePicker.isHidden = !isShowingLogStartDatePicker
            shouldRemakeStartConstraints = true
        }

        let logEndDateStackHiddenDueToAction = selectedLogAction == nil || !(selectedLogAction?.supportsEndDate ?? false)
        let logEndDateStackHidden = logEndDateStackHiddenDueToAction || isLiveActivityActive
        if logEndDateStack.isHidden != logEndDateStackHidden {
            logEndDateStack.isHidden = logEndDateStackHidden
            shouldRemakeEndConstraints = true
        }

        if isLiveActivityActive {
            if !logEndDateLabel.isHidden || !logEndDatePicker.isHidden {
                logEndDateLabel.isHidden = true
                logEndDatePicker.isHidden = true
                shouldRemakeEndConstraints = true
            }
        }
        else if logEndDateLabel.isHidden != isShowingLogEndDatePicker || logEndDatePicker.isHidden != !isShowingLogEndDatePicker {
            logEndDateLabel.isHidden = isShowingLogEndDatePicker
            logEndDatePicker.isHidden = !isShowingLogEndDatePicker
            shouldRemakeEndConstraints = true
        }

        let newLogUnitText = selectedLogUnitType?.pluralReadableValueNoNumUnits(
            logNumberOfLogUnits: LogUnitType.convertStringToDouble(
                logNumberOfLogUnits: logNumberOfLogUnitsTextField.text
            )
        )
        if logUnitLabel.text != newLogUnitText {
            UIView.transition(
                with: logUnitLabel,
                duration: Constant.Visual.Animation.selectSingleElement,
                options: .transitionCrossDissolve
            ) {
                self.logUnitLabel.text = newLogUnitText
            }
        }
        else {
            logUnitLabel.text = newLogUnitText
        }

        let shouldEnableLogUnits = selectedLogAction != nil
        if logUnitLabel.isEnabled != shouldEnableLogUnits {
            UIView.transition(
                with: logUnitLabel,
                duration: Constant.Visual.Animation.selectSingleElement,
                options: .transitionCrossDissolve
            ) {
                self.logUnitLabel.isEnabled = shouldEnableLogUnits
            }
        }
        else {
            logUnitLabel.isEnabled = shouldEnableLogUnits
        }
        logNumberOfLogUnitsTextField.isEnabled = shouldEnableLogUnits

        let newLogUnitHeaderText: String = {
            if let unit = selectedLogUnitType {
                if unit.isUnitMass {
                    return "How much?"
                }
                if unit.isUnitVolume {
                    return "How much?"
                }
                if unit.isUnitLength {
                    return "How far?"
                }
                if unit.isUnitTemperature {
                    return "What temperature?"
                }
                return "How many?"
            }

            guard let units = selectedLogAction?.associatedLogUnitTypes, !units.isEmpty else {
                return "How many?"
            }

            if units.allSatisfy({ $0.isUnitMass }) {
                return "How much?"
            }
            if units.allSatisfy({ $0.isUnitVolume }) {
                return "How much?"
            }
            if units.allSatisfy({ $0.isUnitLength }) {
                return "How far?"
            }
            if units.allSatisfy({ $0.isUnitTemperature }) {
                return "What temperature?"
            }
            return "How many?"
        }()
        if logUnitHeaderLabel.text != newLogUnitHeaderText {
            UIView.transition(
                with: logUnitHeaderLabel,
                duration: Constant.Visual.Animation.selectSingleElement,
                options: .transitionCrossDissolve
            ) {
                self.logUnitHeaderLabel.text = newLogUnitHeaderText
            }
        }
        else {
            logUnitHeaderLabel.text = newLogUnitHeaderText
        }

        let logUnitIsHidden = selectedLogAction != nil && (selectedLogAction?.associatedLogUnitTypes.isEmpty ?? true)
        if logUnitStack.isHidden != logUnitIsHidden {
            UIView.transition(
                with: logUnitStack,
                duration: Constant.Visual.Animation.showOrHideSingleElement,
                options: [.transitionCrossDissolve, .showHideTransitionViews]
            ) {
                self.logUnitStack.isHidden = logUnitIsHidden
            }
            remakeLogUnitConstraints()
        }

        refreshSkipMatchingReminderUI(shouldAnimate: false)

        if shouldRemakeStartConstraints {
            remakeStartDateConstraints()
        }
        if shouldRemakeEndConstraints {
            remakeEndDateConstraints()
        }

        performAnimatedLayoutIfNeeded(
            duration: Constant.Visual.Animation.moveMultipleElements,
            usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
            initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
            options: .curveEaseInOut
        )

        showLiveActivityHintBubbleIfNeeded()
    }

    private func showLiveActivityHintBubbleIfNeeded() {
        guard familyHasAtLeastOneLog else { return }
        guard logToUpdate == nil else { return }
        guard LocalConfiguration.localHasUsedLiveActivity == false else { return }
        guard liveActivityStartButton.isHiddenInStackHierarchy() == false else { return }

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            guard self.window != nil else { return }
            guard self.familyHasAtLeastOneLog else { return }
            guard self.logToUpdate == nil else { return }
            guard LocalConfiguration.localHasUsedLiveActivity == false else { return }
            guard self.liveActivityStartButton.isHiddenInStackHierarchy() == false else { return }
            HintBubbleManager.shared.showIfNeeded(
                .liveActivity,
                for: self.liveActivityStartButton,
                style: .blue,
                dismiss: .tapAnywhere,
                placement: .above
            )
        }
    }

    private func updateLogStartEndDateErrors() {
        if selectedLogStartDate != nil && (logStartDateLabel.errorMessage == Constant.Error.LogError.logStartDateMissing || logStartDatePicker.errorMessage == Constant.Error.LogError.logStartDateMissing) {
            logStartDateLabel.errorMessage = nil
            logStartDatePicker.errorMessage = nil
        }

        guard let end = selectedLogEndDate, let start = selectedLogStartDate else {
            // if 1 or both missing, then impossible to be conflicting
            if logStartDateLabel.errorMessage == Constant.Error.LogError.logStartTooLate || logStartDatePicker.errorMessage == Constant.Error.LogError.logStartTooLate {
                logStartDateLabel.errorMessage = nil
                logStartDatePicker.errorMessage = nil
            }
            if logEndDateLabel.errorMessage == Constant.Error.LogError.logEndTooEarly || logEndDatePicker.errorMessage == Constant.Error.LogError.logEndTooEarly {
                logEndDateLabel.errorMessage = nil
                logEndDatePicker.errorMessage = nil
            }
            return
        }

        // only clear errors if fixed
        guard start <= end else {
            return
        }

        if logStartDateLabel.errorMessage == Constant.Error.LogError.logStartTooLate || logStartDatePicker.errorMessage == Constant.Error.LogError.logStartTooLate {
            logStartDateLabel.errorMessage = nil
            logStartDatePicker.errorMessage = nil
        }
        if logEndDateLabel.errorMessage == Constant.Error.LogError.logEndTooEarly || logEndDatePicker.errorMessage == Constant.Error.LogError.logEndTooEarly {
            logEndDateLabel.errorMessage = nil
            logEndDatePicker.errorMessage = nil
        }
    }

    private func formatDateRelativeToNow(_ date: Date, addExtraAtForToday: Bool) -> String {
        let extraAt = addExtraAtForToday ? "at " : ""
        if Calendar.user.isDateInToday(date) {
            // If the start date is today, show only time
            // 7:53 AM
            return extraAt + date.houndFormatted(.formatStyle(date: .omitted, time: .shortened), displayTimeZone: UserConfiguration.timeZone)
        }
        else if Calendar.user.isDateInYesterday(date) {
            // If the start date is yesterday, show "Yesterday at 7:53 AM"
            return "Yesterday at " + date.houndFormatted(.formatStyle(date: .omitted, time: .shortened), displayTimeZone: UserConfiguration.timeZone)
        }
        else if Calendar.user.isDateInTomorrow(date) {
            // If the start date is tomorrow, show "Tomorrow at 7:53 AM"
            return "Tomorrow at " + date.houndFormatted(.formatStyle(date: .omitted, time: .shortened), displayTimeZone: UserConfiguration.timeZone)
        }
        else {
            // If start date is not today, show month/day and possibly year
            let yearOfStart = Calendar.user.component(.year, from: date)
            let currentYear = Calendar.user.component(.year, from: Date())
            return date.houndFormatted(.template(yearOfStart == currentYear ? "MMMMdhma" : "MMMMdyyyyhma"), displayTimeZone: UserConfiguration.timeZone)
        }
    }

    private func rebuildLogAttributesUI() {
        logAttributeUIByTypeId.removeAll()
        logAttributesStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        guard let action = selectedLogAction else {
            logAttributesStack.isHidden = true
            return
        }

        let logAttributeTypes = action.associatedLogAttributeTypes

        guard !logAttributeTypes.isEmpty else {
            logAttributesStack.isHidden = true
            return
        }

        for logAttributeType in logAttributeTypes {
            // Only dropdown-backed attributes (options). Text/number/boolean/datetime could get their own controls.
            guard logAttributeType.valueType == .option else { continue }

            let header = HoundLabel()
            header.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
            header.textColor = .label
            header.text = logAttributeType.readableValue

            let value = HoundLabel()
            value.applyStyle(.borderThinGray)
            value.placeholder = "Select a value... (optional)"
            value.shouldInsetText = true

            if let selectedLogAttributeOptionTypeId = selectedOptionIdByAttributeTypeId[logAttributeType.logAttributeTypeId] {
                let logAttributeOptionType = LogAttributeOptionType.find(logAttributeOptionTypeId: selectedLogAttributeOptionTypeId)
                value.text = logAttributeOptionType.readableValue
            }

            // Register this label with its own unique identifier
            let identifier: LogsAddLogDropDownTypes = .logAttribute(logAttributeTypeId: logAttributeType.logAttributeTypeId)
            value.isUserInteractionEnabled = true
            value.addGestureRecognizer(dropDownManager.showHideDropDownGesture(identifier: identifier, delegate: self))
            dropDownManager.register(identifier: identifier, label: value, autoscroll: .always)

            let row = HoundStackView()
            row.axis = .vertical
            row.spacing = Constant.Constraint.Spacing.contentTightIntraVert
            row.addArrangedSubview(header)
            row.addArrangedSubview(value)

            logAttributesStack.addArrangedSubview(row)
            logAttributeUIByTypeId[logAttributeType.logAttributeTypeId] = LogAttributeUI(stack: row, label: value)

            value.snp.makeConstraints { make in
                make.height.equalTo(self.snp.width)
                    .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                    .priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            }
        }

        logAttributesStack.isHidden = logAttributeUIByTypeId.isEmpty
    }

    @discardableResult
    func maybeAutoOpenInitialDropdownIfNeeded() -> Bool {
        guard !didAutoOpenInitialDropdown else { return true }

        superview?.layoutIfNeeded()
        layoutIfNeeded()

        guard bounds.width > .zero, bounds.height > .zero else { return false }

        // open without animation to avoid visual jump
        showNextRequiredDropDown(animated: false)
        didAutoOpenInitialDropdown = true
        return true
    }

    // MARK: - Drop Down Handling

    @objc func didTapScreen(sender: UITapGestureRecognizer) {
        dropDownManager.hideDropDownIfNotTapped(sender: sender)
        if let senderView = sender.view {
            let point = sender.location(in: senderView)
            if let deepestTouchedView = senderView.hitTest(point, with: nil), !deepestTouchedView.isDescendant(of: logCustomActionNameTextField), !deepestTouchedView.isDescendant(of: logNumberOfLogUnitsTextField) {
                dismissKeyboard()
            }
        }
    }

    /// Determine and show the next required dropdown in the log creation flow
    func showNextRequiredDropDown(animated: Bool) {
        if selectedDogUUIDs.isEmpty {
            willShowDropDown(LogsAddLogDropDownTypes.parentDog, animated: animated)
        }
        else if selectedLogAction == nil {
            willShowDropDown(LogsAddLogDropDownTypes.logActionType, animated: animated)
        }
        else if selectedLogStartDate == nil, !isShowingLogStartDatePicker {
            willShowDropDown(LogsAddLogDropDownTypes.logStartDate, animated: animated)
        }
    }

    func willShowDropDown(_ identifier: any HoundDropDownType, animated: Bool) {
        guard let type = identifier as? LogsAddLogDropDownTypes else { return }
        // If showing start date and only "custom" and "now" are valid, show picker
        if type == .logStartDate, availableLogStartDateOptions.count <= 1 {
            isShowingLogStartDatePicker = true
            return
        }
        // If showing end date and only "custom" is valid, show picker
        if type == .logEndDate, availableLogEndDateOptions.count <= 1 {
            isShowingLogEndDatePicker = true
            return
        }

        let numberOfRows: CGFloat = {
            switch type {
            case .parentDog:
                return CGFloat(dogManager.dogs.count)
            case .logActionType:
                return CGFloat(availableLogActions.count)
            case .logUnit:
                guard let selected = selectedLogAction else { return 0.0 }
                return CGFloat(selected.associatedLogUnitTypes.count)
            case .logStartDate:
                return CGFloat(availableLogStartDateOptions.count)
            case .logEndDate:
                return CGFloat(availableLogEndDateOptions.count)
            case let .logAttribute(logAttributeTypeId):
                let logAttributeType = LogAttributeType.find(logAttributeTypeId: logAttributeTypeId)
                return CGFloat(logAttributeType.associatedOptions.count)
            }
        }()

        dropDownManager.show(
            identifier: type,
            numberOfRowsToShow: min(HoundDropDown<LogsAddLogDropDownTypes>.LocalConstant.maximumVisibleRows, numberOfRows),
            animated: animated
        )
    }

    // MARK: - Drop Down Data Source

    func setupCellForDropDown(cell: HoundDropDownTVC, indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let identifier = identifier as? LogsAddLogDropDownTypes else {
            HoundLogger.UI.logs.error("LogsAddLogVC.setupCellForDropDown: Unable to identifier \(identifier.rawValue)")
            return
        }

        switch identifier {
        case .parentDog:
            let dog = dogManager.dogs[indexPath.row]
            cell.setCustomSelected(selectedDogUUIDs.contains(dog.dogUUID), animated: false)
            cell.label.text = dog.dogName
        case .logActionType:
            let option = availableLogActions[indexPath.row]
            cell.label.text = option.0.convertToReadableName(
                customActionName: option.1,
                includeMatchingEmoji: true
            )
            if option.1 == nil,
               let selected = selectedLogAction,
               selected.logActionTypeId == option.0.logActionTypeId {
                cell.setCustomSelected(true, animated: false)
            }
            else {
                cell.setCustomSelected(false, animated: false)
            }
        case .logUnit:
            guard let selectedAction = selectedLogAction else { return }
            cell.setCustomSelected(false, animated: false)
            let unitTypes = selectedAction.associatedLogUnitTypes
            if indexPath.row < unitTypes.count {
                let unit = unitTypes[indexPath.row]
                cell.label.text = unit.pluralReadableValueNoNumUnits(
                    logNumberOfLogUnits: LogUnitType.convertStringToDouble(
                        logNumberOfLogUnits: logNumberOfLogUnitsTextField.text
                    ) ?? 0.0
                )
                if let selectedUnit = selectedLogUnitType, selectedUnit == unit {
                    cell.setCustomSelected(true, animated: false)
                }
            }
        case .logStartDate:
            cell.setCustomSelected(false, animated: false)
            if let option = availableLogStartDateOptions[safe: indexPath.row] {
                cell.label.text = option.rawValue
                // Do not set “selected” visually, as quick select depends on current time
            }
        case .logEndDate:
            cell.setCustomSelected(false, animated: false)
            if let option = availableLogEndDateOptions[safe: indexPath.row] {
                cell.label.text = option.rawValue
                // Do not set “selected” visually, as quick select depends on current time
            }
        case let .logAttribute(logAttributeTypeId):
            let options = LogAttributeType.find(logAttributeTypeId: logAttributeTypeId).associatedOptions
            guard let option = options[safe: indexPath.row] else { return }
            cell.label.text = option.readableValue
            let selectedId = selectedOptionIdByAttributeTypeId[logAttributeTypeId]
            cell.setCustomSelected(option.logAttributeOptionTypeId == selectedId, animated: false)
        }
    }

    func numberOfRows(section _: Int, identifier: any HoundDropDownType) -> Int {
        guard let identifier = identifier as? LogsAddLogDropDownTypes else {
            HoundLogger.UI.logs.error("LogsAddLogVC.numberOfRows: Unable to identifier \(identifier.rawValue)")
            return 0
        }

        switch identifier {
        case .parentDog:
            return dogManager.dogs.count
        case .logActionType:
            return availableLogActions.count
        case .logUnit:
            guard let selected = selectedLogAction else { return 0 }
            return selected.associatedLogUnitTypes.count
        case .logStartDate:
            return availableLogStartDateOptions.count
        case .logEndDate:
            return availableLogEndDateOptions.count
        case let .logAttribute(logAttributeTypeId):
            let logAttributeType = LogAttributeType.find(logAttributeTypeId: logAttributeTypeId)
            return logAttributeType.associatedOptions.count
        }
    }

    func numberOfSections(identifier _: any HoundDropDownType) -> Int {
        // Each dropdown has a single section
        return 1
    }

    func selectItemInDropDown(indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let identifier = identifier as? LogsAddLogDropDownTypes else {
            HoundLogger.UI.logs.error("LogsAddLogVC.selectItemInDropDown: Unable to identifier \(identifier.rawValue)")
            return
        }
        guard let dropDown = dropDownManager.dropDown(for: identifier), let cell = dropDown.dropDownTableView?.cellForRow(at: indexPath) as? HoundDropDownTVC else {
            HoundLogger.UI.logs.error("LogsAddLogVC.selectItemInDropDown: Unable to find drop down or cell for identifier \(identifier.rawValue)")
            return
        }

        switch identifier {
        case LogsAddLogDropDownTypes.parentDog:
            let dog = dogManager.dogs[indexPath.row]
            let beforeCount = selectedDogUUIDs.count

            if cell.isCustomSelected {
                // Unselect parent dog
                selectedDogUUIDs.removeAll { $0 == dog.dogUUID }
            }
            else {
                // Select parent dog
                selectedDogUUIDs.append(dog.dogUUID)
            }
            cell.setCustomSelected(!cell.isCustomSelected, animated: true)

            if beforeCount == 0 {
                // After first selection, hide parent dropdown and open log action dropdown
                dropDown.hideDropDown(animated: true)
                showNextRequiredDropDown(animated: true)
            }
            else if selectedDogUUIDs.count == dogManager.dogs.count {
                // If all dogs selected, close dropdown
                dropDown.hideDropDown(animated: true)
            }
        case .logActionType:
            let beforeSelection = selectedLogAction

            if cell.isCustomSelected {
                // Unselect current log action
                cell.setCustomSelected(false, animated: true)
                selectedLogAction = nil
                // Do not hide dropdown, need selection for valid log
                return
            }

            cell.setCustomSelected(true, animated: true)

            let option = availableLogActions[indexPath.row]
            selectedLogAction = option.0
            if let custom = option.1 {
                logCustomActionNameTextField.text = custom
                persistLiveActivityDataIfNeeded()
                updateMatchingReminders(shouldAnimateStack: !isSettingInitialValues)
                //            else if selectedLogAction?.allowsCustom == true {
                //                // If custom log action is allowed, begin editing textField
                //                logCustomActionNameTextField.becomeFirstResponder()
                //            }
            }

            handleLiveActivityLogActionSelectionChange(previousLogAction: beforeSelection, newLogAction: option.0)

            dropDown.hideDropDown(animated: true)

            //            if beforeSelection == nil, !logCustomActionNameTextField.isFirstResponder {
            if beforeSelection == nil {
                // First-time selection of log action, so open next dropdown
                showNextRequiredDropDown(animated: true)
            }
        case .logUnit:
            if cell.isCustomSelected {
                cell.setCustomSelected(false, animated: true)
                selectedLogUnitType = nil
            }
            else {
                cell.setCustomSelected(true, animated: true)
                selectedLogUnitType = selectedLogAction?.associatedLogUnitTypes[indexPath.row]
            }

            dropDown.hideDropDown(animated: true)

            updateDynamicUIElements()
        case .logStartDate:
            // Time quick select cells should never stay visually selected.
            cell.setCustomSelected(true, animated: true)

            let timeIntervalSelected = availableLogStartDateOptions[indexPath.row].valueInSeconds()
            if let interval = timeIntervalSelected {
                // Apply the quick select option
                selectedLogStartDate = Date().addingTimeInterval(interval)
            }
            else {
                isShowingLogStartDatePicker = true
            }

            dropDown.hideDropDown(animated: true)
        case .logEndDate:
            cell.setCustomSelected(true, animated: true)

            let quickSelectOption = availableLogEndDateOptions[indexPath.row]
            if quickSelectOption == .custom {
                isShowingLogEndDatePicker = true
            }
            else {
                selectedLogEndDate = quickSelectOption.time(startingPoint: selectedLogStartDate ?? Date())
            }

            dropDown.hideDropDown(animated: true)
        case let .logAttribute(logAttributeTypeId):
            let options = LogAttributeType.find(logAttributeTypeId: logAttributeTypeId).associatedOptions
            guard let option = options[safe: indexPath.row] else { return }

            if selectedOptionIdByAttributeTypeId[logAttributeTypeId] == option.logAttributeOptionTypeId {
                // toggle off
                selectedOptionIdByAttributeTypeId.removeValue(forKey: logAttributeTypeId)
            }
            else {
                selectedOptionIdByAttributeTypeId[logAttributeTypeId] = option.logAttributeOptionTypeId
            }

            // reflect in the correct label
            if let ui = logAttributeUIByTypeId[logAttributeTypeId] {
                if let newId = selectedOptionIdByAttributeTypeId[logAttributeTypeId],
                   let chosen = options.first(where: { $0.logAttributeOptionTypeId == newId }) {
                    ui.label.text = chosen.readableValue
                    ui.label.errorMessage = nil
                }
                else {
                    ui.label.text = nil
                }
            }

            dropDown.hideDropDown(animated: true)
        }
    }

    func firstSelectedIndexPath(identifier: any HoundDropDownType) -> IndexPath? {
        guard let identifier = identifier as? LogsAddLogDropDownTypes else { return nil }
        switch identifier {
        case .parentDog:
            if let idx = selectedDogUUIDs
                .compactMap({ uuid in dogManager.dogs.firstIndex(where: { $0.dogUUID == uuid }) })
                .min() {
                return IndexPath(row: idx, section: 0)
            }
        case .logActionType:
            if let action = selectedLogAction,
               let idx = availableLogActions.firstIndex(where: { $0.0.logActionTypeId == action.logActionTypeId && $0.1 == nil }) {
                return IndexPath(row: idx, section: 0)
            }
        case .logUnit:
            if let unit = selectedLogUnitType,
               let idx = selectedLogAction?.associatedLogUnitTypes.firstIndex(of: unit) {
                return IndexPath(row: idx, section: 0)
            }
        case .logStartDate, .logEndDate:
            return nil
        case let .logAttribute(logAttributeTypeId):
            guard let selected = selectedOptionIdByAttributeTypeId[logAttributeTypeId] else { return nil }
            let options = LogAttributeType.find(logAttributeTypeId: logAttributeTypeId).associatedOptions
            if let idx = options.firstIndex(where: { $0.logAttributeOptionTypeId == selected }) {
                return IndexPath(row: idx, section: 0)
            }
            return nil
        }

        return nil
    }

    override func addSubViews() {
        super.addSubViews()
        addSubview(stackView)
    }

    private func remakeFamilyMemberConstraints() {
        familyMemberLabel.snp.remakeConstraints { make in
            if !familyMemberLabel.isHiddenInStackHierarchy() {
                make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            }
        }
    }

    private func remakeCustomActionNameConstraints() {
        logCustomActionNameTextField.snp.remakeConstraints { make in
            if !logCustomActionNameTextField.isHiddenInStackHierarchy() {
                make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            }
        }
    }

    private func remakeStartDateConstraints() {
        logStartDateLabel.snp.remakeConstraints { make in
            if !logStartDateLabel.isHiddenInStackHierarchy() {
                make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
                make.centerY.equalTo(logStartDateRowStack.snp.centerY)
            }
        }
        liveActivityStartButton.snp.remakeConstraints { make in
            if !liveActivityStartButton.isHiddenInStackHierarchy() {
                make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Button.smallHeightMultiplier).priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Button.smallMaxHeight)
                make.width.equalTo(liveActivityStartButton.snp.height)
                make.centerY.equalTo(logStartDateRowStack.snp.centerY)
            }
        }
        logStartDatePicker.snp.remakeConstraints { make in
            if !logStartDatePicker.isHiddenInStackHierarchy() {
                make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.datePickerHeightMultiplier).priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.datePickerMaxHeight)
            }
        }
    }

    private func remakeEndDateConstraints() {
        logEndDateLabel.snp.remakeConstraints { make in
            if !logEndDateLabel.isHiddenInStackHierarchy() {
                make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            }
        }

        logEndDatePicker.snp.remakeConstraints { make in
            if !logEndDatePicker.isHiddenInStackHierarchy() {
                make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.datePickerHeightMultiplier).priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.datePickerMaxHeight)
            }
        }
    }

    private func remakeLogUnitConstraints() {
        logNumberOfLogUnitsTextField.snp.remakeConstraints { make in
            make.width.equalTo(logUnitLabel.snp.width).multipliedBy(1.0 / 3.0)
            if !logNumberOfLogUnitsTextField.isHiddenInStackHierarchy() {
                make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            }
        }
        logUnitLabel.snp.remakeConstraints { make in
            if !logUnitLabel.isHiddenInStackHierarchy() {
                make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            }
        }
    }

    private func trimmedCustomActionName() -> String? {
        guard selectedLogAction?.allowsCustom == true else { return nil }
        let trimmed = logCustomActionNameTextField.text?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let trimmed, trimmed.isEmpty == false else { return nil }
        return trimmed
    }

    private func updateMatchingReminders(shouldAnimateStack: Bool) {
        guard logToUpdate == nil else {
            matchingRemindersToSkip = []
            refreshSkipMatchingReminderUI(shouldAnimate: shouldAnimateStack)
            return
        }

        guard let action = selectedLogAction, !selectedDogUUIDs.isEmpty else {
            matchingRemindersToSkip = []
            refreshSkipMatchingReminderUI(shouldAnimate: shouldAnimateStack)
            return
        }

        let customActionName = trimmedCustomActionName()
        matchingRemindersToSkip = dogManager.matchingReminders(
            dogUUIDs: selectedDogUUIDs,
            logActionType: action,
            logCustomActionName: customActionName
        )
        refreshSkipMatchingReminderUI(shouldAnimate: shouldAnimateStack)
    }

    @objc private func didToggleSkipMatchingReminders(_: HoundSwitch) {
        refreshSkipMatchingReminderUI(shouldAnimate: true)
    }

    private func refreshSkipMatchingReminderUI(shouldAnimate: Bool) {
        let shouldHideStack = logToUpdate != nil
            || logCreatedFromReminder != nil
            || matchingRemindersToSkip.isEmpty

        if skipMatchingRemindersStack.isHidden != shouldHideStack {
            if shouldAnimate {
                UIView.transition(
                    with: skipMatchingRemindersStack,
                    duration: Constant.Visual.Animation.showOrHideSingleElement,
                    options: [.transitionCrossDissolve, .showHideTransitionViews]
                ) {
                    self.skipMatchingRemindersStack.isHidden = shouldHideStack
                }
            }
            else {
                skipMatchingRemindersStack.isHidden = shouldHideStack
            }
        }

        let newHeaderText = skipMatchingRemindersHeaderText()
        if skipMatchingRemindersHeaderLabel.text != newHeaderText {
            if shouldAnimate {
                UIView.transition(
                    with: skipMatchingRemindersHeaderLabel,
                    duration: Constant.Visual.Animation.selectSingleElement,
                    options: .transitionCrossDissolve
                ) {
                    self.skipMatchingRemindersHeaderLabel.text = newHeaderText
                }
            }
            else {
                skipMatchingRemindersHeaderLabel.text = newHeaderText
            }
        }

        let newDescription = shouldHideStack ? "" : skipMatchingRemindersDescriptionText()
        if skipMatchingRemindersDescriptionLabel.text != newDescription {
            if shouldAnimate {
                UIView.transition(
                    with: skipMatchingRemindersDescriptionLabel,
                    duration: Constant.Visual.Animation.selectSingleElement,
                    options: .transitionCrossDissolve
                ) {
                    self.skipMatchingRemindersDescriptionLabel.text = newDescription
                }
            }
            else {
                skipMatchingRemindersDescriptionLabel.text = newDescription
            }
        }

        if shouldAnimate {
            performAnimatedLayoutIfNeeded(
                duration: Constant.Visual.Animation.moveMultipleElements,
                usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
                initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
                options: .curveEaseInOut
            )
        }
    }

    private func skipMatchingRemindersHeaderText() -> String {
        let reminderCount = matchingRemindersToSkip.count
        if reminderCount == 1 {
            return "Skip Upcoming Reminder"
        }
        return "Skip Upcoming Reminders"
    }

    private func skipMatchingRemindersDescriptionText() -> String {
        guard !matchingRemindersToSkip.isEmpty else { return "" }
        guard shouldSkipMatchingReminders else { return "No reminders will be updated" }

        let actionDescription = selectedLogAction?.convertToReadableName(
            customActionName: trimmedCustomActionName(),
            includeMatchingEmoji: false
        ) ?? "Reminder"

        let shouldIncludeDogName = dogManager.dogs.count > 1
        let descriptions: [String] = matchingRemindersToSkip.compactMap { dogUUID, reminder in
            guard let dog = dogManager.findDog(dogUUID: dogUUID) else { return nil }
            let dogName = dog.dogName

            guard let executionDate = reminder.reminderExecutionDate else {
                return shouldIncludeDogName
                ? "Will skip the upcoming \(actionDescription) for \(dogName)"
                : "Will skip the upcoming \(actionDescription)"
            }

            let timeText = executionDate.houndFormatted(
                .formatStyle(date: .omitted, time: .shortened),
                displayTimeZone: UserConfiguration.timeZone
            )

            let interval = executionDate.timeIntervalSince(Date())
            let relativeText: String = {
                if interval <= 0 {
                    return "now"
                }
                let formatted = interval.readable(
                    abbreviationLevel: .short,
                    maxComponents: 2,
                    enforceSequentialComponents: true
                )
                return "in \(formatted)"
            }()

            return shouldIncludeDogName
            ? "Will skip the upcoming \(actionDescription) for \(dogName) @ \(timeText) (\(relativeText))"
            : "Will skip the upcoming \(actionDescription) @ \(timeText) (\(relativeText))"
        }

        return descriptions.joined(separator: "\n")
    }

    private func notifyDidUpdateInitialValuesIfNeeded() {
        guard isSettingInitialValues == false else { return }
        didUpdateInitialValuesHandler?()
    }

    private func scheduleDidUpdateInitialValuesIfNeeded() {
        guard isSettingInitialValues == false else { return }
        DispatchQueue.main.async { [weak self] in
            self?.notifyDidUpdateInitialValuesIfNeeded()
        }
    }

    override func setupConstraints() {
        super.setupConstraints()

        stackView.snp.makeConstraints { make in
            make.top.equalTo(self.snp.top).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            // extra space for dropdowns
            make.bottom.equalTo(self.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset * 10.0)
            make.leading.equalTo(self.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(self.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        remakeFamilyMemberConstraints()

        parentDogLabel.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        logActionLabel.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        remakeCustomActionNameConstraints()

        remakeStartDateConstraints()

        remakeEndDateConstraints()

        remakeLogUnitConstraints()

        logNoteTextView.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textViewHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textViewMaxHeight)
        }
    }
}
