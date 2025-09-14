//
//  UIViewBadgeExtension.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/4/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import ObjectiveC
import UIKit

// Associated object keys used to store properties on UIView. Swift extensions
// cannot add stored properties, so we use the Objective-C runtime instead.
private var badgeLabelKey: UInt8 = 0
private var badgeValueKey: UInt8 = 1
private var badgeVisibleKey: UInt8 = 2
private var badgeColorKey: UInt8 = 3

private final class HoundBadgeLabel: UILabel {
    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
        layer.masksToBounds = true
        // keep it above sibling layers
        layer.zPosition = 1000
    }
}

/// Allows any UIView to display a small numeric badge in its top-right corner.
/// Set `badgeValue` to show a number or assign `nil` to hide the badge.
extension UIView {
    private var badgeLabel: HoundBadgeLabel? {
        // Stored via associated objects since extensions can't add properties.
        get { objc_getAssociatedObject(self, &badgeLabelKey) as? HoundBadgeLabel }
        set { objc_setAssociatedObject(self, &badgeLabelKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    private var storedBadgeValue: Int? {
        // Backing storage for the public badgeValue property.
        get { objc_getAssociatedObject(self, &badgeValueKey) as? Int }
        set { objc_setAssociatedObject(self, &badgeValueKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    private var storedBadgeVisible: Bool {
        get { (objc_getAssociatedObject(self, &badgeVisibleKey) as? Bool) ?? false }
        set { objc_setAssociatedObject(self, &badgeVisibleKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    private var storedBadgeColor: UIColor? {
        get { objc_getAssociatedObject(self, &badgeColorKey) as? UIColor }
        set { objc_setAssociatedObject(self, &badgeColorKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    /// Controls visibility of badge (text or empty)
    var badgeVisible: Bool {
        get { storedBadgeVisible }
        set {
            storedBadgeVisible = newValue
            updateBadgeAppearance()
        }
    }

    /// Value to display inside badge. Setting to nil means no text.
    var badgeValue: Int? {
        get { storedBadgeValue }
        set {
            storedBadgeValue = newValue
            updateBadgeAppearance()
        }
    }

    /// Background color for the badge label
    var badgeColor: UIColor {
        get { storedBadgeColor ?? UIColor.houndYellow }
        set {
            storedBadgeColor = newValue
            badgeLabel?.backgroundColor = newValue
        }
    }

    private func ensureBadgeOnTop() {
        guard let badge = badgeLabel else { return }
        bringSubviewToFront(badge)
        badge.layer.zPosition = 1000
    }

    private func updateBadgeAppearance() {
        // If badge should ever be shown, ensure label exists
        if badgeVisible {
            createBadgeLabelIfNeeded()
            badgeLabel?.isHidden = false
            ensureBadgeOnTop()
            badgeLabel?.backgroundColor = badgeColor
            if let value = badgeValue {
                badgeLabel?.text = String(value)
            }
            else {
                badgeLabel?.text = nil // Show badge, but no text
            }
        }
        else {
            badgeLabel?.isHidden = true
        }
    }

    private func createBadgeLabelIfNeeded() {
        guard badgeLabel == nil else { return }

        let label = HoundBadgeLabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.textAlignment = .center
        label.font = Constant.Visual.Font.badgeLabel
        label.minimumScaleFactor = 0.0
        label.adjustsFontSizeToFitWidth = true
        label.isUserInteractionEnabled = false

        label.backgroundColor = badgeColor
        label.textColor = UIColor.label

        addSubview(label)

        // Square with side equal to min(0.2 * width, 0.2 * height)
        let ratio: CGFloat = 0.35
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: topAnchor),
            label.trailingAnchor.constraint(equalTo: trailingAnchor),
            label.widthAnchor.constraint(equalTo: widthAnchor, multiplier: ratio).withPriority(.defaultHigh),
            label.heightAnchor.constraint(equalTo: heightAnchor, multiplier: ratio).withPriority(.defaultHigh),
            label.createSquareAspectRatio()
        ])

        badgeLabel = label
        ensureBadgeOnTop()
    }
}
