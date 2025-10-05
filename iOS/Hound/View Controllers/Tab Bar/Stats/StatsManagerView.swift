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
            static let contentStackSpacing = Constant.Constraint.Spacing.contentTallIntraVert
            static let collapsedContentSpacing = Constant.Constraint.Spacing.contentTallIntraVert
            static let collapsedTransitionContentSpacing: CGFloat = 0.0
            static let rangeStackSpacing = Constant.Constraint.Spacing.contentTightIntraVert
            static let collapsedRangeStackSpacing: CGFloat = 0.0
        }

        enum Animation {
            static let rangeDampingRatio: CGFloat = Constant.Visual.Animation.defaultSpringDamping
        }

        enum Alpha {
            static let visible: CGFloat = 1.0
            static let hidden: CGFloat = 0.0
        }

    }

    // MARK: - Properties

    var onBinSizeChange: ((StatsBinSize) -> Void)?
    var onRangeChange: ((StatsTimeRange) -> Void)?
    var onRequestOlderAggregatedData: (() -> Void)?
    var onVisibleBreakdownsChange: (([StatsDailyBreakdown]) -> Void)?

    private let binSizes: [StatsBinSize] = StatsBinSize.allCases
    private var selectedBinSize: StatsBinSize = .hourly
    private var availableRanges: [StatsTimeRange] = StatsTimeRange.allCases
    private var selectedRange: StatsTimeRange = .pastWeek
    private var selectedRangeTotalLogs: Int = 0

    private lazy var dropDownManager = HoundDropDownManager<StatsManagerDropDownType>(
        rootView: self,
        dataSource: self,
        delegate: self
    )

    private let contentStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.spacing = LocalConstant.Layout.contentStackSpacing
        stack.isLayoutMarginsRelativeArrangement = true
        stack.layoutMargins = .zero
        return stack
    }()

    private let topControlsContainer = HoundView()
    private let rangeContainer = HoundView()

    private let topControlsStackView: HoundStackView = {
        let stack = HoundStackView(
            huggingPriority: UILayoutPriority.required.rawValue,
            compressionResistancePriority: UILayoutPriority.required.rawValue
        )
        stack.axis = .horizontal
        stack.alignment = .center
        stack.distribution = .fill
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        return stack
    }()

    private let leftControlsStackView: HoundStackView = {
        let stack = HoundStackView(
            huggingPriority: UILayoutPriority.required.rawValue,
            compressionResistancePriority: UILayoutPriority.required.rawValue
        )
        stack.axis = .horizontal
        stack.alignment = .center
        stack.distribution = .fill
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        return stack
    }()

    private let rightControlsStackView: HoundStackView = {
        let stack = HoundStackView(
            huggingPriority: UILayoutPriority.required.rawValue,
            compressionResistancePriority: UILayoutPriority.required.rawValue
        )
        stack.axis = .horizontal
        stack.alignment = .center
        stack.distribution = .fill
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraHori
        return stack
    }()

    private let topControlsSpacerView: HoundView = {
        let view = HoundView(
                    huggingPriority: UILayoutPriority.defaultLow.rawValue,
                    compressionResistancePriority: UILayoutPriority.fittingSizeLevel.rawValue
                )
        return view
    }()

    private lazy var binSizeButton: HoundButton = {
        let button = HoundButton(
            huggingPriority: 260.0,
            compressionResistancePriority: 260.0
        )
        button.staticCornerRadius = nil
        button.applyStyle(.buttonDefault)
        button.titleLabel?.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        button.shouldInsetText = true
        let action = UIAction { [weak self] _ in
            self?.cycleBinSize()
        }
        button.addAction(action, for: .touchUpInside)
        return button
    }()

    private var binSizeButtonMinimumWidthConstraint: Constraint?

    private lazy var filterSortControlsView: LogsFilterSortControlsView = {
        let view = LogsFilterSortControlsView(
            huggingPriority: UILayoutPriority.required.rawValue,
            compressionResistancePriority: UILayoutPriority.required.rawValue
        )
        return view
    }()

    private let rangeStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.spacing = LocalConstant.Layout.rangeStackSpacing
        return stack
    }()
    private var rangeCollapsedConstraint: Constraint?
    // Keep a strong reference so overlapping animations can be cancelled cleanly when the bin size toggles rapidly.
    private var rangeVisibilityAnimator: UIViewPropertyAnimator?

    private lazy var rangeLabel: HoundLabel = {
        let label = HoundLabel()
        label.applyStyle(.borderThinGray)
        label.shouldInsetText = true
        label.font = Constant.Visual.Font.primaryRegularLabel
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

    private let legendView = StatsLegendView(
        huggingPriority: UILayoutPriority.required.rawValue,
        compressionResistancePriority: UILayoutPriority.required.rawValue
    )
    private let aggregatedCountsView: StatsDailyCountsView = StatsDailyCountsView(huggingPriority: UILayoutPriority.defaultLow.rawValue, compressionResistancePriority: UILayoutPriority.defaultLow.rawValue)

    // MARK: - Overrides

    override func addSubViews() {
        super.addSubViews()
        addSubview(contentStack)

        contentStack.addArrangedSubview(topControlsContainer)
        contentStack.addArrangedSubview(rangeContainer)
        contentStack.addArrangedSubview(legendView)
        contentStack.addArrangedSubview(aggregatedCountsView)

        topControlsContainer.addSubview(topControlsStackView)
        topControlsStackView.addArrangedSubview(leftControlsStackView)
        topControlsStackView.addArrangedSubview(topControlsSpacerView)
        topControlsStackView.addArrangedSubview(rightControlsStackView)

        leftControlsStackView.addArrangedSubview(binSizeButton)
        rightControlsStackView.addArrangedSubview(filterSortControlsView)

        rangeContainer.addSubview(rangeStack)

        rangeStack.addArrangedSubview(rangeLabel)
        rangeStack.addArrangedSubview(rangeDescriptionLabel)
    }

    override func setupConstraints() {
        super.setupConstraints()

        contentStack.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(LocalConstant.Layout.contentInsets.top)
            make.leading.trailing.equalToSuperview()
            make.bottom.equalToSuperview().inset(LocalConstant.Layout.contentInsets.bottom)
        }

        topControlsContainer.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview()
        }

        topControlsStackView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(
                top: 0.0,
                left: LocalConstant.Layout.contentInsets.left,
                bottom: 0.0,
                right: LocalConstant.Layout.contentInsets.right
            ))
        }

        binSizeButton.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            // Keep the control at least square so the drop-down chevron and text never clip
            binSizeButtonMinimumWidthConstraint = make.width
                .greaterThanOrEqualTo(binSizeButton.snp.height)
                .constraint
        }

        filterSortControlsView.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }

        rangeContainer.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview()
            rangeCollapsedConstraint = make.height.equalTo(0.0).constraint
        }

        rangeCollapsedConstraint?.deactivate()

        rangeStack.snp.makeConstraints { make in
            make.top.equalToSuperview().priority(.high)
            make.bottom.equalToSuperview().priority(.high)
            make.leading.equalToSuperview().offset(LocalConstant.Layout.contentInsets.left)
            make.trailing.equalToSuperview().inset(LocalConstant.Layout.contentInsets.right)
        }

        rangeLabel.snp.makeConstraints { make in
            make.height.equalTo(rangeContainer.snp.width)
                .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        legendView.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview()
        }

        aggregatedCountsView.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview()
            make.height.greaterThanOrEqualTo(StatsDailyCountsView.LocalConstant.Layout.minimumHeight)
        }

        contentStack.setCustomSpacing(Constant.Constraint.Spacing.contentIntraVert, after: legendView)
    }

    override func setupGeneratedViews() {
        super.setupGeneratedViews()

        rangeContainer.clipsToBounds = true
        updateRangeSpacing(collapsed: selectedBinSize != .hourly, isTransitioning: false)
        updateBinSizeButtonTitle(animated: false)

        rangeLabel.text = selectedRange.displayName
        let descriptionText = selectedRange.description(totalLogs: selectedRangeTotalLogs)
        rangeDescriptionLabel.text = descriptionText
        rangeDescriptionLabel.isHidden = descriptionText.isEmpty

        aggregatedCountsView.onRequestOlderBreakdowns = { [weak self] in
            self?.onRequestOlderAggregatedData?()
        }

        aggregatedCountsView.onVisibleBreakdownsChange = { [weak self] breakdowns in
            self?.onVisibleBreakdownsChange?(breakdowns)
        }

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(didTapBackground(sender:)))
        tapGesture.delegate = self
        tapGesture.cancelsTouchesInView = false
        addGestureRecognizer(tapGesture)
        updateRangeVisibility(animated: false)
    }

    // MARK: - Configuration

    func updateAggregated(
        viewModel: StatsDailyCountsView.ViewModel,
        animated: Bool,
        focusOnActiveContent: Bool = true
    ) {
        aggregatedCountsView.update(
            viewModel: viewModel,
            animated: animated,
            focusOnActiveContent: focusOnActiveContent
        )
    }

    func prependAggregatedBreakdowns(_ breakdowns: [StatsDailyBreakdown]) {
        aggregatedCountsView.prepend(breakdowns: breakdowns)
    }

    func completeAggregatedLoad(hasMore: Bool) {
        aggregatedCountsView.completeLoadingOlderData(hasMore: hasMore)
    }

    func configureFilterSortControls(
        delegate: LogsFilterSortControlsViewDelegate?,
        filterConfiguration: LogsFilterConfiguration,
        sortConfiguration: LogsSortConfiguration
    ) {
        filterSortControlsView.delegate = delegate
        filterSortControlsView.updateConfigurations(
            filterConfiguration: filterConfiguration,
            sortConfiguration: sortConfiguration
        )
    }

    func updateFilterSortControls(filter: LogsFilter, sort: LogsSort, animated: Bool) {
        filterSortControlsView.applyState(filter: filter, sort: sort, animated: animated)
    }

    func updateLegend(entries: [StatsLegendView.Entry], animated: Bool) {
        legendView.update(entries: entries, animated: animated)
    }

    func updateRangeSelection(selectedRange: StatsTimeRange, availableRanges: [StatsTimeRange], totalLogs: Int) {
        self.availableRanges = availableRanges
        self.selectedRange = selectedRange
        selectedRangeTotalLogs = max(totalLogs, 0)
        rangeLabel.text = selectedRange.displayName
        let descriptionText = selectedRange.description(totalLogs: selectedRangeTotalLogs)
        rangeDescriptionLabel.text = descriptionText
        rangeDescriptionLabel.isHidden = descriptionText.isEmpty
    }

    func scrollAggregatedToActive(animated: Bool) {
        aggregatedCountsView.scrollToActiveEntry(animated: animated)
    }

    func focusOnActiveContent(animated: Bool) {
        aggregatedCountsView.scrollToActiveEntry(animated: animated)
    }

    func setSelectedBinSize(_ binSize: StatsBinSize, animated: Bool) {
        guard selectedBinSize != binSize else { return }
        selectedBinSize = binSize
        let shouldAnimate = animated && window != nil
        updateBinSizeButtonTitle(animated: shouldAnimate)
        updateRangeVisibility(animated: shouldAnimate)
    }

    // MARK: - Actions

    private func cycleBinSize() {
        guard binSizes.isEmpty == false else { return }
        guard let currentIndex = binSizes.firstIndex(of: selectedBinSize) else { return }
        let nextIndex = (currentIndex + 1) % binSizes.count
        let nextBinSize = binSizes[nextIndex]
        guard nextBinSize != selectedBinSize else { return }

        selectedBinSize = nextBinSize
        updateBinSizeButtonTitle(animated: true)
        updateRangeVisibility(animated: true)
        onBinSizeChange?(nextBinSize)
    }

    @objc private func didTapBackground(sender: UITapGestureRecognizer) {
        dropDownManager.hideDropDownIfNotTapped(sender: sender)
    }

    // MARK: - Helpers

    private func updateRangeVisibility(animated: Bool) {
        // Range selection is only meaningful for hourly bins; collapse the entire section otherwise
        // Hourly bins support custom ranges; other bin sizes always reflect the aggregated window so the selector should stay hidden.
        let shouldShowRange = selectedBinSize == .hourly
        let isCurrentlyExpanded = rangeContainer.isHidden == false && (rangeCollapsedConstraint?.isActive == false)
        let shouldAnimate = animated && window != nil

        rangeVisibilityAnimator?.stopAnimation(true)
        rangeVisibilityAnimator = nil

        if shouldShowRange {
            updateRangeSpacing(collapsed: false, isTransitioning: false)

            guard isCurrentlyExpanded == false else {
                applyExpandedRangeState()
                layoutIfNeeded()
                return
            }

            rangeContainer.isHidden = false
            rangeContainer.alpha = LocalConstant.Alpha.hidden
            rangeCollapsedConstraint?.activate()
            layoutIfNeeded()
            rangeCollapsedConstraint?.deactivate()

            guard shouldAnimate else {
                applyExpandedRangeState()
                layoutIfNeeded()
                return
            }

            let animator = UIViewPropertyAnimator(
                duration: Constant.Visual.Animation.moveMultipleElements,
                dampingRatio: LocalConstant.Animation.rangeDampingRatio
            )

            animator.addAnimations { [weak self] in
                guard let self else { return }
                rangeContainer.alpha = LocalConstant.Alpha.visible
                layoutIfNeeded()
            }

            animator.addCompletion { [weak self] _ in
                guard let self else { return }
                rangeVisibilityAnimator = nil
                if selectedBinSize == .hourly {
                    applyExpandedRangeState()
                }
                else {
                    applyCollapsedRangeState()
                }
            }

            rangeVisibilityAnimator = animator
            animator.startAnimation()
            return
        }

        dropDownManager.hide(identifier: .range, animated: false)
        updateRangeSpacing(collapsed: true, isTransitioning: rangeContainer.isHidden == false)

        guard isCurrentlyExpanded else {
            applyCollapsedRangeState()
            layoutIfNeeded()
            return
        }

        rangeContainer.isHidden = false
        rangeContainer.alpha = LocalConstant.Alpha.visible
        rangeCollapsedConstraint?.deactivate()
        layoutIfNeeded()

        guard shouldAnimate else {
            applyCollapsedRangeState()
            layoutIfNeeded()
            return
        }

        let animator = UIViewPropertyAnimator(
            duration: Constant.Visual.Animation.moveMultipleElements,
            dampingRatio: LocalConstant.Animation.rangeDampingRatio
        )

        animator.addAnimations { [weak self] in
            guard let self else { return }
            rangeContainer.alpha = LocalConstant.Alpha.hidden
            rangeCollapsedConstraint?.activate()
            layoutIfNeeded()
        }

        animator.addCompletion { [weak self] _ in
            guard let self else { return }
            rangeVisibilityAnimator = nil
            if selectedBinSize == .hourly {
                applyExpandedRangeState()
            }
            else {
                applyCollapsedRangeState()
            }
        }

        rangeVisibilityAnimator = animator
        animator.startAnimation()
    }

    private func applyExpandedRangeState() {
        updateRangeSpacing(collapsed: false, isTransitioning: false)
        rangeCollapsedConstraint?.deactivate()
        rangeContainer.isHidden = false
        rangeContainer.alpha = LocalConstant.Alpha.visible
    }

    private func applyCollapsedRangeState() {
        updateRangeSpacing(collapsed: true, isTransitioning: false)
        rangeCollapsedConstraint?.activate()
        rangeContainer.isHidden = true
        rangeContainer.alpha = LocalConstant.Alpha.hidden
        dropDownManager.hide(identifier: .range, animated: false)
    }

    private func updateRangeSpacing(collapsed: Bool, isTransitioning: Bool) {
        let targetContentSpacing: CGFloat
        if collapsed {
            targetContentSpacing = isTransitioning ? LocalConstant.Layout.collapsedTransitionContentSpacing : LocalConstant.Layout.collapsedContentSpacing
        }
        else {
            targetContentSpacing = LocalConstant.Layout.contentStackSpacing
        }
        contentStack.setCustomSpacing(targetContentSpacing, after: topControlsContainer)

        let targetRangeStackSpacing = collapsed ? LocalConstant.Layout.collapsedRangeStackSpacing : LocalConstant.Layout.rangeStackSpacing
        rangeStack.spacing = targetRangeStackSpacing
    }

    private func updateBinSizeButtonTitle(animated: Bool) {
        let applyTitle = { [weak self] in
            guard let self else { return }
            binSizeButton.setTitle(selectedBinSize.displayName, for: .normal)
            binSizeButton.layoutIfNeeded()
        }

        guard animated, window != nil else {
            applyTitle()
            return
        }

        // Cross-dissolve prevents the label from shrinking/growing when the bin size string length changes
        UIView.transition(
            with: binSizeButton,
            duration: Constant.Visual.Animation.selectSingleElement,
            options: [.transitionCrossDissolve, .beginFromCurrentState, .allowUserInteraction],
            animations: applyTitle,
            completion: nil
        )
    }

    private func selectRange(at indexPath: IndexPath) {
        guard indexPath.row < availableRanges.count else { return }
        let range = availableRanges[indexPath.row]
        dropDownManager.hide(identifier: .range, animated: true)
        guard range != selectedRange else { return }

        selectedRange = range
        selectedRangeTotalLogs = 0
        rangeLabel.text = range.displayName
        let descriptionText = range.description(totalLogs: selectedRangeTotalLogs)
        rangeDescriptionLabel.text = descriptionText
        rangeDescriptionLabel.isHidden = descriptionText.isEmpty
        onRangeChange?(range)
    }

    // MARK: - HoundDropDownDataSource

    func willShowDropDown(_ identifier: any HoundDropDownType, animated: Bool) {
        guard let type = identifier as? StatsManagerDropDownType else { return }
        guard type == .range else { return }

        let rowsToShow = min(CGFloat(availableRanges.count), HoundDropDown<StatsManagerDropDownType>.LocalConstant.maximumVisibleRows)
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
