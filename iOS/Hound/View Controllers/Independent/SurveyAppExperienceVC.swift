//
//  SurveyAppExperienceVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/4/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import SnapKit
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

    private let pageHeaderView: HoundViewPageHeaderView = {
        let view = HoundViewPageHeaderView(huggingPriority: 350, compressionResistancePriority: 350)
        view.useLeftTextAlignment = false

        view.pageHeaderLabel.text = "How Are You Enjoying Hound?"
        view.pageHeaderLabel.textColor = UIColor.systemBackground

        view.backButton.applyStyle(.icon(tintColor: .systemBackground, backgroundCircleTintColor: .systemBlue))

        return view
    }()

    private func makeStarButton() -> HoundButton {
        let button = HoundButton(huggingPriority: 280, compressionResistancePriority: 280)
        button.staticCornerRadius = nil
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
    private lazy var starsStackView: HoundStackView = {
        let stackView = HoundStackView(arrangedSubviews: [
            oneStarButton,
            twoStarButton,
            threeStarButton,
            fourStarButton,
            fiveStarButton
        ])
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.distribution = .equalSpacing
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
        button.staticCornerRadius = nil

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
        pageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges)
        }

        // starsStackView
        starsStackView.snp.makeConstraints { make in
            make.top.equalTo(pageHeaderView.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset * 2.0)
        }

        // Make all stars equal size and square
        for starButton in orderedStarButtons {
            starButton.snp.makeConstraints { make in
                make.height.equalTo(view.snp.width)
                    .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier * 1.5)
                    .priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight * 1.5)
                make.width.equalTo(starButton.snp.height)
            }
        }

        // descriptionLabel
        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(starsStackView.snp.bottom).offset(Constant.Constraint.Spacing.contentSectionVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        // suggestionTextView
        suggestionTextView.snp.makeConstraints { make in
            make.top.equalTo(descriptionLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Input.textViewHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textViewMaxHeight)
        }

        // submitButton
        submitButton.snp.makeConstraints { make in
            make.top.equalTo(suggestionTextView.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            make.bottom.equalTo(containerView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension SurveyAppExperienceVC: PresentationQueueExclusive {}
