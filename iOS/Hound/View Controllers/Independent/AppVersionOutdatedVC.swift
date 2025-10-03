//
//  AppVersionOutdatedVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 1/31/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

class AppVersionOutdatedVC: BluePawVC {
    // MARK: - Elements

    private let openAppStoreButton: HoundButton = {
        let button = HoundButton()
        button.staticCornerRadius = nil

        button.setTitle("Update", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonCancel)

        return button
    }()

    @objc private func didTapOpenAppStore(_: Any) {
        // Open the page for hound on the user's device, don't include a localized url (e.g. with the /us/) so it localizes to a users zone
        guard let url = URL(string: "https://apps.apple.com/app/hound-family-dog-organizer/id1564604025") else { return }
        UIApplication.shared.open(url)
    }

    // MARK: - Main

    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        // Hide the default back button so the user only sees the update action
        backButton.isHidden = true
        let currentVersion = AppVersion.current.rawValue
        headerLabel.text = "Update Required"
        descriptionLabel.text = "You're using Hound v\(currentVersion), which is older than the minimum supported. Update to the latest version to continue"
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBlue

        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        view.addSubview(openAppStoreButton)

        openAppStoreButton.addTarget(self, action: #selector(didTapOpenAppStore), for: .touchUpInside)
    }

    override func setupConstraints() {
        super.setupConstraints()

        // openAppStoreButton
        openAppStoreButton.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.equalTo(contentView.snp.leading)
            make.trailing.equalTo(contentView.snp.trailing)
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension AppVersionOutdatedVC: PresentationQueueExclusive {}
