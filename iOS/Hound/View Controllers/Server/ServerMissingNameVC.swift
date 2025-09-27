//
//  ServerMissingNameVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/26/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol ServerMissingNameVCDelegate: AnyObject {
    func serverMissingNameVC(_ controller: ServerMissingNameVC, didUpdateWith firstName: String, lastName: String)
}

final class ServerMissingNameVC: HoundViewController, UITextFieldDelegate {
    private enum LocalConstant {
        static let headerText = "Add Your Name"
        static let descriptionText = "We couldn't find your first and last name on this account. Enter them to finish setting things up"
        static let continueButtonTitle = "Save"
    }
    
    // MARK: - Elements
    
    private let introductionView = HoundIntroductionView()
    
    private let firstNameLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "First Name"
        label.font = Constant.Visual.Font.primaryRegularLabel
        return label
    }()
    
    private lazy var firstNameTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.autocapitalizationType = .words
        textField.textContentType = .givenName
        textField.returnKeyType = .next
        textField.shouldInsetText = true
        textField.applyStyle(.borderThinGray)
        textField.delegate = self
        textField.addTarget(self, action: #selector(textDidChange(_:)), for: .editingChanged)
        return textField
    }()
    
    private lazy var firstNameStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(firstNameLabel)
        stack.addArrangedSubview(firstNameTextField)
        return stack
    }()
    
    private let lastNameLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Last Name"
        label.font = Constant.Visual.Font.primaryRegularLabel
        return label
    }()
    
    private lazy var lastNameTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.autocapitalizationType = .words
        textField.textContentType = .familyName
        textField.returnKeyType = .done
        textField.shouldInsetText = true
        textField.applyStyle(.borderThinGray)
        textField.delegate = self
        textField.addTarget(self, action: #selector(textDidChange(_:)), for: .editingChanged)
        return textField
    }()
    
    private lazy var lastNameStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(lastNameLabel)
        stack.addArrangedSubview(lastNameTextField)
        return stack
    }()
    
    private lazy var fieldsStack: HoundStackView = {
        let stack = HoundStackView(arrangedSubviews: [firstNameStack, lastNameStack])
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        return stack
    }()
    
    private lazy var continueButton: HoundButton = {
        let button = HoundButton()
        button.setTitle(LocalConstant.continueButtonTitle, for: .normal)
        button.applyStyle(.buttonDefault)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.addTarget(self, action: #selector(didTapContinue), for: .touchUpInside)
        return button
    }()
    
    private lazy var contentStack: HoundStackView = {
        let stack = HoundStackView(arrangedSubviews: [fieldsStack, continueButton])
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        return stack
    }()
    
    // MARK: - Properties
    
    private weak var delegate: ServerMissingNameVCDelegate?
    private var initialFirstName: String?
    private var initialLastName: String?
    
    // MARK: - Main
    
    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .fullScreen
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("NIB/Storyboard is not supported")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        isModalInPresentation = true
        introductionView.pageHeaderLabel.text = LocalConstant.headerText
        introductionView.pageDescriptionLabel.text = LocalConstant.descriptionText
        applyInitialValues()
        updateContinueButtonState()
    }
    
    // MARK: - Setup
    
    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground
        super.setupGeneratedViews()
    }
    
    override func addSubViews() {
        super.addSubViews()
        view.addSubview(introductionView)
        introductionView.contentView.addSubview(contentStack)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        NSLayoutConstraint.activate([
            introductionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            introductionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            introductionView.topAnchor.constraint(equalTo: view.topAnchor),
            introductionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        
        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: introductionView.contentView.topAnchor),
            contentStack.leadingAnchor.constraint(equalTo: introductionView.contentView.leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: introductionView.contentView.trailingAnchor),
            contentStack.bottomAnchor.constraint(lessThanOrEqualTo: introductionView.contentView.bottomAnchor)
        ])
        
        NSLayoutConstraint.activate([
            continueButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: view),
            continueButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight)
        ])
    }
    
    func setup(delegate: ServerMissingNameVCDelegate, firstName: String?, lastName: String?) {
        self.delegate = delegate
        initialFirstName = firstName
        initialLastName = lastName
        if isViewLoaded {
            applyInitialValues()
            updateContinueButtonState()
        }
    }
    
    private func applyInitialValues() {
        firstNameTextField.text = initialFirstName
        lastNameTextField.text = initialLastName
        firstNameTextField.errorMessage = nil
        lastNameTextField.errorMessage = nil
    }
    
    // MARK: - Actions
    
    @objc private func textDidChange(_ textField: UITextField) {
        textField.errorMessage = nil
        updateContinueButtonState()
    }
    
    @objc private func didTapContinue() {
        view.endEditing(true)
        
        let trimmedFirstName = firstNameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let trimmedLastName = lastNameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        var hasValidationError = false
        if trimmedFirstName.isEmpty {
            firstNameTextField.errorMessage = Constant.Error.UserError.firstNameMissing
            hasValidationError = true
        }
        
        if trimmedLastName.isEmpty {
            lastNameTextField.errorMessage = Constant.Error.UserError.lastNameMissing
            hasValidationError = true
        }
        
        guard hasValidationError == false else {
            updateContinueButtonState()
            return
        }
        
        continueButton.isEnabled = false
        continueButton.alpha = 0.5
        PresentationManager.beginFetchingInformationIndicator()
        UserRequest.updateProfile(
            firstName: trimmedFirstName,
            lastName: trimmedLastName,
            errorAlert: .automaticallyAlertOnlyForFailure,
            sourceFunction: .normal
        ) { [weak self] responseStatus, updatedFirstName, updatedLastName, houndError in
            guard let self else { return }
            PresentationManager.endFetchingInformationIndicator {
                self.updateContinueButtonState()
                
                guard responseStatus == .successResponse else {
                    if responseStatus == .noResponse {
                        houndError?.alert()
                    }
                    return
                }
                
                let finalFirstName = (updatedFirstName ?? trimmedFirstName).trimmingCharacters(in: .whitespacesAndNewlines)
                let finalLastName = (updatedLastName ?? trimmedLastName).trimmingCharacters(in: .whitespacesAndNewlines)
                
                self.delegate?.serverMissingNameVC(self, didUpdateWith: finalFirstName, lastName: finalLastName)
                self.dismiss(animated: true, completion: nil)
            }
        }
    }
    
    // MARK: - Helpers
    
    private func updateContinueButtonState() {
        let firstName = firstNameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let lastName = lastNameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        continueButton.isEnabled = firstName.isEmpty == false && lastName.isEmpty == false
        continueButton.alpha = continueButton.isEnabled ? 1.0 : 0.5
    }
    
    // MARK: - UITextFieldDelegate
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField === firstNameTextField {
            lastNameTextField.becomeFirstResponder()
        }
        else if textField === lastNameTextField {
            didTapContinue()
        }
        return true
    }
}
