//
//  HoundPawButton.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/4/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class HoundPawImageView: HoundImageView {
    // MARK: - Main

    override init(huggingPriority: Float = UILayoutPriority.defaultLow.rawValue, compressionResistancePriority: Float = UILayoutPriority.defaultLow.rawValue) {
        super.init(huggingPriority: huggingPriority, compressionResistancePriority: compressionResistancePriority)
        updatePawImage()
    }

    override init() {
        super.init()
        updatePawImage()
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        updatePawImage()
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    // MARK: - Override Functions

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            updatePawImage()
        }
    }

    // MARK: - Functions

    private func updatePawImage() {
        image = UITraitCollection.current.userInterfaceStyle == .dark
            ? UIImage(named: "blackPaw") ?? UIImage()
            : UIImage(named: "whitePaw") ?? UIImage()
    }
}
