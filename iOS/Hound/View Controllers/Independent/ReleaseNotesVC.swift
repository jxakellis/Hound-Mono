//
//  ReleaseNotesVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/6/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

private enum ReleaseNotesDropDownTypes: String, HoundDropDownType {
    case version = "Version"
}

final class ReleaseNotesVC: HoundScrollViewController,
    HoundDropDownDataSource,
    HoundDropDownManagerDelegate {
    // MARK: - Elements

    private let pageHeaderView: HoundViewPageHeaderView = {
        let view = HoundViewPageHeaderView(huggingPriority: 350, compressionResistancePriority: 350)
        view.useLeftTextAlignment = false

        view.isDescriptionEnabled = true
        view.pageDescriptionLabel.text = "🎉  🦮  🎉  🦮  🎉  🦮  🎉"
        return view
    }()

    private let notesLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 340, compressionResistancePriority: 340)
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.textColor = UIColor.label
        return label
    }()

    private lazy var versionLabel: HoundLabel = {
        let label = HoundLabel()
        label.applyStyle(.borderThinGray)
        label.shouldInsetText = true
        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(
            dropDownManager.showHideDropDownGesture(identifier: .version, delegate: self)
        )
        dropDownManager.register(identifier: .version, label: label, direction: .down, autoscroll: .always)
        return label
    }()

    private lazy var dropDownManager = HoundDropDownManager<ReleaseNotesDropDownTypes>(
        rootView: containerView,
        dataSource: self,
        delegate: self
    )

    private var selectedVersion: AppVersion?
    private let versions: [AppVersion] = AppVersion.allCases
        .filter { !$0.releaseNotes.string.isEmpty }
        .sorted(by: >)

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

        let didTapScreenGesture = UITapGestureRecognizer(target: self, action: #selector(didTapScreen(sender:)))
        didTapScreenGesture.delegate = self
        didTapScreenGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(didTapScreenGesture)

        if selectedVersion == nil {
            setup(version: AppVersion.current)
        }
    }

    func setup(version: AppVersion) {
        selectedVersion = version
        updateUIForSelectedVersion()
    }

    private func updateUIForSelectedVersion() {
        guard let version = selectedVersion else { return }
        pageHeaderView.pageHeaderLabel.text = "What's New in v\(version.rawValue)"
        notesLabel.attributedText = version.releaseNotes
        versionLabel.text = "v\(version.rawValue)"
    }

    // MARK: - Drop Down

    @objc private func didTapScreen(sender: UITapGestureRecognizer) {
        dropDownManager.hideDropDownIfNotTapped(sender: sender)
    }

    func willShowDropDown(_ identifier: any HoundDropDownType, animated: Bool) {
        guard let type = identifier as? ReleaseNotesDropDownTypes else { return }
        switch type {
        case .version:
            let rows = CGFloat(versions.count)
            dropDownManager.show(
                identifier: type,
                numberOfRowsToShow: min(HoundDropDown<ReleaseNotesDropDownTypes>.LocalConstant.maximumVisibleRows, rows),
                animated: animated
            )
        }
    }

    // MARK: - Drop Down Data Source

    func setupCellForDropDown(cell: HoundDropDownTVC, indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let type = identifier as? ReleaseNotesDropDownTypes else { return }
        switch type {
        case .version:
            let version = versions[indexPath.row]
            cell.setCustomSelected(version == selectedVersion, animated: false)
            cell.label.text = "v\(version.rawValue)"
        }
    }

    func numberOfRows(section _: Int, identifier: any HoundDropDownType) -> Int {
        guard let type = identifier as? ReleaseNotesDropDownTypes else { return 0 }
        switch type {
        case .version:
            return versions.count
        }
    }

    func numberOfSections(identifier: any HoundDropDownType) -> Int {
        guard identifier is ReleaseNotesDropDownTypes else { return 0 }
        return 1
    }

    func selectItemInDropDown(indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let type = identifier as? ReleaseNotesDropDownTypes else { return }
        guard let dropDown = dropDownManager.dropDown(for: type) else { return }
        guard let cell = dropDown.dropDownTableView?.cellForRow(at: indexPath) as? HoundDropDownTVC else { return }

        switch type {
        case .version:
            let version = versions[indexPath.row]

            guard version != selectedVersion else { return }

            cell.setCustomSelected(true, animated: true)
            selectedVersion = version
            dropDown.hideDropDown(animated: true)
            updateUIForSelectedVersion()
        }
    }

    func firstSelectedIndexPath(identifier: any HoundDropDownType) -> IndexPath? {
        guard let type = identifier as? ReleaseNotesDropDownTypes else { return nil }
        switch type {
        case .version:
            if let version = selectedVersion, let idx = versions.firstIndex(of: version) {
                return IndexPath(row: idx, section: 0)
            }
        }
        return nil
    }

    // MARK: - UIGestureRecognizerDelegate

    override func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        return true
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        containerView.addSubview(pageHeaderView)
        containerView.addSubview(notesLabel)
        containerView.addSubview(versionLabel)
    }

    override func setupConstraints() {
        super.setupConstraints()

        pageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges)
        }

        notesLabel.snp.makeConstraints { make in
            make.top.equalTo(pageHeaderView.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        versionLabel.snp.makeConstraints { make in
            make.top.equalTo(notesLabel.snp.bottom).offset(Constant.Constraint.Spacing.contentSectionVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(containerView.snp.bottom).inset(
                Constant.Constraint.Spacing.absoluteVertInset + Constant.Constraint.Spacing.dropDownExpansionBuffer
            )

            make.height.equalTo(containerView.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension ReleaseNotesVC: PresentationQueueExclusive {}
