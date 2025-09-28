//
//  HoundTVHeaderFooterView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/25/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

class HoundTVHeaderFooterView: UITableViewHeaderFooterView, HoundUIProtocol, HoundUIKitProtocol {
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

    // MARK: - Main

    override init(reuseIdentifier: String?) {
        super.init(reuseIdentifier: reuseIdentifier)
        applyDefaultSetup()
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    @available(*, unavailable, message: "XIB is not supported")
    override func awakeFromNib() {
        super.awakeFromNib()
        fatalError("XIB is not supported")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        checkForOversizedFrame()
    }

    // MARK: - Functions

    private func applyDefaultSetup() {
        setupGeneratedViews()
    }
}
