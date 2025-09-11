//
//  DogsAddDogSectionTVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/11/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class DogsAddDogSectionTVC: HoundTableViewCell {
    // MARK: - Elements

    let containerView: HoundView = {
        let view = HoundView()
        view.backgroundColor = UIColor.systemBackground
        view.applyStyle(.borderThinGray)
        return view
    }()

    private let emojiLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 300, compressionResistancePriority: 300)
        label.textAlignment = .center
        label.font = UIFont.systemFont(ofSize: Constant.Visual.Font.secondaryHeaderLabel.pointSize, weight: .medium)
        return label
    }()

    private let titleLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedPrimaryRegularLabel
        label.textColor = .label
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        return label
    }()

    private let chevronImageView: HoundImageView = {
        let imageView = HoundImageView()
        imageView.alpha = 0.75
        imageView.image = UIImage(systemName: "chevron.right")
        imageView.tintColor = UIColor.systemGray4
        return imageView
    }()

    private lazy var finalStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        stack.addArrangedSubview(emojiLabel)
        stack.addArrangedSubview(titleLabel)
        stack.addArrangedSubview(chevronImageView)
        return stack
    }()

    // MARK: - Properties

    static let reuseIdentifier = "DogsAddDogSectionTVC"

    // MARK: - Setup

    func setup(emoji: String, title: String) {
        emojiLabel.text = emoji
        titleLabel.text = title
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(containerView)
        containerView.addSubview(finalStack)
    }

    override func setupConstraints() {
        super.setupConstraints()

        containerView.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top)
            make.bottom.equalTo(contentView.snp.bottom).priority(.high)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(contentView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        finalStack.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.bottom.equalTo(containerView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.leading.equalTo(containerView.snp.leading).offset(Constant.Constraint.Spacing.contentIntraHori)
            make.trailing.equalTo(containerView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        chevronImageView.snp.makeConstraints { make in
            make.height.equalTo(contentView.snp.width).multipliedBy(Constant.Constraint.Button.chevronHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.chevronMaxHeight)
            make.width.equalTo(chevronImageView.snp.height).multipliedBy(Constant.Constraint.Button.chevronAspectRatio)
        }

        emojiLabel.snp.makeConstraints { make in
            make.height.equalTo(emojiLabel.snp.width)
        }
    }
}
