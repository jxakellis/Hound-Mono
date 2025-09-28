//
//  ServerMissingNameVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/26/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol ServerMissingNameVCDelegate: AnyObject {
    func serverMissingNameVC(_ controller: ServerMissingNameVC, didUpdateWith firstName: String, lastName: String)
}

final class ServerMissingNameVC: HoundViewController, UITextFieldDelegate {
    private enum LocalConstant {
        static let keyboardPadding = Constant.Constraint.Spacing.contentTallIntraVert
    }

    // TODO TEST that this doesnt open if no internet
    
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
    
    // MARK: - Elements
    
    private lazy var introductionView: HoundIntroductionView = {
        let view = HoundIntroductionView()
        view.backgroundImageView.image = UIImage(named: "autumnForestFamilyWithDog")
        view.pageHeaderLabel.text = "Add Your Name"
        view.pageDescriptionLabel.text = "We couldn't find your first and last name. Enter them to finish setting things up"
        return view
    }()
    
    private let firstNameLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "First Name"
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        return label
    }()
    
    private lazy var firstNameTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.autocapitalizationType = .words
        textField.textContentType = .givenName
        textField.returnKeyType = .next
        textField.placeholder = "Enter name..."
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
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        return label
    }()
    
    private lazy var lastNameTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.autocapitalizationType = .words
        textField.textContentType = .familyName
        textField.returnKeyType = .done
        textField.placeholder = "Enter name..."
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
        button.setTitle("Save", for: .normal)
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
    
    @objc private func textDidChange(_ textField: UITextField) {
        textField.errorMessage = nil
        updateContinueButtonState()
    }
    
    @objc private func didTapContinue() {
        view.dismissKeyboard()
        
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
    
    // MARK: - Properties

    private weak var delegate: ServerMissingNameVCDelegate?
    private var initialFirstName: String?
    private var initialLastName: String?
    private var keyboardObservers: [NSObjectProtocol] = []
    private var currentKeyboardFrame: CGRect = .zero
    private var currentKeyboardTranslation: CGFloat = 0
    
    // MARK: - Main
    
    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .fullScreen
    }
    
    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        registerForKeyboardNotifications()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard (currentKeyboardFrame.isNull == false && currentKeyboardFrame.height > 0) || currentKeyboardTranslation != 0 else {
            return
        }

        let translation = calculateKeyboardTranslation(
            forKeyboardFrame: currentKeyboardFrame,
            previousTranslation: currentKeyboardTranslation
        )
        currentKeyboardTranslation = translation
        applyKeyboardTranslation(translation, animated: false)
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
    
    deinit {
        keyboardObservers.forEach { NotificationCenter.default.removeObserver($0) }
        keyboardObservers.removeAll()
    }
    
    // MARK: - Functions
    
    private func applyInitialValues() {
        firstNameTextField.text = initialFirstName
        lastNameTextField.text = initialLastName
        firstNameTextField.errorMessage = nil
        lastNameTextField.errorMessage = nil
    }
    
    private func updateContinueButtonState() {
        let firstName = firstNameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let lastName = lastNameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        continueButton.isEnabled = firstName.isEmpty == false && lastName.isEmpty == false
    }

    private func registerForKeyboardNotifications() {
        keyboardObservers.forEach { NotificationCenter.default.removeObserver($0) }
        currentKeyboardFrame = .zero
        currentKeyboardTranslation = 0
        introductionView.contentView.transform = .identity
        introductionView.updateWhiteBackgroundOffset(for: 0)
        keyboardObservers = [
            NotificationCenter.default.addObserver(
                forName: UIResponder.keyboardWillChangeFrameNotification,
                object: nil,
                queue: .main
            ) { [weak self] notification in
                self?.handleKeyboardNotification(notification)
            },
            NotificationCenter.default.addObserver(
                forName: UIResponder.keyboardWillHideNotification,
                object: nil,
                queue: .main
            ) { [weak self] notification in
                self?.handleKeyboardNotification(notification)
            }
        ]
    }

    private func handleKeyboardNotification(_ notification: Notification) {
        guard isViewLoaded, view.window != nil else { return }
        guard let userInfo = notification.userInfo else { return }

        let isHiding = notification.name == UIResponder.keyboardWillHideNotification
        let targetKeyboardFrame = isHiding ? .zero : (userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect) ?? .zero
        currentKeyboardFrame = targetKeyboardFrame

        view.layoutIfNeeded()

        let previousTranslation = currentKeyboardTranslation
        let translation = calculateKeyboardTranslation(
            forKeyboardFrame: targetKeyboardFrame,
            previousTranslation: previousTranslation
        )
        currentKeyboardTranslation = translation

        let animationDuration = userInfo[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval
            ?? Constant.Visual.Animation.moveMultipleElements
        let animationCurveRawValue = (userInfo[UIResponder.keyboardAnimationCurveUserInfoKey] as? UInt)
            ?? UInt(UIView.AnimationCurve.easeInOut.rawValue)
        let animationOptions = UIView.AnimationOptions(rawValue: animationCurveRawValue << 16).union(.beginFromCurrentState)

        applyKeyboardTranslation(
            translation,
            animated: true,
            duration: animationDuration,
            options: animationOptions
        )
    }

    private func calculateKeyboardTranslation(forKeyboardFrame keyboardFrame: CGRect, previousTranslation: CGFloat) -> CGFloat {
        guard view.window != nil else { return 0 }
        guard keyboardFrame.isNull == false, keyboardFrame.height > 0 else { return 0 }

        let keyboardFrameInView = view.convert(keyboardFrame, from: nil)
        let intersection = view.bounds.intersection(keyboardFrameInView)
        guard intersection.isNull == false, intersection.height > 0 else { return 0 }

        let keyboardHeight = intersection.height
        let convertedStackFrame = introductionView.contentView.convert(contentStack.bounds, to: view)
        let baselineMaxY = convertedStackFrame.maxY + previousTranslation
        let availableHeight = view.bounds.height - keyboardHeight
        let overlap = baselineMaxY + LocalConstant.keyboardPadding - availableHeight
        return max(0, overlap)
    }

    private func applyKeyboardTranslation(
        _ translation: CGFloat,
        animated: Bool,
        duration: TimeInterval = Constant.Visual.Animation.moveMultipleElements,
        options: UIView.AnimationOptions = [.beginFromCurrentState]
    ) {
        let adjustments = { [weak self] in
            guard let self else { return }
            self.introductionView.updateWhiteBackgroundOffset(for: translation)
            self.view.layoutIfNeeded()
        }

        if animated {
            view.layoutIfNeeded()
            UIView.animate(
                withDuration: duration,
                delay: 0,
                options: options,
                animations: adjustments
            )
        }
        else {
            adjustments()
        }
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
        
        introductionView.snp.makeConstraints { make in
            make.edges.equalTo(view.snp.edges)
        }
        
        contentStack.snp.makeConstraints { make in
            make.top.equalTo(introductionView.contentView.snp.top)
            make.horizontalEdges.equalTo(introductionView.contentView.snp.horizontalEdges)
            make.bottom.lessThanOrEqualTo(introductionView.contentView.snp.bottom)
        }
        
        [firstNameTextField, lastNameTextField].forEach({ textField in
            textField.snp.makeConstraints { make in
                    make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                    make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            }
        })
        
        continueButton.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension ServerMissingNameVC: PresentationQueueExclusive {}
