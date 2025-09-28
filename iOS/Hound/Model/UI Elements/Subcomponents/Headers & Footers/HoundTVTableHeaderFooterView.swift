//
//  HoundTVTableHeaderFooterView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/20/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

class HoundTVTableHeaderFooterView: HoundTVHeaderFooterView {
    // MARK: - Views

    private let headerLabel: HoundLabel = {
        let label = HoundLabel()
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.emphasizedSecondaryHeaderLabel
        return label
    }()

    // MARK: - Setup

    func setTitle(_ title: String) {
        headerLabel.text = title
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(headerLabel)
    }

    override func setupConstraints() {
        super.setupConstraints()
        headerLabel.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            // Use .high priority to avoid breaking during table view height estimation
            make.bottom.equalTo(contentView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset).priority(.high)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(contentView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
    }
}
