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
    let roundedCorners: HoundCornerRounding
    
    static let noBorderRounded = HoundBorderStyle(
        borderColor: UIColor.clear,
        borderWidth: 0,
        roundedCorners: .all
    )

    static let borderLabel = HoundBorderStyle(
        borderColor: UIColor.label,
        borderWidth: 2,
        roundedCorners: .all
    )

    static let borderThinGray = HoundBorderStyle(
        borderColor: UIColor.systemGray2,
        borderWidth: 0.5,
        roundedCorners: .all
    )

    static let borderGreenSelection = HoundBorderStyle(
        borderColor: UIColor.systemGreen,
        borderWidth: 4,
        roundedCorners: .all
    )

    static let borderRed = HoundBorderStyle(
        borderColor: UIColor.systemRed,
        borderWidth: 2,
        roundedCorners: .all
    )
}

protocol HoundBorderStylable: AnyObject {
    var borderColor: UIColor? { get set }
    var borderWidth: Double { get set }
    var roundedCorners: HoundCornerRounding? { get set }
}

extension HoundBorderStylable where Self: UIView {
    func applyStyle(_ style: HoundBorderStyle) {
        borderColor = style.borderColor
        borderWidth = style.borderWidth
        roundedCorners = style.roundedCorners
    }
}

extension HoundButton: HoundBorderStylable {}
extension HoundLabel: HoundBorderStylable {}
extension HoundTextView: HoundBorderStylable {}
extension HoundTextField: HoundBorderStylable {}
extension HoundView: HoundBorderStylable {}
extension HoundTableView: HoundBorderStylable {}
extension HoundStackView: HoundBorderStylable {}
