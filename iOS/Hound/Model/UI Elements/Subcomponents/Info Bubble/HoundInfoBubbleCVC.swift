//
//  HoundInfoBubbleCVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/6/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class HoundInfoBubbleCVC: UICollectionViewCell {
    // MARK: - Elements

    let label: HoundLabel = {
        let label = HoundLabel()
        label.backgroundColor = UIColor.secondarySystemBackground
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = false

        label.roundedCorners = .all
        label.staticCornerRadius = nil

        label.shouldInsetText = true
        label.customTextInsets.left = Constant.Constraint.Spacing.contentTightIntraHori
        label.customTextInsets.right = Constant.Constraint.Spacing.contentTightIntraHori
        label.customTextInsets.top = Constant.Constraint.Spacing.contentTightIntraVert / 2
        label.customTextInsets.bottom = Constant.Constraint.Spacing.contentTightIntraVert / 2
        return label
    }()

    // MARK: - Properties

    private var maxWidthConstraint: Constraint?

    static let reuseIdentifier = "HoundInfoBubbleCVC"

    // MARK: - Main
    
    override func prepareForReuse() {
        super.prepareForReuse()
        setMaxWidth(CGFloat.greatestFiniteMagnitude)
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        contentView.addSubview(label)
        label.snp.makeConstraints { make in
            make.edges.equalToSuperview()
            maxWidthConstraint = make.width.lessThanOrEqualTo(CGFloat.greatestFiniteMagnitude).priority(.required).constraint
        }
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    @available(*, unavailable, message: "XIB is not supported")
    override func awakeFromNib() {
        super.awakeFromNib()
        fatalError("XIB is not supported")
    }

    // MARK: - Setup

    func setup(text: String) {
        label.text = text
    }

    func setMaxWidth(_ width: CGFloat) {
        maxWidthConstraint?.update(offset: width)
    }
}
