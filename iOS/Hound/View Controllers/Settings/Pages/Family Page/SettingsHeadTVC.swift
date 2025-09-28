//
//  SettingsHeadTVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/5/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class SettingsFamilyHeadTVC: HoundTableViewCell {
    // MARK: - Elements

    // public so corners can be rounded
    let containerView: HoundView = {
        let view = HoundView()
        view.backgroundColor = UIColor.systemBlue
        return view
    }()

    private let iconView: HoundImageView = {
        let iconView = HoundImageView()

        iconView.image = UIImage(systemName: "crown")
        iconView.tintColor = UIColor.systemBackground

        return iconView
    }()

    private let displayFullNameLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        label.textColor = UIColor.systemBackground
        return label
    }()

    // MARK: - Properties

    static let reuseIdentifier = "SettingsFamilyHeadTVC"

    // MARK: - Setup

    func setup(displayFullName: String) {
        displayFullNameLabel.text = displayFullName
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(containerView)
        containerView.addSubview(iconView)
        containerView.addSubview(displayFullNameLabel)
    }

    override func setupConstraints() {
        super.setupConstraints()

        let inset: CGFloat = 5
        let iconSize: CGFloat = 50

        containerView.snp.makeConstraints { make in
            make.edges.equalTo(contentView)
        }

        iconView.snp.makeConstraints { make in
            make.verticalEdges.equalTo(containerView).inset(inset)
            make.leading.equalTo(containerView).offset(inset)
            make.width.equalTo(iconView.snp.height)
            make.height.equalTo(iconSize)
        }

        displayFullNameLabel.snp.makeConstraints { make in
            make.centerY.equalTo(iconView.snp.centerY)
            make.height.equalTo(iconView.snp.height)
            make.leading.equalTo(iconView.snp.trailing).offset(inset)
            make.trailing.equalTo(containerView).inset(inset)
        }
    }
}
