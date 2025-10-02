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
    }

    // MARK: - Local Constant

    private enum LocalConstant {
        // TODO this should probably be dynamic
        enum Layout {
            static let colorSize: CGFloat = 12.0
        }
    }

    // MARK: - Properties

    private let scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.alwaysBounceHorizontal = true
        scrollView.setContentCompressionResistancePriority(.required, for: .vertical)
        scrollView.setContentHuggingPriority(.required, for: .vertical)
        return scrollView
    }()

    private let stackView: HoundStackView = {
        let stack = HoundStackView()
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
        }

        stackView.snp.makeConstraints { make in
            make.edges.equalTo(scrollView.contentLayoutGuide).inset(UIEdgeInsets(
                top: Constant.Constraint.Spacing.contentTightIntraVert,
                left: Constant.Constraint.Spacing.absoluteHoriInset,
                bottom: Constant.Constraint.Spacing.contentTightIntraVert,
                right: Constant.Constraint.Spacing.absoluteHoriInset
            ))
            make.height.greaterThanOrEqualTo(scrollView.frameLayoutGuide).priority(.low)
        }
    }

    // MARK: - Configuration

    func update(entries: [Entry]) {
        stackView.arrangedSubviews.forEach { view in
            stackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }

        for entry in entries {
            let container = HoundStackView()
            container.axis = .horizontal
            container.spacing = Constant.Constraint.Spacing.contentTightIntraHori

            let colorView = UIView()
            colorView.backgroundColor = entry.color
            colorView.layer.cornerRadius = LocalConstant.Layout.colorSize / 2.0
            colorView.clipsToBounds = true
            container.addArrangedSubview(colorView)
            colorView.snp.makeConstraints { make in
                make.width.height.equalTo(LocalConstant.Layout.colorSize)
            }

            let label = UILabel()
            label.font = Constant.Visual.Font.tertiaryRegularLabel
            label.textColor = UIColor.secondaryLabel
            label.text = entry.title
            container.addArrangedSubview(label)

            stackView.addArrangedSubview(container)
        }

        isHidden = entries.isEmpty
    }
}
