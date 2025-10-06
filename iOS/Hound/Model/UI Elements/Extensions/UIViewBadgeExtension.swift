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

final class HoundBadgeLabel: UILabel {
    var ratio: CGFloat = LocalConstant.regularRatio
    private var sizeConstraint: Constraint?

    enum LocalConstant {
        static let largeRatio: CGFloat = 0.50
        static let regularRatio: CGFloat = 0.35
        static let smallRatio: CGFloat = 0.25
        fileprivate static let layerZPosition: CGFloat = 1_000
    }

    private func setup() {
        layer.masksToBounds = true
        // keep it above sibling layers
        layer.zPosition = LocalConstant.layerZPosition
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        setup()

        // Follow the smaller dimension of the host view without constraining it.
        if let host = superview {
            let minSide = min(host.bounds.width, host.bounds.height) * ratio
            sizeConstraint?.update(offset: minSide)   // drive the badge's square size
            layer.cornerRadius = minSide / 2.0        // perfect circle
        }
    }

    // Allow creator to inject the concrete height constraint we will update each layout pass
    func setSizeConstraint(_ c: Constraint) { self.sizeConstraint = c }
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
            ?? HoundBadgeLabel.LocalConstant.regularRatio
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
        badge.layer.zPosition = HoundBadgeLabel.LocalConstant.layerZPosition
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
        label.textColor = UIColor.black
        label.ratio = badgeRatio   // NEW: pass ratio down to the label

        addSubview(label)

        // NEW CONSTRAINTS:
        // - Keep original positioning (top-right) as before.
        // - Do not tie size directly to superview with equalities.
        // - Keep a perfect circle (width == height).
        // - Add one concrete size constraint (height == 0) that we'll update each layout pass.
        label.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(-Constant.Constraint.Spacing.contentTightIntraVert)
            make.trailing.equalToSuperview().offset(Constant.Constraint.Spacing.contentTightIntraVert)

            // perfect circle
            make.width.equalTo(label.snp.height)

            // never force the host to change shape; only cap the badge size
            make.height.lessThanOrEqualTo(self.snp.width).multipliedBy(badgeRatio)
            make.height.lessThanOrEqualTo(self.snp.height).multipliedBy(badgeRatio)

            // single updatable size constraint; actual value set in label.layoutSubviews()
            let c = make.height.equalTo(0).constraint
            label.setSizeConstraint(c)
        }

        badgeLabel = label
        ensureBadgeOnTop()
    }
}
