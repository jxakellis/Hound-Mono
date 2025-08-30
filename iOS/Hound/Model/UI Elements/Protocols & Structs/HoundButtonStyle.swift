//
//  HoundButtonStyle.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

struct HoundButtonStyle {
    private(set) var titleColor: UIColor?
    private(set) var tintColor: UIColor?
    private(set) var backgroundColor: UIColor?
    private(set) var backgroundCircleTintColor: UIColor?
    private(set) var borderStyle: HoundBorderStyle?
    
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
