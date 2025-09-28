//
//  DogsAddContactManagerView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class DogsAddContactManagerView: HoundView, UITextFieldDelegate, UITextViewDelegate, UIGestureRecognizerDelegate {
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
        textField.placeholder = "Enter name..."
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.delegate = self
        textField.autocapitalizationType = .words
        textField.textContentType = .name
        textField.addTarget(self, action: #selector(textFieldEditingChanged(_:)), for: .editingChanged)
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
        textField.placeholder = "Enter policy number..."
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.delegate = self
        textField.keyboardType = .asciiCapable
        textField.autocapitalizationType = .allCharacters
        textField.textContentType = .none
        textField.addTarget(self, action: #selector(textFieldEditingChanged(_:)), for: .editingChanged)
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

    private lazy var address1TextField: HoundTextField = {
        let textField = DogsAddContactManagerView.standardTextField()
        textField.placeholder = "Street Address"
        textField.delegate = self
        textField.textContentType = .streetAddressLine1
        textField.autocapitalizationType = .words
        textField.addTarget(self, action: #selector(textFieldEditingChanged(_:)), for: .editingChanged)
        return textField
    }()
    private lazy var address2TextField: HoundTextField = {
        let textField = DogsAddContactManagerView.standardTextField()
        textField.placeholder = "Apt, Suite, Unit, Building"
        textField.delegate = self
        textField.textContentType = .streetAddressLine2
        textField.autocapitalizationType = .words
        textField.addTarget(self, action: #selector(textFieldEditingChanged(_:)), for: .editingChanged)
        return textField
    }()
    private lazy var cityTextField: HoundTextField = {
        let textField = DogsAddContactManagerView.standardTextField()
        textField.placeholder = "City"
        textField.delegate = self
        textField.autocapitalizationType = .words
        textField.textContentType = .addressCity
        textField.addTarget(self, action: #selector(textFieldEditingChanged(_:)), for: .editingChanged)
        return textField
    }()
    private lazy var stateTextField: HoundTextField = {
        let textField = DogsAddContactManagerView.standardTextField()
        textField.placeholder = "State / Province"
        textField.delegate = self
        textField.autocapitalizationType = .allCharacters
        textField.textContentType = .addressState
        textField.addTarget(self, action: #selector(textFieldEditingChanged(_:)), for: .editingChanged)
        return textField
    }()
    private lazy var zipTextField: HoundTextField = {
        let textField = DogsAddContactManagerView.standardTextField()
        textField.placeholder = "ZIP / Postal Code"
        textField.delegate = self
        textField.keyboardType = .numbersAndPunctuation
        textField.textContentType = .postalCode
        textField.autocapitalizationType = .allCharacters
        textField.addTarget(self, action: #selector(textFieldEditingChanged(_:)), for: .editingChanged)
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
        textField.placeholder = "Enter phone number..."
        textField.delegate = self
        textField.keyboardType = .phonePad
        textField.textContentType = .telephoneNumber
        textField.autocapitalizationType = .none
        textField.addTarget(self, action: #selector(textFieldEditingChanged(_:)), for: .editingChanged)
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

    private lazy var emailTextField: HoundTextField = {
        let textField = DogsAddContactManagerView.standardTextField()
        textField.placeholder = "name@example.com"
        textField.delegate = self
        textField.keyboardType = .emailAddress
        textField.textContentType = .emailAddress
        textField.autocapitalizationType = .none
        textField.addTarget(self, action: #selector(textFieldEditingChanged(_:)), for: .editingChanged)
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
        textField.placeholder = "example.com"
        textField.delegate = self
        textField.keyboardType = .URL
        textField.textContentType = .URL
        textField.autocapitalizationType = .none
        textField.addTarget(self, action: #selector(textFieldEditingChanged(_:)), for: .editingChanged)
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

    private lazy var notesTextView: HoundTextView = {
        let textView = HoundTextView()
        textView.delegate = self
        textView.textColor = UIColor.label
        textView.applyStyle(.borderThinGray)
        textView.placeholder = "Enter notes..."
        textView.autocapitalizationType = .sentences
        textView.returnKeyType = .done
        return textView
    }()
    private lazy var notesStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(notesHeaderLabel)
        stack.addArrangedSubview(notesTextView)
        return stack
    }()

    private lazy var finalStack: HoundStackView = {
        let stack = HoundStackView(arrangedSubviews: [nameStack, policyStack, addressStack, phoneStack, emailStack, websiteStack, notesStack])
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        return stack
    }()

    // MARK: - Properties

    private var contactType: DogContactType?
    private var contactToUpdate: DogContact?
    private var initialContact: DogContact?
    private var isSettingInitialValues: Bool = false

    var didUpdateInitialValuesHandler: (() -> Void)?

    var didUpdateInitialValues: Bool {
        guard let initialContact else {
            return true
        }
        guard let currentContact = snapshotContact() else {
            return false
        }
        return initialContact != currentContact
    }

    // MARK: - Setup

    func setup(contactType: DogContactType, contactToUpdate: DogContact?) {
        isSettingInitialValues = true
        defer { isSettingInitialValues = false }

        self.contactType = contactType
        let sanitizedContactToUpdate = sanitizedContact(from: contactToUpdate)
        self.contactToUpdate = sanitizedContactToUpdate

        nameTextField.text = sanitizedContactToUpdate?.contactName
        policyTextField.text = sanitizedContactToUpdate?.contactPolicyNumber
        address1TextField.text = sanitizedContactToUpdate?.contactAddress1
        address2TextField.text = sanitizedContactToUpdate?.contactAddress2
        cityTextField.text = sanitizedContactToUpdate?.contactCity
        stateTextField.text = sanitizedContactToUpdate?.contactState
        zipTextField.text = sanitizedContactToUpdate?.contactZip
        phoneTextField.text = sanitizedContactToUpdate?.contactPhone
        emailTextField.text = sanitizedContactToUpdate?.contactEmail
        websiteTextField.text = sanitizedContactToUpdate?.contactWebsite
        notesTextView.text = sanitizedContactToUpdate?.contactNotes

        policyStack.isHidden = !contactType.policyNumberEnabled
        addressStack.isHidden = !contactType.addressEnabled
        phoneStack.isHidden = !contactType.phoneEnabled
        emailStack.isHidden = !contactType.emailEnabled
        websiteStack.isHidden = !contactType.websiteEnabled
        notesStack.isHidden = !contactType.notesEnabled

        remakePolicyConstraints()
        remakeAddressConstraints()
        remakePhoneConstraints()
        remakeEmailConstraints()
        remakeWebsiteConstraints()
        remakeNotesConstraints()

        initialContact = sanitizedContactToUpdate?.copy() as? DogContact
        if initialContact == nil {
            notifyDidUpdateInitialValuesIfNeeded()
        }
    }

    func constructContact() -> DogContact? {
        guard let contactType, validateFields() else { return nil }
        let contact = contactToUpdate ?? DogContact()
        contact.contactTypeId = contactType.contactTypeId

        // `validateFields` ensures that nameTextField contains a non-empty value.
        // Avoid defaulting to any placeholder name so that a blank name cannot slip through.
        let trimmedName = (nameTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        contact.contactName = trimmedName

        if policyStack.isHidden {
            contact.contactPolicyNumber = nil
        }
        else {
            contact.contactPolicyNumber = sanitizedOptionalText(policyTextField.text)
        }

        if addressStack.isHidden {
            contact.contactAddress1 = nil
            contact.contactAddress2 = nil
            contact.contactCity = nil
            contact.contactState = nil
            contact.contactZip = nil
        }
        else {
            contact.contactAddress1 = sanitizedOptionalText(address1TextField.text)
            contact.contactAddress2 = sanitizedOptionalText(address2TextField.text)
            contact.contactCity = sanitizedOptionalText(cityTextField.text)
            contact.contactState = sanitizedOptionalText(stateTextField.text)
            contact.contactZip = sanitizedOptionalText(zipTextField.text)
        }

        if phoneStack.isHidden {
            contact.contactPhone = nil
        }
        else {
            contact.contactPhone = sanitizedOptionalText(phoneTextField.text)
        }

        if emailStack.isHidden {
            contact.contactEmail = nil
        }
        else {
            contact.contactEmail = sanitizedOptionalText(emailTextField.text)
        }

        if websiteStack.isHidden {
            contact.contactWebsite = nil
        }
        else {
            contact.contactWebsite = sanitizedOptionalText(websiteTextField.text)
        }

        if notesStack.isHidden {
            contact.contactNotes = nil
        }
        else {
            contact.contactNotes = sanitizedOptionalText(notesTextView.text)
        }
        return contact
    }

    private func validateFields() -> Bool {
        var isValid = true
        if (nameTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            nameTextField.errorMessage = Constant.Error.ContactError.nameMissing
            isValid = false
        }
        else {
            nameTextField.errorMessage = nil
        }
        if let email = emailTextField.text, !email.isEmpty {
            let regex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"
            let pred = NSPredicate(format: "SELF MATCHES %@", regex)
            if pred.evaluate(with: email) == false {
                emailTextField.errorMessage = Constant.Error.ContactError.invalidEmail
                isValid = false
            }
            else {
                emailTextField.errorMessage = nil
            }
        }
        else {
            emailTextField.errorMessage = nil
        }

        if let phone = phoneTextField.text, !phone.isEmpty {
            let regex = "^[0-9+()\\-\\s]*$"
            let pred = NSPredicate(format: "SELF MATCHES %@", regex)
            if pred.evaluate(with: phone) == false {
                phoneTextField.errorMessage = Constant.Error.ContactError.invalidPhone
                isValid = false
            }
            else {
                phoneTextField.errorMessage = nil
            }
        }
        else {
            phoneTextField.errorMessage = nil
        }

        if let website = websiteTextField.text, !website.isEmpty {
            if URL(string: website) == nil {
                websiteTextField.errorMessage = Constant.Error.ContactError.invalidWebsite
                isValid = false
            }
            else {
                websiteTextField.errorMessage = nil
            }
        }
        else {
            websiteTextField.errorMessage = nil
        }

        return isValid
    }

    // MARK: - UITextFieldDelegate

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        dismissKeyboard()
        return false
    }

    func textFieldDidBeginEditing(_ textField: UITextField) {
        (closestParentViewController as? HoundScrollViewController)?.scrollDescendantViewToVisibleIfNeeded(textField)
    }

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        guard let currentText = textField.text, let stringRange = Range(range, in: currentText) else { return true }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: string)
        let limit: Int
        if textField == nameTextField, !string.isEmpty {
            nameTextField.errorMessage = nil
        }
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
            if string.rangeOfCharacter(from: CharacterSet.decimalDigits.inverted) != nil {
                return false
            }
            limit = Constant.Length.DogContact.zip
        case phoneTextField:
            if string.rangeOfCharacter(from: CharacterSet.decimalDigits.inverted) != nil {
                return false
            }
            limit = Constant.Length.DogContact.phone
        case emailTextField:
            limit = Constant.Length.DogContact.email
        case websiteTextField:
            limit = Constant.Length.DogContact.website
        default:
            limit = Int.max
        }
        let shouldApplyChange = updatedText.count <= limit
        if shouldApplyChange {
            scheduleDidUpdateInitialValuesIfNeeded()
        }
        return shouldApplyChange
    }

    // MARK: - UITextViewDelegate

    func textViewDidBeginEditing(_ textView: UITextView) {
        (closestParentViewController as? HoundScrollViewController)?.scrollDescendantViewToVisibleIfNeeded(textView)
    }

    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        let currentText = textView.text ?? ""
        guard let stringRange = Range(range, in: currentText) else { return false }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: text)
        let shouldApplyChange = updatedText.count <= Constant.Length.DogContact.notes
        if shouldApplyChange {
            scheduleDidUpdateInitialValuesIfNeeded()
        }
        return shouldApplyChange
    }

    func textViewDidChange(_: UITextView) {
        scheduleDidUpdateInitialValuesIfNeeded()
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        addSubview(finalStack)
    }

    override func setupConstraints() {
        super.setupConstraints()
        finalStack.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.equalToSuperview().offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalToSuperview().inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalToSuperview().inset(Constant.Constraint.Spacing.absoluteVertInset)
        }

        let textFields: [HoundTextField] = [
            nameTextField,
            policyTextField,
            address1TextField,
            address2TextField,
            cityTextField,
            stateTextField,
            zipTextField,
            phoneTextField,
            emailTextField,
            websiteTextField
        ]

        textFields.forEach { textField in
            textField.snp.makeConstraints { make in
                make.height.equalTo(self.snp.width)
                    .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                    .priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            }
        }

        notesTextView.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Input.textViewHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textViewMaxHeight)
        }

        remakePolicyConstraints()
        remakeAddressConstraints()
        remakePhoneConstraints()
        remakeEmailConstraints()
        remakeWebsiteConstraints()
        remakeNotesConstraints()
    }

    private func remakePolicyConstraints() {
        policyTextField.snp.remakeConstraints { make in
            if !policyStack.isHidden {
                make.height.equalTo(self.snp.width)
                    .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                    .priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            }
        }
    }

    private func remakeAddressConstraints() {
        [address1TextField, address2TextField, cityTextField, stateTextField, zipTextField].forEach { field in
            field.snp.remakeConstraints { make in
                if !addressStack.isHidden {
                    make.height.equalTo(self.snp.width)
                        .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                        .priority(.high)
                    make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
                }
            }
        }
    }

    private func remakePhoneConstraints() {
        phoneTextField.snp.remakeConstraints { make in
            if !phoneStack.isHidden {
                make.height.equalTo(self.snp.width)
                    .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                    .priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            }
        }
    }

    private func remakeEmailConstraints() {
        emailTextField.snp.remakeConstraints { make in
            if !emailStack.isHidden {
                make.height.equalTo(self.snp.width)
                    .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                    .priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            }
        }
    }

    private func remakeWebsiteConstraints() {
        websiteTextField.snp.remakeConstraints { make in
            if !websiteStack.isHidden {
                make.height.equalTo(self.snp.width)
                    .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                    .priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            }
        }
    }

    private func remakeNotesConstraints() {
        notesTextView.snp.remakeConstraints { make in
            if !notesStack.isHidden {
                make.height.equalTo(self.snp.width)
                    .multipliedBy(Constant.Constraint.Input.textViewHeightMultiplier)
                    .priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.textViewMaxHeight)
            }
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

    private func sanitizedOptionalText(_ text: String?) -> String? {
        guard let text else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return nil }
        return text
    }

    private func sanitizedContact(from contact: DogContact?) -> DogContact? {
        guard let contact else { return nil }
        guard let sanitizedCopy = contact.copy() as? DogContact else { return contact }
        sanitizedCopy.contactPolicyNumber = sanitizedOptionalText(contact.contactPolicyNumber)
        sanitizedCopy.contactAddress1 = sanitizedOptionalText(contact.contactAddress1)
        sanitizedCopy.contactAddress2 = sanitizedOptionalText(contact.contactAddress2)
        sanitizedCopy.contactCity = sanitizedOptionalText(contact.contactCity)
        sanitizedCopy.contactState = sanitizedOptionalText(contact.contactState)
        sanitizedCopy.contactZip = sanitizedOptionalText(contact.contactZip)
        sanitizedCopy.contactPhone = sanitizedOptionalText(contact.contactPhone)
        sanitizedCopy.contactEmail = sanitizedOptionalText(contact.contactEmail)
        sanitizedCopy.contactWebsite = sanitizedOptionalText(contact.contactWebsite)
        sanitizedCopy.contactNotes = sanitizedOptionalText(contact.contactNotes)
        return sanitizedCopy
    }

    // MARK: - Change Tracking

    private func snapshotContact() -> DogContact? {
        guard let contactType else { return nil }
        let contact = (contactToUpdate?.copy() as? DogContact) ?? DogContact()
        contact.contactTypeId = contactType.contactTypeId
        let trimmedName = (nameTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        contact.contactName = trimmedName

        contact.contactPolicyNumber = policyStack.isHidden ? nil : sanitizedOptionalText(policyTextField.text)
        if addressStack.isHidden {
            contact.contactAddress1 = nil
            contact.contactAddress2 = nil
            contact.contactCity = nil
            contact.contactState = nil
            contact.contactZip = nil
        }
        else {
            contact.contactAddress1 = sanitizedOptionalText(address1TextField.text)
            contact.contactAddress2 = sanitizedOptionalText(address2TextField.text)
            contact.contactCity = sanitizedOptionalText(cityTextField.text)
            contact.contactState = sanitizedOptionalText(stateTextField.text)
            contact.contactZip = sanitizedOptionalText(zipTextField.text)
        }
        contact.contactPhone = phoneStack.isHidden ? nil : sanitizedOptionalText(phoneTextField.text)
        contact.contactEmail = emailStack.isHidden ? nil : sanitizedOptionalText(emailTextField.text)
        contact.contactWebsite = websiteStack.isHidden ? nil : sanitizedOptionalText(websiteTextField.text)
        contact.contactNotes = notesStack.isHidden ? nil : sanitizedOptionalText(notesTextView.text)
        return contact
    }

    @objc private func textFieldEditingChanged(_: UITextField) {
        scheduleDidUpdateInitialValuesIfNeeded()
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
}
