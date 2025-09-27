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

    // MARK: - Sync Status Indicator

    private let syncStatusImageView: HoundImageView = {
        let imageView = HoundImageView(huggingPriority: 290, compressionResistancePriority: 290)
        imageView.isHidden = true
        imageView.isUserInteractionEnabled = false
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = UIColor.systemOrange
        let primarySymbol = UIImage(systemName: "icloud.and.arrow.up")
        let fallbackSymbol = UIImage(systemName: "icloud")
        imageView.image = primarySymbol ?? fallbackSymbol
        return imageView
    }()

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

        contentView.addSubview(syncStatusImageView)
    }

    private var didSetupConstraints = false
    func setupConstraints() {
        guard !didSetupConstraints else {
            HoundLogger.UI.components.warning("SomeHoundView.setupConstraints: Attempting to re-invoke setupConstraints for \(String(describing: type(of: self)))")
            return
        }
        didSetupConstraints = true

        let size = 17.5
        syncStatusImageView.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top).offset(Constant.Constraint.Spacing.contentTightIntraVert)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.contentTightIntraHori)
            make.width.height.equalTo(size)
        }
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

    // MARK: - Main

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        applyDefaultSetup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("NIB/Storyboard is not supported")
    }

    override func awakeFromNib() {
        super.awakeFromNib()
        fatalError("XIB is not supported")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        checkForOversizedFrame()
        contentView.bringSubviewToFront(syncStatusImageView)
    }

    // MARK: - Functions

    private func applyDefaultSetup() {
        selectionStyle = .none
        backgroundColor = UIColor.clear
        contentView.backgroundColor = UIColor.clear
        selectedBackgroundView?.backgroundColor = UIColor.clear

        setupGeneratedViews()
    }

    /// Shows or hides the sync status indicator without impacting existing layout constraints.
    func setSyncStatusIndicatorVisible(_ isVisible: Bool) {
        syncStatusImageView.isHidden = !isVisible
        syncStatusImageView.alpha = isVisible ? 1.0 : 0.0
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        setSyncStatusIndicatorVisible(false)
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
