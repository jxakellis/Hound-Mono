//
//  HoundButtonStyle.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

struct HoundButtonStyle {
    let titleColor: UIColor?
    let tintColor: UIColor?
    let backgroundColor: UIColor?
    let backgroundCircleTintColor: UIColor?
    let borderStyle: HoundBorderStyle?
    
    static let buttonDefault = HoundButtonStyle(
        titleColor: .systemBackground,
        tintColor: nil,
        backgroundColor: .systemBlue,
        backgroundCircleTintColor: nil,
        borderStyle: .noBorderRounded
    )
    
    static let buttonDestructive = HoundButtonStyle(
        titleColor: .systemBackground,
        tintColor: nil,
        backgroundColor: .systemRed,
        backgroundCircleTintColor: nil,
        borderStyle: .noBorderRounded
    )
    
    static let buttonCancel = HoundButtonStyle(
        titleColor: .label,
        tintColor: nil,
        backgroundColor: .systemBackground,
        backgroundCircleTintColor: nil,
        borderStyle: .borderLabel
    )
    
    static func icon(
        tintColor: UIColor,
        backgroundCircleTintColor: UIColor? = UIColor.secondarySystemBackground,
        titleColor: UIColor = .systemBackground
    ) -> HoundButtonStyle {
        HoundButtonStyle(
            titleColor: titleColor,
            tintColor: tintColor,
            backgroundColor: nil,
            backgroundCircleTintColor: backgroundCircleTintColor,
            borderStyle: nil
        )
    }
}

extension HoundButton {
    func applyStyle(_ style: HoundButtonStyle) {
        if let border = style.borderStyle {
            applyStyle(border)
        }
        if let tintColor = style.tintColor {
            self.tintColor = tintColor
        }
        if let titleColor = style.titleColor {
            setTitleColor(titleColor, for: .normal)
        }
        if let backgroundColor = style.backgroundColor {
            self.backgroundColor = backgroundColor
        }
        if let backgroundCircleTintColor = style.backgroundCircleTintColor {
            self.backgroundCircleTintColor = backgroundCircleTintColor
        }
    }
}
