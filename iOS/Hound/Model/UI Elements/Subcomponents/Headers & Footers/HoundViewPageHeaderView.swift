//
//  HoundViewPageHeaderView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/25/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class HoundViewPageHeaderView: HoundView {
    // MARK: - Elements

    lazy var pageHeaderLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 500, compressionResistancePriority: 500)
        label.text = "Default Page Header"
        label.font = Constant.Visual.Font.primaryHeaderLabel
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.textAlignment = useLeftTextAlignment ? .left : .center
        return label
    }()

    let backButton: HoundButton = {
        let button = HoundButton(huggingPriority: 490, compressionResistancePriority: 490)

        button.setImage(UIImage(systemName: "xmark.circle"), for: .normal)
        button.applyStyle(.icon(tintColor: .label, backgroundCircleTintColor: .systemBackground))

        button.roundedCorners = .all
        button.staticCornerRadius = nil
        button.shouldDismissParentViewController = true
        return button
    }()

    lazy var pageDescriptionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 480, compressionResistancePriority: 480)
        label.text = "Default Page Description"
        label.font = Constant.Visual.Font.tertiaryHeaderLabel
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.textAlignment = useLeftTextAlignment ? .left : .center
        label.isHidden = !isDescriptionEnabled
        return label
    }()

    // MARK: - Properties

    private var pageHeaderTopAlignmentConstraint: Constraint?
    private var pageHeaderCenterYConstraint: Constraint?
    private var isPageHeaderLabelTopAligned = false

    var useLeftTextAlignment: Bool = true {
        didSet {
            pageHeaderLabel.textAlignment = useLeftTextAlignment ? .left : .center
            pageDescriptionLabel.textAlignment = useLeftTextAlignment ? .left : .center
            remakeHeaderAndDescriptionConstraints()
        }
    }

    var isDescriptionEnabled: Bool = false {
        didSet {
            pageDescriptionLabel.isHidden = !isDescriptionEnabled
            remakeHeaderAndDescriptionConstraints()
        }
    }

    // MARK: - Functions

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        addSubview(backButton)
        addSubview(pageHeaderLabel)
        addSubview(pageDescriptionLabel)
    }

    private func remakeHeaderAndDescriptionConstraints() {
        // in the process of remaking header constraints when description is still active (not remade yet), may run into issues, so remove description first
        pageDescriptionLabel.snp.removeConstraints()

        pageHeaderLabel.snp.remakeConstraints { make in
            make.top.greaterThanOrEqualTo(self.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            pageHeaderTopAlignmentConstraint = make.top.equalTo(self.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset).constraint
            if useLeftTextAlignment {
                make.leading.equalTo(self.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            }
            else {
                make.centerX.equalTo(self.snp.centerX)
            }

            pageHeaderCenterYConstraint = make.centerY.equalTo(backButton.snp.centerY).constraint

            if pageDescriptionLabel.isHidden {
                make.bottom.equalTo(self.snp.bottom)
            }
        }

        pageHeaderTopAlignmentConstraint?.deactivate()
        pageHeaderCenterYConstraint?.activate()
        isPageHeaderLabelTopAligned = false

        pageDescriptionLabel.snp.remakeConstraints { make in
            if !pageDescriptionLabel.isHidden {
                make.top.equalTo(pageHeaderLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
                make.bottom.equalTo(self.snp.bottom)
                make.horizontalEdges.equalTo(self.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            }
        }
    }

    override func setupConstraints() {
        super.setupConstraints()

        backButton.snp.makeConstraints { make in
            make.top.equalTo(self.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            // the header should be at least as tall as the back btn
            make.bottom.lessThanOrEqualTo(self.snp.bottom)
            make.leading.equalTo(pageHeaderLabel.snp.trailing).offset(Constant.Constraint.Spacing.contentTightIntraHori)
            make.trailing.equalTo(self.snp.trailing).inset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            make.width.equalTo(backButton.snp.height)
        }

        remakeHeaderAndDescriptionConstraints()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateHeaderVerticalAlignment()
    }

    private func updateHeaderVerticalAlignment() {
        guard pageHeaderLabel.bounds.width > 0 else { return }
        let fittingSize = pageHeaderLabel.sizeThatFits(CGSize(width: pageHeaderLabel.bounds.width, height: CGFloat.greatestFiniteMagnitude))
        guard fittingSize.height > 0, pageHeaderLabel.font.lineHeight > 0 else { return }

        let estimatedLineCount = Int((fittingSize.height / pageHeaderLabel.font.lineHeight).rounded(.up))
        let shouldAlignToTop = estimatedLineCount > 1

        guard shouldAlignToTop != isPageHeaderLabelTopAligned else { return }

        if shouldAlignToTop {
            pageHeaderCenterYConstraint?.deactivate()
            pageHeaderTopAlignmentConstraint?.activate()
        }
        else {
            pageHeaderTopAlignmentConstraint?.deactivate()
            pageHeaderCenterYConstraint?.activate()
        }

        isPageHeaderLabelTopAligned = shouldAlignToTop
        setNeedsLayout()
    }
}
