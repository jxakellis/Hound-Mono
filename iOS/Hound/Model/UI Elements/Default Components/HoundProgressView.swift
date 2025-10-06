//
//  HoundProgressView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/13/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class HoundProgressView: UIProgressView, HoundUIProtocol, HoundDynamicCorners {
    // MARK: - HoundUIProtocol

    var properties: JSONRequestBody = [:]

    // MARK: - HoundDynamicCorners

    var shouldMaskRoundedCorners: Bool { true }
    var staticCornerRadius: CGFloat? = Constant.Visual.Layer.defaultCornerRadius {
        didSet {
            guard oldValue != staticCornerRadius else { return }
            updateCornerRounding()
        }
    }
    var roundedCorners: HoundCornerRounding? {
        didSet {
            guard oldValue != roundedCorners else { return }
            updateCornerRounding()
        }
    }

    // MARK: - Override Properties

    override var bounds: CGRect {
        didSet {
            updateCornerRounding()
        }
    }

    // MARK: - Main

    init(huggingPriority: Float = UILayoutPriority.defaultLow.rawValue, compressionResistancePriority: Float = UILayoutPriority.defaultLow.rawValue) {
        super.init(frame: .zero)
        setContentHuggingPriority(UILayoutPriority(huggingPriority), for: .horizontal)
        setContentHuggingPriority(UILayoutPriority(huggingPriority), for: .vertical)
        setContentCompressionResistancePriority(UILayoutPriority(compressionResistancePriority), for: .horizontal)
        setContentCompressionResistancePriority(UILayoutPriority(compressionResistancePriority), for: .vertical)
        applyDefaultSetup()
    }

    init() {
        super.init(frame: .zero)
        let priority = UILayoutPriority.defaultLow.rawValue
        setContentHuggingPriority(UILayoutPriority(priority), for: .horizontal)
        setContentHuggingPriority(UILayoutPriority(priority), for: .vertical)
        setContentCompressionResistancePriority(UILayoutPriority(priority), for: .horizontal)
        setContentCompressionResistancePriority(UILayoutPriority(priority), for: .vertical)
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

    override func didMoveToSuperview() {
        super.didMoveToSuperview()
        updateCornerRounding()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateCornerRounding()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        checkForOversizedFrame()
        updateCornerRounding()
    }

    // MARK: - Override Functions

    private func applyDefaultSetup() {
        contentMode = .scaleToFill
        translatesAutoresizingMaskIntoConstraints = false

        HoundSizeDebugView.install(on: self)

        updateCornerRounding()
    }
}
