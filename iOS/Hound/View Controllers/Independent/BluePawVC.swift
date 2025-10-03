//
//  BluePawVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/24/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

class BluePawVC: HoundViewController {
    private enum LocalConstant {
        static let headerLabelTopSpacing: CGFloat = 20.0
        static let descriptionTopSpacing: CGFloat = 12.5
    }

    // MARK: - Elements

    private let houndPaw: HoundPawImageView = {
        let imageView = HoundPawImageView(huggingPriority: 340, compressionResistancePriority: 340)

        return imageView
    }()

    let headerLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 330, compressionResistancePriority: 330)
        label.textAlignment = .center
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.primaryHeaderLabel
        label.textColor = UIColor.systemBackground
        return label
    }()

    let descriptionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 320, compressionResistancePriority: 320)
        label.textAlignment = .center
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.tertiaryHeaderLabel
        label.textColor = UIColor.secondarySystemBackground
        return label
    }()

    let backButton: HoundButton = {
        let button = HoundButton(huggingPriority: 350, compressionResistancePriority: 350)

        button.setImage(UIImage(systemName: "xmark.circle"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBackground, backgroundCircleTintColor: .systemBlue))

        button.staticCornerRadius = nil
        button.shouldDismissParentViewController = true
        return button
    }()

    let contentView: HoundView = {
        let view = HoundView(huggingPriority: 310, compressionResistancePriority: 310)

        return view
    }()

    // MARK: - Main

    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .fullScreen
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBlue

        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        view.addSubview(houndPaw)
        view.addSubview(headerLabel)
        view.addSubview(descriptionLabel)
        view.addSubview(backButton)
        view.addSubview(contentView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        backButton.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.trailing.equalTo(view.safeAreaLayoutGuide.snp.trailing).inset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            make.width.equalTo(backButton.snp.height)
        }

        houndPaw.snp.makeConstraints { make in
            make.centerX.equalTo(view.safeAreaLayoutGuide.snp.centerX)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.megaHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.megaMaxHeight)
            make.width.equalTo(houndPaw.snp.height)
        }

        headerLabel.snp.makeConstraints { make in
            make.top.equalTo(houndPaw.snp.bottom).offset(LocalConstant.headerLabelTopSpacing)
            make.centerY.equalTo(view.safeAreaLayoutGuide.snp.centerY)
            make.leading.equalTo(view.safeAreaLayoutGuide.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(view.safeAreaLayoutGuide.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(headerLabel.snp.bottom).offset(LocalConstant.descriptionTopSpacing)
            make.leading.equalTo(view.safeAreaLayoutGuide.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(view.safeAreaLayoutGuide.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        contentView.snp.makeConstraints { make in
            make.top.equalTo(descriptionLabel.snp.bottom)
            make.leading.equalTo(view.safeAreaLayoutGuide.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(view.safeAreaLayoutGuide.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
        }
    }
}
