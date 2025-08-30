//
//  HoundButtonStyle.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

struct HoundButtonStyle {
    var titleColor: UIColor?
    var backgroundColor: UIColor?
    var borderStyle: HoundBorderStyle?

    static let buttonDefault = HoundButtonStyle(
        titleColor: .systemBackground,
        backgroundColor: .systemBlue,
        borderStyle: .noBorderRounded
    )

    static let buttonDestructive = HoundButtonStyle(
        titleColor: .systemBackground,
        backgroundColor: .systemRed,
        borderStyle: .noBorderRounded
    )

    static let buttonCancel = HoundButtonStyle(
        titleColor: .label,
        backgroundColor: .systemBackground,
        borderStyle: .borderLabel
    )
}

extension HoundButton {
    func applyStyle(_ style: HoundButtonStyle) {
        if let border = style.borderStyle {
            applyStyle(border)
        }
        if let titleColor = style.titleColor {
            setTitleColor(titleColor, for: .normal)
        }
        if let backgroundColor = style.backgroundColor {
            self.backgroundColor = backgroundColor
        }
    }
}
