//
//  StatsBinBarCell.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class StatsBinBarCell: UICollectionViewCell {
    // MARK: - Local Constant

    private enum LocalConstant {
        enum Layout {
            static let minimumDateLabelHeight = Constant.Visual.Font.secondaryRegularLabel.lineHeight * 2.0
            static let totalLabelSpacing = Constant.Constraint.Spacing.contentTightIntraVert
        }

        enum EmojiLabel {
            static let baseFont = Constant.Visual.Font.primaryRegularLabel
            static let minimumScaleRelativeToBasePointSize: CGFloat = 0.4
            // Scale emoji roughly to the segment height while leaving a bit of breathing room.
            static let heightToFontSizeScale: CGFloat = 0.9
            static let verticalPadding = Constant.Constraint.Spacing.contentTightIntraVert / 2.0

            static var minimumPointSize: CGFloat {
                baseFont.pointSize * minimumScaleRelativeToBasePointSize
            }
        }
    }

    static let reuseIdentifier = "StatsBinBarCell"

    struct Label {
        let topText: String
        let bottomText: String

        var combinedText: String {
            switch (topText.isEmpty, bottomText.isEmpty) {
            case (false, false):
                return "\(topText)\n\(bottomText)"
            case (false, true):
                return topText
            case (true, false):
                return bottomText
            case (true, true):
                return ""
            }
        }
    }

    // MARK: - Formatter

    private static let numberFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter
    }()

    // MARK: - Properties

    private let barContainer: HoundView = {
        let view = HoundView(huggingPriority: UILayoutPriority.required.rawValue, compressionResistancePriority: UILayoutPriority.required.rawValue)
        view.staticCornerRadius = nil
        return view
    }()

    private let barBackgroundView: HoundView = {
        let view = HoundView(huggingPriority: UILayoutPriority.required.rawValue, compressionResistancePriority: UILayoutPriority.required.rawValue)
        view.backgroundColor = UIColor.systemGray5
        view.roundedCorners = .all
        return view
    }()

    private let barFillView: HoundView = {
        let view = HoundView(huggingPriority: UILayoutPriority.required.rawValue, compressionResistancePriority: UILayoutPriority.required.rawValue)
        view.roundedCorners = .all
        return view
    }()

    private let totalLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: UILayoutPriority.required.rawValue, compressionResistancePriority: UILayoutPriority.required.rawValue)
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textAlignment = .center
        label.textColor = UIColor.label
        return label
    }()

    private let dateLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: UILayoutPriority.required.rawValue, compressionResistancePriority: UILayoutPriority.required.rawValue)
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textAlignment = .center
        label.textColor = UIColor.label
        label.numberOfLines = 2
        label.minimumScaleFactor = 0.75
        label.adjustsFontSizeToFitWidth = true
        return label
    }()

    private var breakdown: StatsDailyBreakdown?
    private var segmentViews: [HoundView] = []
    // Pair labels with their containers so we can resize emoji proportionally during layout passes.
    private var segmentLabelPairs: [(label: HoundLabel, container: HoundView)] = []
    private var currentBarFillRatio: CGFloat = 0.0
    // Track whether the first non-zero value should animate so newly-visible bars ease in instead of snapping.
    private var shouldAnimateNextUpdate = false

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
        segmentViews.forEach { $0.removeFromSuperview() }
        segmentViews = []
        segmentLabelPairs = []
        updateBarFillHeight(ratio: 0.0, animated: false)
        barFillView.isHidden = true
        totalLabel.text = nil
        dateLabel.text = nil
        currentBarFillRatio = 0.0
        shouldAnimateNextUpdate = false
    }

    // MARK: - Setup

    private func setupLayout() {
        contentView.backgroundColor = UIColor.clear

        contentView.addSubview(totalLabel)
        contentView.addSubview(barContainer)
        contentView.addSubview(dateLabel)

        totalLabel.snp.makeConstraints { make in
            make.top.equalToSuperview()
            make.leading.trailing.equalToSuperview()
        }

        barContainer.snp.makeConstraints { make in
            make.top.equalTo(totalLabel.snp.bottom).offset(LocalConstant.Layout.totalLabelSpacing)
            make.leading.trailing.equalToSuperview()
            make.bottom.equalTo(dateLabel.snp.top).offset(-Constant.Constraint.Spacing.contentTightIntraVert)
        }

        barContainer.addSubview(barBackgroundView)
        barBackgroundView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        barContainer.addSubview(barFillView)
        barFillView.snp.makeConstraints { make in
            make.leading.trailing.bottom.equalToSuperview()
            make.height.equalTo(0.0)
        }

        dateLabel.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview()
            make.bottom.equalToSuperview()
            make.height.greaterThanOrEqualTo(LocalConstant.Layout.minimumDateLabelHeight)
        }
    }

    // MARK: - Configuration

    func configure(breakdown: StatsDailyBreakdown, label: Label, maxVisibleTotal: Int) {
        self.breakdown = breakdown

        segmentViews.forEach { $0.removeFromSuperview() }
        segmentViews = []
        segmentLabelPairs = []

        let total = breakdown.totalCount
        totalLabel.text = StatsBinBarCell.numberFormatter.string(from: NSNumber(value: total)) ?? "\(total)"
        dateLabel.text = label.combinedText
        shouldAnimateNextUpdate = total > 0

        if total > 0 {
            var previousSegment: HoundView?
            for segment in breakdown.segments {
                let segmentView: HoundView = {
                    let view = HoundView()
                    view.staticCornerRadius = nil
                    return view
                }()
                segmentView.backgroundColor = segment.logActionType.statsColor
                barFillView.addSubview(segmentView)

                let ratio = CGFloat(segment.count) / CGFloat(total)
                segmentView.snp.makeConstraints { make in
                    make.leading.trailing.equalToSuperview()
                    if let previousSegment {
                        make.bottom.equalTo(previousSegment.snp.top)
                    }
                    else {
                        make.bottom.equalToSuperview()
                    }
                    make.height.equalTo(barFillView.snp.height).multipliedBy(ratio)
                }

                let emojiLabel = HoundLabel()
                emojiLabel.textAlignment = .center
                emojiLabel.font = LocalConstant.EmojiLabel.baseFont
                emojiLabel.adjustsFontSizeToFitWidth = true
                emojiLabel.minimumScaleFactor = 0.6
                emojiLabel.text = segment.logActionType.emoji
                emojiLabel.textColor = UIColor.label
                segmentView.addSubview(emojiLabel)
                emojiLabel.snp.makeConstraints { make in
                    make.center.equalToSuperview()
                }

                segmentViews.append(segmentView)
                segmentLabelPairs.append((label: emojiLabel, container: segmentView))
                previousSegment = segmentView
            }

            if let topSegment = segmentViews.last {
                topSegment.snp.makeConstraints { make in
                    make.top.lessThanOrEqualToSuperview()
                }
            }
        }

        updateMaximum(totalCount: maxVisibleTotal, animated: false)
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateSegmentLabelFonts()
    }

    func updateMaximum(totalCount: Int, animated: Bool) {
        guard let breakdown else {
            updateBarFillHeight(ratio: 0.0, animated: animated)
            barFillView.isHidden = true
            currentBarFillRatio = 0.0
            shouldAnimateNextUpdate = false
            return
        }

        guard totalCount > 0, breakdown.totalCount > 0 else {
            updateBarFillHeight(ratio: 0.0, animated: animated)
            barFillView.isHidden = true
            currentBarFillRatio = 0.0
            shouldAnimateNextUpdate = breakdown.totalCount > 0
            return
        }

        let ratio = min(CGFloat(breakdown.totalCount) / CGFloat(totalCount), 1.0)
        let ratioChanged = abs(ratio - currentBarFillRatio) > .ulpOfOne
        let shouldAnimateChange = (animated || shouldAnimateNextUpdate) && ratioChanged
        updateBarFillHeight(ratio: ratio, animated: shouldAnimateChange)
        barFillView.isHidden = false
        shouldAnimateNextUpdate = false
    }

    // MARK: - Helpers

    private func updateBarFillHeight(ratio: CGFloat, animated: Bool) {
        contentView.layoutIfNeeded()
        barFillView.snp.remakeConstraints { make in
            make.leading.trailing.bottom.equalToSuperview()
            if ratio <= 0.0 {
                make.height.equalTo(0.0)
            }
            else {
                make.height.equalTo(barContainer.snp.height).multipliedBy(ratio)
            }
        }

        currentBarFillRatio = ratio

        let animations = {
            self.contentView.layoutIfNeeded()
            self.updateSegmentLabelFonts()
        }

        if animated {
            UIView.animate(
                withDuration: Constant.Visual.Animation.moveMultipleElements,
                delay: 0.0,
                options: [.curveEaseInOut, .allowUserInteraction, .beginFromCurrentState],
                animations: animations,
                completion: nil
            )
        }
        else {
            animations()
        }
    }

    private func updateSegmentLabelFonts() {
        guard !segmentLabelPairs.isEmpty else {
            return
        }

        let baseFont = LocalConstant.EmojiLabel.baseFont
        let basePointSize = baseFont.pointSize
        let minimumPointSize = LocalConstant.EmojiLabel.minimumPointSize
        let verticalPadding = LocalConstant.EmojiLabel.verticalPadding
        let heightToFontSizeScale = LocalConstant.EmojiLabel.heightToFontSizeScale

        // Resize each emoji to fill the available segment while respecting Dynamic Type and minimum readability thresholds.
        for pair in segmentLabelPairs {
            let availableHeight = max(pair.container.bounds.height - verticalPadding * 2.0, 0.0)

            guard availableHeight > 0.0 else {
                pair.label.font = baseFont.withSize(minimumPointSize)
                continue
            }

            // Emoji sizing uses a proportional scale so that tall segments can display the glyph prominently without overflow.
            let scaledPointSize = availableHeight * heightToFontSizeScale
            let boundedPointSize = min(basePointSize, min(max(scaledPointSize, minimumPointSize), availableHeight))

            if abs(pair.label.font.pointSize - boundedPointSize) > .ulpOfOne {
                pair.label.font = baseFont.withSize(boundedPointSize)
            }
        }
    }
}
