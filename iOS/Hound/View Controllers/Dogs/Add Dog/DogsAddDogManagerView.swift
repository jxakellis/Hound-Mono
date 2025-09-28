//
//  DogsAddDogManagerView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/11/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol DogsAddDogManagerViewDelegate: AnyObject {
    func didTapDogIcon()
    func didSelectContacts()
    func didSelectReminders()
    func didSelectAutomations()
}

private enum DogsAddDogManagerDropDownType: String, HoundDropDownType {
    case sex
}

final class DogsAddDogManagerView: HoundView,
                                UITableViewDataSource,
                                UITableViewDelegate,
                                UITextFieldDelegate,
                                UITextViewDelegate,
                                UIGestureRecognizerDelegate,
                                HoundDropDownDataSource,
                                HoundDropDownManagerDelegate,
                                DatePickerSheetVCDelegate {
    // MARK: - Sections

    private enum Section: CaseIterable {
        case reminders, automations, contacts

        var systemImageName: String {
            switch self {
            case .reminders: return "alarm"
            case .automations: return "sparkles"
            case .contacts: return "book.closed"
            }
        }

        func title(reminderCount: Int, automationCount: Int, contactCount: Int) -> String {
            switch self {
            case .reminders: return "Reminders (\(reminderCount))"
            case .automations: return "Automations (\(automationCount))"
            case .contacts: return "Contacts (\(contactCount))"
            }
        }
    }

    private let orderedSections: [Section] = [.reminders, .automations, .contacts]

    // MARK: - Elements

    private lazy var dogIconButton: HoundButton = {
        let button = HoundButton(huggingPriority: 290, compressionResistancePriority: 290)
        button.setTitle("Choose", for: .normal)
        button.setTitleColor(.placeholderText, for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.emphasizedPrimaryRegularLabel
        button.backgroundColor = UIColor.systemBackground
        button.applyStyle(.borderThinGray)
        button.addTarget(self, action: #selector(didTapDogIconButton), for: .touchUpInside)
        return button
    }()

    private lazy var dogNameTextField: HoundTextField = {
        let textField = HoundTextField(huggingPriority: 290, compressionResistancePriority: 290)
        textField.delegate = self
        textField.placeholder = "Enter your pet's name..."
        textField.shouldInsetText = true
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.autocapitalizationType = .words
        textField.textContentType = .name
        return textField
    }()

    private lazy var dogInfoView: HoundView = {
        let view = HoundView()
        view.addSubview(dogIconButton)
        view.addSubview(dogNameTextField)
        return view
    }()

    private let birthdayHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Birthday"
        return label
    }()

    private lazy var birthdayTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.shouldInsetText = true
        textField.placeholder = "Select birthday..."
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.delegate = self
        textField.tintColor = .clear
        return textField
    }()

    private lazy var birthdayStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(birthdayHeaderLabel)
        stack.addArrangedSubview(birthdayTextField)
        return stack
    }()

    private let sexHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Sex"
        return label
    }()

    private lazy var sexLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.primaryRegularLabel
        label.applyStyle(.borderThinGray)
        label.placeholder = "Select sex..."
        label.shouldInsetText = true
        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(
            dropDownManager.showHideDropDownGesture(
                identifier: DogsAddDogManagerDropDownType.sex,
                delegate: self
            )
        )
        dropDownManager.register(identifier: .sex, label: label)
        return label
    }()

    private lazy var sexStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(sexHeaderLabel)
        stack.addArrangedSubview(sexLabel)
        return stack
    }()

    private lazy var detailsStack: HoundStackView = {
        let stack = HoundStackView(arrangedSubviews: [birthdayStack, sexStack])
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        return stack
    }()

    private let microchipHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Microchip #"
        return label
    }()

    private lazy var microchipTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.shouldInsetText = true
        textField.placeholder = "Enter microchip..."
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.delegate = self
        textField.autocapitalizationType = .allCharacters
        textField.textContentType = .none
        return textField
    }()

    private lazy var microchipStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(microchipHeaderLabel)
        stack.addArrangedSubview(microchipTextField)
        return stack
    }()

    private let licenseHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "License #"
        return label
    }()

    private lazy var licenseTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.shouldInsetText = true
        textField.placeholder = "Enter license..."
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.delegate = self
        textField.autocapitalizationType = .allCharacters
        textField.textContentType = .none
        return textField
    }()

    private lazy var licenseStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(licenseHeaderLabel)
        stack.addArrangedSubview(licenseTextField)
        return stack
    }()

    private lazy var tableView: HoundTableView = {
        let tableView = HoundTableView()
        tableView.dataSource = self
        tableView.delegate = self
        tableView.isScrollEnabled = false
        tableView.shouldAutomaticallyAdjustHeight = true
        tableView.register(DogsAddDogSectionTVC.self, forCellReuseIdentifier: DogsAddDogSectionTVC.reuseIdentifier)
        return tableView
    }()

    private let notesHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Notes"
        return label
    }()

    private lazy var notesTextView: HoundTextView = {
        let textView = HoundTextView()
        textView.delegate = self
        textView.textColor = UIColor.label
        textView.applyStyle(.borderThinGray)
        textView.placeholder = "Enter notes..."
        textView.autocapitalizationType = .sentences
        return textView
    }()

    private lazy var notesStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(notesHeaderLabel)
       stack.addArrangedSubview(notesTextView)
        return stack
    }()

    private lazy var orderedViews: [UIView] = [dogInfoView, detailsStack, microchipStack, licenseStack, tableView, notesStack]

    // MARK: - Properties

    weak var delegate: DogsAddDogManagerViewDelegate?
    private var reminderCount: Int = 0
    private var automationCount: Int = 0
    private var contactCount: Int = 0
    private var reminderSectionNeedsSync = false
    private var automationSectionNeedsSync = false
    private var contactSectionNeedsSync = false

    private lazy var dropDownManager = HoundDropDownManager<DogsAddDogManagerDropDownType>(
        rootView: self,
        dataSource: self,
        delegate: self
    )

    private lazy var didTapGesture: UITapGestureRecognizer = {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(didTapScreen(sender:)))
        gesture.delegate = self
        gesture.cancelsTouchesInView = false
        return gesture
    }()

    private let birthdayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = .houndUTC
        formatter.timeZone = .houndUTC
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    private let sexOptions = ["Male", "Female"]

    var dogName: String? { dogNameTextField.text }
    var dogIcon: UIImage? { dogIconButton.image(for: .normal) }
    var dogBirthday: Date? {
        didSet { notifyDidUpdateInitialValuesIfNeeded() }
    }

    var dogSex: String? {
        didSet { notifyDidUpdateInitialValuesIfNeeded() }
    }

    var dogMicrochip: String? {
        didSet { notifyDidUpdateInitialValuesIfNeeded() }
    }

    var dogLicenseNumber: String? {
        didSet { notifyDidUpdateInitialValuesIfNeeded() }
    }

    var dogNotes: String? {
        didSet { notifyDidUpdateInitialValuesIfNeeded() }
    }
    private var birthdayWasEdited = false
    private var birthdayBeforeEditing: Date?
    private var birthdayWasEditedBeforeEditing = false
    private var birthdayDatePickerDate = Calendar.houndUTC.startOfDay(for: Date())
    private var initialDogBirthday: Date?
    private var initialDogSex: String?

    func setDogNameError(_ message: String?) {
        dogNameTextField.errorMessage = message
    }

    func setDogIcon(_ image: UIImage?) {
        if let image {
            dogIconButton.setTitle(nil, for: .normal)
            dogIconButton.setImage(image, for: .normal)
        }
        else {
            dogIconButton.setImage(nil, for: .normal)
            dogIconButton.setTitle("Choose", for: .normal)
            dogIconButton.setTitleColor(.placeholderText, for: .normal)
        }

        notifyDidUpdateInitialValuesIfNeeded()
    }

    func setup(
        delegate: DogsAddDogManagerViewDelegate,
        dogName: String?,
        dogIcon: UIImage?,
        dogBirthday: Date?,
        dogSex: String?,
        dogMicrochip: String?,
        dogLicenseNumber: String?,
        dogNotes: String?,
        reminderCount: Int,
        automationCount: Int,
        contactCount: Int,
        remindersNeedSync: Bool,
        automationsNeedSync: Bool,
        contactsNeedSync: Bool
    ) {
        isSettingInitialValues = true
        defer { isSettingInitialValues = false }

        self.delegate = delegate
        dogNameTextField.text = dogName
        setDogIcon(dogIcon)
        self.reminderCount = reminderCount
        self.automationCount = automationCount
        self.contactCount = contactCount
        reminderSectionNeedsSync = remindersNeedSync
        automationSectionNeedsSync = automationsNeedSync
        contactSectionNeedsSync = contactsNeedSync
        self.dogBirthday = dogBirthday
        self.dogSex = dogSex
        self.dogMicrochip = dogMicrochip
        self.dogLicenseNumber = dogLicenseNumber
        self.dogNotes = dogNotes
        initialDogBirthday = dogBirthday
        initialDogSex = dogSex
        birthdayWasEdited = dogBirthday != nil
        if let birthday = dogBirthday {
            birthdayDatePickerDate = birthday
            birthdayTextField.text = birthdayFormatter.string(from: birthday)
        }
        else {
            birthdayDatePickerDate = Date()
            birthdayTextField.text = nil
        }
        sexLabel.text = dogSex
        microchipTextField.text = dogMicrochip
        licenseTextField.text = dogLicenseNumber
        notesTextView.text = dogNotes
        tableView.reloadData()
    }

    func updateSectionSummary(
        reminderCount: Int,
        automationCount: Int,
        contactCount: Int,
        remindersNeedSync: Bool,
        automationsNeedSync: Bool,
        contactsNeedSync: Bool
    ) {
        self.reminderCount = reminderCount
        self.automationCount = automationCount
        self.contactCount = contactCount
        reminderSectionNeedsSync = remindersNeedSync
        automationSectionNeedsSync = automationsNeedSync
        contactSectionNeedsSync = contactsNeedSync
        tableView.reloadData()
    }

    func updateDogPropertiesFromFields() {
        dogBirthday = birthdayWasEdited ? birthdayDatePickerDate : nil
        dogSex = sexLabel.text
        dogMicrochip = microchipTextField.text
        dogLicenseNumber = licenseTextField.text
        dogNotes = notesTextView.text
    }

    // MARK: - Actions

    @objc private func didTapDogIconButton() {
        delegate?.didTapDogIcon()
    }

    // MARK: - TableView Data Source

    func numberOfSections(in _: UITableView) -> Int {
        orderedSections.count
    }

    func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int {
        1
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let section = orderedSections[indexPath.section]
        let cell = tableView.dequeueReusableCell(withIdentifier: DogsAddDogSectionTVC.reuseIdentifier, for: indexPath)
        if let casted = cell as? DogsAddDogSectionTVC {
            let needsSync: Bool
            switch section {
            case .reminders:
                needsSync = reminderSectionNeedsSync
            case .automations:
                needsSync = automationSectionNeedsSync
            case .contacts:
                needsSync = contactSectionNeedsSync
            }
            casted.setup(
                systemImageName: section.systemImageName,
                title: section.title(reminderCount: reminderCount, automationCount: automationCount, contactCount: contactCount),
                needsSync: needsSync
            )
            casted.containerView.roundedCorners = .all
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let section = orderedSections[indexPath.section]
        switch section {
        case .reminders:
            delegate?.didSelectReminders()
        case .automations:
            delegate?.didSelectAutomations()
        case .contacts:
            delegate?.didSelectContacts()
        }
    }

    func tableView(_: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        let lastSection = orderedSections.count - 1
        return section == lastSection ? 0 : Constant.Constraint.Spacing.contentTallIntraVert
    }

    func tableView(_: UITableView, viewForFooterInSection section: Int) -> UIView? {
        let lastSection = orderedSections.count - 1
        guard section != lastSection else { return nil }
        let footer = HoundTVHeaderFooterView()
        return footer
    }

    // MARK: - UITextFieldDelegate

    func textFieldShouldReturn(_: UITextField) -> Bool {
        if !(dogNameTextField.text ?? "").isEmpty {
            dogNameTextField.errorMessage = nil
        }
        dismissKeyboard()
        return false
    }

    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        switch textField {
        case birthdayTextField:
            birthdayWasEditedBeforeEditing = birthdayWasEdited
            birthdayBeforeEditing = birthdayWasEdited ? birthdayDatePickerDate : nil
            let vc = DatePickerSheetVC()
            let initialDate: Date? = birthdayWasEdited ? birthdayDatePickerDate : nil
            vc.setup(initialDate: initialDate, delegate: self, timeZone: .houndUTC)
            PresentationManager.enqueueViewController(vc)
            return false
        default:
            return true
        }
    }

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        if !string.isEmpty {
            dogNameTextField.errorMessage = nil
        }
        guard let currentText = textField.text, let stringRange = Range(range, in: currentText) else {
            return true
        }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: string)
        switch textField {
        case dogNameTextField:
            scheduleDidUpdateInitialValuesIfNeeded()
            return updatedText.count <= Constant.Length.Dog.name
        case birthdayTextField:
            return false
        case microchipTextField:
            dogMicrochip = updatedText
            scheduleDidUpdateInitialValuesIfNeeded()
            return updatedText.count <= Constant.Length.Dog.microchipNumber
        case licenseTextField:
            dogLicenseNumber = updatedText
            scheduleDidUpdateInitialValuesIfNeeded()
            return updatedText.count <= Constant.Length.Dog.licenseNumber
        default:
            return true
        }
    }

    // MARK: - UITextViewDelegate

    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        let currentText = textView.text ?? ""
        guard let stringRange = Range(range, in: currentText) else { return false }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: text)
        dogNotes = updatedText
        scheduleDidUpdateInitialValuesIfNeeded()
        return updatedText.count <= Constant.Length.Dog.notes
    }

    // MARK: - Drop Down

    func willShowDropDown(_ identifier: any HoundDropDownType, animated: Bool) {
        guard let type = identifier as? DogsAddDogManagerDropDownType else { return }
        switch type {
        case .sex:
            dropDownManager.show(identifier: .sex, numberOfRowsToShow: CGFloat(sexOptions.count), animated: animated)
        }
    }

    func setupCellForDropDown(cell: HoundDropDownTVC, indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard (identifier as? DogsAddDogManagerDropDownType) != nil else { return }
        let option = sexOptions[indexPath.row]
        cell.label.text = option
        cell.setCustomSelected(option == dogSex, animated: false)
    }

    func numberOfRows(section _: Int, identifier _: any HoundDropDownType) -> Int {
        sexOptions.count
    }

    func numberOfSections(identifier _: any HoundDropDownType) -> Int {
        1
    }

    func selectItemInDropDown(indexPath: IndexPath, identifier _: any HoundDropDownType) {
        let option = sexOptions[indexPath.row]
        dogSex = option
        sexLabel.text = option
        dropDownManager.dropDown(for: .sex)?.hideDropDown(animated: true)
    }

    func firstSelectedIndexPath(identifier _: any HoundDropDownType) -> IndexPath? {
        guard let sex = dogSex, let idx = sexOptions.firstIndex(of: sex) else { return nil }
        return IndexPath(row: idx, section: 0)
    }

    // MARK: - DatePickerSheetVCDelegate

    func datePickerSheetVC(_: DatePickerSheetVC, didSelect date: Date) {
        let utcDate = Calendar.houndUTC.startOfDay(for: date)
        birthdayDatePickerDate = utcDate
        birthdayTextField.text = birthdayFormatter.string(from: utcDate)
        birthdayWasEdited = true
        birthdayBeforeEditing = nil
        birthdayWasEditedBeforeEditing = false
        dogBirthday = utcDate
    }

    func datePickerSheetVCDidClear(_: DatePickerSheetVC) {
        birthdayTextField.text = nil
        birthdayWasEdited = false
        birthdayBeforeEditing = nil
        birthdayWasEditedBeforeEditing = false
        dogBirthday = nil
    }

    func datePickerSheetVCDidCancel(_: DatePickerSheetVC) {
            if birthdayWasEditedBeforeEditing {
                birthdayWasEdited = true
                if let previousBirthday = birthdayBeforeEditing {
                    birthdayDatePickerDate = previousBirthday
                    birthdayTextField.text = birthdayFormatter.string(from: previousBirthday)
                    dogBirthday = previousBirthday
                }
            }
            else {
                birthdayWasEdited = false
                birthdayTextField.text = nil
                dogBirthday = nil
            }
            birthdayBeforeEditing = nil
            birthdayWasEditedBeforeEditing = false
        }

    private var isSettingInitialValues: Bool = false
    var didUpdateInitialValuesHandler: (() -> Void)?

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

    // MARK: - Gestures

    @objc private func didTapScreen(sender: UITapGestureRecognizer) {
        dropDownManager.hideDropDownIfNotTapped(sender: sender)
        dismissKeyboard()
    }

    func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        true
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        orderedViews.forEach { addSubview($0) }
        addGestureRecognizer(didTapGesture)
    }

    override func setupConstraints() {
        super.setupConstraints()
        dogIconButton.snp.makeConstraints { make in
            make.top.equalTo(dogInfoView.snp.top).offset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.leading.equalTo(dogInfoView.snp.leading).offset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.bottom.equalTo(dogInfoView.snp.bottom)
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Button.largeHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.largeMaxHeight)
            make.width.equalTo(dogIconButton.snp.height)
        }

        dogNameTextField.snp.makeConstraints { make in
            make.leading.equalTo(dogIconButton.snp.trailing).offset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.trailing.equalTo(dogInfoView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.centerY.equalTo(dogIconButton.snp.centerY)
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        birthdayTextField.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        sexLabel.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        microchipTextField.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        licenseTextField.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        notesTextView.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textViewHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textViewMaxHeight)
        }

        var previousView: UIView?
        for view in orderedViews {
            view.snp.makeConstraints { make in
                if let previous = previousView {
                    make.top.equalTo(previous.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
                }
                else {
                    make.top.equalToSuperview()
                }
                switch view {
                case dogInfoView:
                    make.leading.trailing.equalToSuperview()
                case tableView:
                    make.leading.trailing.equalToSuperview()
                default:
                    make.leading.equalToSuperview().offset(Constant.Constraint.Spacing.absoluteHoriInset)
                    make.trailing.equalToSuperview().inset(Constant.Constraint.Spacing.absoluteHoriInset)
                }
            }
            previousView = view
        }

        notesStack.snp.makeConstraints { make in
            make.bottom.equalToSuperview()
        }
    }
}
