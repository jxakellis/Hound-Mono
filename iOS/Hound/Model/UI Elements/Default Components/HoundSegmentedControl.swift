//
//  HoundSegmentedControl.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/6/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

class HoundSegmentedControl: UISegmentedControl, HoundUIProtocol, HoundUIKitProtocol {
    // MARK: - HoundUIProtocol

    var properties: JSONRequestBody = [:]

    // MARK: - HoundUIProtocol

    private var didSetupGeneratedViews = false
    func setupGeneratedViews() {
        guard !didSetupGeneratedViews else {
            HoundLogger.UI.components.warning("SomeHoundView.setupGeneratedViews: Attempting to re-invoke setupGeneratedViews for \(String(describing: type(of: self)))")
            return
        }
        didSetupGeneratedViews = true
        addSubViews()
        setupConstraints()
    }

    private var didAddSubViews = false
    func addSubViews() {
        guard !didAddSubViews else {
            HoundLogger.UI.components.warning("SomeHoundView.addSubViews: Attempting to re-invoke addSubViews for \(String(describing: type(of: self)))")
            return
        }
        didAddSubViews = true
    }

    private var didSetupConstraints = false
    func setupConstraints() {
        guard !didSetupConstraints else {
            HoundLogger.UI.components.warning("SomeHoundView.setupConstraints: Attempting to re-invoke setupConstraints for \(String(describing: type(of: self)))")
            return
        }
        didSetupConstraints = true
    }

    // MARK: - Override Properties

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
    }

    // MARK: - Functions

    private func applyDefaultSetup() {
        contentMode = .scaleToFill
        contentHorizontalAlignment = .left
        contentVerticalAlignment = .top
        apportionsSegmentWidthsByContent = true
        translatesAutoresizingMaskIntoConstraints = false

        HoundSizeDebugView.install(on: self)

        addTarget(self, action: #selector(handleValueChanged), for: .valueChanged)

        setupGeneratedViews()
    }

    @objc private func handleValueChanged() {
        // No need to check isTracking (only user interaction triggers .valueChanged)
        // DIFFERENT THAN HOW UISWITCH WORKS
        HapticsManager.selectionChanged()
    }
}
