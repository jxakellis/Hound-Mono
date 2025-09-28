//
//  SurveyAppExperienceVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/4/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import StoreKit
import UIKit

class SurveyAppExperienceVC: HoundScrollViewController, UITextViewDelegate {
    // MARK: - UITextViewDelegate

    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        // get the current text, or use an empty string if that failed
        let currentText = textView.text ?? ""

        // attempt to read the range they are trying to change, or exit if we can't
        guard let stringRange = Range(range, in: currentText) else { return false }

        // add their new text to the existing text
        let updatedText = currentText.replacingCharacters(in: stringRange, with: text)

        // make sure the result is under the defined character limit
        return updatedText.count <= Constant.Length.Survey.appExperienceFeedback
    }

    // MARK: - Elements

    private let pageHeaderView: HoundPageSheetHeaderView = {
        let view = HoundPageSheetHeaderView(huggingPriority: 350, compressionResistancePriority: 350)
        view.useLeftTextAlignment = false

        view.pageHeaderLabel.text = "How Are You Enjoying Hound?"
        view.pageHeaderLabel.textColor = UIColor.systemBackground

        view.backButton.applyStyle(.icon(tintColor: .systemBackground, backgroundCircleTintColor: .systemBlue))

        return view
    }()

    private func makeStarButton() -> HoundButton {
        let button = HoundButton(huggingPriority: 280, compressionResistancePriority: 280)
        button.setImage(UIImage(systemName: "star"), for: .normal)
        button.applyStyle(.icon(tintColor: .white, backgroundCircleTintColor: .clear))
        button.addTarget(self, action: #selector(didTapStar), for: .touchUpInside)
        return button
    }

    private lazy var oneStarButton: HoundButton = makeStarButton()
    private lazy var twoStarButton: HoundButton = makeStarButton()
    private lazy var threeStarButton: HoundButton = makeStarButton()
    private lazy var fourStarButton: HoundButton = makeStarButton()
    private lazy var fiveStarButton: HoundButton = makeStarButton()

    /// Stack view containing all star rating buttons
    private lazy var starsStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [oneStarButton, twoStarButton, threeStarButton, fourStarButton, fiveStarButton])
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.distribution = .equalSpacing
        stackView.translatesAutoresizingMaskIntoConstraints = false
        return stackView
    }()

    @objc private func didTapStar(_ sender: Any) {
        guard let tappedStar = sender as? HoundButton else { return }

        indexOfUserStarRating = orderedStarButtons.firstIndex(of: tappedStar)
    }

    private let descriptionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 270, compressionResistancePriority: 270)
        label.text = "What could we do to improve?"
        label.textAlignment = .center
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        label.textColor = UIColor.systemBackground
        return label
    }()

    private let suggestionTextView: HoundTextView = {
        let textView = HoundTextView(huggingPriority: 260, compressionResistancePriority: 260)

        textView.backgroundColor = UIColor.systemBackground
        textView.textColor = UIColor.label
        textView.font = Constant.Visual.Font.primaryRegularLabel
        textView.placeholder = "Share any thoughts, suggestions, or issues..."

        textView.applyStyle(.borderLabel)
        return textView
    }()

    private lazy var submitButton: HoundButton = {
        let button = HoundButton()

        button.setTitle("Submit", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonCancel)

        // Continue button is disabled until the user selects a rating
        button.isEnabled = false

        button.addTarget(self, action: #selector(didTapSubmit), for: .touchUpInside)

        return button
    }()

    @objc private func didTapSubmit(_: Any) {
        guard let indexOfUserStarRating else { return }

        let numStars = (indexOfUserStarRating + 1)

        // for numberOfStars, adjust the index 0-4 of the star rating to its actual 1-5 value.
        SurveyFeedbackRequest.create(
            numberOfStars: numStars,
            appExperienceFeedback: suggestionTextView.text ?? "",
            errorAlert: .automaticallyAlertForNone
        ) { _, _ in
        }

        HapticsManager.notification(.success)
        dismiss(animated: true) {
            // After we successfully submit this survey and dismiss the view, thank the user
            PresentationManager.enqueueBanner(title: Constant.Visual.BannerText.surveyFeedbackAppExperienceTitle, subtitle: Constant.Visual.BannerText.surveyFeedbackAppExperienceSubtitle, style: .success)

            guard numStars >= 4 else {
                return
            }

            guard let window = UIApplication.keyWindow?.windowScene else {
                HoundLogger.Features.engagement.error("SurveyAppExperienceVC.didTapSubmit: Window not established for user to rate Hound")
                return
            }

            // Delay this call slightly so that current ui elements have time to complete
            DispatchQueue.main.async {
                HoundLogger.Features.engagement.debug("SurveyAppExperienceVC.didTapSubmit: Asking user to rate Hound")

                if #available(iOS 16, *) {
                    AppStore.requestReview(in: window)
                }
                else {
                    SKStoreReviewController.requestReview(in: window)
                }

                LocalConfiguration.localPreviousDatesUserReviewRequested.append(Date())
                LocalConfiguration.persistPreviousDatesUserReviewRequested()
            }
        }
    }

    // MARK: - Properties

    /// An ordered array of the star buttons, where index 0 is 1 star and index 4 is 5 stars
    private var orderedStarButtons: [HoundButton] {
        return [oneStarButton, twoStarButton, threeStarButton, fourStarButton, fiveStarButton]
    }

    private var storedIndexOfUserStarRating: Int?
    /// The index of what star the user rated Hound (1 star = 0 & 5 stars = 4)
    private var indexOfUserStarRating: Int? {
        get {
            return storedIndexOfUserStarRating
        }
        set {
            let oldValue = storedIndexOfUserStarRating
            storedIndexOfUserStarRating = newValue

            guard let indexOfUserStarRating, oldValue != indexOfUserStarRating else {
                // The rating is being set to nil or the new rating is the same as the old rating, so clear all of the stars and the rating
                storedIndexOfUserStarRating = nil

                submitButton.isEnabled = false
                for starButton in orderedStarButtons {
                    starButton.isUserInteractionEnabled = false
                    UIView.transition(
                        with: starButton,
                        duration: Constant.Visual.Animation.selectSingleElement,
                        options: .transitionCrossDissolve
                    ) {
                        starButton.setImage(UIImage(systemName: "star"), for: .normal)
                    } completion: { _ in
                        starButton.isUserInteractionEnabled = true
                    }
                }
                return
            }

            // Find the number of stars the user rated
            // If the user rated 3 stars, then we want to change stars 1, 2, and 3 to being the selected filled star image, and change stars 4 and 5 to the unfilled star image
            let selectedStarButtons = indexOfUserStarRating >= orderedStarButtons.count ? orderedStarButtons : Array(orderedStarButtons.prefix(through: indexOfUserStarRating))
            let unselectedStarButtons = orderedStarButtons.filter { starButton in
                selectedStarButtons.contains(starButton) == false
            }

            submitButton.isEnabled = true
            for selectedStarButton in selectedStarButtons {
                selectedStarButton.isUserInteractionEnabled = false
                UIView.transition(
                    with: selectedStarButton,
                    duration: Constant.Visual.Animation.selectSingleElement,
                    options: .transitionCrossDissolve
                ) {
                    selectedStarButton.setImage(UIImage(systemName: "star.fill"), for: .normal)
                } completion: { _ in
                    selectedStarButton.isUserInteractionEnabled = true
                }
            }
            for unselectedStarButton in unselectedStarButtons {
                unselectedStarButton.isUserInteractionEnabled = false
                UIView.transition(
                    with: unselectedStarButton,
                    duration: Constant.Visual.Animation.selectSingleElement,
                    options: .transitionCrossDissolve
                ) {
                    unselectedStarButton.setImage(UIImage(systemName: "star"), for: .normal)
                } completion: { _ in
                    unselectedStarButton.isUserInteractionEnabled = true
                }
            }
        }
    }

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

        // When this view controller is constructed, check that we requested survey feedback for app exp
        LocalConfiguration.localPreviousDatesUserSurveyFeedbackAppExperienceRequested.append(Date())

        suggestionTextView.delegate = self
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBlue

        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        containerView.addSubview(pageHeaderView)
        containerView.addSubview(starsStackView)
        containerView.addSubview(descriptionLabel)
        containerView.addSubview(suggestionTextView)
        containerView.addSubview(submitButton)
    }

    override func setupConstraints() {
        super.setupConstraints()

        // pageHeaderView
        NSLayoutConstraint.activate([
            pageHeaderView.topAnchor.constraint(equalTo: containerView.topAnchor),
            pageHeaderView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            pageHeaderView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor)
        ])

        // starsStackView
        NSLayoutConstraint.activate([
            starsStackView.topAnchor.constraint(equalTo: pageHeaderView.bottomAnchor, constant: Constant.Constraint.Spacing.contentTallIntraVert),
            starsStackView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset * 2.0),
            starsStackView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset * 2.0)
        ])

        // Make all stars equal size and square
        for starButton in orderedStarButtons {
            NSLayoutConstraint.activate([
                starButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier * 1.5, relativeToWidthOf: view),
                starButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight * 1.5),
                starButton.createSquareAspectRatio()
            ])
        }

        // descriptionLabel
        NSLayoutConstraint.activate([
            descriptionLabel.topAnchor.constraint(equalTo: starsStackView.bottomAnchor, constant: Constant.Constraint.Spacing.contentSectionVert),
            descriptionLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            descriptionLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset)
        ])

        // suggestionTextView
        NSLayoutConstraint.activate([
            suggestionTextView.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: Constant.Constraint.Spacing.contentTallIntraVert),
            suggestionTextView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            suggestionTextView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            suggestionTextView.createHeightMultiplier(Constant.Constraint.Input.textViewHeightMultiplier, relativeToWidthOf: view),
            suggestionTextView.createMaxHeight(Constant.Constraint.Input.textViewMaxHeight)
        ])

        // submitButton
        NSLayoutConstraint.activate([
            submitButton.topAnchor.constraint(equalTo: suggestionTextView.bottomAnchor, constant: Constant.Constraint.Spacing.contentTallIntraVert),
            submitButton.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            submitButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            submitButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: view),
            submitButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight),
            submitButton.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -Constant.Constraint.Spacing.absoluteVertInset)
        ])
    }
}

// MARK: - PresentationQueueExclusive

extension SurveyAppExperienceVC: PresentationQueueExclusive {}
