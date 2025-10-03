//
//  UIColorExtension.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/8/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

extension UIColor {
    static let houndYellow: UIColor = UIColor { traitCollection in
        //            if traitCollection.userInterfaceStyle == .dark {
        //                // Softer, richer yellow for dark backgrounds
        //                return UIColor(red: 235.0 / 255, green: 205.0 / 255, blue: 15.0 / 255, alpha: 1.0)
        //            }
        //            else {
        //                // Gentle, pastel yellow for light backgrounds
        //                return UIColor(red: 250.0 / 255, green: 220.0 / 255, blue: 30.0 / 255, alpha: 1.0)
        //            }
        if traitCollection.userInterfaceStyle == .dark {
            // Deeper yellow for dark mode
            return UIColor(red: 255.0 / 255.0, green: 193.0 / 255.0, blue: 7.0 / 255.0, alpha: 1.0)
        }
        else {
            // Brighter yellow for light mode
            return UIColor(red: 255.0 / 255.0, green: 215.0 / 255.0, blue: 0.0 / 255.0, alpha: 1.0)
        }
    }

    /// Creates a color from a hex string (supports #RRGGBB and #RRGGBBAA formats).
    static func houndColor(fromHexString hexString: String) -> UIColor? {
        var sanitized = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        if sanitized.hasPrefix(String(HexConstant.prefix)) {
            sanitized.removeFirst()
        }

        let length = sanitized.count
        guard length == HexConstant.rgbLength || length == HexConstant.rgbaLength else {
            return nil
        }

        var hexValue: UInt64 = 0
        guard Scanner(string: sanitized).scanHexInt64(&hexValue) else {
            return nil
        }

        let divisor = HexConstant.componentDivisor
        let red: CGFloat
        let green: CGFloat
        let blue: CGFloat
        let alpha: CGFloat

        if length == HexConstant.rgbLength {
            red = CGFloat((hexValue & HexConstant.rgbRedMask) >> HexConstant.rgbRedShift) / divisor
            green = CGFloat((hexValue & HexConstant.rgbGreenMask) >> HexConstant.rgbGreenShift) / divisor
            blue = CGFloat(hexValue & HexConstant.rgbBlueMask) / divisor
            alpha = HexConstant.defaultAlpha
        }
        else {
            red = CGFloat((hexValue & HexConstant.rgbaRedMask) >> HexConstant.rgbaRedShift) / divisor
            green = CGFloat((hexValue & HexConstant.rgbaGreenMask) >> HexConstant.rgbaGreenShift) / divisor
            blue = CGFloat((hexValue & HexConstant.rgbaBlueMask) >> HexConstant.rgbaBlueShift) / divisor
            alpha = CGFloat(hexValue & HexConstant.rgbaAlphaMask) / divisor
        }

        return UIColor(red: red, green: green, blue: blue, alpha: alpha)
    }

    /// Returns a dynamic color that resolves to the provided hex values based on interface style.
    static func houndDynamicColor(lightHex: String, darkHex: String, fallback: UIColor) -> UIColor {
        return UIColor { traitCollection in
            let targetHex: String
            switch traitCollection.userInterfaceStyle {
            case .dark:
                targetHex = darkHex
            default:
                targetHex = lightHex
            }

            return UIColor.houndColor(fromHexString: targetHex) ?? fallback
        }
    }

    private enum HexConstant {
        static let prefix: Character = "#"
        static let rgbLength: Int = 6
        static let rgbaLength: Int = 8
        static let componentDivisor: CGFloat = 255.0
        static let defaultAlpha: CGFloat = 1.0

        static let rgbRedMask: UInt64 = 0xFF0000
        static let rgbGreenMask: UInt64 = 0x00FF00
        static let rgbBlueMask: UInt64 = 0x0000FF
        static let rgbRedShift: UInt64 = 16
        static let rgbGreenShift: UInt64 = 8

        static let rgbaRedMask: UInt64 = 0xFF000000
        static let rgbaGreenMask: UInt64 = 0x00FF0000
        static let rgbaBlueMask: UInt64 = 0x0000FF00
        static let rgbaAlphaMask: UInt64 = 0x000000FF
        static let rgbaRedShift: UInt64 = 24
        static let rgbaGreenShift: UInt64 = 16
        static let rgbaBlueShift: UInt64 = 8
    }
}
