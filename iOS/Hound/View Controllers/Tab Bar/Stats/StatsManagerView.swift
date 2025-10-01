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
    case binSize = "StatsBinSize"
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

        enum Style {
            static let binSizeTitle = "Bin Size"
        }
    }

    // MARK: - Properties

    var onBinSizeChange: ((StatsBinSize) -> Void)?
    var onRangeChange: ((StatsTimeRange) -> Void)?
    var onRequestOlderAggregatedData: (() -> Void)?

    private var legendHasContent = false
    private var availableBinSizes: [StatsBinSize] = [.hourly, .daily, .weekly, .monthly]
    private var selectedBinSize: StatsBinSize = .daily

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

    private let binSizeTitleLabel: UILabel = {
        let label = UILabel()
        label.font = Constant.Visual.Font.tertiaryRegularLabel
        label.textColor = UIColor.secondaryLabel
        label.text = LocalConstant.Style.binSizeTitle
        return label
    }()

    private lazy var binSizeLabel: HoundLabel = {
        let label = HoundLabel()
        label.applyStyle(.borderThinGray)
        label.shouldInsetText = true
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textColor = UIColor.label
        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(dropDownManager.showHideDropDownGesture(identifier: .binSize, delegate: self))
        dropDownManager.register(identifier: .binSize, label: label, direction: .down, autoscroll: .always)
        return label
    }()

    private let aggregatedContainer = UIView()
    private let hourlyContainer = UIView()

    private let legendView = StatsLegendView()
    private let aggregatedCountsView = StatsDailyCountsView()
    private let hourlyBinsView = StatsHourlyBinsView()

    private var aggregatedToLegendConstraint: Constraint?
    private var aggregatedToContainerConstraint: Constraint?

    // MARK: - Overrides

    override func addSubViews() {
        super.addSubViews()
        addSubview(headerStack)
        addSubview(aggregatedContainer)
        addSubview(hourlyContainer)

        headerStack.addArrangedSubview(binSizeTitleLabel)
        headerStack.addArrangedSubview(binSizeLabel)

        aggregatedContainer.addSubview(aggregatedCountsView)
        aggregatedContainer.addSubview(legendView)

        hourlyContainer.addSubview(hourlyBinsView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        headerStack.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(LocalConstant.Layout.contentInsets.top)
            make.leading.equalToSuperview().inset(LocalConstant.Layout.contentInsets.left)
            make.trailing.equalToSuperview().inset(LocalConstant.Layout.contentInsets.right)
        }

        aggregatedContainer.snp.makeConstraints { make in
            make.top.equalTo(headerStack.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.equalToSuperview().inset(LocalConstant.Layout.contentInsets.left)
            make.trailing.equalToSuperview().inset(LocalConstant.Layout.contentInsets.right)
            make.bottom.equalToSuperview().inset(LocalConstant.Layout.contentInsets.bottom)
        }

        hourlyContainer.snp.makeConstraints { make in
            make.edges.equalTo(aggregatedContainer)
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

        hourlyBinsView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    override func setupGeneratedViews() {
        super.setupGeneratedViews()

        binSizeLabel.text = selectedBinSize.displayName
        hourlyContainer.isHidden = true
        dropDownManager.shouldDismissOnSelection = true

        aggregatedCountsView.onRequestOlderBreakdowns = { [weak self] in
            self?.onRequestOlderAggregatedData?()
        }

        hourlyBinsView.onRangeChange = { [weak self] range in
            self?.onRangeChange?(range)
        }

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(didTapBackground(sender:)))
        tapGesture.delegate = self
        tapGesture.cancelsTouchesInView = false
        addGestureRecognizer(tapGesture)

        updateActiveContentVisibility()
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

    func updateHourly(viewModel: StatsHourlyBinsView.ViewModel) {
        hourlyBinsView.update(viewModel: viewModel)
    }

    func scrollAggregatedToLatest(animated: Bool) {
        aggregatedCountsView.scrollToLatestEntry(animated: animated)
    }

    func focusOnActiveContent(animated: Bool) {
        switch selectedBinSize {
        case .hourly:
            hourlyBinsView.scrollToTop(animated: animated)
        case .daily, .weekly, .monthly:
            aggregatedCountsView.scrollToLatestEntry(animated: animated)
        }
    }

    func setSelectedBinSize(_ binSize: StatsBinSize) {
        selectedBinSize = binSize
        binSizeLabel.text = binSize.displayName
        updateActiveContentVisibility()
    }

    // MARK: - Actions

    @objc private func didTapBackground(sender: UITapGestureRecognizer) {
        dropDownManager.hideDropDownIfNotTapped(sender: sender)
    }

    // MARK: - Helpers

    private func updateActiveContentVisibility() {
        let isHourly = selectedBinSize == .hourly
        aggregatedContainer.isHidden = isHourly
        hourlyContainer.isHidden = isHourly == false
        updateLegendVisibility()
    }

    private func updateLegendVisibility() {
        let shouldShowLegend = legendHasContent && selectedBinSize != .hourly
        legendView.isHidden = shouldShowLegend == false

        if shouldShowLegend {
            aggregatedToContainerConstraint?.deactivate()
            aggregatedToLegendConstraint?.activate()
        }
        else {
            aggregatedToLegendConstraint?.deactivate()
            aggregatedToContainerConstraint?.activate()
        }
    }

    private func selectBinSize(at indexPath: IndexPath) {
        guard indexPath.row < availableBinSizes.count else { return }
        let binSize = availableBinSizes[indexPath.row]
        guard binSize != selectedBinSize else { return }

        selectedBinSize = binSize
        binSizeLabel.text = binSize.displayName
        updateActiveContentVisibility()
        onBinSizeChange?(binSize)
    }

    // MARK: - HoundDropDownDataSource

    func willShowDropDown(_ identifier: any HoundDropDownType, animated: Bool) {
        guard identifier is StatsManagerDropDownType else { return }

        let rowsToShow = min(CGFloat(availableBinSizes.count), 6.5)
        dropDownManager.show(identifier: .binSize, numberOfRowsToShow: rowsToShow, animated: animated)
    }

    func setupCellForDropDown(cell: HoundDropDownTVC, indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard identifier is StatsManagerDropDownType else { return }

        let binSize = availableBinSizes[indexPath.row]
        cell.label.text = binSize.displayName
        cell.setCustomSelected(binSize == selectedBinSize, animated: false)
    }

    func numberOfRows(section _: Int, identifier: any HoundDropDownType) -> Int {
        guard identifier is StatsManagerDropDownType else { return 0 }
        return availableBinSizes.count
    }

    func numberOfSections(identifier: any HoundDropDownType) -> Int {
        guard identifier is StatsManagerDropDownType else { return 0 }
        return 1
    }

    func selectItemInDropDown(indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard identifier is StatsManagerDropDownType else { return }
        selectBinSize(at: indexPath)
    }

    func firstSelectedIndexPath(identifier: any HoundDropDownType) -> IndexPath? {
        guard identifier is StatsManagerDropDownType else { return nil }
        guard let index = availableBinSizes.firstIndex(of: selectedBinSize) else { return nil }
        return IndexPath(row: index, section: 0)
    }

    // MARK: - UIGestureRecognizerDelegate

    func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        true
    }
}
