//
//  StatsLegendView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class StatsLegendView: HoundView {
    // MARK: - Entry

    struct Entry {
        let title: String
        let color: UIColor
        let count: Int
    }

    // MARK: - Local Constant

    private enum LocalConstant {
        enum Layout {
            static let horizontalInset = Constant.Constraint.Spacing.absoluteHoriInset
            static let verticalInset = Constant.Constraint.Spacing.contentTightIntraVert
            static let colorDiameter = Constant.Visual.Font.tertiaryRegularLabel.lineHeight
            static let minimumHeight = colorDiameter + (verticalInset * 2.0)
            static let countInset = Constant.Constraint.Spacing.contentTightIntraVert / 2.0
        }

        enum Animation {
            static let transitionOptions: UIView.AnimationOptions = [
                .transitionCrossDissolve,
                .beginFromCurrentState,
                .allowAnimatedContent
            ]
        }

        enum Style {
            static let countFont = Constant.Visual.Font.emphasizedTertiaryRegularLabel
            static let overflowThreshold: Int = 99
            static let overflowText = "99+"
        }
    }

    // MARK: - Properties

    private lazy var scrollView: HoundScrollView = {
        let scrollView = HoundScrollView()
        scrollView.alwaysBounceHorizontal = true
        scrollView.alwaysBounceVertical = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.addSubview(stackView)
        return scrollView
    }()

    private lazy var stackView: HoundStackView = {
        let stackView = HoundStackView()
        stackView.axis = .horizontal
        stackView.spacing = Constant.Constraint.Spacing.contentIntraHori * 2
        stackView.alignment = .center
        stackView.layer.borderColor = UIColor.green.cgColor
        stackView.layer.borderWidth = 1.0
        return stackView
    }()

    // MARK: - Overrides

    override func addSubViews() {
        super.addSubViews()
        addSubview(scrollView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        scrollView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
            make.height.greaterThanOrEqualTo(LocalConstant.Layout.minimumHeight)
        }

        stackView.snp.makeConstraints { make in
            make.edges.equalTo(scrollView.contentLayoutGuide).inset(UIEdgeInsets(
                top: LocalConstant.Layout.verticalInset,
                left: LocalConstant.Layout.horizontalInset,
                bottom: LocalConstant.Layout.verticalInset,
                right: LocalConstant.Layout.horizontalInset
            ))
            make.height.equalTo(scrollView.frameLayoutGuide)
                .offset(-(LocalConstant.Layout.verticalInset * 2.0))
                .priority(.high)
        }

        snp.makeConstraints { make in
            make.height.equalTo(LocalConstant.Layout.minimumHeight)
        }
    }

    // MARK: - Configuration

    func update(entries: [Entry], animated: Bool) {
        let updateContent = { [weak self] in
            guard let self else { return }

            self.stackView.arrangedSubviews.forEach { view in
                self.stackView.removeArrangedSubview(view)
                view.removeFromSuperview()
            }

            for entry in entries {
                let container = HoundStackView()
                container.axis = .horizontal
                container.spacing = Constant.Constraint.Spacing.contentTightIntraHori
                container.alignment = .center

                let colorView: HoundView = {
                    let view = HoundView()
                    view.backgroundColor = entry.color
                    view.staticCornerRadius = LocalConstant.Layout.colorDiameter / 2.0
                    view.roundedCorners = .all
                    return view
                }()
                container.addArrangedSubview(colorView)
                colorView.snp.makeConstraints { make in
                    make.width.height.equalTo(LocalConstant.Layout.colorDiameter)
                }

                let countLabel: HoundLabel = {
                    let label = HoundLabel()
                    label.font = LocalConstant.Style.countFont
                    label.textAlignment = .center
                    label.adjustsFontSizeToFitWidth = true
                    label.minimumScaleFactor = 0.0
                    label.textColor = .systemBackground
                    label.text = self.formattedCountText(for: entry.count)
                    label.numberOfLines = 1
                    return label
                }()
                colorView.addSubview(countLabel)
                countLabel.snp.makeConstraints { make in
                    make.center.equalToSuperview()
                    make.leading.greaterThanOrEqualToSuperview().offset(LocalConstant.Layout.countInset)
                    make.trailing.lessThanOrEqualToSuperview().inset(LocalConstant.Layout.countInset)
                    make.top.greaterThanOrEqualToSuperview().offset(LocalConstant.Layout.countInset)
                    make.bottom.lessThanOrEqualToSuperview().inset(LocalConstant.Layout.countInset)
                }

                let label = HoundLabel()
                label.font = Constant.Visual.Font.tertiaryRegularLabel
                label.textColor = UIColor.secondaryLabel
                label.text = entry.title
                container.addArrangedSubview(label)

                self.stackView.addArrangedSubview(container)
            }

            self.stackView.isHidden = entries.isEmpty
            self.scrollView.isHidden = entries.isEmpty
        }

        let shouldAnimate = animated && window != nil
        if shouldAnimate {
            UIView.transition(
                with: scrollView,
                duration: Constant.Visual.Animation.selectSingleElement,
                options: LocalConstant.Animation.transitionOptions,
                animations: updateContent,
                completion: nil
            )
        }
        else {
            updateContent()
        }
    }

    // MARK: - Helpers

    private func formattedCountText(for count: Int) -> String {
        let sanitizedCount = max(count, 0)
        guard sanitizedCount > LocalConstant.Style.overflowThreshold else {
            return "\(sanitizedCount)"
        }
        return LocalConstant.Style.overflowText
    }
}
