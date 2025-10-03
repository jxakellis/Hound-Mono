//
//  SettingsAccountVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/16/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol SettingsAccountVCDelegate: AnyObject {
    func didUpdateDogManager(sender: Sender, dogManager: DogManager)
}

final class SettingsAccountVC: HoundScrollViewController {
    // MARK: - Elements

    private let pageHeaderView: HoundViewPageHeaderView = {
        let view = HoundViewPageHeaderView(huggingPriority: 360, compressionResistancePriority: 360)
        view.pageHeaderLabel.text = "Account"
        return view
    }()

    private let userNameHeaderLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 350, compressionResistancePriority: 350)
        label.text = "Name"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private let userNameLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 340, compressionResistancePriority: 340)
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.secondaryColorDescLabel
        label.textColor = UIColor.secondaryLabel
        return label
    }()

    private let userEmailHeaderLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 320, compressionResistancePriority: 320)
        label.text = "Email"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private let userEmailLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 310, compressionResistancePriority: 310)
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.secondaryColorDescLabel
        label.textColor = UIColor.secondaryLabel
        return label
    }()

    private lazy var copyUserEmailButton: HoundButton = {
        let button = HoundButton(huggingPriority: 330, compressionResistancePriority: 330)
        button.staticCornerRadius = nil

        button.setImage(UIImage(systemName: "doc.on.clipboard"), for: .normal)

        button.addTarget(self, action: #selector(didTapCopyUserEmail), for: .touchUpInside)

        return button
    }()

    @objc private func didTapCopyUserEmail(_: Any) {
        guard let userEmail = UserInformation.userEmail else { return }
        HapticsManager.selectionChanged()

        UIPasteboard.general.setPasteboard(string: userEmail)
    }

    private let userIdHeaderLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 290, compressionResistancePriority: 290)
        label.text = "Support ID"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private let userIdLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 280, compressionResistancePriority: 280)
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.secondaryColorDescLabel
        label.textColor = UIColor.secondaryLabel
        return label
    }()

    private lazy var copyUserIdButton: HoundButton = {
        let button = HoundButton(huggingPriority: 300, compressionResistancePriority: 300)
        button.staticCornerRadius = nil

        button.setImage(UIImage(systemName: "doc.on.clipboard"), for: .normal)

        button.addTarget(self, action: #selector(didTapCopyUserId), for: .touchUpInside)

        return button
    }()

    private lazy var redownloadDataButton: HoundButton = {
        let button = HoundButton(huggingPriority: 270, compressionResistancePriority: 270)
        button.staticCornerRadius = nil

        button.setTitle("Redownload Data", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonCancel)

        button.addTarget(self, action: #selector(didTapRedownloadData), for: .touchUpInside)

        return button
    }()

    private let redownloadDataDescriptionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 260, compressionResistancePriority: 260)
        label.text = "Redownloads pets, reminders, and logs from the Hound server, ensuring that the data displayed locally reflects the data stored server-side"
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.secondaryColorDescLabel
        label.textColor = UIColor.secondaryLabel

        return label
    }()

    private lazy var signOutButton: HoundButton = {
        let button = HoundButton(huggingPriority: 265, compressionResistancePriority: 265)
        button.staticCornerRadius = nil

        button.setTitle("Sign Out", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonCancel)

        button.addTarget(self, action: #selector(didTapSignOut), for: .touchUpInside)

        return button
    }()

    private lazy var deleteAccountButton: HoundButton = {
        let button = HoundButton(huggingPriority: 270, compressionResistancePriority: 270)
        button.staticCornerRadius = nil

        button.setTitle("Delete Account", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonDestructive)

        button.addTarget(self, action: #selector(didTapDeleteAccount), for: .touchUpInside)

        return button
    }()

    @objc private func didTapCopyUserId(_: Any) {
        guard let userId = UserInformation.userId else { return }
        HapticsManager.selectionChanged()

        UIPasteboard.general.setPasteboard(string: userId)
    }

    @objc private func didTapRedownloadData(_: Any) {
        PresentationManager.beginFetchingInformationIndicator()

        // store the date of our old sync if the request fails (as we will be overriding the typical way of doing it)
        let currentUserConfigurationPreviousDogManagerSynchronization = LocalConfiguration.previousDogManagerSynchronization
        // manually set previousDogManagerSynchronization to default value so we will retrieve everything from the server
        LocalConfiguration.previousDogManagerSynchronization = nil
        redownloadDataButton.isLoading = true

        DogsRequest.get(
            dogManager: DogManager(),
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { fetchedDogManager, responseStatus, _ in
            PresentationManager.endFetchingInformationIndicator {
                self.redownloadDataButton.isLoading = false
                guard responseStatus != .failureResponse, let fetchedDogManager else {
                    // Revert previousDogManagerSynchronization previous value. This is necessary as we circumvented the DogsRequest automatic handling of it to allow us to retrieve all entries.
                    LocalConfiguration.previousDogManagerSynchronization = currentUserConfigurationPreviousDogManagerSynchronization
                    return
                }

                if responseStatus == .successResponse {
                    PresentationManager.enqueueBanner(title: Constant.Visual.BannerText.successRedownloadDataTitle, subtitle: Constant.Visual.BannerText.successRedownloadDataSubtitle, style: .success)
                }
                else {
                    if OfflineModeManager.shared.hasDisplayedOfflineModeBanner == true {
                        // If OfflineModeManager has displayed its banner that indicates its turning on, then we are safe to display this banner. Otherwise, we would run the risk of both of these banners displaying if its the first time enterin offline mode.
                        PresentationManager.enqueueBanner(title: Constant.Visual.BannerText.infoRedownloadOnHoldTitle, subtitle: Constant.Visual.BannerText.infoRedownloadOnHoldSubtitle, style: .info)
                    }
                }

                // successful query to fully redownload the dogManager, no need to mess with previousDogManagerSynchronization as that is automatically handled
                self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: fetchedDogManager)
            }
        }
    }

    @objc private func didTapSignOut(_: Any) {
        let signOutAlertController = HoundConfirmationAlertController(style: .signOut) { [weak self] in
            guard let self else { return }
            PresentationManager.beginFetchingInformationIndicator()
            self.signOutButton.isLoading = true

            AuthRequest.postLogout(refreshToken: AuthManager.refreshToken, errorAlert: .automaticallyAlertOnlyForFailure) { responseStatus, _ in
                PresentationManager.endFetchingInformationIndicator {
                    self.signOutButton.isLoading = false
                    guard responseStatus == .successResponse else {
                        return
                    }

                    PersistenceManager.clearStorageToReloginToAccount()
                    PresentationManager.dismissToViewControllerIfNotPresentingOrQueued(target: ServerSyncVC.self, barrier: ServerLoginIntroductionVC.self)
                }
            }
        }

        PresentationManager.enqueueViewController(signOutAlertController)
    }

    @objc private func didTapDeleteAccount(_: Any) {
        let deleteAccountAlertController = HoundConfirmationAlertController(style: .deleteAccount) { [weak self] in
            guard let self else { return }
            PresentationManager.beginFetchingInformationIndicator()
            self.deleteAccountButton.isLoading = true

            UserRequest.delete(errorAlert: .automaticallyAlertForAll) { responseStatus, _ in
                PresentationManager.endFetchingInformationIndicator {
                    self.deleteAccountButton.isLoading = false
                    guard responseStatus == .successResponse else {
                        return
                    }

                    PersistenceManager.clearStorageToReloginToAccount()
                    PresentationManager.dismissToViewControllerIfNotPresentingOrQueued(target: ServerSyncVC.self, barrier: ServerLoginIntroductionVC.self)
                }
            }
        }

        PresentationManager.enqueueViewController(deleteAccountAlertController)
    }

    // MARK: - Properties

    private weak var delegate: SettingsAccountVCDelegate?

    // MARK: - Main

    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .pageSheet
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true

        userNameLabel.text = UserInformation.displayFullName

        userEmailLabel.text = UserInformation.userEmail ?? Constant.Visual.Text.unknownEmail
        copyUserEmailButton.isEnabled = UserInformation.userEmail != nil

        userIdLabel.text = UserInformation.userId ?? Constant.Visual.Text.unknownUserId
        copyUserIdButton.isEnabled = UserInformation.userId != nil
    }

    // MARK: - Setup

    func setup(delegate: SettingsAccountVCDelegate) {
        self.delegate = delegate
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground

        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        containerView.addSubview(userNameHeaderLabel)
        containerView.addSubview(userNameLabel)
        containerView.addSubview(userEmailHeaderLabel)
        containerView.addSubview(redownloadDataButton)
        containerView.addSubview(redownloadDataDescriptionLabel)
        containerView.addSubview(userEmailLabel)
        containerView.addSubview(userIdHeaderLabel)
        containerView.addSubview(userIdLabel)
        containerView.addSubview(copyUserIdButton)
        containerView.addSubview(copyUserEmailButton)
        containerView.addSubview(signOutButton)
        containerView.addSubview(deleteAccountButton)
        containerView.addSubview(pageHeaderView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        pageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges)
        }

        userNameHeaderLabel.snp.makeConstraints { make in
            make.top.equalTo(pageHeaderView.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        userNameLabel.snp.makeConstraints { make in
            make.top.equalTo(userNameHeaderLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        userEmailHeaderLabel.snp.makeConstraints { make in
            make.top.equalTo(userNameLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentSectionVert)
            make.leading.equalTo(containerView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        copyUserEmailButton.snp.makeConstraints { make in
            make.centerY.equalTo(userEmailHeaderLabel.snp.centerY)
            make.leading.equalTo(userEmailHeaderLabel.snp.trailing).offset(Constant.Constraint.Spacing.contentIntraHori)
            make.trailing.equalTo(containerView.snp.trailing).inset(2.0 * Constant.Constraint.Spacing.absoluteHoriInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.miniHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.miniMaxHeight)
            make.width.equalTo(copyUserEmailButton.snp.height)
        }

        userEmailLabel.snp.makeConstraints { make in
            make.top.equalTo(userEmailHeaderLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        userIdHeaderLabel.snp.makeConstraints { make in
            make.top.equalTo(userEmailLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentSectionVert)
            make.leading.equalTo(containerView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        copyUserIdButton.snp.makeConstraints { make in
            make.centerY.equalTo(userIdHeaderLabel.snp.centerY)
            make.leading.equalTo(userIdHeaderLabel.snp.trailing).offset(Constant.Constraint.Spacing.contentIntraHori)
            make.trailing.equalTo(containerView.snp.trailing).inset(2.0 * Constant.Constraint.Spacing.absoluteHoriInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.miniHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.miniMaxHeight)
            make.width.equalTo(copyUserIdButton.snp.height)
        }

        userIdLabel.snp.makeConstraints { make in
            make.top.equalTo(userIdHeaderLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        redownloadDataButton.snp.makeConstraints { make in
            make.top.equalTo(userIdLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentSectionVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }

        redownloadDataDescriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(redownloadDataButton.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        signOutButton.snp.makeConstraints { make in
            make.top.equalTo(redownloadDataDescriptionLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentSectionVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }

        deleteAccountButton.snp.makeConstraints { make in
            make.top.equalTo(signOutButton.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(containerView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension SettingsAccountVC: PresentationQueueExclusive {}
