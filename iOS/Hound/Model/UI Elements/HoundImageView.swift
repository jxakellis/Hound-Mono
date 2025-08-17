//
//  HoundImageView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/28/23.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

class HoundImageView: UIImageView, HoundUIProtocol, HoundDynamicCorners {
    // MARK: - HoundUIProtocol

    var properties: JSONRequestBody = [:]

    // MARK: - Properties

    var staticCornerRadius: CGFloat? = Constant.Visual.Layer.defaultCornerRadius
    /// If true, self.layer.cornerRadius = self.bounds.height / 2 is applied upon bounds change. Otherwise, self.layer.cornerRadius = 0 is applied upon bounds change.
    var shouldRoundCorners: Bool = false {
        didSet {
            updateCornerRounding()
        }
    }

    // MARK: - Override Properties

    /// Resize corner radius when the bounds change
    override var bounds: CGRect {
        didSet {
            updateCornerRounding()
            updateScaleImagePointSize()
            checkForOversizedFrame()
        }
    }

    override var image: UIImage? {
        didSet {
            updateScaleImagePointSize()
        }
    }

    var shouldAutoAdjustAlpha = false {
        didSet {
            guard let preAdjustmentAlpha = preAdjustmentAlpha else {
                return
            }

            // adjust super.alpha to avoid triggering our self.alpha override
            super.alpha = preAdjustmentAlpha
            self.preAdjustmentAlpha = nil
        }
    }

    private var preAdjustmentAlpha: CGFloat?
    override var isUserInteractionEnabled: Bool {
        didSet {
            if shouldAutoAdjustAlpha {
                if preAdjustmentAlpha == nil {
                    preAdjustmentAlpha = alpha
                }
                // adjust super.alpha to avoid triggering our self.alpha override
                super.alpha = isUserInteractionEnabled ? 1 : 0.5
            }
        }
    }

    override var alpha: CGFloat {
        didSet {
            preAdjustmentAlpha = alpha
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

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("NIB/Storyboard is not supported")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        checkForOversizedFrame()
    }

    // MARK: - Functions

    private func applyDefaultSetup() {
        contentMode = .scaleAspectFit
        translatesAutoresizingMaskIntoConstraints = false

        HoundSizeDebugView.install(on: self)

        updateCornerRounding()
        updateScaleImagePointSize()
    }

    /// If there is a current, symbol image, scales its point size to the smallest dimension of bounds
    private func updateScaleImagePointSize() {
        guard let image = image, image.isSymbolImage == true else { return }

        let smallestDimension = bounds.height <= bounds.width ? bounds.height : bounds.width

        super.image = image.applyingSymbolConfiguration(UIImage.SymbolConfiguration(pointSize: smallestDimension))
    }
}
