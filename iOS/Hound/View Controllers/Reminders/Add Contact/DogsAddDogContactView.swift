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

final class DogsAddDogContactView: HoundView, UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate {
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
        textField.placeholder = "MM/DD/YYYY"
        textField.shouldInsetText = true
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.delegate = self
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
    
    // TODO SEX should be a dropdown selectable option. default nothing but it is a dropdown thing
    private lazy var sexTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.shouldInsetText = true
        textField.placeholder = "Male/Female"
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.delegate = self
        return textField
    }()
    
    private lazy var sexStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(sexHeaderLabel)
        stack.addArrangedSubview(sexTextField)
        return stack
    }()
    
    private let microchipHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Microchip"
        return label
    }()
    
    // TODO work on a lot of these placeholders. make them more natural
    private lazy var microchipTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.shouldInsetText = true
        textField.placeholder = "Enter microchip..."
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.delegate = self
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
    
    // MARK: - Properties
    
    private weak var delegate: DogsAddDogContactViewDelegate?
    
    private(set) var dogContacts: DogContactManager = .init()
    private(set) var initialContacts: DogContactManager = .init()
    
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
        
        if let birthday = dogBirthday {
            let formatter = DateFormatter()
            formatter.dateFormat = "MM/dd/yyyy"
            formatter.timeZone = TimeZone(secondsFromGMT: 0)
            birthdayTextField.text = formatter.string(from: birthday)
        }
        sexTextField.text = dogSex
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
        if let text = birthdayTextField.text, !text.isEmpty {
            let formatter = DateFormatter()
            formatter.dateFormat = "MM/dd/yyyy"
            formatter.timeZone = TimeZone(secondsFromGMT: 0)
            dogBirthday = formatter.date(from: text)
        }
        else {
            dogBirthday = nil
        }
        dogSex = sexTextField.text
        dogMicrochip = microchipTextField.text
    }
    
    // MARK: - Table View Data Source
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return GlobalTypes.shared.dogContactTypes.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: DogsAddDogContactTypeTVC.reuseIdentifier, for: indexPath)
        if let casted = cell as? DogsAddDogContactTypeTVC {
            let type = GlobalTypes.shared.dogContactTypes[indexPath.row]
            let count = dogContacts.dogContacts.count(where: { $0.contactTypeId == type.contactTypeId })
            casted.setup(contactType: type, count: count)
            casted.containerView.roundCorners(setCorners: .all)
        }
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let type = GlobalTypes.shared.dogContactTypes[indexPath.row]
        let contacts = dogContacts.dogContacts.filter { $0.contactTypeId == type.contactTypeId }
        delegate?.shouldOpenContactType(contactType: type, contacts: contacts)
    }

    // MARK: - UITextFieldDelegate

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        guard let currentText = textField.text, let stringRange = Range(range, in: currentText) else { return true }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: string)
        switch textField {
        case sexTextField:
            return updatedText.count <= Constant.Length.Dog.sex
        case microchipTextField:
            return updatedText.count <= Constant.Length.Dog.microchipNumber
        case birthdayTextField:
            return updatedText.count <= 10
        default:
            return true
        }
    }
    
    // MARK: - Setup Elements
    
    override func addSubViews() {
        super.addSubViews()
        addSubview(infoStack)
        addSubview(tableView)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        infoStack.snp.makeConstraints { make in
            make.top.equalTo(snp.top)
            make.leading.equalTo(snp.leading)
            make.trailing.equalTo(snp.trailing)
        }
        
        tableView.snp.makeConstraints { make in
            make.top.equalTo(infoStack.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.equalTo(snp.leading)
            make.trailing.equalTo(snp.trailing)
            make.bottom.equalTo(snp.bottom)
        }
    }
}
