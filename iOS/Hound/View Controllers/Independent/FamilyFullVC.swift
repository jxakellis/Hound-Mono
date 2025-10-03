//
//  FamilyFullVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/1/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

class FamilyFullViewController: BluePawVC {
    // MARK: - Elements

    private lazy var backButtonWide: HoundButton = {
        let button = HoundButton()
        button.staticCornerRadius = nil
        button.setTitle("Back", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.applyStyle(.buttonCancel)
        button.addTarget(self, action: #selector(didTapBack), for: .touchUpInside)
        return button
    }()

    // MARK: - Main

    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true

        headerLabel.text = "Family Full"

        let formatter = NumberFormatter()
        formatter.numberStyle = .spellOut
        let allowedNumberOfFamilyMembers = max(1, FamilyInformation.familyActiveSubscription.numberOfFamilyMembers)
        let familyMemberLimitSpelledOut = formatter.string(from: allowedNumberOfFamilyMembers as NSNumber) ?? "\(allowedNumberOfFamilyMembers)"

        let numberOfExceededFamilyMembers = FamilyInformation.familyMembers.count - allowedNumberOfFamilyMembers
        let numberOfExceededFamilyMembersSpelledOut = formatter.string(
            from: numberOfExceededFamilyMembers as NSNumber) ?? "\(numberOfExceededFamilyMembers)"

        var description = "Currently, your family is limited to \(familyMemberLimitSpelledOut) member\(allowedNumberOfFamilyMembers == 1 ? "" : "s"). Please "

        if UserInformation.isUserFamilyHead == false {
            description.append("ask the the family head to ")
        }

        if numberOfExceededFamilyMembers >= 1 {
            description.append("remove \(numberOfExceededFamilyMembersSpelledOut) member\(numberOfExceededFamilyMembers == 1 ? "" : "s") or ")
        }

        description.append("upgrade your subscription")

        descriptionLabel.text = description

        backButton.isHidden = true
    }

    @objc private func didTapBack(_: Any) {
        dismiss(animated: true)
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(backButtonWide)
    }

    override func setupConstraints() {
        super.setupConstraints()

        backButtonWide.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top).offset(Constant.Constraint.Spacing.contentSectionVert)
            make.leading.equalTo(contentView.snp.leading)
            make.trailing.equalTo(contentView.snp.trailing)
            make.bottom.lessThanOrEqualTo(contentView.snp.bottom)
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension FamilyFullViewController: PresentationQueueExclusive {}
