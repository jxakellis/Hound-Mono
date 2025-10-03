//
//  LimitTooLowVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/6/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

class LimitTooLowViewController: BluePawVC {
    // MARK: - Elements

    private let bigBackButton: HoundButton = {
        let button = HoundButton()
        button.staticCornerRadius = nil

        button.setTitle("Back", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonCancel)
        button.shouldDismissParentViewController = true

        return button
    }()

    // MARK: - Main

    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true

        backButton.isHidden = true
        headerLabel.text = "Hound+ Subscription Needed"
        descriptionLabel.text = "You're trying to join a Hound family with a limited number of family members! Please have the family head upgrade to a Hound+ subscription before attempting to join"
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(bigBackButton)
    }

    override func setupConstraints() {
        super.setupConstraints()

        // backButton
        bigBackButton.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(contentView.snp.horizontalEdges)

            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension LimitTooLowViewController: PresentationQueueExclusive {}
