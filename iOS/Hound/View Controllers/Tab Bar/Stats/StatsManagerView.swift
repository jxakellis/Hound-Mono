//
//  StatsManagerView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

private enum StatsManagerDropDownType: String, HoundDropDownType {
    case range = "StatsHourlyRange"
}

final class StatsManagerView: HoundView,
    HoundDropDownDataSource,
    HoundDropDownManagerDelegate,
    UIGestureRecognizerDelegate {
    // MARK: - Local Constant

    private enum LocalConstant {
        enum Layout {
            static let contentInsets = UIEdgeInsets(
                top: Constant.Constraint.Spacing.absoluteVertInset,
                left: Constant.Constraint.Spacing.absoluteHoriInset,
                bottom: Constant.Constraint.Spacing.absoluteVertInset,
                right: Constant.Constraint.Spacing.absoluteHoriInset
            )
        }
    }

    // MARK: - Properties

    var onBinSizeChange: ((StatsBinSize) -> Void)?
    var onRangeChange: ((StatsTimeRange) -> Void)?
    var onRequestOlderAggregatedData: (() -> Void)?

    private let binSizes: [StatsBinSize] = StatsBinSize.allCases
    private var legendHasContent = false
    private var selectedBinSize: StatsBinSize = .daily
    private var availableRanges: [StatsTimeRange] = StatsTimeRange.allCases
    private var selectedRange: StatsTimeRange = .pastWeek

    private lazy var dropDownManager = HoundDropDownManager<StatsManagerDropDownType>(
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

    private let binSizeSegmentedControl: HoundSegmentedControl = {
        let segmentedControl = HoundSegmentedControl()
        segmentedControl.selectedSegmentTintColor = UIColor.systemBlue
        segmentedControl.backgroundColor = UIColor.systemGray4

        let normalAttributes: [NSAttributedString.Key: Any] = [
            .font: Constant.Visual.Font.emphasizedPrimaryRegularLabel,
            .foregroundColor: UIColor.label
        ]
        let selectedAttributes: [NSAttributedString.Key: Any] = [
            .font: Constant.Visual.Font.emphasizedPrimaryRegularLabel,
            .foregroundColor: UIColor.systemBackground
        ]

        segmentedControl.setTitleTextAttributes(normalAttributes, for: .normal)
        segmentedControl.setTitleTextAttributes(selectedAttributes, for: .selected)
        return segmentedControl
    }()

    private let rangeStack: HoundStackView = {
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

    private let rangeDescriptionLabel: UILabel = {
        let label = UILabel()
        label.font = Constant.Visual.Font.tertiaryRegularLabel
        label.textColor = UIColor.secondaryLabel
        label.numberOfLines = 0
        return label
    }()

    private let countsContainer = UIView()

    private let legendView = StatsLegendView()
    private let aggregatedCountsView = StatsDailyCountsView()

    private var aggregatedToLegendConstraint: Constraint?
    private var aggregatedToContainerConstraint: Constraint?

    // MARK: - Overrides

    override func addSubViews() {
        super.addSubViews()
        addSubview(headerStack)
        addSubview(countsContainer)

        headerStack.addArrangedSubview(binSizeSegmentedControl)
        headerStack.addArrangedSubview(rangeStack)

        rangeStack.addArrangedSubview(rangeLabel)
        rangeStack.addArrangedSubview(rangeDescriptionLabel)

        countsContainer.addSubview(aggregatedCountsView)
        countsContainer.addSubview(legendView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        headerStack.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(LocalConstant.Layout.contentInsets.top)
            make.leading.equalToSuperview().inset(LocalConstant.Layout.contentInsets.left)
            make.trailing.equalToSuperview().inset(LocalConstant.Layout.contentInsets.right)
        }

        binSizeSegmentedControl.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Input.segmentedHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.segmentedMaxHeight)
        }

        rangeLabel.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        countsContainer.snp.makeConstraints { make in
            make.top.equalTo(headerStack.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.equalToSuperview().inset(LocalConstant.Layout.contentInsets.left)
            make.trailing.equalToSuperview().inset(LocalConstant.Layout.contentInsets.right)
            make.bottom.equalToSuperview().inset(LocalConstant.Layout.contentInsets.bottom)
        }

        aggregatedCountsView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.height.greaterThanOrEqualTo(StatsDailyCountsView.LocalConstant.Layout.minimumHeight)
            aggregatedToLegendConstraint = make.bottom.equalTo(legendView.snp.top)
                .offset(-Constant.Constraint.Spacing.contentTallIntraVert)
                .constraint
            aggregatedToContainerConstraint = make.bottom.equalToSuperview().constraint
        }
        aggregatedToContainerConstraint?.deactivate()

        legendView.snp.makeConstraints { make in
            make.leading.trailing.bottom.equalToSuperview()
        }
    }

    override func setupGeneratedViews() {
        super.setupGeneratedViews()

        binSizeSegmentedControl.removeAllSegments()
        for (index, binSize) in binSizes.enumerated() {
            binSizeSegmentedControl.insertSegment(withTitle: binSize.displayName, at: index, animated: false)
        }
        if let selectedIndex = binSizes.firstIndex(of: selectedBinSize) {
            binSizeSegmentedControl.selectedSegmentIndex = selectedIndex
        }
        else {
            binSizeSegmentedControl.selectedSegmentIndex = UISegmentedControl.noSegment
        }
        binSizeSegmentedControl.addTarget(self, action: #selector(didChangeBinSize(sender:)), for: .valueChanged)

        rangeLabel.text = selectedRange.displayName
        rangeDescriptionLabel.text = selectedRange.description
        rangeDescriptionLabel.isHidden = selectedRange.description.isEmpty

        aggregatedCountsView.onRequestOlderBreakdowns = { [weak self] in
            self?.onRequestOlderAggregatedData?()
        }

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(didTapBackground(sender:)))
        tapGesture.delegate = self
        tapGesture.cancelsTouchesInView = false
        addGestureRecognizer(tapGesture)

        updateRangeVisibility()
        updateLegendVisibility()
    }

    // MARK: - Configuration

    func updateAggregated(viewModel: StatsDailyCountsView.ViewModel) {
        aggregatedCountsView.update(viewModel: viewModel)
    }

    func prependAggregatedBreakdowns(_ breakdowns: [StatsDailyBreakdown]) {
        aggregatedCountsView.prepend(breakdowns: breakdowns)
    }

    func completeAggregatedLoad(hasMore: Bool) {
        aggregatedCountsView.completeLoadingOlderData(hasMore: hasMore)
    }

    func updateLegend(entries: [StatsLegendView.Entry]) {
        legendHasContent = entries.isEmpty == false
        legendView.update(entries: entries)
        updateLegendVisibility()
    }

    func updateRangeSelection(selectedRange: StatsTimeRange, availableRanges: [StatsTimeRange]) {
        self.availableRanges = availableRanges
        self.selectedRange = selectedRange
        rangeLabel.text = selectedRange.displayName
        rangeDescriptionLabel.text = selectedRange.description
        rangeDescriptionLabel.isHidden = selectedRange.description.isEmpty
    }

    func scrollAggregatedToActive(animated: Bool) {
        aggregatedCountsView.scrollToActiveEntry(animated: animated)
    }

    func focusOnActiveContent(animated: Bool) {
        aggregatedCountsView.scrollToActiveEntry(animated: animated)
    }

    func setSelectedBinSize(_ binSize: StatsBinSize) {
        selectedBinSize = binSize
        if let selectedIndex = binSizes.firstIndex(of: binSize) {
            binSizeSegmentedControl.selectedSegmentIndex = selectedIndex
        }
        else {
            binSizeSegmentedControl.selectedSegmentIndex = UISegmentedControl.noSegment
        }
        updateRangeVisibility()
    }

    // MARK: - Actions

    @objc private func didChangeBinSize(sender: UISegmentedControl) {
        let index = sender.selectedSegmentIndex
        guard index >= 0, index < binSizes.count else { return }
        let binSize = binSizes[index]
        guard binSize != selectedBinSize else { return }

        selectedBinSize = binSize
        updateRangeVisibility()
        onBinSizeChange?(binSize)
    }

    @objc private func didTapBackground(sender: UITapGestureRecognizer) {
        dropDownManager.hideDropDownIfNotTapped(sender: sender)
    }

    // MARK: - Helpers

    private func updateRangeVisibility() {
        let shouldShowRange = selectedBinSize == .hourly
        rangeStack.isHidden = shouldShowRange == false
        if shouldShowRange == false {
            dropDownManager.hide(identifier: .range, animated: false)
        }
    }

    private func updateLegendVisibility() {
        legendView.isHidden = legendHasContent == false

        if legendHasContent {
            aggregatedToContainerConstraint?.deactivate()
            aggregatedToLegendConstraint?.activate()
        }
        else {
            aggregatedToLegendConstraint?.deactivate()
            aggregatedToContainerConstraint?.activate()
        }
    }

    private func selectRange(at indexPath: IndexPath) {
        guard indexPath.row < availableRanges.count else { return }
        let range = availableRanges[indexPath.row]
        guard range != selectedRange else { return }

        selectedRange = range
        rangeLabel.text = range.displayName
        rangeDescriptionLabel.text = range.description
        rangeDescriptionLabel.isHidden = range.description.isEmpty
        onRangeChange?(range)
    }

    // MARK: - HoundDropDownDataSource

    func willShowDropDown(_ identifier: any HoundDropDownType, animated: Bool) {
        guard let type = identifier as? StatsManagerDropDownType else { return }
        guard type == .range else { return }

        let rowsToShow = min(CGFloat(availableRanges.count), 6.5)
        dropDownManager.show(identifier: .range, numberOfRowsToShow: rowsToShow, animated: animated)
    }

    func setupCellForDropDown(cell: HoundDropDownTVC, indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let type = identifier as? StatsManagerDropDownType else { return }
        guard type == .range else { return }

        let range = availableRanges[indexPath.row]
        cell.label.text = range.displayName
        cell.setCustomSelected(range == selectedRange, animated: false)
    }

    func numberOfRows(section _: Int, identifier: any HoundDropDownType) -> Int {
        guard let type = identifier as? StatsManagerDropDownType else { return 0 }
        guard type == .range else { return 0 }
        return availableRanges.count
    }

    func numberOfSections(identifier: any HoundDropDownType) -> Int {
        guard let type = identifier as? StatsManagerDropDownType else { return 0 }
        guard type == .range else { return 0 }
        return 1
    }

    func selectItemInDropDown(indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let type = identifier as? StatsManagerDropDownType else { return }
        guard type == .range else { return }
        selectRange(at: indexPath)
    }

    func firstSelectedIndexPath(identifier: any HoundDropDownType) -> IndexPath? {
        guard let type = identifier as? StatsManagerDropDownType else { return nil }
        guard type == .range else { return nil }
        guard let index = availableRanges.firstIndex(of: selectedRange) else { return nil }
        return IndexPath(row: index, section: 0)
    }

    // MARK: - UIGestureRecognizerDelegate

    func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        true
    }
}
