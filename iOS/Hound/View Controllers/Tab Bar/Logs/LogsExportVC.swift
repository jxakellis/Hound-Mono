//
//  LogsExportVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/12/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class LogsExportVC: HoundViewController {
    // MARK: - Constants

    private enum LocalConstant {
        static let exportLimit = 100
    }

    // MARK: - Elements

    private let pageHeaderView: HoundViewPageHeaderView = {
        let view = HoundViewPageHeaderView()
        view.pageHeaderLabel.text = "Export Logs"
        view.useLeftTextAlignment = false

        view.isDescriptionEnabled = true
        view.pageDescriptionLabel.text = "📤  🦮  📤  🦮  📤  🦮  📤"
        return view
    }()

    private let disclaimerLabel: HoundLabel = {
        let label = HoundLabel()
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.textColor = UIColor.label
        label.font = Constant.Visual.Font.primaryRegularLabel
        return label
    }()

    private lazy var exportButton: HoundButton = {
        let button = HoundButton()
        button.staticCornerRadius = nil
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.applyStyle(.buttonDefault)
        button.addTarget(self, action: #selector(didTapExport), for: .touchUpInside)
        return button
    }()

    // MARK: - Properties

    private var dogUUIDLogTuples: [(UUID, Log)] = []

    // MARK: - Main

    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .pageSheet
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        updateInformation()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateInformation()
    }

    private func updateInformation() {
        guard
            let logsNav = MainTabBarController.mainTabBarController?.viewControllers?.first as? UINavigationController,
            let logsVC = logsNav.viewControllers.first as? LogsVC
        else {
            disclaimerLabel.text = "Unable to locate logs..."
            exportButton.isEnabled = false
            return
        }

        let filter = logsVC.logsTableViewController.logsFilter
        let sort = logsVC.logsTableViewController.logsSort
        let dogManager = LocalConfiguration.globalDogManager ?? DogManager()
        let grouped = dogManager.allLogsGroupedByDate(
            filter: filter,
            sort: sort,
            limit: LocalConstant.exportLimit
        )
        dogUUIDLogTuples = grouped.flatMap { $0 }
        let numLogs = dogUUIDLogTuples.count

        exportButton.setTitle("Export \(numLogs) Log\(numLogs != 1 ? "s" : "")", for: .normal)
        exportButton.isEnabled = numLogs > 0

        var parts: [String] = []

        parts.append("Up to \(LocalConstant.exportLimit) logs can be exported")

        parts.append("Only logs matching your active filter and sort settings are exported")

        disclaimerLabel.text = parts.joined(separator: "\n\n")
    }

    @objc private func didTapExport(_: Any) {
        guard !dogUUIDLogTuples.isEmpty else { return }
        ExportActivityViewManager.exportLogs(dogUUIDLogTuples: dogUUIDLogTuples)
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        view.addSubview(pageHeaderView)
        view.addSubview(disclaimerLabel)
        view.addSubview(exportButton)
    }

    override func setupConstraints() {
        super.setupConstraints()

        pageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.horizontalEdges.equalTo(view.safeAreaLayoutGuide.snp.horizontalEdges)
        }

        disclaimerLabel.snp.makeConstraints { make in
            make.top.equalTo(pageHeaderView.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(view.safeAreaLayoutGuide.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        exportButton.snp.makeConstraints { make in
            make.top.greaterThanOrEqualTo(disclaimerLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentSectionVert)
            make.horizontalEdges.equalTo(view.safeAreaLayoutGuide.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension LogsExportVC: PresentationQueueExclusive {}
