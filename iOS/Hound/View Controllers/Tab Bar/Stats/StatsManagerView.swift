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

    private lazy var contentStack: HoundStackView = {
        let stackView = HoundStackView()
        stackView.axis = .vertical
        stackView.spacing = LocalConstant.Layout.contentStackSpacing
        stackView.addArrangedSubview(topControlsContainer)
        stackView.addArrangedSubview(rangeContainer)
        stackView.addArrangedSubview(legendView)
        stackView.setCustomSpacing(Constant.Constraint.Spacing.contentTallIntraVert, after: legendView)
        stackView.addArrangedSubview(binView)
        return stackView
    }()

    private lazy var topControlsContainer: HoundView = {
        let view = HoundView()
        view.addSubview(topControlsStackView)
        return view
    }()

    private lazy var topControlsStackView: HoundStackView = {
        let stackView = HoundStackView()
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.distribution = .fill
        stackView.spacing = Constant.Constraint.Spacing.contentIntraHori

        let leftControlsStackView: HoundStackView = {
            let stackView = HoundStackView()
            stackView.axis = .horizontal
            stackView.alignment = .center
            stackView.distribution = .fill
            stackView.spacing = Constant.Constraint.Spacing.contentIntraHori
            stackView.addArrangedSubview(binSizeButton)
            return stackView
        }()

        let topControlsSpacerView: HoundView = {
            let view = HoundView()
            return view
        }()

        let rightControlsStackView: HoundStackView = {
            let stackView = HoundStackView()
            stackView.axis = .horizontal
            stackView.alignment = .center
            stackView.distribution = .fill
            stackView.spacing = Constant.Constraint.Spacing.contentTightIntraHori
            stackView.addArrangedSubview(filterSortControlsView)
            return stackView
        }()

        stackView.addArrangedSubview(leftControlsStackView)
        stackView.addArrangedSubview(topControlsSpacerView)
        stackView.addArrangedSubview(rightControlsStackView)
        return stackView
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
        let view = LogsFilterSortControlsView()
        return view
    }()

    private lazy var rangeContainer: HoundView = {
        let view = HoundView()
        view.addSubview(rangeStack)
        return view
    }()

    private lazy var rangeStack: HoundStackView = {
        let stackView = HoundStackView()
        stackView.axis = .vertical
        stackView.spacing = LocalConstant.Layout.rangeStackSpacing
        stackView.addArrangedSubview(rangeLabel)
        stackView.addArrangedSubview(rangeDescriptionLabel)
        return stackView
    }()
    // Keep a strong reference so overlapping animations can be cancelled cleanly when the bin size toggles rapidly.
    private var rangeVisibilityAnimator: UIViewPropertyAnimator?
    private var rangeContainerCollapsedHeightConstraint: Constraint?
    private var rangeLabelHeightConstraint: Constraint?
    private var rangeDescriptionHeightConstraint: Constraint?
    private var isRangeContainerCollapsed = false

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

    private let legendView = StatsLegendView()
    private let binView: StatsBinView = StatsBinView(huggingPriority: UILayoutPriority.required.rawValue, compressionResistancePriority: UILayoutPriority.required.rawValue)

    // MARK: - Overrides

    override func addSubViews() {
        super.addSubViews()
        addSubview(contentStack)
    }

    override func setupConstraints() {
        super.setupConstraints()

        contentStack.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(LocalConstant.Layout.contentInsets.top)
            make.leading.trailing.equalToSuperview()
            make.bottom.equalToSuperview().inset(LocalConstant.Layout.contentInsets.bottom)
        }

        topControlsStackView.snp.makeConstraints { make in
            make.height.equalTo(Constant.Constraint.Button.regularHeight(for: self))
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
            make.height.equalTo(Constant.Constraint.Button.regularHeight(for: self))
            // Keep the control at least square so the drop-down chevron and text never clip
            binSizeButtonMinimumWidthConstraint = make.width
                .greaterThanOrEqualTo(binSizeButton.snp.height)
                .constraint
        }

        filterSortControlsView.snp.makeConstraints { make in
            make.height.equalTo(Constant.Constraint.Button.regularHeight(for: self))
        }

        rangeStack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(
                top: 0.0,
                left: LocalConstant.Layout.contentInsets.left,
                bottom: 0.0,
                right: LocalConstant.Layout.contentInsets.right
            ))
        }

        rangeContainer.snp.makeConstraints { make in
            rangeContainerCollapsedHeightConstraint = make.height.equalTo(0.0).constraint
        }
        rangeContainerCollapsedHeightConstraint?.deactivate()

        legendView.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview()
        }

        binView.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview()
            make.height.greaterThanOrEqualTo(StatsBinView.LocalConstant.Layout.minimumHeight)
        }

        rangeLabel.snp.makeConstraints { make in
            rangeLabelHeightConstraint = make.height.equalTo(
                Constant.Constraint.Input.textFieldHeight(for: self)
            ).constraint
        }

        rangeDescriptionLabel.snp.makeConstraints { make in
            rangeDescriptionHeightConstraint = make.height.equalTo(
                Constant.Visual.Font.tertiaryRegularLabel.lineHeight
            ).constraint
        }

        contentStack.setCustomSpacing(Constant.Constraint.Spacing.contentIntraVert, after: legendView)
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        HintBubbleManager.shared.updatePosition(.statsCycleBins)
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

        binView.onRequestOlderBreakdowns = { [weak self] in
            self?.onRequestOlderAggregatedData?()
        }

        binView.onVisibleBreakdownsChange = { [weak self] breakdowns in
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
        viewModel: StatsBinView.ViewModel,
        animated: Bool,
        focusOnActiveContent: Bool = true
    ) {
        binView.update(
            viewModel: viewModel,
            animated: animated,
            focusOnActiveContent: focusOnActiveContent
        )
    }

    func prependAggregatedBreakdowns(_ breakdowns: [StatsDailyBreakdown]) {
        binView.prepend(breakdowns: breakdowns)
    }

    func completeAggregatedLoad(hasMore: Bool) {
        binView.completeLoadingOlderData(hasMore: hasMore)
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
        updateRangeContentVisibility(collapsed: isRangeContainerCollapsed, isTransitioning: false)
    }

    func showBinSizeHintBubble() {
        HintBubbleManager.shared.showIfNeeded(
            .statsCycleBins,
            for: binSizeButton,
            style: .blue,
            dismiss: .tapAnywhere,
            placement: .below
        )
    }

    func hideBinSizeHintBubble(animated: Bool) {
        HintBubbleManager.shared.hide(.statsCycleBins, animated: animated)
    }

    func scrollAggregatedToActive(animated: Bool) {
        binView.scrollToActiveEntry(animated: animated)
    }

    func focusOnActiveContent(animated: Bool) {
        binView.scrollToActiveEntry(animated: animated)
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

        HintBubbleManager.shared.hide(.statsCycleBins, animated: true)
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
        // Range selection is only meaningful for hourly bins; collapse the entire section otherwise.
        // Hourly bins support custom ranges; other bin sizes always reflect the aggregated window so the selector should stay hidden.
        let shouldShowRange = selectedBinSize == .hourly
        let isCurrentlyVisible = isRangeContainerCollapsed == false
        let shouldAnimate = animated && window != nil

        rangeVisibilityAnimator?.stopAnimation(true)
        rangeVisibilityAnimator = nil

        guard shouldAnimate else {
            applyRangeVisibilityState(shouldShowRange: shouldShowRange)
            layoutIfNeeded()
            return
        }

        guard shouldShowRange != isCurrentlyVisible else {
            applyRangeVisibilityState(shouldShowRange: shouldShowRange)
            layoutIfNeeded()
            return
        }

        rangeContainer.isHidden = false

        if shouldShowRange == false {
            dropDownManager.hide(identifier: .range, animated: false)
        }

        prepareForAnimatedRangeTransition(shouldShowRange: shouldShowRange)
        layoutIfNeeded()

        let animator = UIViewPropertyAnimator(
            duration: Constant.Visual.Animation.moveMultipleElements,
            dampingRatio: Constant.Visual.Animation.defaultSpringDamping
        )

        animator.addAnimations { [weak self] in
            guard let self else { return }
            performAnimatedRangeTransition(shouldShowRange: shouldShowRange)
            layoutIfNeeded()
        }

        animator.addCompletion { [weak self] _ in
            guard let self else { return }
            rangeVisibilityAnimator = nil
            applyRangeVisibilityState(shouldShowRange: shouldShowRange)
        }

        rangeVisibilityAnimator = animator
        animator.startAnimation()
    }

    private func applyRangeVisibilityState(shouldShowRange: Bool) {
        updateRangeSpacing(collapsed: shouldShowRange == false, isTransitioning: false)
        rangeContainer.isHidden = false
        setRangeContainerCollapsed(shouldShowRange == false, isTransitioning: false)
        if shouldShowRange == false {
            dropDownManager.hide(identifier: .range, animated: false)
        }
    }

    private func prepareForAnimatedRangeTransition(shouldShowRange: Bool) {
        if shouldShowRange {
            updateRangeSpacing(collapsed: true, isTransitioning: true)
            setRangeContainerCollapsed(true, isTransitioning: true)
        }
        else {
            updateRangeSpacing(collapsed: false, isTransitioning: true)
            setRangeContainerCollapsed(false, isTransitioning: true)
        }
    }

    private func performAnimatedRangeTransition(shouldShowRange: Bool) {
        if shouldShowRange {
            updateRangeSpacing(collapsed: false, isTransitioning: true)
            setRangeContainerCollapsed(false, isTransitioning: true)
        }
        else {
            updateRangeSpacing(collapsed: true, isTransitioning: true)
            setRangeContainerCollapsed(true, isTransitioning: true)
        }
    }

    private func updateRangeSpacing(collapsed: Bool, isTransitioning: Bool) {
        let targetContentSpacing: CGFloat
        if collapsed {
            targetContentSpacing = isTransitioning ? LocalConstant.Layout.collapsedTransitionContentSpacing : LocalConstant.Layout.collapsedContentSpacing
        }
        else {
            targetContentSpacing = LocalConstant.Layout.contentStackSpacing
        }
        contentStack.setCustomSpacing(targetContentSpacing, after: topControlsStackView)

        let targetRangeStackSpacing = collapsed ? LocalConstant.Layout.collapsedRangeStackSpacing : LocalConstant.Layout.rangeStackSpacing
        rangeStack.spacing = targetRangeStackSpacing
        rangeStack.setCustomSpacing(targetRangeStackSpacing, after: rangeLabel)
    }

    private func setRangeContainerCollapsed(_ collapsed: Bool, isTransitioning: Bool) {
        isRangeContainerCollapsed = collapsed

        if collapsed {
            rangeContainerCollapsedHeightConstraint?.activate()
        }
        else {
            rangeContainerCollapsedHeightConstraint?.deactivate()
        }

        updateRangeContentConstraints(collapsed: collapsed)
        updateRangeContentVisibility(collapsed: collapsed, isTransitioning: isTransitioning)

        rangeContainer.isUserInteractionEnabled = collapsed == false
    }

    private func updateRangeContentConstraints(collapsed: Bool) {
        if collapsed {
            rangeLabelHeightConstraint?.deactivate()
            rangeDescriptionHeightConstraint?.deactivate()
        }
        else {
            rangeLabelHeightConstraint?.activate()
            rangeDescriptionHeightConstraint?.activate()
        }
    }

    private func updateRangeContentVisibility(collapsed: Bool, isTransitioning: Bool) {
        let shouldHideContent = collapsed && isTransitioning == false
        let targetAlpha: CGFloat = collapsed ? 0.0 : 1.0

        rangeLabel.alpha = targetAlpha
        rangeLabel.isHidden = shouldHideContent

        let descriptionHasContent = (rangeDescriptionLabel.text?.isEmpty == false)
        if descriptionHasContent {
            rangeDescriptionLabel.alpha = targetAlpha
            rangeDescriptionLabel.isHidden = shouldHideContent
        }
        else {
            rangeDescriptionLabel.alpha = 0.0
            rangeDescriptionLabel.isHidden = true
        }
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
