//
//  HoundDynamicCorners.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/6/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol HoundDynamicCorners: AnyObject {
    var shouldRoundCorners: Bool { get }
    var staticCornerRadius: CGFloat? { get }
}

extension HoundDynamicCorners where Self: UIView {
    func updateCornerRounding() {
        let roundedCornerRadius: CGFloat

        if shouldRoundCorners {
            roundedCornerRadius = staticCornerRadius ?? (bounds.height / 2.0)
        }
        else {
            let defaultCornerRadius = CGFloat(Constant.Visual.Layer.noCornerRadius)
            roundedCornerRadius = staticCornerRadius ?? defaultCornerRadius
        }

        let shouldMaskToBounds = roundedCornerRadius > .zero

        layer.cornerRadius = roundedCornerRadius
        layer.cornerCurve = shouldMaskToBounds ? .continuous : .circular
        layer.masksToBounds = shouldMaskToBounds
    }
}
