//
//  FamilyUpgradeIntroductionVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/15/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import KeychainSwift
import UIKit

protocol FamilyUpgradeIntroductionVCDelegate: AnyObject {
    func didTouchUpInsideUpgrade()
}

final class FamilyUpgradeIntroductionVC: HoundViewController {
    // MARK: - Elements

    private let introductionView = HoundIntroductionView()

    private lazy var upgradeButton: HoundButton = {
        let button = HoundButton(huggingPriority: 270, compressionResistancePriority: 270)
        button.setTitle(self.userPurchasedProductFromSubscriptionGroup20965379 ? "Upgrade" : "Start Free Trial", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.applyStyle(.buttonDefault)
        button.addTarget(self, action: #selector(didTouchUpInsideUpgrade), for: .touchUpInside)
        return button
    }()

    private lazy var maybeLaterButton: HoundButton = {
        let button = HoundButton(huggingPriority: 260, compressionResistancePriority: 260)
        button.setTitle("Maybe Later", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.applyStyle(.buttonCancel)
        button.shouldDismissParentViewController = true
        return button
    }()

    /// Stack view containing both buttons
    private var buttonStack: UIStackView!

    // MARK: - Properties

    private weak var delegate: FamilyUpgradeIntroductionVCDelegate?

    private var userPurchasedProductFromSubscriptionGroup20965379: Bool {
        KeychainSwift().getBool(Constant.Key.userPurchasedProductFromSubscriptionGroup20965379.rawValue) ?? false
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

        upgradeButton.isHidden = !UserInformation.isUserFamilyHead

        introductionView.backgroundImageView.image = UIImage(named: "darkGreenForestWithMountainsFamilyWalkingDog")
        introductionView.pageHeaderLabel.text = "Family"

        introductionView.pageDescriptionLabel.attributedText = {
            let message = NSMutableAttributedString(
                string: "No need to go it alone! Grow your Hound family to ",
                attributes: [.font: Constant.Visual.Font.primaryRegularLabel]
            )

            message.append(NSAttributedString(
                string: "six members",
                attributes: [.font: Constant.Visual.Font.emphasizedPrimaryRegularLabel]
            ))

            message.append(NSAttributedString(
                string: " with Hound+. ",
                attributes: [.font: Constant.Visual.Font.primaryRegularLabel]
            ))

            if self.userPurchasedProductFromSubscriptionGroup20965379 == false {
                message.append(NSAttributedString(
                    string: "Try it out today with a one week free trial",
                    attributes: [.font: Constant.Visual.Font.primaryRegularLabel]
                ))
            }

            return message
        }()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        LocalConfiguration.localHasCompletedFamilyUpgradeIntroductionViewController = true
    }

    // MARK: - Setup

    func setup(delegate: FamilyUpgradeIntroductionVCDelegate) {
        self.delegate = delegate
    }

    // MARK: - Functions

    @objc private func didTouchUpInsideUpgrade(_: Any) {
        guard UserInformation.isUserFamilyHead else {
            Constant.Error.InAppPurchaseError.purchasePermission.error().alert()
            return
        }
        dismiss(animated: true) {
            self.delegate?.didTouchUpInsideUpgrade()
        }
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        view.addSubview(introductionView)

        buttonStack = UIStackView(arrangedSubviews: [upgradeButton, maybeLaterButton])
        buttonStack.axis = .vertical
        buttonStack.spacing = Constant.Constraint.Spacing.contentSectionVert
        buttonStack.translatesAutoresizingMaskIntoConstraints = false

        introductionView.contentView.addSubview(buttonStack)
    }

    override func setupConstraints() {
        super.setupConstraints()

        NSLayoutConstraint.activate([
            introductionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            introductionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            introductionView.topAnchor.constraint(equalTo: view.topAnchor),
            introductionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            buttonStack.centerXAnchor.constraint(equalTo: introductionView.contentView.centerXAnchor),
            buttonStack.centerYAnchor.constraint(equalTo: introductionView.contentView.centerYAnchor),
            buttonStack.leadingAnchor.constraint(equalTo: introductionView.contentView.leadingAnchor),
            buttonStack.trailingAnchor.constraint(equalTo: introductionView.contentView.trailingAnchor),

            upgradeButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: view),
            upgradeButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight),

            maybeLaterButton.heightAnchor.constraint(equalTo: upgradeButton.heightAnchor)
        ])
    }
}

// MARK: - PresentationQueueExclusive

extension FamilyUpgradeIntroductionVC: PresentationQueueExclusive {}
