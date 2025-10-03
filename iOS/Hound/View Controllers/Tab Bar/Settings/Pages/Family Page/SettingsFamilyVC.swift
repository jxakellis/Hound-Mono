//
//  SettingsFamilyVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/16/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class SettingsFamilyVC: HoundScrollViewController, UITableViewDelegate, UITableViewDataSource {
    // MARK: - Elements

    private let pageHeaderView: HoundViewPageHeaderView = {
        let view = HoundViewPageHeaderView(huggingPriority: 380, compressionResistancePriority: 380)
        view.pageHeaderLabel.text = "Family"
        return view
    }()

    private let familyCodeHeaderLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 300, compressionResistancePriority: 300)
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private let familyCodeDescriptionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 290, compressionResistancePriority: 290)
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.secondaryColorDescLabel
        label.textColor = UIColor.secondaryLabel

        label.attributedText = {
            let message = NSMutableAttributedString(
                string: "Have a prospective family member input the code above to join your family",
                attributes: [.font: Constant.Visual.Font.secondaryColorDescLabel]
            )

            // Add a disclaimer for the user that they
            if FamilyInformation.familyActiveSubscription.numberOfFamilyMembers <= 1 {
                message.append(
                    NSAttributedString(
                        string: ". ",
                        attributes: [.font: Constant.Visual.Font.secondaryColorDescLabel]
                    )
                )
                message.append(
                    NSAttributedString(
                        string: "Currently, your Hound plan is for individual use only. To add family members, try out a free trial of Hound+!",
                        attributes: [.font: Constant.Visual.Font.emphasizedSecondaryColorDescLabel]
                    )
                )
            }

            return message
        }()

        return label
    }()

    private let shareFamilyButton: HoundButton = {
        let button = HoundButton(huggingPriority: 230, compressionResistancePriority: 230)
        button.staticCornerRadius = nil

        button.setTitle("Invite to Family", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.applyStyle(.buttonCancel)

        return button
    }()

    @objc private func didTouchUpInsideShareFamily(_: Any) {
        guard let familyCode else { return }

        ExportActivityViewManager.shareFamilyCode(familyCode: familyCode)
    }

    private let membersHeaderLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 300, compressionResistancePriority: 300)
        label.text = "Members"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private let familyMembersTableView: HoundTableView = {
        let tableView = HoundTableView(style: .plain, huggingPriority: 240, compressionResistancePriority: 240)
        tableView.isScrollEnabled = false
        tableView.backgroundColor = UIColor.systemBackground
        tableView.shouldAutomaticallyAdjustHeight = true
        tableView.applyStyle(.borderLabel)
        return tableView
    }()

    private let leaveFamilyButton: HoundButton = {
        let button = HoundButton(huggingPriority: 230, compressionResistancePriority: 230)
        button.staticCornerRadius = nil

        button.setTitle("Leave Family", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.applyStyle(.buttonCancel)

        return button
    }()

    private let leaveFamilyDescriptionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 220, compressionResistancePriority: 220)
        label.text = FamilyInformation.familyHeadUserId != UserInformation.userId ? "Family members can freely join or leave families" : "In order to delete your family, all members to must first leave (or be kicked)"
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.secondaryColorDescLabel
        label.textColor = UIColor.secondaryLabel
        return label
    }()

    @objc private func didTouchUpInsideLeaveFamily(_: Any) {
        guard let leaveFamilyAlertController else { return }

        PresentationManager.enqueueViewController(leaveFamilyAlertController)
    }

    // MARK: - Properties

    private var leaveFamilyAlertController: HoundConfirmationAlertController?

    private var familyCode: String? {
        var familyCode = FamilyInformation.familyCode
        if let code = familyCode {
            familyCode?.insert("-", at: code.index(code.startIndex, offsetBy: 4))
        }
        return familyCode
    }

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

        familyMembersTableView.register(SettingsFamilyHeadTVC.self, forCellReuseIdentifier: SettingsFamilyHeadTVC.reuseIdentifier)
        familyMembersTableView.register(SettingsFamilyMemberTVC.self, forCellReuseIdentifier: SettingsFamilyMemberTVC.reuseIdentifier)
        familyMembersTableView.delegate = self
        familyMembersTableView.dataSource = self
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        repeatableSetup()
    }

    // MARK: - Functions

    /// These properties can be reassigned. Does not reload anything, rather just configures.
    private func repeatableSetup() {
        // MARK: Family Code

        familyCodeHeaderLabel.text = "Code: \(familyCode ?? "NO CODE⚠️")"

        // MARK: Family Members

        familyMembersTableView.allowsSelection = UserInformation.isUserFamilyHead

        // MARK: Leave Family Button

        let leaveFamilyAlertController: HoundConfirmationAlertController

        // user is not the head of the family, so the button is enabled for them
        if UserInformation.isUserFamilyHead == false {
            leaveFamilyButton.isEnabled = true
            leaveFamilyButton.setTitle("Leave Family", for: .normal)
            leaveFamilyAlertController = HoundConfirmationAlertController(style: .leaveFamily) {
                PresentationManager.beginFetchingInformationIndicator()
                FamilyRequest.delete(errorAlert: .automaticallyAlertForAll) { responseStatus, _ in
                    PresentationManager.endFetchingInformationIndicator {
                        guard responseStatus == .successResponse else {
                            return
                        }
                        PersistenceManager.clearStorageToRejoinFamily()
                        PresentationManager.dismissToViewControllerIfNotPresentingOrQueued(target: ServerSyncVC.self, barrier: ServerFamilyIntroductionVC.self)
                    }
                }
            }
        }
        // user is the head of the family, further checks needed
        else {
            // user must kick other members before they can destroy their family
            leaveFamilyButton.isEnabled = FamilyInformation.familyMembers.count == 1
            leaveFamilyButton.setTitle("Delete Family", for: .normal)
            leaveFamilyAlertController = HoundConfirmationAlertController(style: .deleteFamily) {
                PresentationManager.beginFetchingInformationIndicator()
                FamilyRequest.delete(errorAlert: .automaticallyAlertForAll) { responseStatus, _ in
                    PresentationManager.endFetchingInformationIndicator {
                        guard responseStatus == .successResponse else {
                            return
                        }
                        PersistenceManager.clearStorageToRejoinFamily()
                        PresentationManager.dismissToViewControllerIfNotPresentingOrQueued(target: ServerSyncVC.self, barrier: ServerFamilyIntroductionVC.self)
                    }
                }
            }
        }

        self.leaveFamilyAlertController = leaveFamilyAlertController
    }

    // MARK: - Table View Data Source

    func numberOfSections(in _: UITableView) -> Int {
        return 1
    }

    func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int {
        return FamilyInformation.familyMembers.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let familyMember = FamilyInformation.familyMembers[safe: indexPath.row] else {
            return HoundTableViewCell()
        }

        let cell = indexPath.row == 0
            ? tableView.dequeueReusableCell(withIdentifier: SettingsFamilyHeadTVC.reuseIdentifier, for: indexPath)
            : tableView.dequeueReusableCell(withIdentifier: SettingsFamilyMemberTVC.reuseIdentifier, for: indexPath)

        if let cell = cell as? SettingsFamilyHeadTVC {
            cell.setup(displayFullName: familyMember.displayFullName ?? Constant.Visual.Text.unknownName)
            cell.containerView.roundedCorners = .all
        }

        if let cell = cell as? SettingsFamilyMemberTVC {
            cell.setup(displayFullName: familyMember.displayFullName ?? Constant.Visual.Text.unknownName)
            cell.containerView.roundedCorners = HoundCornerRounding.noCorners
        }

        return cell
    }

    func tableView(_: UITableView, didSelectRowAt indexPath: IndexPath) {
        familyMembersTableView.deselectRow(at: indexPath, animated: true)
        // the first row is the family head who should be able to be selected
        guard indexPath.row != 0 else { return }

        // construct the alert controller which will confirm if the user wants to kick the family member
        let familyMember = FamilyInformation.familyMembers[indexPath.row]
        let familyMemberName = familyMember.displayFullName ?? Constant.Visual.Text.unknownName
        let kickFamilyMemberAlertController = HoundConfirmationAlertController(
            style: .custom(
                defaultTitle: "Kick \(familyMemberName)",
                defaultMessage: "Are you sure you want to remove \(familyMemberName) from your family?",
                confirmActionTitle: "Kick",
                confirmActionStyle: .destructive
            ),
            confirmHandler: { [weak self] in
                guard let self else { return }
                // the user wants to kick the family member so query the server
                let body: JSONRequestBody = [Constant.Key.familyKickUserId.rawValue: .string(familyMember.userId)]
                PresentationManager.beginFetchingInformationIndicator()
                FamilyRequest.delete(
                    body: body,
                    errorAlert: .automaticallyAlertForAll
                ) { responseStatusFamilyDelete, _ in
                    PresentationManager.endFetchingInformationIndicator {
                        guard responseStatusFamilyDelete == .successResponse else {
                            return
                        }

                        // Refresh this page
                        FamilyRequest.get(errorAlert: .automaticallyAlertForAll) { responseStatusFamilyGet, _ in
                            guard responseStatusFamilyGet == .successResponse else {
                                return
                            }

                            self.repeatableSetup()
                            self.familyMembersTableView.deleteRows(at: [indexPath], with: .automatic)
                            self.view.performAnimatedLayoutIfNeeded(
                                duration: Constant.Visual.Animation.moveMultipleElements,
                                usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
                                initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
                                options: [.curveEaseInOut, .beginFromCurrentState],
                            )
                        }
                    }
                }
            }
        )

        PresentationManager.enqueueViewController(kickFamilyMemberAlertController)
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground

        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        containerView.addSubview(familyMembersTableView)
        containerView.addSubview(familyCodeHeaderLabel)
        containerView.addSubview(familyCodeDescriptionLabel)
        containerView.addSubview(leaveFamilyButton)
        containerView.addSubview(leaveFamilyDescriptionLabel)
        containerView.addSubview(pageHeaderView)
        containerView.addSubview(shareFamilyButton)
        containerView.addSubview(membersHeaderLabel)

        shareFamilyButton.addTarget(self, action: #selector(didTouchUpInsideShareFamily), for: .touchUpInside)
        leaveFamilyButton.addTarget(self, action: #selector(didTouchUpInsideLeaveFamily), for: .touchUpInside)
    }

    override func setupConstraints() {
        super.setupConstraints()

        // pageHeaderView
        pageHeaderView.snp.makeConstraints { make in
            make.top.equalToSuperview()
            make.horizontalEdges.equalToSuperview()
        }

        // familyCodeHeaderLabel
        familyCodeHeaderLabel.snp.makeConstraints { make in
            make.top.equalTo(pageHeaderView.snp.bottom)
                .offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalToSuperview()
                .inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        // familyCodeDescriptionLabel
        familyCodeDescriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(familyCodeHeaderLabel.snp.bottom)
                .offset(Constant.Constraint.Spacing.contentIntraVert)
            make.horizontalEdges.equalToSuperview()
                .inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        // shareFamilyButton
        shareFamilyButton.snp.makeConstraints { make in
            make.horizontalEdges.equalToSuperview()
                .inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.top.equalTo(familyCodeDescriptionLabel.snp.bottom)
                .offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }

        // membersHeaderLabel
        membersHeaderLabel.snp.makeConstraints { make in
            make.top.equalTo(shareFamilyButton.snp.bottom)
                .offset(Constant.Constraint.Spacing.contentSectionVert)
            make.horizontalEdges.equalToSuperview()
                .inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        // familyMembersTableView
        familyMembersTableView.snp.makeConstraints { make in
            make.top.equalTo(membersHeaderLabel.snp.bottom)
                .offset(Constant.Constraint.Spacing.contentIntraVert)
            make.horizontalEdges.equalToSuperview()
                .inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        // leaveFamilyButton
        leaveFamilyButton.snp.makeConstraints { make in
            make.horizontalEdges.equalToSuperview()
                .inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.top.equalTo(familyMembersTableView.snp.bottom)
                .offset(Constant.Constraint.Spacing.contentSectionVert)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }

        leaveFamilyDescriptionLabel.snp.makeConstraints { make in
            make.horizontalEdges.equalToSuperview()
                .inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.top.equalTo(leaveFamilyButton.snp.bottom)
                .offset(Constant.Constraint.Spacing.contentIntraVert)
            make.bottom.equalToSuperview()
                .inset(Constant.Constraint.Spacing.absoluteVertInset)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension SettingsFamilyVC: PresentationQueueExclusive {}
