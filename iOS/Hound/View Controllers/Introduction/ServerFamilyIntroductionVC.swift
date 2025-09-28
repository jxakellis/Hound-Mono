//
//  ServerFamilyIntroductionVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/3/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol ServerFamilyIntroductionVCDelegate: AnyObject {
    /// Invoked by FamilyRequest completionHandler either when successfully created or joined a family. If this function is invoked, this view has completed
    func didCreateOrJoinFamily()
}

final class ServerFamilyIntroductionVC: HoundViewController, UITextFieldDelegate {
    // MARK: - UITextFieldDelegate

    func textField(_ textField: UITextField, shouldChangeCharactersIn newRange: NSRange, replacementString newString: String) -> Bool {
        // attempt to read the range they are trying to change
        guard let previousText = textField.text, let newStringRange = Range(newRange, in: previousText) else {
            return true
        }

        // add their newString in the newRange to the previousText and uppercase it all
        var uppercasedUpdatedText = previousText
            .replacingCharacters(in: newStringRange, with: newString)
            .uppercased()

        // The user can delete whatever they want. We only want to check when they add a character
        guard uppercasedUpdatedText.count > previousText.count else {
            familyCodeJoinAction?.isEnabled = uppercasedUpdatedText
                .replacingOccurrences(of: "-", with: "")
                .count == familyCodeWithoutDashLength
            return true
        }

        // MARK: Verify new character is a valid character

        // A family code input can only contain the alphabet, numbers, and a dash (exclude 0, O, I, L). We automatically convert lowercase to uppercase.
        let acceptableCharacters = "ABCDEFGHJKMNPQRSTUVWXYZ123456789-"
        var containsInvalidCharacter = false
        for character in uppercasedUpdatedText where acceptableCharacters.firstIndex(of: character) == nil {
            containsInvalidCharacter = true
        }
        guard !containsInvalidCharacter else {
            return false
        }

        // MARK: Verify dash (-) placement and count

        // If uppercasedUpdatedText has a dash and previousText doesn't have a dash, the user added a dash.
        let dashPosition = familyCodeWithoutDashLength / 2
        if let dashIndexInNew = uppercasedUpdatedText.firstIndex(of: "-"),
           previousText.firstIndex(of: "-") == nil {
            let indexOfAddedDash = uppercasedUpdatedText.distance(from: uppercasedUpdatedText.startIndex, to: dashIndexInNew)
            // If the dash isn't exactly in the middle, reject the change
            if indexOfAddedDash != dashPosition {
                return false
            }
        }
        // If the previousText's first dash and uppercasedUpdatedText's last dash are in different indices, then the user is trying to add another dash
        else if previousText.firstIndex(of: "-") != uppercasedUpdatedText.lastIndex(of: "-") {
            return false
        }
        // If uppercasedUpdatedText doesn't have a dash and its length is ≥ half the total length, insert a dash at the halfw
        else if uppercasedUpdatedText.firstIndex(of: "-") == nil && uppercasedUpdatedText.count >= dashPosition {
            let dashIndexPosition = uppercasedUpdatedText.index(uppercasedUpdatedText.startIndex, offsetBy: dashPosition)
            uppercasedUpdatedText.insert("-", at: dashIndexPosition)
        }

        // MARK: Verify length

        if uppercasedUpdatedText.replacingOccurrences(of: "-", with: "").count > familyCodeWithoutDashLength {
            return false
        }

        // MARK: Check family code completion

        // To reach this point, the updated text only contains valid characters at valid positions
        familyCodeJoinAction?.isEnabled = uppercasedUpdatedText
            .replacingOccurrences(of: "-", with: "")
            .count == familyCodeWithoutDashLength

        // Update the text field's text
        textField.text = uppercasedUpdatedText

        // Return false because we manually set the text field's text
        return false
    }

    // MARK: - Elements

    private let introductionView = HoundIntroductionView()

    private lazy var createFamilyButton: HoundButton = {
        let button = HoundButton()

        button.setTitle("Create", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonCancel)
        button.addTarget(self, action: #selector(willCreateFamily), for: .touchUpInside)

        return button
    }()

    private let subDescriptionLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "As the head of your own Hound family, you'll manage its members and any in-app purchases"
        label.textAlignment = .center
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.tertiaryColorDescLabel
        label.textColor = UIColor.tertiaryLabel
        return label
    }()

    private lazy var joinFamilyButton: HoundButton = {
        let button = HoundButton()

        button.setTitle("Join", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonCancel)
        button.addTarget(self, action: #selector(willJoinFamily), for: .touchUpInside)

        return button
    }()

    private lazy var stack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(createFamilyButton)
        stack.addArrangedSubview(subDescriptionLabel)
        stack.addArrangedSubview(joinFamilyButton)
        stack.axis = .vertical
        
        stack.spacing = Constant.Constraint.Spacing.contentIntraVert
        stack.setCustomSpacing(Constant.Constraint.Spacing.contentTallIntraVert, after: subDescriptionLabel)
        return stack
    }()

