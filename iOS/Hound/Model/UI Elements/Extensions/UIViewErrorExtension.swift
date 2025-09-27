//
//  UIViewErrorExtension.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/17/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

private var houndErrorLabelKey: UInt8 = 0
private var errorMessageChangesBorderKey: UInt8 = 6

// both
private var originalBorderWidthKey: UInt8 = 1
private var originalBorderColorKey: UInt8 = 2

// hound stylable
private var originalShouldRoundCornersKey: UInt8 = 3

// non hound stylable
private var originalCornerRadiusKey: UInt8 = 4
private var originalCornerCurveKey: UInt8 = 5

private final class HoundCornerRoundingBox {
    let rounding: HoundCornerRounding

    init(rounding: HoundCornerRounding) {
        self.rounding = rounding
    }
}

extension UIView {
    /// Optional message describing an input error. Setting a non-nil value
    /// outlines the view in red and displays the message below it. Setting to
    /// `nil` removes the error UI.
    var errorMessage: String? {
        get {
            (objc_getAssociatedObject(self, &houndErrorLabelKey) as? HoundLabel)?.text
        }
        set {
            guard let message = newValue, message.isEmpty == false else {
                removeErrorMessage()
                return
            }
            showErrorMessage(message)
        }
    }

    var errorMessageChangesBorder: Bool {
        get {
            (objc_getAssociatedObject(self, &errorMessageChangesBorderKey) as? Bool) ?? true
        }
        set {
            objc_setAssociatedObject(self, &errorMessageChangesBorderKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
    }

    private func showErrorMessage(_ message: String) {
        var label = objc_getAssociatedObject(self, &houndErrorLabelKey) as? HoundLabel
        if label == nil {
            let newLabel = HoundLabel()
            newLabel.font = Constant.Visual.Font.tertiaryRegularLabel
            newLabel.textColor = UIColor.systemRed
            newLabel.numberOfLines = 0
            newLabel.lineBreakMode = .byWordWrapping
            newLabel.adjustsFontSizeToFitWidth = false
            newLabel.translatesAutoresizingMaskIntoConstraints = false
            objc_setAssociatedObject(self, &houndErrorLabelKey, newLabel, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            label = newLabel

            if let superview {
                superview.addSubview(newLabel)
                NSLayoutConstraint.activate([
                    newLabel.topAnchor.constraint(equalTo: bottomAnchor),
                    newLabel.leadingAnchor.constraint(equalTo: leadingAnchor),
                    newLabel.trailingAnchor.constraint(equalTo: trailingAnchor)
                ])
            }
        }

        label?.text = message
        label?.isHidden = false

        if objc_getAssociatedObject(self, &originalBorderWidthKey) == nil {
            objc_setAssociatedObject(self, &originalBorderWidthKey, layer.borderWidth, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }

        if let styleable = self as? HoundBorderStylable {
            if objc_getAssociatedObject(self, &originalBorderColorKey) == nil {
                objc_setAssociatedObject(self, &originalBorderColorKey, styleable.borderColor, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            }
            if objc_getAssociatedObject(self, &originalShouldRoundCornersKey) == nil {
                let box = HoundCornerRoundingBox(rounding: styleable.shouldRoundCorners)
                objc_setAssociatedObject(self, &originalShouldRoundCornersKey, box, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            }
        }
        else {
            if objc_getAssociatedObject(self, &originalBorderColorKey) == nil, let layerBorderColor = layer.borderColor {
                // cannot encode CGColor
                objc_setAssociatedObject(self, &originalBorderColorKey, UIColor(cgColor: layerBorderColor), .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            }
            if objc_getAssociatedObject(self, &originalCornerRadiusKey) == nil {
                objc_setAssociatedObject(self, &originalCornerRadiusKey, layer.cornerRadius, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            }
            if objc_getAssociatedObject(self, &originalCornerCurveKey) == nil {
                objc_setAssociatedObject(self, &originalCornerCurveKey, layer.cornerCurve, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            }
        }

        guard errorMessageChangesBorder else {
            return
        }

        if let styleable = self as? (UIView & HoundBorderStylable) {
            styleable.applyStyle(.borderRed)
        }
        else {
            layer.borderColor = HoundBorderStyle.borderRed.borderColor.cgColor
            layer.borderWidth = HoundBorderStyle.borderRed.borderWidth
            layer.cornerRadius = Constant.Visual.Layer.defaultCornerRadius
            layer.cornerCurve = .continuous
        }
    }

    private func removeErrorMessage() {
        if let label = objc_getAssociatedObject(self, &houndErrorLabelKey) as? HoundLabel {
            label.removeFromSuperview()
            objc_setAssociatedObject(self, &houndErrorLabelKey, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }

        guard errorMessageChangesBorder else {
            return
        }

        // Restore original border
        if let styleable = self as? HoundBorderStylable {
            if let widthNumber = objc_getAssociatedObject(self, &originalBorderWidthKey) as? NSNumber {
                styleable.borderWidth = widthNumber.doubleValue
            }

            if let storedColor = objc_getAssociatedObject(self, &originalBorderColorKey) as? UIColor {
                styleable.borderColor = storedColor
            }

            if let storedCorners = objc_getAssociatedObject(self, &originalShouldRoundCornersKey) as? HoundCornerRoundingBox {
                styleable.shouldRoundCorners = storedCorners.rounding
            }
        }
        else {
            if let storedColor = objc_getAssociatedObject(self, &originalBorderColorKey) as? UIColor {
                layer.borderColor = storedColor.cgColor
            }

            if let widthNumber = objc_getAssociatedObject(self, &originalBorderWidthKey) as? NSNumber {
                layer.borderWidth = CGFloat(widthNumber.doubleValue)
            }

            if let radiusNumber = objc_getAssociatedObject(self, &originalCornerRadiusKey) as? NSNumber {
                layer.cornerRadius = CGFloat(radiusNumber.doubleValue)
            }

            if let storedCurve = objc_getAssociatedObject(self, &originalCornerCurveKey) as? CALayerCornerCurve {
                layer.cornerCurve = storedCurve
            }
        }

        // Remove stored original border values
        objc_setAssociatedObject(self, &originalBorderColorKey, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        objc_setAssociatedObject(self, &originalBorderWidthKey, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        objc_setAssociatedObject(self, &originalShouldRoundCornersKey, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        objc_setAssociatedObject(self, &originalCornerRadiusKey, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        objc_setAssociatedObject(self, &originalCornerCurveKey, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
}
