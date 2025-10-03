//
//  StatsLegendView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

// TODO STATS TEST legend still reserves height even when no items
final class StatsLegendView: HoundView {
    // MARK: - Entry

    struct Entry {
        let title: String
        let color: UIColor
    }

    // MARK: - Local Constant

    private enum LocalConstant {
        enum Layout {
            static let horizontalInset = Constant.Constraint.Spacing.absoluteHoriInset
            static let verticalInset = Constant.Constraint.Spacing.contentTightIntraVert
            static let colorDiameter = Constant.Visual.Font.tertiaryRegularLabel.lineHeight
            static let minimumHeight = colorDiameter + (verticalInset * 2.0)
        }

        enum Animation {
            static let transitionOptions: UIView.AnimationOptions = [
                .transitionCrossDissolve,
                .beginFromCurrentState,
                .allowAnimatedContent
            ]
        }
    }

    // MARK: - Properties

    private let scrollView: HoundScrollView = {
        let scrollView = HoundScrollView(huggingPriority: UILayoutPriority.defaultHigh.rawValue, compressionResistancePriority: UILayoutPriority.defaultHigh.rawValue)
        scrollView.alwaysBounceHorizontal = true
        scrollView.alwaysBounceVertical = false
        scrollView.showsVerticalScrollIndicator = false
        return scrollView
    }()

    private let stackView: HoundStackView = {
        let stack = HoundStackView(huggingPriority: UILayoutPriority.defaultHigh.rawValue, compressionResistancePriority: UILayoutPriority.defaultHigh.rawValue)
        stack.axis = .horizontal
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        stack.alignment = .center
        return stack
    }()

    // MARK: - Overrides

    override func addSubViews() {
        super.addSubViews()
        addSubview(scrollView)
        scrollView.addSubview(stackView)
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
        }

        snp.makeConstraints { make in
            make.height.greaterThanOrEqualTo(LocalConstant.Layout.minimumHeight)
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
                    view.staticCornerRadius = nil
                    view.backgroundColor = entry.color
                    view.staticCornerRadius = nil
                    view.roundedCorners = .all
                    return view
                }()
                container.addArrangedSubview(colorView)
                colorView.snp.makeConstraints { make in
                    make.width.height.equalTo(LocalConstant.Layout.colorDiameter)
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
}
