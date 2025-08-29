//
//  LimitExceededVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/6/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

class LimitExceededViewController: BluePawVC {
    
    // MARK: - Elements

    private lazy var upgradeSubscriptionButton: HoundButton = {
        let button = HoundButton()

        button.setTitle("Upgrade Subscription", for: .normal)
        button.setTitleColor(.label, for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.wideButton

        button.backgroundColor = UIColor.systemBackground

        button.applyStyle(.labelBorder)
        
        button.addTarget(self, action: #selector(didTapPurchaseSubscription), for: .touchUpInside)

        return button
    }()
    
    private lazy var leaveFamilyButton: HoundButton = {
        let button = HoundButton()

        button.setTitle("Leave Family", for: .normal)
        button.setTitleColor(.label, for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.wideButton

        button.backgroundColor = UIColor.systemBackground

        button.applyStyle(.labelBorder)
        
        button.addTarget(self, action: #selector(didTapLeaveFamily), for: .touchUpInside)

        return button
    }()
    
    private lazy var wideBackButton: HoundButton = {
        let button = HoundButton()

        button.setTitle("Back", for: .normal)
        button.setTitleColor(.label, for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.wideButton

        button.backgroundColor = UIColor.systemBackground
        button.applyStyle(.labelBorder)
        
        button.addTarget(self, action: #selector(didTapBack), for: .touchUpInside)

        return button
    }()
    
    private lazy var buttonStack: HoundStackView = {
        let stack = HoundStackView()
        
        stack.addArrangedSubview(upgradeSubscriptionButton)
        stack.addArrangedSubview(leaveFamilyButton)
        stack.addArrangedSubview(wideBackButton)
        
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        
        return stack
    }()

    @objc private func didTapPurchaseSubscription(_: Any) {
        SettingsSubscriptionVC.fetchProductsThenGetViewController { vc in
            guard let vc = vc else {
                // Error message automatically handled
                return
            }

            PresentationManager.enqueueViewController(vc)
        }
    }
    
    @objc private func didTapBack(_: Any) {
        dismiss(animated: true)
    }
    
    @objc private func didTapLeaveFamily(_: Any) {
        guard let leaveFamilyAlertController = leaveFamilyAlertController else { return }
        PresentationManager.enqueueAlert(leaveFamilyAlertController)
    }

    // MARK: - Properties
    
    private var leaveFamilyAlertController: HoundAlertController?

    /// By how many family members the family is exceeding its family member limit
    private var numberOfExceededFamilyMembers: Int {
        return FamilyInformation.familyMembers.count - FamilyInformation.familyActiveSubscription.numberOfFamilyMembers
    }

    /// Inside viewIsAppearing, if the family isn't exceeding its family member limit, then we will automatically dismiss the view. This helps track an edge case where the view may be dismissed on its first appearance when the user's local active family subscription is outdated
    private var isFirstTimeAppearing: Bool = true

    // MARK: - Main

    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true

        headerLabel.text = "Limit Exceeded"

        if UserInformation.isUserFamilyHead {
            backButton.isHidden = false
            
            upgradeSubscriptionButton.isHidden = false
            
            leaveFamilyButton.isHidden = true
            wideBackButton.isHidden = true
        }
        else {
            backButton.isHidden = true
            
            upgradeSubscriptionButton.isHidden = true
            
            leaveFamilyButton.isHidden = false
            wideBackButton.isHidden = false
        }

        descriptionLabel.text = Constant.Error.FamilyResponseError.limitFamilyMemberExceeded(requestId: -1).description
        
        let leaveFamilyAlertController = HoundAlertController(title: "Leave Family", message: nil, preferredStyle: .alert)
        leaveFamilyAlertController.title = "Are you sure you want to leave your family?"
        let leaveAlertAction = HoundAlertController.Action(title: "Leave Family", style: .destructive) { _ in
            PresentationManager.beginFetchingInformationIndicator()
            FamilyRequest.delete(errorAlert: .automaticallyAlertForAll) { responseStatus, _ in
                PresentationManager.endFetchingInformationIndicator {
                    guard responseStatus == .successResponse else {
                        return
                    }
                    PresentationManager.dismissToViewControllerIfNotPresentingOrQueued(destination: ServerSyncVC.self, check: ServerFamilyIntroductionVC.self)
                }
            }
        }
        leaveFamilyAlertController.addAction(leaveAlertAction)

        let cancelAlertAction = HoundAlertController.Action(title: "Cancel", style: .cancel)
        leaveFamilyAlertController.addAction(cancelAlertAction)
        self.leaveFamilyAlertController = leaveFamilyAlertController
    }

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)

        guard isFirstTimeAppearing == false else {
            isFirstTimeAppearing = false
            return
        }

        // If this isn't the views first time appearing, that means this view was presented, then likely another view appeared on top (e.g. the screen to buy a new subscription). Therefore, its possible the user bought a new subscription which would solve the issue of why this view controller was presented

        // Check if the user's family is in compliance now
        if numberOfExceededFamilyMembers <= 0 {
            dismiss(animated: true)
        }
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(buttonStack)
    }

    override func setupConstraints() {
        super.setupConstraints()

        buttonStack.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top).offset(Constant.Constraint.Spacing.contentSectionVert)
            make.leading.equalTo(contentView.snp.leading)
            make.trailing.equalTo(contentView.snp.trailing)
            make.bottom.lessThanOrEqualTo(contentView.snp.bottom)
        }
        
        upgradeSubscriptionButton.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.wideHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.wideMaxHeight)
        }
        
        leaveFamilyButton.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.wideHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.wideMaxHeight)
        }
        
        wideBackButton.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.wideHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.wideMaxHeight)
        }
    }
}
