//
//  HoundTVViewPageHeaderFooterView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/30/23.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

class HoundTVViewPageHeaderFooterView: HoundTVHeaderFooterView {
    // MARK: - Elements

    private let pageSheetHeaderView = HoundViewPageHeaderView()

    // MARK: - Setup

    func setup(title: String) {
        pageSheetHeaderView.pageHeaderLabel.text = title
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(pageSheetHeaderView)
    }

    override func setupConstraints() {
        super.setupConstraints()
        pageSheetHeaderView.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top)
            // Use .high priority to avoid breaking during table view height estimation
            make.bottom.equalTo(contentView.snp.bottom)
                .inset(Constant.Constraint.Spacing.contentTallIntraVert)
                .priority(.high)
            make.leading.equalTo(contentView.snp.leading)
            make.trailing.equalTo(contentView.snp.trailing)
        }
    }
}
