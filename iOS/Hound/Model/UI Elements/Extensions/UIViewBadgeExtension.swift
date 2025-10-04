//
//  UIViewBadgeExtension.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/4/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import ObjectiveC
import SnapKit
import UIKit

// Associated object keys used to store properties on UIView. Swift extensions
// cannot add stored properties, so we use the Objective-C runtime instead.
private var badgeLabelKey: UInt8 = 0
private var badgeValueKey: UInt8 = 1
private var badgeVisibleKey: UInt8 = 2
private var badgeColorKey: UInt8 = 3
private var badgeRatioKey: UInt8 = 4
private var badgeTextKey: UInt8 = 5

private enum BadgeConstant {
    static let layerZPosition: CGFloat = 1_000
}

private final class HoundBadgeLabel: HoundLabel {
    override init() {
        super.init()
        configureBadgeStyling()
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureBadgeStyling()
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    private func configureBadgeStyling() {
        staticCornerRadius = nil
        roundedCorners = .all
        layer.zPosition = BadgeConstant.layerZPosition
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

    private var storedBadgeText: String? {
        get { objc_getAssociatedObject(self, &badgeTextKey) as? String }
        set { objc_setAssociatedObject(self, &badgeTextKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    private var storedBadgeVisible: Bool {
        get { (objc_getAssociatedObject(self, &badgeVisibleKey) as? Bool) ?? false }
        set { objc_setAssociatedObject(self, &badgeVisibleKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    private var storedBadgeColor: UIColor? {
        get { objc_getAssociatedObject(self, &badgeColorKey) as? UIColor }
        set { objc_setAssociatedObject(self, &badgeColorKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    private var storedBadgeRatio: CGFloat {
        get {
            (objc_getAssociatedObject(self, &badgeRatioKey) as? CGFloat)
                ?? Constant.Constraint.Badge.defaultRatio
        }
        set {
            objc_setAssociatedObject(self, &badgeRatioKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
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

    /// Custom text to display instead of the numeric badge value.
    var badgeText: String? {
        get { storedBadgeText }
        set {
            storedBadgeText = newValue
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

    /// Ratio used for badge width and height relative to its superview
    var badgeRatio: CGFloat {
        get { storedBadgeRatio }
        set {
            storedBadgeRatio = newValue
            badgeLabel?.removeFromSuperview()
            badgeLabel = nil
            updateBadgeAppearance()
        }
    }

    private func ensureBadgeOnTop() {
        guard let badge = badgeLabel else { return }
        bringSubviewToFront(badge)
        badge.layer.zPosition = BadgeConstant.layerZPosition
    }

    private func updateBadgeAppearance() {
        // If badge should ever be shown, ensure label exists
        if badgeVisible {
            createBadgeLabelIfNeeded()
            guard let badgeLabel else {
                return
            }

            badgeLabel.isHidden = false
            ensureBadgeOnTop()
            badgeLabel.backgroundColor = badgeColor

            if let text = badgeText {
                badgeLabel.text = text
            }
            else if let value = badgeValue {
                badgeLabel.text = String(value)
            }
            else {
                badgeLabel.text = nil // Show badge, but no text
            }

            refreshBadgeCornerRounding(for: badgeLabel)
        }
        else {
            badgeLabel?.isHidden = true
        }
    }

    private func createBadgeLabelIfNeeded() {
        guard badgeLabel == nil else { return }

        let label = HoundBadgeLabel()
        label.textAlignment = .center
        label.font = Constant.Visual.Font.badgeLabel
        label.minimumScaleFactor = 0.0
        label.adjustsFontSizeToFitWidth = true
        label.isUserInteractionEnabled = false

        label.backgroundColor = badgeColor
        label.textColor = UIColor.black

        addSubview(label)

        // Size badge relative to the host view's width so it never drives the host view's height.
        // Using a lower-priority equality keeps the desired ratio when possible without
        // compromising the host view's layout if the badge needs extra room for its contents.
        let ratio = badgeRatio
        label.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(-Constant.Constraint.Spacing.contentTightIntraVert)
            make.trailing.equalToSuperview().offset(Constant.Constraint.Spacing.contentTightIntraVert)
            make.height.equalTo(self.snp.width).multipliedBy(ratio).priority(.medium)
            make.width.equalTo(label.snp.height)
            make.width.lessThanOrEqualTo(self.snp.width).multipliedBy(ratio).priority(.high)
        }

        badgeLabel = label
        ensureBadgeOnTop()
    }

    private func refreshBadgeCornerRounding(for badge: HoundBadgeLabel) {
        let updateCornerRoundingIfPossible = { [weak self, weak badge] in
            guard let self, let badge else { return }

            self.layoutIfNeeded()
            badge.superview?.layoutIfNeeded()
            badge.layoutIfNeeded()

            guard badge.bounds.height > .zero else { return }

            badge.updateCornerRounding()
        }

        if badge.bounds.height > .zero {
            updateCornerRoundingIfPossible()
        }
        else {
            setNeedsLayout()
            badge.setNeedsLayout()
            badge.superview?.setNeedsLayout()

            DispatchQueue.main.async(execute: updateCornerRoundingIfPossible)
        }
    }
}
