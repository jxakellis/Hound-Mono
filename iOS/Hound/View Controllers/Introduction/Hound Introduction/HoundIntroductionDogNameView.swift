//
//  HoundIntroductionDogNameView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/3/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol HoundIntroductionDogNameViewDelegate: AnyObject {
    func willContinue(dogName: String?)
}

final class HoundIntroductionDogNameView: HoundView, UITextFieldDelegate, UIGestureRecognizerDelegate {
    // MARK: - UITextFieldDelegate

    func textFieldShouldBeginEditing(_: UITextField) -> Bool {
        dogManager?.dogs.first == nil
    }

    func textFieldShouldReturn(_: UITextField) -> Bool {
        dismissKeyboard()
        dogNameTextField.isEnabled = false
        continueButton.isEnabled = false
        delegate?.willContinue(dogName: inputDogName)
        return false
    }

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        guard let currentText = textField.text, let stringRange = Range(range, in: currentText) else {
            return true
        }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: string)
        return updatedText.count <= Constant.Length.Dog.name
    }

    // MARK: - UIGestureRecognizerDelegate

    func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        return true
    }

    // MARK: - Elements

    private let introductionView = HoundIntroductionView()

    private let dogNameTextField: HoundTextField = {
        let textField = HoundTextField(huggingPriority: 350, compressionResistancePriority: 350)
        textField.placeholder = "Ginger"
        textField.shouldInsetText = true
        textField.textAlignment = .center
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.autocapitalizationType = .words
        textField.textContentType = .name
        return textField
    }()

    private let continueButton: HoundButton = {
        let button = HoundButton(huggingPriority: 290, compressionResistancePriority: 290)
        button.staticCornerRadius = nil
        button.isEnabled = false
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.setTitle("Continue", for: .normal)
        button.applyStyle(.buttonCancel)
        return button
    }()

    private var mainStack: HoundStackView!

    // MARK: - Properties

    private weak var delegate: HoundIntroductionDogNameViewDelegate?

    private var inputDogName: String? {
        guard dogManager?.dogs.first == nil else {
            return nil
        }
        let trimmedText = dogNameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmedText.isEmpty ? Dog.Default.name : trimmedText
    }

    private var dogManager: DogManager?

    // MARK: - Setup

    func setup(delegate: HoundIntroductionDogNameViewDelegate, dogManager: DogManager) {
        self.delegate = delegate
        self.dogManager = dogManager

        dogNameTextField.delegate = self
        dogNameTextField.isEnabled = dogManager.dogs.isEmpty
        continueButton.isEnabled = true

        introductionView.backgroundImageView.image = UIImage(named: "autumnParkFamilyWithDog")

        if let dog = dogManager.dogs.first {
            introductionView.pageHeaderLabel.text = "We See You Have a Pack!"
            introductionView.pageDescriptionLabel.text = "You can manage \(dog.dogName)\(dogManager.dogs.count > 1 ? " (and other pets)" : "") on the next page"
            dogNameTextField.placeholder = dog.dogName
        }
        else {
            introductionView.pageHeaderLabel.text = "What Is Your Pet’s Name?"
            introductionView.pageDescriptionLabel.text = "We will generate a basic pet for you"
            dogNameTextField.placeholder = Dog.Default.name
            dismissKeyboardOnTap(delegate: self)
        }
    }

    // MARK: - Functions

    @objc private func didTouchUpInsideContinue(_: Any) {
        dismissKeyboard()
        dogNameTextField.isEnabled = false
        continueButton.isEnabled = false
        delegate?.willContinue(dogName: inputDogName)
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        backgroundColor = UIColor.systemBackground
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        addSubview(introductionView)

        mainStack = HoundStackView(arrangedSubviews: [dogNameTextField, continueButton])
        mainStack.axis = .vertical
        mainStack.spacing = Constant.Constraint.Spacing.contentSectionVert

        introductionView.contentView.addSubview(mainStack)

        continueButton.addTarget(self, action: #selector(didTouchUpInsideContinue), for: .touchUpInside)
    }

    override func setupConstraints() {
        super.setupConstraints()

        introductionView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        mainStack.snp.makeConstraints { make in
            make.centerX.equalTo(introductionView.contentView.snp.centerX)
            make.centerY.equalTo(introductionView.contentView.snp.centerY)
            make.leading.equalTo(introductionView.contentView.snp.leading)
            make.trailing.equalTo(introductionView.contentView.snp.trailing)
        }

        dogNameTextField.snp.makeConstraints { make in
            make.height.equalTo(continueButton.snp.height)
        }

        continueButton.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }
    }
}
