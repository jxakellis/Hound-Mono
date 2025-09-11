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

final class DogsAddDogContactView: HoundView, UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate, UIGestureRecognizerDelegate, HoundDropDownDataSource, HoundDropDownManagerDelegate {
    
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
    
    private lazy var birthdayDatePicker: HoundDatePicker = {
        let picker = HoundDatePicker()
        picker.datePickerMode = .date
        picker.preferredDatePickerStyle = .wheels
        picker.addTarget(self, action: #selector(didUpdateBirthdayDatePicker), for: .valueChanged)
        return picker
    }()
    
    private lazy var birthdayToolBar: UIToolbar = {
        let toolBar = UIToolbar()
        toolBar.sizeToFit()
        toolBar.barTintColor = .systemBackground
        toolBar.backgroundColor = .systemBackground
        toolBar.isTranslucent = false

        let cancelButton = HoundButton()
        cancelButton.setTitle("Cancel", for: .normal)
        cancelButton.titleLabel?.font = Constant.Visual.Font.smallButton
        cancelButton.applyStyle(.buttonCancel)
        cancelButton.shouldInsetText = true
        cancelButton.addTarget(self, action: #selector(didCancelBirthdayPicker), for: .touchUpInside)
        cancelButton.heightAnchor.constraint(equalToConstant: 32).isActive = true

        let clearButton = HoundButton()
        clearButton.setTitle("Clear", for: .normal)
        clearButton.titleLabel?.font = Constant.Visual.Font.smallButton
        clearButton.applyStyle(.buttonDestructive)
        clearButton.shouldInsetText = true
        clearButton.addTarget(self, action: #selector(didClearBirthdayPicker), for: .touchUpInside)
        clearButton.heightAnchor.constraint(equalToConstant: 32).isActive = true

        let doneButton = HoundButton()
        doneButton.setTitle("Done", for: .normal)
        doneButton.titleLabel?.font = Constant.Visual.Font.smallButton
        doneButton.applyStyle(.buttonDefault)
        doneButton.shouldInsetText = true
        doneButton.addTarget(self, action: #selector(didFinishBirthdayPicker), for: .touchUpInside)
        doneButton.heightAnchor.constraint(equalToConstant: 32).isActive = true

        let cancel = UIBarButtonItem(customView: cancelButton)
        let clear = UIBarButtonItem(customView: clearButton)
        let flex1 = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let flex2 = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let done = UIBarButtonItem(customView: doneButton)
        toolBar.setItems([cancel, flex1, clear, flex2, done], animated: false)
        return toolBar
    }()
    
    private lazy var birthdayTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.shouldInsetText = true
        textField.placeholder = "Select birthday..."
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.delegate = self
        textField.inputView = birthdayDatePicker
        textField.inputAccessoryView = birthdayToolBar
        textField.clearsOnBeginEditing = false
        textField.tintColor = .clear
        return textField
    }()
    
    private lazy var birthdayStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(birthdayHeaderLabel)
        stack.addArrangedSubview(birthdayTextField)
        return stack
    }()
    
    @objc private func didUpdateBirthdayDatePicker(_ sender: UIDatePicker) {
        birthdayTextField.text = birthdayFormatter.string(from: sender.date)
    }
    
    @objc private func didFinishBirthdayPicker() {
        birthdayTextField.text = birthdayFormatter.string(from: birthdayDatePicker.date)
        birthdayWasEdited = true
        birthdayTextField.resignFirstResponder()
        birthdayBeforeEditing = nil
        birthdayWasEditedBeforeEditing = false
    }
    
    @objc private func didCancelBirthdayPicker() {
        if let previous = birthdayBeforeEditing {
            birthdayDatePicker.date = previous
            birthdayTextField.text = birthdayFormatter.string(from: previous)
        } else {
            birthdayTextField.text = nil
        }
        birthdayWasEdited = birthdayWasEditedBeforeEditing
        birthdayTextField.resignFirstResponder()
        birthdayBeforeEditing = nil
        birthdayWasEditedBeforeEditing = false
    }
    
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
    
    var dogBirthday: Date?
    var dogSex: String?
    var dogMicrochip: String?
    
    private var initialDogBirthday: Date?
    private var initialDogSex: String?
    private var initialDogMicrochip: String?
    
    var didUpdateInitialValues: Bool {
        if dogBirthday != initialDogBirthday { return true }
        if dogSex != initialDogSex { return true }
        if dogMicrochip != initialDogMicrochip { return true }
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
        initialDogBirthday = dog?.dogBirthday
        initialDogSex = dog?.dogSex
        initialDogMicrochip = dog?.dogMicrochip
        
        birthdayWasEdited = dogBirthday != nil
        if let birthday = dogBirthday {
            birthdayDatePicker.date = birthday
            birthdayTextField.text = birthdayFormatter.string(from: birthday)
        }
        else {
            birthdayTextField.text = nil
        }
        sexLabel.text = dogSex
        microchipTextField.text = dogMicrochip
        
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
        dogBirthday = birthdayWasEdited ? birthdayDatePicker.date : nil
        dogSex = sexLabel.text
        dogMicrochip = microchipTextField.text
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
    
    func textFieldDidBeginEditing(_ textField: UITextField) {
        switch textField {
        case birthdayTextField:
            birthdayWasEditedBeforeEditing = birthdayWasEdited
            birthdayBeforeEditing = birthdayWasEdited ? birthdayDatePicker.date : nil
        default:
            break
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
        
        tableView.snp.makeConstraints { make in
            make.top.equalTo(infoStack.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.equalToSuperview()
            make.trailing.equalToSuperview()
            make.bottom.equalToSuperview().inset(Constant.Constraint.Spacing.absoluteVertInset)
        }
    }
}
