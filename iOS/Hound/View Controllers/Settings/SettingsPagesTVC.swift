//
//  SettingsPagesTVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/28/23.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class SettingsPagesTVC: HoundTableViewCell {
    // MARK: - Elements

    let containerView: HoundView = {
        let view = HoundView()
        view.backgroundColor = UIColor.systemBlue
        return view
    }()

    private let pageImageView: HoundImageView = {
        let imageView = HoundImageView()

        imageView.tintColor = UIColor.systemBackground

        return imageView
    }()

    private let headerLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 280, compressionResistancePriority: 280)
        label.font = Constant.Visual.Font.primaryRegularLabel
        label.textColor = UIColor.systemBackground
        return label
    }()

    private let chevronImageView: HoundImageView = {
        let imageView = HoundImageView()

        imageView.alpha = 0.75
        imageView.image = UIImage(systemName: "chevron.right")
        imageView.tintColor = UIColor.systemBackground

        return imageView
    }()

    // MARK: - Properties

    var page: SettingsPages?

    static let reuseIdentifier = "SettingsPagesTVC"

    // MARK: - Setup

    func setup(page: SettingsPages) {
        self.page = page

        pageImageView.image = page.image
        headerLabel.text = page.title
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(containerView)
        containerView.addSubview(pageImageView)
        containerView.addSubview(headerLabel)
        containerView.addSubview(chevronImageView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        let pageImageViewInset: CGFloat = 5.0
        // pageImageView inset relative to headerLabel inset
        let pageViewRelativeVertInset = -Constant.Constraint.Spacing.absoluteVertInset + pageImageViewInset

        // containerView
        containerView.snp.makeConstraints { make in
            make.verticalEdges.equalTo(contentView.snp.verticalEdges)
            make.horizontalEdges.equalTo(contentView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        // pageImageView
        pageImageView.snp.makeConstraints { make in
            make.top.equalTo(headerLabel.snp.top).offset(pageViewRelativeVertInset)
            make.bottom.equalTo(headerLabel.snp.bottom).offset(-pageViewRelativeVertInset)
            make.leading.equalTo(containerView.snp.leading).offset(pageImageViewInset)
            make.width.equalTo(pageImageView.snp.height)
        }

        // headerLabel
        headerLabel.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.bottom.equalTo(contentView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.leading.equalTo(pageImageView.snp.trailing).offset(Constant.Constraint.Spacing.contentIntraHori)
        }

        // chevronImageView
        chevronImageView.snp.makeConstraints { make in
            make.leading.equalTo(headerLabel.snp.trailing).offset(Constant.Constraint.Spacing.contentIntraHori)
            make.trailing.equalTo(containerView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.centerY.equalTo(containerView.snp.centerY)
            make.width.equalTo(chevronImageView.snp.height).multipliedBy(Constant.Constraint.Button.chevronAspectRatio)
            make.height.equalTo(contentView.snp.width).multipliedBy(Constant.Constraint.Button.chevronHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.chevronMaxHeight)
        }
    }
}
