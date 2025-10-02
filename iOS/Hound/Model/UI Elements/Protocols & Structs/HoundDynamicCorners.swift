//
//  HoundDynamicCorners.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/6/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

enum HoundCornerRounding: Equatable {
    case noCorners
    case top
    case bottom
    case left
    case right
    case all
    case custom(mask: CACornerMask)

    fileprivate var resolvedMask: CACornerMask {
        switch self {
        case .noCorners:
            return []
        case .top:
            return .topSide
        case .bottom:
            return .bottomSide
        case .left:
            return .leftSide
        case .right:
            return .rightSide
        case .all:
            return .allCorners
        case let .custom(mask: mask):
            return mask
        }
    }

    fileprivate init(mask: CACornerMask) {
        switch mask {
        case []:
            self = .noCorners
        case CACornerMask.topSide:
            self = .top
        case CACornerMask.bottomSide:
            self = .bottom
        case CACornerMask.leftSide:
            self = .left
        case CACornerMask.rightSide:
            self = .right
        case CACornerMask.allCorners:
            self = .all
        default:
            self = .custom(mask: mask)
        }
    }

    func adding(_ additional: HoundCornerRounding) -> HoundCornerRounding {
        switch (self, additional) {
        case (.all, _), (_, .all):
            return .all
        case (.noCorners, _):
            return additional
        case (_, .noCorners):
            return self
        default:
            let combinedMask = resolvedMask.union(additional.resolvedMask)
            return HoundCornerRounding(mask: combinedMask)
        }
    }
}

private extension CACornerMask {
    static let topSide: CACornerMask = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
    static let bottomSide: CACornerMask = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
    static let leftSide: CACornerMask = [.layerMinXMinYCorner, .layerMinXMaxYCorner]
    static let rightSide: CACornerMask = [.layerMaxXMinYCorner, .layerMaxXMaxYCorner]
    static let allCorners: CACornerMask = [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
}

protocol HoundDynamicCorners: AnyObject {
    var roundedCorners: HoundCornerRounding? { get set }
    var staticCornerRadius: CGFloat? { get }
    var shouldMaskRoundedCorners: Bool { get }
}

extension HoundDynamicCorners where Self: UIView {
    var shouldMaskRoundedCorners: Bool { true }

    func updateCornerRounding() {
        guard let roundedCorners else { return }

        let mask = roundedCorners.resolvedMask
        layer.maskedCorners = mask

        guard mask.isEmpty == false else {
            layer.cornerRadius = CGFloat(Constant.Visual.Layer.noCornerRadius)
            layer.cornerCurve = .circular
            layer.masksToBounds = false
            return
        }

        let roundedCornerRadius = staticCornerRadius ?? (bounds.height / 2.0)
        let shouldMaskToBounds = shouldMaskRoundedCorners && roundedCornerRadius > .zero

        layer.cornerCurve = shouldMaskToBounds ? .continuous : .circular
        layer.masksToBounds = shouldMaskToBounds
        layer.cornerRadius = roundedCornerRadius
    }

    func addRoundedCorners(_ rounding: HoundCornerRounding) {
        roundedCorners = (roundedCorners ?? HoundCornerRounding.noCorners).adding(rounding)
    }
}
