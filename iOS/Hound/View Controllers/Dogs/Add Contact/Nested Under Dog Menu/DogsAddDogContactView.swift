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

final class DogsAddDogContactView: HoundView, UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate, UITextViewDelegate {

    // MARK: - Elements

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

    // MARK: - Properties

    private weak var delegate: DogsAddDogContactViewDelegate?

    private(set) var dogContacts: DogContactManager = .init()
    private(set) var initialContacts: DogContactManager = .init()

    var dogMicrochip: String?
    var dogNotes: String?

    private var initialDogMicrochip: String?
    private var initialDogNotes: String?

    var didUpdateInitialValues: Bool {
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
        dogMicrochip = dog?.dogMicrochip
        dogNotes = dog?.dogNotes
        initialDogMicrochip = dog?.dogMicrochip
        initialDogNotes = dog?.dogNotes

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

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        guard let currentText = textField.text, let stringRange = Range(range, in: currentText) else { return true }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: string)
        switch textField {
        case microchipTextField:
            return updatedText.count <= Constant.Length.Dog.microchipNumber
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

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        addSubview(microchipStack)
        addSubview(notesStack)
        addSubview(tableView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        microchipStack.snp.makeConstraints { make in
            make.top.equalToSuperview()
            make.leading.equalToSuperview().offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalToSuperview().inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
        
        microchipTextField.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        tableView.snp.makeConstraints { make in
            make.top.equalTo(microchipStack.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.equalToSuperview()
            make.trailing.equalToSuperview()
        }

        notesStack.snp.makeConstraints { make in
            make.top.equalTo(tableView.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.equalToSuperview().offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalToSuperview().inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalToSuperview()
        }
        
        notesTextView.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Input.textViewHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textViewMaxHeight)
        }
    }
}
