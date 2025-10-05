//
//  StatsHourlyBinCell.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class StatsHourlyBinCell: HoundTableViewCell {
    // MARK: - Local Constant

    static let reuseIdentifier = "StatsHourlyBinCell"

    private enum LocalConstant {
        enum Layout {
            private static let heightToLineHeightRatio: CGFloat = 0.35

            static var progressHeight: CGFloat {
                // Tie the bar height to typography so it scales consistently across Dynamic Type sizes
                Constant.Visual.Font.secondaryRegularLabel.lineHeight * heightToLineHeightRatio
            }
        }
    }

    // MARK: - Properties

    private let containerView = HoundView()

    private let titleLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textColor = UIColor.label
        return label
    }()

    private let countLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textColor = UIColor.secondaryLabel
        label.textAlignment = .right
        return label
    }()

    private let progressView: HoundProgressView = {
        let view = HoundProgressView()
        view.progressTintColor = UIColor.systemBlue
        view.trackTintColor = UIColor.systemGray5
        view.staticCornerRadius = LocalConstant.Layout.progressHeight / 2.0
        view.roundedCorners = .all
        return view
    }()

    // MARK: - Lifecycle

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        configureLayout()
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    // MARK: - Setup

    private func configureLayout() {
        backgroundColor = UIColor.clear
        contentView.backgroundColor = UIColor.clear

        containerView.backgroundColor = UIColor.secondarySystemBackground
        containerView.roundedCorners = .all
        setSelectionAnimationDisplayView(containerView)

        contentView.addSubview(containerView)
        containerView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(
                top: Constant.Constraint.Spacing.contentTightIntraVert,
                left: Constant.Constraint.Spacing.absoluteHoriInset,
                bottom: Constant.Constraint.Spacing.contentTightIntraVert,
                right: Constant.Constraint.Spacing.absoluteHoriInset
            ))
        }

        containerView.addSubview(titleLabel)
        containerView.addSubview(countLabel)
        containerView.addSubview(progressView)

        titleLabel.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(Constant.Constraint.Spacing.contentTightIntraVert)
            make.leading.equalToSuperview().inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.lessThanOrEqualTo(countLabel.snp.leading).offset(-Constant.Constraint.Spacing.contentIntraHori)
        }

        countLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel)
            make.trailing.equalToSuperview().inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        progressView.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentTightIntraVert)
            make.leading.equalTo(titleLabel)
            make.trailing.equalTo(countLabel)
            make.height.equalTo(LocalConstant.Layout.progressHeight)
            make.bottom.equalToSuperview().inset(Constant.Constraint.Spacing.contentTightIntraVert)
        }
    }

    // MARK: - Configuration

    func configure(title: String, count: Int, maxCount: Int) {
        titleLabel.text = title
        countLabel.text = "\(count)"
        // Normalize counts so the progress bar visually compares each hour against the busiest hour in view.
        let normalized: Float = {
            guard maxCount > 0 else { return 0.0 }
            return Float(count) / Float(maxCount)
        }()
        progressView.setProgress(normalized, animated: false)
        countLabel.textColor = count > 0 ? UIColor.label : UIColor.secondaryLabel
    }
}