    // MARK: - Properties

    private weak var delegate: ServerFamilyIntroductionVCDelegate?

    private var familyCodeJoinAction: HoundAlertController.Action?
    private let familyCodeWithoutDashLength = Constant.Length.Family.code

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

        introductionView.backgroundImageView.image = UIImage(named: "lightBeachFamilyPicnicWithDog")

        introductionView.pageHeaderLabel.text = "Family"

        introductionView.pageDescriptionLabel.text = "To use Hound, you must create or join a family. Families allow multiple users to collaborate on their pets' care"
    }

    // MARK: - Setup

    func setup(delegate: ServerFamilyIntroductionVCDelegate) {
        self.delegate = delegate
    }

    // MARK: - Functions

    @objc private func willCreateFamily(_: Any) {
        PresentationManager.beginFetchingInformationIndicator()
        FamilyRequest.create(errorAlert: .automaticallyAlertForNone) { responseStatus, houndError in
            PresentationManager.endFetchingInformationIndicator {
                // The user is already in a family so can't create a new one
                if houndError?.code == Constant.Error.APIFamilyReponse.joinInFamilyAlready.error(requestId: -1).code {
                    self.dismiss(animated: true, completion: nil)
                    return
                }

                guard responseStatus == .successResponse else {
                    // Manually alert because we want to intercept the possible joinInFamilyAlready error
                    houndError?.alert()
                    return
                }

                self.delegate?.didCreateOrJoinFamily()
                self.dismiss(animated: true, completion: nil)
            }
        }
    }

    @objc private func willJoinFamily(_: Any) {
        let familyCodeAlertController = HoundAlertController(
            title: "Join a Family",
            message: "The code is \(Constant.Length.Family.code) characters and case-insensitive"
        )
        var codeTextField: HoundTextField?
        familyCodeAlertController.addTextField { textField in
            textField.placeholder = "Enter a family code..."
            textField.autocapitalizationType = .allCharacters
            textField.textContentType = .oneTimeCode
            textField.delegate = self
            codeTextField = textField
        }
        let joinAction = HoundAlertController.Action(title: "Join", style: .default) { _ in
            guard let textField = codeTextField else { return }

            // Uppercase everything then strip dashes, whitespace, newlines
            let familyCode = (textField.text ?? "")
                .uppercased()
                .replacingOccurrences(of: "-", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            // Code is empty
            if familyCode.isEmpty {
                Constant.Error.APIFamilyRequest.familyCodeBlank.error().alert()
            }
            // Code isn't long enough
            else if familyCode.count != self.familyCodeWithoutDashLength {
                Constant.Error.APIFamilyRequest.familyCodeInvalid.error().alert()
            }
            // Client-side code is OK
            else {
                PresentationManager.beginFetchingInformationIndicator()
                FamilyRequest.update(
                    body: [Constant.Key.familyCode.rawValue: .string(familyCode)],
                    errorAlert: .automaticallyAlertForNone
                ) { responseStatus, houndError in
                    PresentationManager.endFetchingInformationIndicator {
                        if houndError?.code == Constant.Error.APIFamilyReponse.joinInFamilyAlready.error(requestId: -1).code {
                            self.dismiss(animated: true, completion: nil)
                            return
                        }
                        if houndError?.code == Constant.Error.APIFamilyReponse.limitFamilyMemberTooLow.error(requestId: -1).code {
                            let vc = LimitTooLowViewController()
                            PresentationManager.enqueueViewController(vc)
                            return
                        }
                        guard responseStatus == .successResponse else {
                            // Manually alert for all other errors
                            houndError?.alert()
                            return
                        }
                        self.delegate?.didCreateOrJoinFamily()
                        self.dismiss(animated: true, completion: nil)
                    }
                }
            }
        }
        joinAction.isEnabled = false
        familyCodeJoinAction = joinAction
        let cancelAction = HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil)
        familyCodeAlertController.addAction(joinAction)
        familyCodeAlertController.addAction(cancelAction)

        PresentationManager.enqueueViewController(familyCodeAlertController)
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()

        view.addSubview(introductionView)

        introductionView.contentView.addSubview(stack)
    }

    override func setupConstraints() {
        super.setupConstraints()

        // introductionView
        NSLayoutConstraint.activate([
            introductionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            introductionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            introductionView.topAnchor.constraint(equalTo: view.topAnchor),
            introductionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // stack
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: introductionView.contentView.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: introductionView.contentView.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: introductionView.contentView.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: introductionView.contentView.trailingAnchor)
        ])

        // createFamilyButton
        NSLayoutConstraint.activate([
            createFamilyButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: view),
            createFamilyButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight)
        ])

        // joinFamilyButton
        NSLayoutConstraint.activate([
            joinFamilyButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: view),
            joinFamilyButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight)
        ])
    }
}

// MARK: - PresentationQueueExclusive

extension ServerFamilyIntroductionVC: PresentationQueueExclusive {}
