//
//  DogsAddDogContactView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol DogsAddDogContactViewDelegate: AnyObject {
    func shouldOpenContactType(contactType: DogContactType, contacts: [DogContact])
    func didUpdateContactCount()
}

private enum DogsAddDogContactDropDownType: String, HoundDropDownType {
    case sex
}

final class DogsAddDogContactView: HoundView, UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate, UITextViewDelegate, UIGestureRecognizerDelegate, HoundDropDownDataSource, HoundDropDownManagerDelegate, DatePickerSheetVCDelegate {
    
    // MARK: - UIGestureRecognizerDelegate
    
    func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        true
    }
    
    // MARK: - Elements
    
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
        textField.clearsOnBeginEditing = false
        textField.tintColor = .clear
        return textField
    }()
    
    private lazy var birthdayStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(birthdayHeaderLabel)
        stack.addArrangedSubview(birthdayTextField)
        return stack
    }()
    
    @objc private func didClearBirthdayPicker() {
        birthdayTextField.text = nil
        birthdayWasEdited = false
        birthdayTextField.resignFirstResponder()
        birthdayBeforeEditing = nil
        birthdayWasEditedBeforeEditing = false
    }
    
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
                identifier: DogsAddDogContactDropDownType.sex,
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
    
    private let microchipHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Microchip"
        return label
    }()
    
    private lazy var microchipTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.shouldInsetText = true
        textField.placeholder = "Enter microchip number..."
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.clearsOnBeginEditing = false
        textField.clearButtonMode = .whileEditing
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
    
    private lazy var infoStack: HoundStackView = {
        let stack = HoundStackView(arrangedSubviews: [birthdayStack, sexStack, microchipStack])
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        return stack
    }()
    
    private lazy var tableView: HoundTableView = {
        let tableView = HoundTableView()
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(DogsAddDogContactTypeTVC.self, forCellReuseIdentifier: DogsAddDogContactTypeTVC.reuseIdentifier)
        tableView.isScrollEnabled = false
        tableView.shouldAutomaticallyAdjustHeight = true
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
    
    private lazy var dropDownManager = HoundDropDownManager<DogsAddDogContactDropDownType>(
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
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }()
    
    // MARK: - Properties
    
    private weak var delegate: DogsAddDogContactViewDelegate?
    
    private(set) var dogContacts: DogContactManager = .init()
    private(set) var initialContacts: DogContactManager = .init()
    
    private let sexOptions = ["Male", "Female"]
    
    private var birthdayWasEdited = false
    private var birthdayBeforeEditing: Date?
    private var birthdayWasEditedBeforeEditing = false
    private var birthdayDatePickerDate = Date()
    
    var dogBirthday: Date?
    var dogSex: String?
    var dogMicrochip: String?
    var dogNotes: String?

    private var initialDogBirthday: Date?
    private var initialDogSex: String?
    private var initialDogMicrochip: String?
    private var initialDogNotes: String?
    
    var didUpdateInitialValues: Bool {
        if dogBirthday != initialDogBirthday { return true }
        if dogSex != initialDogSex { return true }
        if dogMicrochip != initialDogMicrochip { return true }
        if dogNotes != initialDogNotes { return true }
        if initialContacts.dogContacts.count != dogContacts.dogContacts.count { return true }
        for contact in initialContacts.dogContacts where dogContacts.dogContacts.first(where: { $0.contactUUID == contact.contactUUID && $0 == contact }) == nil {
            return true
        }
        return false
    }
    
    // MARK: - Setup
    
    func setup(delegate: DogsAddDogContactViewDelegate, dog: Dog?) {
        self.delegate = delegate
        dogContacts = (dog?.dogContacts.copy() as? DogContactManager) ?? DogContactManager()
        initialContacts = (dog?.dogContacts.copy() as? DogContactManager) ?? DogContactManager()
        dogBirthday = dog?.dogBirthday
        dogSex = dog?.dogSex
        dogMicrochip = dog?.dogMicrochip
        dogNotes = dog?.dogNotes
        initialDogBirthday = dog?.dogBirthday
        initialDogSex = dog?.dogSex
        initialDogMicrochip = dog?.dogMicrochip
        initialDogNotes = dog?.dogNotes
        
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
        notesTextView.text = dogNotes

        tableView.reloadData()
    }
    
    // MARK: - Functions
    
    func didAddContact(contact: DogContact) {
        dogContacts.addContact(contact: contact)
        tableView.reloadData()
        delegate?.didUpdateContactCount()
    }
    
    func didUpdateContact(contact: DogContact) {
        dogContacts.addContact(contact: contact)
        tableView.reloadData()
        delegate?.didUpdateContactCount()
    }
    
    func didRemoveContact(contactUUID: UUID) {
        dogContacts.removeContact(contactUUID: contactUUID)
        tableView.reloadData()
        delegate?.didUpdateContactCount()
    }
    
    func updateDogPropertiesFromFields() {
        dogBirthday = birthdayWasEdited ? birthdayDatePickerDate : nil
        dogSex = sexLabel.text
        dogMicrochip = microchipTextField.text
        dogNotes = notesTextView.text
    }
    
    // MARK: - Table View Data Source
    
    func numberOfSections(in _: UITableView) -> Int {
        return GlobalTypes.shared.dogContactTypes.count
    }
    
    func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int {
        return 1
    }
    
    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        let lastSection = GlobalTypes.shared.dogContactTypes.count - 1
        return section == lastSection ? 0 : Constant.Constraint.Spacing.contentTallIntraVert
    }
    
    func tableView(_: UITableView, viewForFooterInSection section: Int) -> UIView? {
        let lastSection = GlobalTypes.shared.dogContactTypes.count - 1
        guard section != lastSection else { return nil }
        let footer = HoundHeaderFooterView()
        return footer
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: DogsAddDogContactTypeTVC.reuseIdentifier, for: indexPath)
        if let casted = cell as? DogsAddDogContactTypeTVC {
            let type = GlobalTypes.shared.dogContactTypes[indexPath.section]
            let count = dogContacts.dogContacts.count(where: { $0.contactTypeId == type.contactTypeId })
            casted.setup(contactType: type, count: count)
            casted.containerView.roundCorners(setCorners: .all)
        }
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let type = GlobalTypes.shared.dogContactTypes[indexPath.section]
        let contacts = dogContacts.dogContacts.filter { $0.contactTypeId == type.contactTypeId }
        delegate?.shouldOpenContactType(contactType: type, contacts: contacts)
    }
    
    // MARK: - UITextFieldDelegate
    
    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        switch textField {
        case birthdayTextField:
            birthdayWasEditedBeforeEditing = birthdayWasEdited
            birthdayBeforeEditing = birthdayWasEdited ? birthdayDatePickerDate : nil
            let vc = DatePickerSheetVC()
            let initialDate: Date? = {
                guard birthdayWasEdited else { return nil }
                var utcCalendar = Calendar(identifier: .iso8601)
                utcCalendar.timeZone = TimeZone(secondsFromGMT: 0)!
                let components = utcCalendar.dateComponents([.year, .month, .day], from: birthdayDatePickerDate)
                var localCalendar = Calendar(identifier: .iso8601)
                localCalendar.timeZone = UserConfiguration.timeZone
                return localCalendar.date(from: components)
            }()
            vc.setup(initialDate: initialDate, delegate: self)
            PresentationManager.enqueueViewController(vc)
            return false
        default:
            return true
        }
    }
    
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        guard let currentText = textField.text, let stringRange = Range(range, in: currentText) else { return true }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: string)
        switch textField {
        case microchipTextField:
            return updatedText.count <= Constant.Length.Dog.microchipNumber
        case birthdayTextField:
            return false
        default:
            return true
        }
    }

    // MARK: - UITextViewDelegate

    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        guard text != "\n" else {
            endEditing(true)
            return false
        }

        let currentText = textView.text ?? ""
        guard let stringRange = Range(range, in: currentText) else { return false }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: text)
        return updatedText.count <= Constant.Length.Dog.notes
    }

    func textViewDidChange(_ textView: UITextView) {
        if textView.text.contains("\n") {
            textView.text = textView.text.replacingOccurrences(of: "\n", with: "")
            endEditing(true)
        }
    }

    // MARK: - DatePickerSheetVCDelegate
    
    func datePickerSheetVC(_ vc: DatePickerSheetVC, didSelect date: Date) {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = UserConfiguration.timeZone
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        var utcCalendar = Calendar(identifier: .iso8601)
        utcCalendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let utcDate = utcCalendar.date(from: components) ?? date
        birthdayDatePickerDate = utcDate
        birthdayTextField.text = birthdayFormatter.string(from: utcDate)
        birthdayWasEdited = true
        birthdayBeforeEditing = nil
        birthdayWasEditedBeforeEditing = false
    }
    
    func datePickerSheetVCDidClear(_ vc: DatePickerSheetVC) {
        birthdayTextField.text = nil
        birthdayWasEdited = false
        birthdayBeforeEditing = nil
        birthdayWasEditedBeforeEditing = false
    }
    
    func datePickerSheetVCDidCancel(_ vc: DatePickerSheetVC) {
        if let previous = birthdayBeforeEditing {
            birthdayDatePickerDate = previous
            birthdayTextField.text = birthdayFormatter.string(from: previous)
        }
        else {
            birthdayTextField.text = nil
        }
        birthdayWasEdited = birthdayWasEditedBeforeEditing
        birthdayBeforeEditing = nil
        birthdayWasEditedBeforeEditing = false
    }
    
    // MARK: - Drop Down
    
    @objc private func didTapScreen(sender: UITapGestureRecognizer) {
        endEditing(true)
        dropDownManager.hideDropDownIfNotTapped(sender: sender)
    }
    
    func willShowDropDown(_ identifier: any HoundDropDownType, animated: Bool) {
        guard let type = identifier as? DogsAddDogContactDropDownType else { return }
        switch type {
        case .sex:
            dropDownManager.show(identifier: .sex, numberOfRowsToShow: 2, animated: animated)
        }
    }
    
    func setupCellForDropDown(cell: HoundDropDownTVC, indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let type = identifier as? DogsAddDogContactDropDownType else { return }
        switch type {
        case .sex:
            let option = sexOptions[indexPath.row]
            cell.label.text = option
            cell.setCustomSelected(option == dogSex, animated: false)
        }
    }
    
    func numberOfRows(section _: Int, identifier _: any HoundDropDownType) -> Int {
        return sexOptions.count
    }
    
    func numberOfSections(identifier _: any HoundDropDownType) -> Int {
        return 1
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
    
    // MARK: - Setup Elements
    
    override func addSubViews() {
        super.addSubViews()
        addSubview(infoStack)
        addSubview(tableView)
        addSubview(notesStack)
        addGestureRecognizer(didTapGesture)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        infoStack.snp.makeConstraints { make in
            make.top.equalTo(snp.top)
            make.leading.equalTo(snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
        
        birthdayTextField.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }
        
        sexLabel.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        microchipTextField.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        notesTextView.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Input.textViewHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textViewMaxHeight)
        }

        tableView.snp.makeConstraints { make in
            make.top.equalTo(infoStack.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.equalToSuperview()
            make.trailing.equalToSuperview()
            make.bottom.equalTo(notesStack.snp.top).offset(-Constant.Constraint.Spacing.contentTallIntraVert)
        }

        notesStack.snp.makeConstraints { make in
            make.leading.equalTo(snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalToSuperview().inset(Constant.Constraint.Spacing.absoluteVertInset)
        }
    }
}
