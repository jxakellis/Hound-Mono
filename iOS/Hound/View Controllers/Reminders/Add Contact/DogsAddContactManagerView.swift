//
//  DogsAddContactManagerView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class DogsAddContactManagerView: HoundView, UITextFieldDelegate {
    // MARK: - Elements
    
    // TODO work on the placeholder text for a lot of these fields. make them more standard and what placeholders are like for these kind of input fieldss
    // TODO customize what type of keyboard is shown for these different firelds. it shouldnt alwas be the basic keyboard, some should be number pads or other types of stuff
    // TODO add input validation to these different fields of some kind (does apple support this validation/type natively so we dont have to make it ourselves?), they should support lots of different locates. not all filds need validation (e.g. address we just trust that the user put in the right thing
    private let nameHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Name"
        return label
    }()
    
    private lazy var nameTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.shouldInsetText = true
        textField.placeholder = "Enter name..."
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.delegate = self
        return textField
    }()
    
    private lazy var nameStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(nameHeaderLabel)
        stack.addArrangedSubview(nameTextField)
        return stack
    }()
    
    private let policyHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Policy Number"
        return label
    }()
    
    private lazy var policyTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.shouldInsetText = true
        textField.placeholder = "Policy number"
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.delegate = self
        return textField
    }()
    
    private lazy var policyStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(policyHeaderLabel)
        stack.addArrangedSubview(policyTextField)
        return stack
    }()
    
    private let addressHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Address"
        return label
    }()
    
    // TODO it should be more lie the whole thing of where address 1 is the aactual address then the second line is aparatment/unit/etc, make placeholders refect that sort of notion
    private lazy var address1TextField: HoundTextField = {
        let textField = DogsAddContactManagerView.standardTextField()
        textField.placeholder = "Address line 1"
        textField.delegate = self
        return textField
    }()
    private lazy var address2TextField: HoundTextField = {
        let textField = DogsAddContactManagerView.standardTextField()
        textField.placeholder = "Address line 2"
        textField.delegate = self
        return textField
    }()
    private lazy var cityTextField: HoundTextField = {
        let textField = DogsAddContactManagerView.standardTextField()
        textField.placeholder = "City"
        textField.delegate = self
        return textField
    }()
    private lazy var stateTextField: HoundTextField = {
        let textField = DogsAddContactManagerView.standardTextField()
        textField.placeholder = "State"
        textField.delegate = self
        return textField
    }()
    private lazy var zipTextField: HoundTextField = {
        let textField = DogsAddContactManagerView.standardTextField()
        textField.placeholder = "ZIP Code"
        textField.delegate = self
        return textField
    }()
    
    private lazy var addressStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(addressHeaderLabel)
        stack.addArrangedSubview(address1TextField)
        stack.addArrangedSubview(address2TextField)
        stack.addArrangedSubview(cityTextField)
        stack.addArrangedSubview(stateTextField)
        stack.addArrangedSubview(zipTextField)
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentIntraVert
        return stack
    }()
    
    private let phoneHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Phone"
        return label
    }()
    
    private lazy var phoneTextField: HoundTextField = {
        let textField = DogsAddContactManagerView.standardTextField()
        textField.placeholder = "Phone number"
        textField.delegate = self
        return textField
    }()
    private lazy var phoneStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(phoneHeaderLabel)
        stack.addArrangedSubview(phoneTextField)
        return stack
    }()
    
    private let emailHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Email"
        return label
    }()
    
    // TODO these placeholders shouldn't just exactly copy what the header says, it should be more standard hound format for how laceholders look
    private lazy var emailTextField: HoundTextField = {
        let textField = DogsAddContactManagerView.standardTextField()
        textField.placeholder = "Email"
        textField.delegate = self
        return textField
    }()
    private lazy var emailStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(emailHeaderLabel)
        stack.addArrangedSubview(emailTextField)
        return stack
    }()
    
    private let websiteHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Website"
        return label
    }()
    
    private lazy var websiteTextField: HoundTextField = {
        let textField = DogsAddContactManagerView.standardTextField()
        textField.placeholder = "Website"
        textField.delegate = self
        return textField
    }()
    private lazy var websiteStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(websiteHeaderLabel)
        stack.addArrangedSubview(websiteTextField)
        return stack
    }()
    
    private let notesHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        label.text = "Notes"
        return label
    }()
    
    private lazy var notesTextField: HoundTextField = {
        let textField = DogsAddContactManagerView.standardTextField()
        textField.placeholder = "Notes"
        textField.delegate = self
        return textField
    }()
    private lazy var notesStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(notesHeaderLabel)
        stack.addArrangedSubview(notesTextField)
        return stack
    }()
    
    private lazy var finalStack: HoundStackView = {
        let stack = HoundStackView(arrangedSubviews: [nameStack, policyStack, addressStack, phoneStack, emailStack, websiteStack, notesStack])
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        return stack
    }()
    
    // MARK: - Properties
    
    // TODO no force unwrapping allowed
    private var contactType: DogContactType = GlobalTypes.shared.dogContactTypes.first!
    private var contactToUpdate: DogContact?
    
    // MARK: - Setup
    
    func setup(contactType: DogContactType, contactToUpdate: DogContact?) {
        self.contactType = contactType
        self.contactToUpdate = contactToUpdate
        
        nameTextField.text = contactToUpdate?.contactName
        policyTextField.text = contactToUpdate?.contactPolicyNumber
        address1TextField.text = contactToUpdate?.contactAddress1
        address2TextField.text = contactToUpdate?.contactAddress2
        cityTextField.text = contactToUpdate?.contactCity
        stateTextField.text = contactToUpdate?.contactState
        zipTextField.text = contactToUpdate?.contactZip
        phoneTextField.text = contactToUpdate?.contactPhone
        emailTextField.text = contactToUpdate?.contactEmail
        websiteTextField.text = contactToUpdate?.contactWebsite
        notesTextField.text = contactToUpdate?.contactNotes
        
        policyStack.isHidden = !contactType.policyNumberEnabled
        addressStack.isHidden = !contactType.addressEnabled
        phoneStack.isHidden = !contactType.phoneEnabled
        emailStack.isHidden = !contactType.emailEnabled
        websiteStack.isHidden = !contactType.websiteEnabled
        notesStack.isHidden = !contactType.notesEnabled
    }
    
    func constructContact() -> DogContact? {
        let contact = contactToUpdate ?? DogContact()
        contact.contactTypeId = contactType.contactTypeId
        contact.contactName = nameTextField.text ?? Constant.Class.DogContact.defaultContactName
        contact.contactPolicyNumber = policyTextField.text
        contact.contactAddress1 = address1TextField.text
        contact.contactAddress2 = address2TextField.text
        contact.contactCity = cityTextField.text
        contact.contactState = stateTextField.text
        contact.contactZip = zipTextField.text
        contact.contactPhone = phoneTextField.text
        contact.contactEmail = emailTextField.text
        contact.contactWebsite = websiteTextField.text
        contact.contactNotes = notesTextField.text
        return contact
    }

    // MARK: - UITextFieldDelegate

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        guard let currentText = textField.text, let stringRange = Range(range, in: currentText) else { return true }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: string)
        let limit: Int
        switch textField {
        case nameTextField:
            limit = Constant.Length.DogContact.name
        case policyTextField:
            limit = Constant.Length.DogContact.policyNumber
        case address1TextField, address2TextField:
            limit = Constant.Length.DogContact.address
        case cityTextField:
            limit = Constant.Length.DogContact.city
        case stateTextField:
            limit = Constant.Length.DogContact.state
        case zipTextField:
            limit = Constant.Length.DogContact.zip
        case phoneTextField:
            limit = Constant.Length.DogContact.phone
        case emailTextField:
            limit = Constant.Length.DogContact.email
        case websiteTextField:
            limit = Constant.Length.DogContact.website
        case notesTextField:
            limit = Constant.Length.DogContact.notes
        default:
            limit = Int.max
        }
        return updatedText.count <= limit
    }
    
    // MARK: - Setup Elements
    
    override func addSubViews() {
        super.addSubViews()
        addSubview(finalStack)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        finalStack.snp.makeConstraints { make in
            make.top.equalTo(snp.top)
            make.leading.equalTo(snp.leading)
            make.trailing.equalTo(snp.trailing)
            make.bottom.equalTo(snp.bottom)
        }
    }
    
    // MARK: - Helpers
    
    private static func standardTextField() -> HoundTextField {
        let textField = HoundTextField()
        textField.shouldInsetText = true
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        return textField
    }
}
