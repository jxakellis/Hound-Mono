//
//  StatsDailyBarCell.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class StatsDailyBarCell: UICollectionViewCell {
    // MARK: - Local Constant

    static let reuseIdentifier = "StatsDailyBarCell"

    private enum LocalConstant {
        enum Layout {
            static let barHeight: CGFloat = StatsDailyCountsView.LocalConstant.Layout.barHeight
        }
    }

    // MARK: - Formatter

    private static let numberFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter
    }()

    // MARK: - Properties

    private let totalLabel: UILabel = {
        let label = UILabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textAlignment = .center
        label.textColor = UIColor.label
        return label
    }()
    
    private let barContainer = UIView()
    
    private let barBackgroundView: UIView = {
        let view = UIView()
        view.backgroundColor = UIColor.systemGray5
        view.layer.cornerRadius = Constant.Visual.Layer.defaultCornerRadius
        view.clipsToBounds = true
        return view
    }()
    
    private let barFillView: UIView = {
        let view = UIView()
        view.layer.cornerRadius = Constant.Visual.Layer.defaultCornerRadius
        view.clipsToBounds = true
        return view
    }()
    
    private let segmentStackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.distribution = .fill
        stack.alignment = .fill
        stack.spacing = 0.0
        return stack
    }()
    
    private let weekdayLabel: UILabel = {
        let label = UILabel()
        label.font = Constant.Visual.Font.tertiaryRegularLabel
        label.textAlignment = .center
        label.textColor = UIColor.secondaryLabel
        return label
    }()
    
    private let dateLabel: UILabel = {
        let label = UILabel()
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textAlignment = .center
        label.textColor = UIColor.label
        return label
    }()
    
    private var barHeightConstraint: Constraint?
    private var breakdown: StatsDailyBreakdown?

    // MARK: - Lifecycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupLayout()
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        breakdown = nil
        segmentStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        barHeightConstraint?.update(offset: 0.0)
        barFillView.isHidden = true
        totalLabel.text = nil
        weekdayLabel.text = nil
        dateLabel.text = nil
    }

    // MARK: - Setup

    private func setupLayout() {
        contentView.backgroundColor = UIColor.clear

        contentView.addSubview(totalLabel)
        contentView.addSubview(barContainer)
        contentView.addSubview(weekdayLabel)
        contentView.addSubview(dateLabel)
        
        totalLabel.snp.makeConstraints { make in
            make.top.equalToSuperview()
            make.leading.trailing.equalToSuperview()
        }
        
        barContainer.snp.makeConstraints { make in
            make.top.equalTo(totalLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(LocalConstant.Layout.barHeight)
        }
        
        barContainer.addSubview(barBackgroundView)
        barBackgroundView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        barContainer.addSubview(barFillView)
        barFillView.snp.makeConstraints { make in
            make.leading.trailing.bottom.equalToSuperview()
            barHeightConstraint = make.height.equalTo(0.0).constraint
        }
        
        barFillView.addSubview(segmentStackView)
        segmentStackView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        weekdayLabel.snp.makeConstraints { make in
            make.top.equalTo(barContainer.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.leading.trailing.equalToSuperview()
        }
        
        dateLabel.snp.makeConstraints { make in
            make.top.equalTo(weekdayLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentTightIntraVert)
            make.leading.trailing.equalToSuperview()
            make.bottom.equalToSuperview()
        }
    }

    // MARK: - Configuration

    func configure(breakdown: StatsDailyBreakdown, displayTimeZone: TimeZone, maxVisibleTotal: Int) {
        self.breakdown = breakdown

        segmentStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }

        let total = breakdown.totalCount
        totalLabel.text = StatsDailyBarCell.numberFormatter.string(from: NSNumber(value: total)) ?? "\(total)"
        weekdayLabel.text = breakdown.date.houndFormatted(.template("EEE"), displayTimeZone: displayTimeZone)
        dateLabel.text = breakdown.date.houndFormatted(.template("MMM d"), displayTimeZone: displayTimeZone)
        
        if total > 0 {
            for segment in breakdown.segments {
                let segmentView = UIView()
                segmentView.backgroundColor = segment.logActionType.statsColor
                segmentStackView.insertArrangedSubview(segmentView, at: 0)

                let ratio = CGFloat(segment.count) / CGFloat(total)
                segmentView.snp.makeConstraints { make in
                    make.height.equalTo(barFillView.snp.height).multipliedBy(ratio)
                }
            }
        }

        updateMaximum(totalCount: maxVisibleTotal)
    }

    // MARK: - Helpers

    func updateMaximum(totalCount: Int) {
        guard let breakdown else {
            barHeightConstraint?.update(offset: 0.0)
            barFillView.isHidden = true
            return
        }
        
        guard totalCount > 0, breakdown.totalCount > 0 else {
            barHeightConstraint?.update(offset: 0.0)
            barFillView.isHidden = true
            return
        }
        
        let ratio = CGFloat(breakdown.totalCount) / CGFloat(totalCount)
        let resolvedHeight = ratio * LocalConstant.Layout.barHeight
        barHeightConstraint?.update(offset: resolvedHeight)
        barFillView.isHidden = false
    }
}
