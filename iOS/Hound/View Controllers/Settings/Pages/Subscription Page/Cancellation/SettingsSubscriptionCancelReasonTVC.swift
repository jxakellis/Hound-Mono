//
//  SettingsSubscriptionCancelReasonTVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 1/28/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol SettingsSubscriptionCancelReasonTVCDelegate: AnyObject {
    func didSetCustomIsSelected(cell: SettingsSubscriptionCancelReasonTVC, isCustomSelected: Bool)
}

final class SettingsSubscriptionCancelReasonTVC: HoundTableViewCell {
    // MARK: - Elements

    private let containerView: HoundView = {
        let view = HoundView()
        view.backgroundColor = UIColor.systemBackground
        view.layer.cornerRadius = Constant.Visual.Layer.defaultCornerRadius
        view.layer.cornerCurve = .continuous
        return view
    }()

    private let cancellationReasonLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 300, compressionResistancePriority: 300)
        label.font = Constant.Visual.Font.emphasizedPrimaryRegularLabel
        return label
    }()

    private let checkmarkButton: HoundButton = {
        let button = HoundButton(huggingPriority: 250, compressionResistancePriority: 250)

        button.isUserInteractionEnabled = false

        button.isHidden = true
        button.setImage(UIImage(systemName: "checkmark.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemGreen, backgroundCircleTintColor: .systemBackground))

        return button
    }()

    // MARK: - Properties

    static let reuseIdentifier = "SettingsSubscriptionCancelReasonTVC"

    /// The cancellation reason this cell is displaying
    private(set) var cancellationReason: SubscriptionCancellationReason?

    /// isSelected and setSelected are used and modified by the system when a user physically taps on a cell. If we use either of these, this will mess up our own tracking and processes for the selection process
    private var isCustomSelected: Bool = false

    private weak var delegate: SettingsSubscriptionCancelReasonTVCDelegate?

    // MARK: - Setup

    func setup(delegate: SettingsSubscriptionCancelReasonTVCDelegate, cancellationReason: SubscriptionCancellationReason, isCustomSelected: Bool) {
        self.delegate = delegate
        self.cancellationReason = cancellationReason

        setCustomSelected(isCustomSelected, animated: false)
    }

    // MARK: - Functions

    /// isSelected and setSelected are used and modified by the system when a user physically taps on a cell. If we use either of these, this will mess up our own tracking and processes for the selection process
    func setCustomSelected(_ selected: Bool, animated: Bool) {
        isCustomSelected = selected

        delegate?.didSetCustomIsSelected(cell: self, isCustomSelected: isCustomSelected)

        let duration = animated ? Constant.Visual.Animation.selectSingleElement : 0.0
        UIView.transition(
            with: containerView,
            duration: duration,
            options: .transitionCrossDissolve,
            animations: {
                self.checkmarkButton.isHidden = !self.isCustomSelected

                self.containerView.applyStyle(self.isCustomSelected ? .borderGreenSelection : .borderLabel)

                self.cancellationReasonLabel.text = self.cancellationReason?.readableValue ?? Constant.Visual.Text.unknownText
            }
        )
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(containerView)
        containerView.addSubview(cancellationReasonLabel)
        containerView.addSubview(checkmarkButton)
    }

    override func setupConstraints() {
        super.setupConstraints()

        let checkmarkButtonVerticalInset = Constant.Constraint.Spacing.absoluteVertInset / 2.0

        // containerView
        containerView.snp.makeConstraints { make in
            make.verticalEdges.equalTo(contentView.snp.verticalEdges)
            make.horizontalEdges.equalTo(contentView.snp.horizontalEdges)
        }

        // cancellationReasonLabel
        cancellationReasonLabel.snp.makeConstraints { make in
            make.verticalEdges.equalTo(containerView.snp.verticalEdges).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.leading.equalTo(containerView.snp.leading).offset(Constant.Constraint.Spacing.contentIntraHori)
        }

        // checkmarkButton
        checkmarkButton.snp.makeConstraints { make in
            make.verticalEdges.equalTo(containerView.snp.verticalEdges).inset(checkmarkButtonVerticalInset)
            make.leading.greaterThanOrEqualTo(cancellationReasonLabel.snp.trailing).offset(Constant.Constraint.Spacing.contentIntraHori)
            make.trailing.equalTo(containerView.snp.trailing).inset(Constant.Constraint.Spacing.contentIntraHori)
            make.width.equalTo(checkmarkButton.snp.height)
        }
    }
}
