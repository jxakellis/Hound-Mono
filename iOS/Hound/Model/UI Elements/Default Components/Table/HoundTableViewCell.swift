//
//  HoundTableViewCell.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/6/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

class HoundTableViewCell: UITableViewCell, HoundUIProtocol, HoundUIKitProtocol {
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

    // MARK: - Properties

    /// The closest parent `UITableView` in the view hierarchy, if any.
    var closestTableView: UITableView? {
        var view: UIView? = superview
        while let current = view {
            if let tableView = current as? UITableView {
                return tableView
            }
            view = current.superview
        }
        return nil
    }

    private var selectionAnimator: HoundTableViewCellSelectionAnimator?

    // MARK: - Main

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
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
        selectionAnimator?.updateLayout()
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        selectionAnimator?.reset(animated: false)
    }

    override func setHighlighted(_ highlighted: Bool, animated: Bool) {
        super.setHighlighted(highlighted, animated: animated)
        selectionAnimator?.setHighlighted(highlighted, animated: animated)
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        selectionAnimator?.setSelected(selected, animated: animated)
    }

    // MARK: - Functions

    private func applyDefaultSetup() {
        selectionStyle = .none
        backgroundColor = UIColor.clear
        contentView.backgroundColor = UIColor.clear
        selectedBackgroundView?.backgroundColor = UIColor.clear

        setSelectionAnimationDisplayView(contentView)

        setupGeneratedViews()
    }

    func setSelectionAnimationDisplayView(
        _ displayView: UIView?,
        configuration: HoundTableViewCellSelectionAnimator.Configuration = .default
    ) {
        selectionAnimator?.tearDown()
        selectionAnimator = nil

        guard let displayView else { return }

        selectionAnimator = HoundTableViewCellSelectionAnimator(displayView: displayView, configuration: configuration)
    }

    func setSelectionAnimationCustomHighlighted(_ highlighted: Bool, animated: Bool) {
        selectionAnimator?.setCustomHighlighted(highlighted, animated: animated)
    }

    /// Recalculates the cell's height within its containing table view.
    func findParentTableViewAndRelayoutCells() {
        layoutIfNeeded()
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            guard let tableView = self.closestTableView, self.window != nil else { return }

            UIView.performWithoutAnimation {
                tableView.beginUpdates()
                tableView.endUpdates()
            }
        }
    }
}
