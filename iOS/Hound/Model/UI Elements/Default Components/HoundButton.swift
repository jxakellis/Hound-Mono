//
//  HoundButton.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/19/23.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

class HoundButton: UIButton, HoundUIProtocol, HoundDynamicBorder, HoundDynamicCorners {
    // MARK: - HoundUIProtocol

    var properties: JSONRequestBody = [:]

    // MARK: - Properties

    var allowsRoundedCornerOverflow: Bool = false {
        didSet {
            guard oldValue != allowsRoundedCornerOverflow else { return }
            updateCornerRounding()
        }
    }
    var shouldMaskRoundedCorners: Bool { allowsRoundedCornerOverflow == false }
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

    /// If true, upon .touchUpInside the button will dismiss the closest parent UIViewController.
    var shouldDismissParentViewController: Bool = false {
        didSet {
            if shouldDismissParentViewController {
                addTarget(self, action: #selector(dismissParentViewController), for: .touchUpInside)
            }
            else {
                removeTarget(self, action: #selector(dismissParentViewController), for: .touchUpInside)
            }
        }
    }

    @objc private func dismissParentViewController() {
        closestParentViewController?.dismiss(animated: true)
    }

    var borderWidth: Double {
        get { Double(layer.borderWidth) }
        set { layer.borderWidth = CGFloat(newValue) }
    }

    var borderColor: UIColor? {
        didSet {
            layer.borderColor = borderColor?.cgColor
        }
    }

    var backgroundCircleTintColor: UIColor? {
        didSet {
            updateBackgroundCircle()
        }
    }

    var textInsets: UIEdgeInsets = .zero {
        didSet { updateTextInsets() }
    }

    var customTextInsets: UIEdgeInsets = .init(
        top: Constant.Constraint.Spacing.contentTightIntraVert,
        left: Constant.Constraint.Spacing.contentIntraHori,
        bottom: Constant.Constraint.Spacing.contentTightIntraVert,
        right: Constant.Constraint.Spacing.contentIntraHori
    ) {
        didSet { textInsets = shouldInsetText ? customTextInsets : .zero }
    }

    var shouldInsetText: Bool = false {
        didSet { textInsets = shouldInsetText ? customTextInsets : .zero }
    }

    private var legacyContentInsets: UIEdgeInsets = .zero

    private func updateTextInsets() {
        let finalInsets = textInsets

        if var cfg = configuration {
            cfg.contentInsets = NSDirectionalEdgeInsets(
                top: finalInsets.top,
                leading: finalInsets.left,
                bottom: finalInsets.bottom,
                trailing: finalInsets.right
            )
            configuration = cfg
        }

        legacyContentInsets = finalInsets

        setNeedsLayout()
        invalidateIntrinsicContentSize()
    }

    /// Using UIImageView to avoid button recursion/layout issues.
    private var backgroundCircleView: UIImageView?

    private var shouldApplyFloatingActionShadow: Bool = false

    /// The activity indicator used when the button is in a loading state.
    private var loadingIndicator: UIActivityIndicatorView?
    private var beforeLoadingTintColor: UIColor?
    private var beforeLoadingBackgroundCircleTintColor: UIColor?
    private var beforeLoadingBackgroundColor: UIColor?
    private var beforeLoadingBorderColor: UIColor?
    /// Stores the preloading state of `isUserInteractionEnabled` so that it can be restored when loading ends.
    private var beforeLoadingUserInteractionEnabled: Bool?
    /// If `true` the button hides its title/image and shows a spinning indicator instead.
    var isLoading: Bool = false {
        didSet { updateLoadingState() }
    }

    // MARK: - Override Properties

    /// Resize corner radius when the bounds change
    override var bounds: CGRect {
        didSet {
            updateCornerRounding()
            // Ask UIKit to re-run your configurationUpdateHandler so we can re-apply symbol size.
            if configuration != nil {
                setNeedsUpdateConfiguration()
            }
            else {
                updateScaleImagePointSize()
            }
            updateBackgroundCircle()
            updateFloatingActionShadow()
        }
    }

    override var isEnabled: Bool {
        didSet {
            alpha = isEnabled ? 1 : 0.5
        }
    }

    override var isHidden: Bool {
        didSet {
            backgroundCircleView?.isHidden = isHidden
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

    override func layoutSubviews() {
        super.layoutSubviews()
        checkForOversizedFrame()
        updateFloatingActionShadow()
    }

//    override func contentRect(forBounds bounds: CGRect) -> CGRect {
//        let insets = resolvedLegacyContentInsets
//        guard insets != .zero else { return super.contentRect(forBounds: bounds) }
//
//        let insetBounds = bounds.inset(by: insets)
//        return super.contentRect(forBounds: insetBounds)
//    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return size.applyingLegacyInsets(resolvedLegacyContentInsets)
    }

    override func sizeThatFits(_ size: CGSize) -> CGSize {
        let insets = resolvedLegacyContentInsets
        guard insets != .zero else { return super.sizeThatFits(size) }

        let horizontalInsets = insets.left + insets.right
        let verticalInsets = insets.top + insets.bottom
        let adjustedSize = CGSize(
            width: max(0, size.width - horizontalInsets),
            height: max(0, size.height - verticalInsets)
        )

        let fitting = super.sizeThatFits(adjustedSize)
        return fitting.applyingLegacyInsets(insets)
    }

    private var resolvedLegacyContentInsets: UIEdgeInsets {
        guard configuration == nil else { return .zero }
        return legacyContentInsets
    }

    // MARK: - Override Functions

    override func didMoveToSuperview() {
        super.didMoveToSuperview()
        updateCornerRounding()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateCornerRounding()
    }

    override func setImage(_ image: UIImage?, for state: UIControl.State) {
        super.setImage(image, for: state)
        updateScaleImagePointSize()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateDynamicBorderColor(using: previousTraitCollection)
    }

    // MARK: - Functions

    private func applyDefaultSetup() {
        contentHorizontalAlignment = .center
        contentVerticalAlignment = .center
        contentMode = .scaleToFill
        translatesAutoresizingMaskIntoConstraints = false

        HoundSizeDebugView.install(on: self)

        updateCornerRounding()
        updateScaleImagePointSize()
        updateTextInsets()
    }

    /// Scales SF Symbols via UIButton.Configuration when present; otherwise falls back to per-state config.
    private func updateScaleImagePointSize() {
        let w = bounds.width, h = bounds.height
        guard w > 0, h > 0 else { return }
        let symbolConfig = UIImage.SymbolConfiguration(pointSize: min(w, h))

        if var cfg = configuration {
            // Configuration-based path (clobbered otherwise by your update handler).
            cfg.preferredSymbolConfigurationForImage = symbolConfig
            configuration = cfg
            return
        }

        // Fallback for non-configuration buttons.
        for state: UIControl.State in [.normal, .selected, .highlighted, .disabled, .focused] {
            if let img = image(for: state), img.isSymbolImage {
                setPreferredSymbolConfiguration(symbolConfig, forImageIn: state)
            }
        }
    }

    private func updateBackgroundCircle() {
        guard let backgroundCircleTintColor else {
            // Remove background circle if tint is cleared
            backgroundCircleView?.removeFromSuperview()
            backgroundCircleView = nil
            return
        }

        // If it doesn't exist, create it and insert below imageView
        if backgroundCircleView == nil {
            let image = UIImageView(image: UIImage(systemName: "circle.fill"))
            image.isUserInteractionEnabled = false
            if let imageView {
                insertSubview(image, belowSubview: imageView)
            }
            else {
                addSubview(image)
            }

            backgroundCircleView = image
        }

        // Update color and frame each time
        backgroundCircleView?.tintColor = backgroundCircleTintColor

        let multiplier = 1.05
        let width = bounds.width / multiplier
        let height = bounds.height / multiplier
        let adjustedBounds = CGRect(
            x: (bounds.width / 2.0) - (width / 2),
            y: (bounds.height / 2.0) - (height / 2),
            width: width,
            height: height
        )

        backgroundCircleView?.frame = adjustedBounds
        updateFloatingActionShadow()
    }

    private func updateFloatingActionShadow() {
        guard shouldApplyFloatingActionShadow else { return }

        let width = bounds.width
        let height = bounds.height
        guard width > 0, height > 0 else { return }

        clipsToBounds = false
        layer.masksToBounds = false
        layer.shadowColor = Constant.Visual.Shadow.floatingActionColor.cgColor
        layer.shadowOpacity = Constant.Visual.Shadow.floatingActionOpacity
        layer.shadowRadius = Constant.Visual.Shadow.floatingActionRadius
        layer.shadowOffset = Constant.Visual.Shadow.floatingActionOffset

        let circleFrame = backgroundCircleView?.frame ?? bounds
        layer.shadowPath = UIBezierPath(ovalIn: circleFrame).cgPath
    }

    func applyFloatingActionShadow() {
        shouldApplyFloatingActionShadow = true
        updateFloatingActionShadow()
    }

    private func updateLoadingState() {
        if isLoading {
            guard loadingIndicator == nil else { return }
            UIView.transition(
                with: self,
                duration: Constant.Visual.Animation.selectSingleElement,
                options: .transitionCrossDissolve,
                animations: {
                    self.beforeLoadingUserInteractionEnabled = self.isUserInteractionEnabled
                    self.isUserInteractionEnabled = false
                    self.beforeLoadingTintColor = self.tintColor
                    self.tintColor = UIColor.systemGray2
                    if self.backgroundCircleTintColor != nil {
                        self.beforeLoadingBackgroundCircleTintColor = self.backgroundCircleTintColor
                        self.backgroundCircleTintColor = UIColor.systemGray2
                    }
                    if self.backgroundColor != nil {
                        self.beforeLoadingBackgroundColor = self.backgroundColor
                        self.backgroundColor = UIColor.systemGray2
                    }
                    if self.borderColor != nil {
                        self.beforeLoadingBorderColor = self.borderColor
                        self.borderColor = UIColor.systemGray2
                    }

                    self.titleLabel?.alpha = 0
                    self.imageView?.alpha = 0

                    let indicator = UIActivityIndicatorView(style: .large)
                    indicator.hidesWhenStopped = true
                    indicator.startAnimating()
                    indicator.color = UIColor.systemBackground

                    self.addSubview(indicator)
                    indicator.snp.makeConstraints { make in
                        make.center.equalToSuperview()
                    }
                    self.loadingIndicator = indicator
                },
                completion: nil
            )
        }
        else {
            guard let indicator = loadingIndicator else { return }
            UIView.transition(
                with: self,
                duration: Constant.Visual.Animation.selectSingleElement,
                options: .transitionCrossDissolve,
                animations: {
                    indicator.stopAnimating()
                    indicator.removeFromSuperview()
                    self.loadingIndicator = nil

                    self.titleLabel?.alpha = 1
                    self.imageView?.alpha = 1

                    if let before = self.beforeLoadingUserInteractionEnabled {
                        self.isUserInteractionEnabled = before
                        self.beforeLoadingUserInteractionEnabled = nil
                    }
                    if let before = self.beforeLoadingTintColor {
                        self.tintColor = before
                        self.beforeLoadingTintColor = nil
                    }
                    if let before = self.beforeLoadingBackgroundCircleTintColor {
                        self.backgroundCircleTintColor = before
                        self.beforeLoadingBackgroundCircleTintColor = nil
                    }
                    if let before = self.beforeLoadingBackgroundColor {
                        self.backgroundColor = before
                        self.beforeLoadingBackgroundColor = nil
                    }
                    if let before = self.beforeLoadingBorderColor {
                        self.borderColor = before
                        self.beforeLoadingBorderColor = nil
                    }
                },
                completion: nil
            )
        }
    }
}

private extension CGSize {
    func applyingLegacyInsets(_ insets: UIEdgeInsets) -> CGSize {
        guard insets != .zero else { return self }

        return CGSize(
            width: width + insets.left + insets.right,
            height: height + insets.top + insets.bottom
        )
    }
}
