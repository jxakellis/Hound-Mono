//
//  HoundTextField.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/30/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class HoundTextField: UITextField, HoundUIProtocol, HoundDynamicBorder, HoundDynamicCorners {
    // MARK: - HoundUIProtocol

    var properties: JSONRequestBody = [:]

    // MARK: - Properties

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

    var borderWidth: Double {
        get {
            Double(layer.borderWidth)
        }
        set {
            layer.borderWidth = CGFloat(newValue)
        }
    }

    var borderColor: UIColor? {
        didSet {
            layer.borderColor = borderColor?.cgColor
        }
    }

    override var bounds: CGRect {
        didSet {
            updateCornerRounding()
        }
    }

    override var isEnabled: Bool {
        didSet {
            alpha = isEnabled ? 1 : 0.5
        }
    }

    /// Insets for all text/placeholder content.
    var textInsets: UIEdgeInsets = .zero {
        didSet { setNeedsDisplay(); invalidateIntrinsicContentSize() }
    }

    /// If true, standard insets are applied to text/placeholder; otherwise, no inset.
    var shouldInsetText: Bool = false {
        didSet {
            textInsets = shouldInsetText
                ? UIEdgeInsets(
                    top: Constant.Constraint.Spacing.contentTightIntraVert,
                    left: Constant.Constraint.Spacing.contentIntraHori,
                    bottom: Constant.Constraint.Spacing.contentTightIntraVert,
                    right: Constant.Constraint.Spacing.contentIntraHori
                )
                : .zero
        }
    }

    override var keyboardType: UIKeyboardType {
        didSet { updateKeyboardToolbar() }
    }

    // MARK: - Main

    init(
        huggingPriority: Float = UILayoutPriority.defaultLow.rawValue,
        compressionResistancePriority: Float = UILayoutPriority.defaultLow.rawValue
    ) {
        super.init(frame: .zero)
        setContentHuggingPriority(UILayoutPriority(huggingPriority), for: .horizontal)
        setContentHuggingPriority(UILayoutPriority(huggingPriority), for: .vertical)
        setContentCompressionResistancePriority(UILayoutPriority(compressionResistancePriority), for: .horizontal)
        setContentCompressionResistancePriority(UILayoutPriority(compressionResistancePriority), for: .vertical)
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
    }

    // MARK: - Override Functions

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateDynamicBorderColor(using: previousTraitCollection)
    }

    override func textRect(forBounds bounds: CGRect) -> CGRect {
        return bounds.inset(by: textInsets)
    }

    override func editingRect(forBounds bounds: CGRect) -> CGRect {
        return bounds.inset(by: textInsets)
    }

    override func placeholderRect(forBounds bounds: CGRect) -> CGRect {
        return bounds.inset(by: textInsets)
    }

    // MARK: - Functions

    private func applyDefaultSetup() {
        contentMode = .scaleToFill
        contentHorizontalAlignment = .left
        contentVerticalAlignment = .center
        translatesAutoresizingMaskIntoConstraints = false
        textAlignment = .natural
        clearsOnBeginEditing = false
        clearButtonMode = .whileEditing
        returnKeyType = .done
        enablesReturnKeyAutomatically = true
        font = Constant.Visual.Font.primaryRegularLabel

        addTarget(self, action: #selector(resignFirstResponder), for: .editingDidEndOnExit)

        HoundSizeDebugView.install(on: self)
        updateCornerRounding()
        updateKeyboardToolbar()
    }

    private func updateKeyboardToolbar() {
        if [.numberPad, .decimalPad, .phonePad].contains(keyboardType) {
            let toolbar = UIToolbar()
            toolbar.sizeToFit()
            let flex = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
            let done = UIBarButtonItem(title: "Done", style: .done, target: self, action: #selector(resignFirstResponder))
            toolbar.items = [flex, done]
            inputAccessoryView = toolbar
        }
        else {
            inputAccessoryView = nil
        }
    }
}
