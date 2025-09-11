//
//  DogsAddContactManagerView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class DogsAddContactManagerView: HoundView {
    // TODO a bunch of these fields need either headers (if important enough) or placeholders. these should be readable and nice
    // TODO need input validation. enforce the length maximums as defined in length constant so these fields dont exceed the length max
    // MARK: - Elements
    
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
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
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
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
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
    
    private lazy var address1TextField = DogsAddContactManagerView.standardTextField()
    private lazy var address2TextField = DogsAddContactManagerView.standardTextField()
    private lazy var cityTextField = DogsAddContactManagerView.standardTextField()
    private lazy var stateTextField = DogsAddContactManagerView.standardTextField()
    private lazy var zipTextField = DogsAddContactManagerView.standardTextField()
    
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
    
    private lazy var phoneTextField = DogsAddContactManagerView.standardTextField()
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
    
    private lazy var emailTextField = DogsAddContactManagerView.standardTextField()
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
    
    private lazy var websiteTextField = DogsAddContactManagerView.standardTextField()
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
    
    private lazy var notesTextField = DogsAddContactManagerView.standardTextField()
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
