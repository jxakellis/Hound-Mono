//
//  HoundSyncNeededIconView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/27/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class HoundSyncStatusIndicatorImageView: HoundImageView {
    // MARK: - Constant

    static let defaultSize: CGFloat = 21.5

    // MARK: - Main

    override init(huggingPriority: Float = UILayoutPriority.defaultLow.rawValue, compressionResistancePriority: Float = UILayoutPriority.defaultLow.rawValue) {
        super.init(huggingPriority: huggingPriority, compressionResistancePriority: compressionResistancePriority)
        applyDefaultSetup()
    }

    override init(image: UIImage?) {
        super.init(image: image)
        applyDefaultSetup()
    }

    override init(image: UIImage?, highlightedImage: UIImage?) {
        super.init(image: image, highlightedImage: highlightedImage)
        applyDefaultSetup()
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        applyDefaultSetup()
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    // MARK: - Override Properties

    override var intrinsicContentSize: CGSize {
        return CGSize(width: HoundSyncStatusIndicatorImageView.defaultSize, height: HoundSyncStatusIndicatorImageView.defaultSize)
    }

    // MARK: - Functions

    private func applyDefaultSetup() {
        isHidden = true
        alpha = 0.0
        isUserInteractionEnabled = false
        tintColor = UIColor.systemOrange

        if let primarySymbol = UIImage(systemName: "icloud.and.arrow.up") {
            image = primarySymbol
        }
        else if let fallbackSymbol = UIImage(systemName: "icloud") {
            image = fallbackSymbol
        }
    }

    func setIndicatorVisible(_ isVisible: Bool) {
        isHidden = !isVisible
        alpha = isVisible ? 1.0 : 0.0
    }
}
