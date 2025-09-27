//
//  HoundBorderStyle.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/3/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

struct HoundBorderStyle {
    let borderColor: UIColor
    let borderWidth: Double
    let shouldRoundCorners: HoundCornerRounding
    
    static let noBorderRounded = HoundBorderStyle(
        borderColor: UIColor.clear,
        borderWidth: 0,
        shouldRoundCorners: .all
    )

    static let borderLabel = HoundBorderStyle(
        borderColor: UIColor.label,
        borderWidth: 2,
        shouldRoundCorners: .all
    )

    static let borderThinGray = HoundBorderStyle(
        borderColor: UIColor.systemGray2,
        borderWidth: 0.5,
        shouldRoundCorners: .all
    )

    static let borderGreenSelection = HoundBorderStyle(
        borderColor: UIColor.systemGreen,
        borderWidth: 4,
        shouldRoundCorners: .all
    )

    static let borderRed = HoundBorderStyle(
        borderColor: UIColor.systemRed,
        borderWidth: 2,
        shouldRoundCorners: .all
    )
}

protocol HoundBorderStylable: AnyObject {
    var borderColor: UIColor? { get set }
    var borderWidth: Double { get set }
    var shouldRoundCorners: HoundCornerRounding { get set }
}

extension HoundBorderStylable where Self: UIView {
    func applyStyle(_ style: HoundBorderStyle) {
        borderColor = style.borderColor
        borderWidth = style.borderWidth
        shouldRoundCorners = style.shouldRoundCorners
    }
}

extension HoundButton: HoundBorderStylable {}
extension HoundLabel: HoundBorderStylable {}
extension HoundTextView: HoundBorderStylable {}
extension HoundTextField: HoundBorderStylable {}
extension HoundView: HoundBorderStylable {}
extension HoundTableView: HoundBorderStylable {}
extension HoundStackView: HoundBorderStylable {}
