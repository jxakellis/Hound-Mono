//
//  StatsHourlyBinsView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

private enum StatsHourlyBinsDropDownType: String, HoundDropDownType {
    case range = "StatsHourlyRange"
}

final class StatsHourlyBinsView: HoundView,
    UITableViewDataSource,
    UITableViewDelegate,
    HoundDropDownDataSource,
    HoundDropDownManagerDelegate,
    UIGestureRecognizerDelegate {
    // MARK: - Row

    struct Row {
        let title: String
        let count: Int
    }

    // MARK: - View Model

    struct ViewModel {
        let selectedRange: StatsTimeRange
        let availableRanges: [StatsTimeRange]
        let rangeDescription: String
        let rows: [Row]
    }

    // MARK: - Local Constant

    private enum LocalConstant {
        enum Layout {
            // TODO STATS get rid of this height constraint
            static let tableRowHeight: CGFloat = 56.0
        }

        enum Style {
            static let emptyMessage = "No logs match this range yet"
        }

    }

    // MARK: - Properties

    var onRangeChange: ((StatsTimeRange) -> Void)?

    private var rows: [Row] = []
    private var maxCount: Int = 0
    private var availableRanges: [StatsTimeRange] = StatsTimeRange.allCases
    private var selectedRange: StatsTimeRange = .pastWeek

    private lazy var dropDownManager = HoundDropDownManager<StatsHourlyBinsDropDownType>(
        rootView: self,
        dataSource: self,
        delegate: self
    )

    private let headerStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        return stack
    }()

    private lazy var rangeLabel: HoundLabel = {
        let label = HoundLabel()
        label.applyStyle(.borderThinGray)
        label.shouldInsetText = true
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textColor = UIColor.label
        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(dropDownManager.showHideDropDownGesture(identifier: .range, delegate: self))
        dropDownManager.register(identifier: .range, label: label, direction: .down, autoscroll: .always)
        return label
    }()

    private let rangeDescriptionLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.tertiaryRegularLabel
        label.textColor = UIColor.secondaryLabel
        label.numberOfLines = 0
        return label
    }()

    private let tableView: HoundTableView = {
        let table = HoundTableView()
        table.separatorStyle = .none
        table.showsVerticalScrollIndicator = false
        table.emptyStateEnabled = true
        table.emptyStateMessage = LocalConstant.Style.emptyMessage
        table.roundedCorners = .all
        table.contentInset = UIEdgeInsets(
            top: Constant.Constraint.Spacing.absoluteVertInset,
            left: 0.0,
            bottom: Constant.Constraint.Spacing.absoluteVertInset,
            right: 0.0
        )
        return table
    }()

    // MARK: - Overrides

    override func addSubViews() {
        super.addSubViews()
        addSubview(headerStack)
        addSubview(tableView)

        headerStack.addArrangedSubview(rangeLabel)
        headerStack.addArrangedSubview(rangeDescriptionLabel)
    }

    override func setupConstraints() {
        super.setupConstraints()

        headerStack.snp.makeConstraints { make in
            make.top.equalToSuperview()
            make.leading.trailing.equalToSuperview()
        }

        rangeLabel.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        tableView.snp.makeConstraints { make in
            make.top.equalTo(headerStack.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.trailing.bottom.equalToSuperview()
        }
    }

    override func setupGeneratedViews() {
        super.setupGeneratedViews()
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(StatsHourlyBinCell.self, forCellReuseIdentifier: StatsHourlyBinCell.reuseIdentifier)

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(didTapBackground(sender:)))
        tapGesture.delegate = self
        tapGesture.cancelsTouchesInView = false
        addGestureRecognizer(tapGesture)
    }

    // MARK: - Configuration

    func update(viewModel: ViewModel) {
        availableRanges = viewModel.availableRanges
        selectedRange = viewModel.selectedRange
        rangeLabel.text = viewModel.selectedRange.displayName
        rangeDescriptionLabel.text = viewModel.rangeDescription
        rangeDescriptionLabel.isHidden = viewModel.rangeDescription.isEmpty

        rows = viewModel.rows
        // Cache the maximum so each row can compute its relative progress without re-scanning the data source.
        maxCount = viewModel.rows.map(\.count).max() ?? 0
        tableView.reloadData()
    }

    func scrollToTop(animated: Bool) {
        tableView.setContentOffset(CGPoint(x: 0.0, y: -tableView.adjustedContentInset.top), animated: animated)
    }

    // MARK: - Accessors

    @objc private func didTapBackground(sender: UITapGestureRecognizer) {
        dropDownManager.hideDropDownIfNotTapped(sender: sender)
    }

    // MARK: - UITableViewDataSource

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: StatsHourlyBinCell.reuseIdentifier, for: indexPath) as? StatsHourlyBinCell else {
            return UITableViewCell()
        }

        let row = rows[indexPath.row]
        cell.configure(title: row.title, count: row.count, maxCount: maxCount)
        return cell
    }

    // MARK: - UITableViewDelegate

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return LocalConstant.Layout.tableRowHeight
    }

    // MARK: - HoundDropDownDataSource

    func willShowDropDown(_ identifier: any HoundDropDownType, animated: Bool) {
        guard let type = identifier as? StatsHourlyBinsDropDownType else { return }

        let rowsToShow = min(CGFloat(availableRanges.count), HoundDropDown<StatsHourlyBinsDropDownType>.LocalConstant.maximumVisibleRows)
        dropDownManager.show(identifier: type, numberOfRowsToShow: rowsToShow, animated: animated)
    }

    func setupCellForDropDown(cell: HoundDropDownTVC, indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard identifier is StatsHourlyBinsDropDownType else { return }

        let range = availableRanges[indexPath.row]
        cell.label.text = range.displayName
        cell.setCustomSelected(range == selectedRange, animated: false)
    }

    func numberOfRows(section _: Int, identifier: any HoundDropDownType) -> Int {
        guard identifier is StatsHourlyBinsDropDownType else { return 0 }
        return availableRanges.count
    }

    func numberOfSections(identifier: any HoundDropDownType) -> Int {
        guard identifier is StatsHourlyBinsDropDownType else { return 0 }
        return 1
    }

    func selectItemInDropDown(indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let type = identifier as? StatsHourlyBinsDropDownType else { return }
        // Pull the active drop-down instance so we can animate the selection immediately instead of waiting for a reload.
        guard let dropDown = dropDownManager.dropDown(for: type),
              let cell = dropDown.dropDownTableView?.cellForRow(at: indexPath) as? HoundDropDownTVC
        else {
            return
        }
        guard indexPath.row < availableRanges.count else { return }

        let range = availableRanges[indexPath.row]
        let isSameRange = range == selectedRange

        selectedRange = range
        rangeLabel.text = range.displayName
        cell.setCustomSelected(true, animated: isSameRange == false)
        dropDown.hideDropDown(animated: true)

        guard isSameRange == false else { return }
        onRangeChange?(range)
    }

    func firstSelectedIndexPath(identifier: any HoundDropDownType) -> IndexPath? {
        guard identifier is StatsHourlyBinsDropDownType else { return nil }
        guard let index = availableRanges.firstIndex(of: selectedRange) else { return nil }
        return IndexPath(row: index, section: 0)
    }

    // MARK: - UIGestureRecognizerDelegate

    func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        true
    }
}
