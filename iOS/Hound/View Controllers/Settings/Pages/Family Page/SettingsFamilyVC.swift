//
//  SettingsFamilyVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/16/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class SettingsFamilyVC: HoundScrollViewController, UITableViewDelegate, UITableViewDataSource {
    // MARK: - Elements

    private let pageHeaderView: HoundPageSheetHeaderView = {
        let view = HoundPageSheetHeaderView(huggingPriority: 380, compressionResistancePriority: 380)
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
                string: "Have a prospective family member input the code above to join your family.",
                attributes: [.font: Constant.Visual.Font.secondaryColorDescLabel]
            )

            // Add a disclaimer for the user that they
            if FamilyInformation.familyActiveSubscription.numberOfFamilyMembers <= 1 {
                message.append(
                    NSAttributedString(
                        string: " Currently, your Hound plan is for individual use only. To add family members, try out a free trial of Hound+!",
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

        button.setTitle("Invite to Family", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.applyStyle(.buttonCancel)

        return button
    }()

    @objc private func didTouchUpInsideShareFamily(_: Any) {
        guard let familyCode = familyCode else { return }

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
        guard let leaveFamilyAlertController = leaveFamilyAlertController else { return }

        PresentationManager.enqueueViewController(leaveFamilyAlertController)
    }

    // MARK: - Properties

    private var leaveFamilyAlertController: HoundAlertController?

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

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("NIB/Storyboard is not supported")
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

        let leaveFamilyAlertController: HoundAlertController

        // user is not the head of the family, so the button is enabled for them
        if UserInformation.isUserFamilyHead == false {
            leaveFamilyButton.isEnabled = true
            leaveFamilyButton.setTitle("Leave Family", for: .normal)
            leaveFamilyAlertController = HoundAlertController(
                title: "Leave Family",
                message: "Are you sure you want to leave your family?"
            )
            let leaveAlertAction = HoundAlertController.Action(title: "Leave", style: .destructive) { _ in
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
            leaveFamilyAlertController.addAction(leaveAlertAction)
        }
        // user is the head of the family, further checks needed
        else {
            // user must kick other members before they can destroy their family
            leaveFamilyButton.isEnabled = FamilyInformation.familyMembers.count == 1
            leaveFamilyButton.setTitle("Delete Family", for: .normal)
            leaveFamilyAlertController = HoundAlertController(
                title: "Delete Family",
                message: "Are you sure you want to delete your family?"
            )
            let deleteAlertAction = HoundAlertController.Action(title: "Delete", style: .destructive) { _ in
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
            leaveFamilyAlertController.addAction(deleteAlertAction)
        }

        let cancelAlertAction = HoundAlertController.Action(title: "Cancel", style: .cancel)
        leaveFamilyAlertController.addAction(cancelAlertAction)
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
            cell.containerView.roundCorners(setCorners: .all)
        }

        if let cell = cell as? SettingsFamilyMemberTVC {
            cell.setup(displayFullName: familyMember.displayFullName ?? Constant.Visual.Text.unknownName)
            cell.containerView.roundCorners(setCorners: .none)
        }

        return cell
    }

    func tableView(_: UITableView, didSelectRowAt indexPath: IndexPath) {
        familyMembersTableView.deselectRow(at: indexPath, animated: true)
        // the first row is the family head who should be able to be selected
        guard indexPath.row != 0 else { return }

        // construct the alert controller which will confirm if the user wants to kick the family member
        let familyMember = FamilyInformation.familyMembers[indexPath.row]
        let kickFamilyMemberAlertController = HoundAlertController(
            title: "Kick \(familyMember.displayFullName ?? Constant.Visual.Text.unknownName)",
            message: "Are you sure you want to remove \(familyMember.displayFullName ?? Constant.Visual.Text.unknownName) from your family?"
        )

        let kickAlertAction = HoundAlertController.Action(title: "Kick", style: .destructive) { _ in
            // the user wants to kick the family member so query the server
            let body: JSONRequestBody = [Constant.Key.familyKickUserId.rawValue: .string(familyMember.userId)]
            PresentationManager.beginFetchingInformationIndicator()
            FamilyRequest.delete(errorAlert: .automaticallyAlertForAll, body: body) { responseStatusFamilyDelete, _ in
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
                        UIView.animate(
                            withDuration: Constant.Visual.Animation.moveMultipleElements,
                            delay: 0,
                            usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
                            initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
                            options: .curveEaseInOut,
                            animations: {
                                self.view.setNeedsLayout()
                                self.view.layoutIfNeeded()
                            },
                            completion: nil
                        )
                    }
                }
            }
        }
        let cancelAlertAction = HoundAlertController.Action(title: "Cancel", style: .cancel)

        kickFamilyMemberAlertController.addAction(kickAlertAction)
        kickFamilyMemberAlertController.addAction(cancelAlertAction)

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
        NSLayoutConstraint.activate([
            pageHeaderView.topAnchor.constraint(equalTo: containerView.topAnchor),
            pageHeaderView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            pageHeaderView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor)
        ])

        // familyCodeHeaderLabel
        NSLayoutConstraint.activate([
            familyCodeHeaderLabel.topAnchor.constraint(equalTo: pageHeaderView.bottomAnchor, constant: Constant.Constraint.Spacing.contentTallIntraVert),
            familyCodeHeaderLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            familyCodeHeaderLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            familyCodeHeaderLabel.createMaxHeight(Constant.Constraint.Text.sectionLabelMaxHeight),
            familyCodeHeaderLabel.createHeightMultiplier(Constant.Constraint.Text.sectionLabelHeightMultipler, relativeToWidthOf: view)
        ])

        // familyCodeDescriptionLabel
        NSLayoutConstraint.activate([
            familyCodeDescriptionLabel.topAnchor.constraint(equalTo: familyCodeHeaderLabel.bottomAnchor, constant: Constant.Constraint.Spacing.contentIntraVert),
            familyCodeDescriptionLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            familyCodeDescriptionLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset)
        ])

        // shareFamilyButton
        NSLayoutConstraint.activate([
            shareFamilyButton.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            shareFamilyButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            shareFamilyButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: view),
            shareFamilyButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight),
            shareFamilyButton.topAnchor.constraint(equalTo: familyCodeDescriptionLabel.bottomAnchor, constant: Constant.Constraint.Spacing.contentTallIntraVert)
        ])

        // membersHeaderLabel
        NSLayoutConstraint.activate([
            membersHeaderLabel.topAnchor.constraint(equalTo: shareFamilyButton.bottomAnchor, constant: Constant.Constraint.Spacing.contentSectionVert),
            membersHeaderLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            membersHeaderLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            membersHeaderLabel.createMaxHeight(Constant.Constraint.Text.sectionLabelMaxHeight),
            membersHeaderLabel.createHeightMultiplier(Constant.Constraint.Text.sectionLabelHeightMultipler, relativeToWidthOf: view)
        ])

        // familyMembersTableView
        NSLayoutConstraint.activate([
            familyMembersTableView.topAnchor.constraint(equalTo: membersHeaderLabel.bottomAnchor, constant: Constant.Constraint.Spacing.contentIntraVert),
            familyMembersTableView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            familyMembersTableView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset)
        ])

        // leaveFamilyButton
        NSLayoutConstraint.activate([
            leaveFamilyButton.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            leaveFamilyButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            leaveFamilyButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: view),
            leaveFamilyButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight),
            leaveFamilyButton.topAnchor.constraint(equalTo: familyMembersTableView.bottomAnchor, constant: Constant.Constraint.Spacing.contentSectionVert)
        ])

        NSLayoutConstraint.activate([
            leaveFamilyDescriptionLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            leaveFamilyDescriptionLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            leaveFamilyDescriptionLabel.topAnchor.constraint(equalTo: leaveFamilyButton.bottomAnchor, constant: Constant.Constraint.Spacing.contentIntraVert),
            leaveFamilyDescriptionLabel.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -Constant.Constraint.Spacing.absoluteVertInset)
        ])
    }
}
