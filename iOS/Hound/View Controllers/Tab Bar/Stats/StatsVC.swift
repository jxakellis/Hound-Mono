//
//  StatsVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol StatsVCDelegate: AnyObject {
    func didUpdateDogManager(sender: Sender, dogManager: DogManager)
}

// TODO BUG when the stats view first opens, the StatsBinBarCells animate to the correct height. Instead, they should already be at the correct height and the user should not see this animation. Any layout passes during setup should not be animated (we only animate on user changes, like scrolling, changing mode, etc..)

final class StatsVC: HoundViewController {
    // MARK: - Local Constant

    private enum LocalConstant {
        enum Analytics {
            static let initialDailyCount = 30
            static let additionalDailyCount = 30
            static let initialWeeklyCount = 26
            static let additionalWeeklyCount = 26
            static let futureDailyCount = 14
            static let futureWeeklyCount = 8
        }
    }

    // MARK: - State

    private struct AggregatedState {
        var breakdowns: [StatsDailyBreakdown]
        var activeDate: Date
    }

    // MARK: - Properties

    weak var delegate: StatsVCDelegate?

    private var dogManager: DogManager = LocalConfiguration.globalDogManager ?? DogManager()
    private var selectedRange: StatsTimeRange = .pastWeek
    private var selectedBinSize: StatsBinSize = .daily
    private var analyticsProvider: StatsAnalyticsProvider?
    private var analyticsCalendar: Calendar = Calendar.user
    // Cache per-bin breakdowns so switching between hourly/daily/weekly feels instant
    private var aggregatedStates: [StatsBinSize: AggregatedState] = [:]
    private var performedInitialScroll: [StatsBinSize: Bool] = [:]
    private var isLoadingOlderAggregated = false
    private var shouldAnimateLegendNextUpdate = false
    private let logsFilterConfiguration: LogsFilterConfiguration = .withoutTimeRange
    private let logsSortConfiguration: LogsSortConfiguration = .default
    private var storedLogsFilter: LogsFilter = .init(dogManagerForDogUUIDs: DogManager())
    var logsFilter: LogsFilter {
        get { storedLogsFilter }
        set {
            storedLogsFilter = logsFilterConfiguration.sanitizedCopy(from: newValue)
            storedLogsFilter.dogManagerForDogUUIDs = dogManager
            applyFilterSortControlsState(animated: true)

            guard viewIfLoaded?.window != nil else {
                analyticsNeedsReloadOnAppear = true
                return
            }

            reloadAnalytics()
        }
    }

    private var storedLogsSort: LogsSort = .init()
    var logsSort: LogsSort {
        get { storedLogsSort }
        set {
            storedLogsSort = logsSortConfiguration.sanitizedCopy(from: newValue)
            applyFilterSortControlsState(animated: true)

            guard viewIfLoaded?.window != nil else {
                analyticsNeedsReloadOnAppear = true
                return
            }

            reloadAnalytics()
        }
    }

    // Queue a refresh when filters change while the view is off-screen so we avoid redundant work in viewWillAppear.
    private var analyticsNeedsReloadOnAppear = false

    private let managerView = StatsManagerView()
    private var latestTotalLogsForBinSizeHint: Int = 0
    private var shouldShowBinSizeHintBubbleOnAppear = false
    private var pendingBinSizeHintBubbleTask: DispatchWorkItem?

    // MARK: - Setup

    func setup(delegate: StatsVCDelegate) {
        self.delegate = delegate
    }

    // MARK: - Overrides

    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        title = "Stats"

        managerView.onBinSizeChange = { [weak self] binSize in
            self?.handleBinSizeChange(binSize)
        }
        managerView.onRangeChange = { [weak self] range in
            guard let self else { return }
            selectedRange = range
            guard let provider = analyticsProvider else {
                reloadAnalytics()
                return
            }
            shouldAnimateLegendNextUpdate = true
            displayHourly(
                range: range,
                provider: provider,
                referenceDate: Date(),
                shouldScroll: true,
                animated: false,
                focusOnActiveContent: false
            )
        }
        managerView.onRequestOlderAggregatedData = { [weak self] in
            self?.loadMoreAggregatedData()
        }
        managerView.onVisibleBreakdownsChange = { [weak self] breakdowns in
            self?.updateLegend(with: breakdowns)
        }
        managerView.configureFilterSortControls(
            delegate: self,
            filterConfiguration: logsFilterConfiguration,
            sortConfiguration: logsSortConfiguration
        )
        managerView.setSelectedBinSize(selectedBinSize, animated: false)
        applyFilterSortControlsState(animated: false)

        reloadAnalytics()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        if analyticsNeedsReloadOnAppear {
            reloadAnalytics()
            analyticsNeedsReloadOnAppear = false
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        if shouldShowBinSizeHintBubbleOnAppear,
           latestTotalLogsForBinSizeHint > 0,
           HintBubbleManager.shared.hasShown(.statsCycleBins) == false {
            scheduleBinSizeHintBubblePresentation()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)

        pendingBinSizeHintBubbleTask?.cancel()
        pendingBinSizeHintBubbleTask = nil
        if HintBubbleManager.shared.hasShown(.statsCycleBins) == false,
           latestTotalLogsForBinSizeHint > 0 {
            shouldShowBinSizeHintBubbleOnAppear = true
        }
        managerView.hideBinSizeHintBubble(animated: animated)
    }

    override func addSubViews() {
        super.addSubViews()
        view.addSubview(managerView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        managerView.snp.makeConstraints { make in
            make.edges.equalTo(view.safeAreaLayoutGuide)
        }
    }

    override func didUpdateUserTimeZone() {
        super.didUpdateUserTimeZone()
        reloadAnalytics()
    }

    // MARK: - Dog Manager

    func setDogManager(sender: Sender, dogManager: DogManager) {
        self.dogManager = dogManager
        storedLogsFilter.dogManagerForDogUUIDs = dogManager
        reloadAnalytics()

        if (sender.lastLocation is MainTabBarController) == false {
            delegate?.didUpdateDogManager(
                sender: Sender(source: sender, lastLocation: self),
                dogManager: dogManager
            )
        }
    }

    // MARK: - Analytics

    private func reloadAnalytics() {
        analyticsCalendar = Calendar.user
        let referenceDate = Date()
        storedLogsFilter.dogManagerForDogUUIDs = dogManager
        let analyticsFilter = logsFilterConfiguration.sanitizedCopy(from: storedLogsFilter)
        analyticsFilter.dogManagerForDogUUIDs = dogManager
        storedLogsFilter = analyticsFilter

        let analyticsSort = logsSortConfiguration.sanitizedCopy(from: storedLogsSort)
        storedLogsSort = analyticsSort

        // Recreate the analytics provider each time so downstream caches (filters, evaluators, etc.) reflect the latest dog
        // selection and sanitization rules before we invalidate the local state below.
        let provider = StatsAnalyticsProvider(
            dogManager: dogManager,
            calendar: analyticsCalendar,
            filter: analyticsFilter,
            sort: analyticsSort
        )
        analyticsProvider = provider
        aggregatedStates = [:]
        performedInitialScroll = [:]
        managerView.setSelectedBinSize(selectedBinSize, animated: false)
        managerView.updateRangeSelection(
            selectedRange: selectedRange,
            availableRanges: StatsTimeRange.allCases,
            totalLogs: 0
        )
        applyFilterSortControlsState(animated: false)
        displayCounts(
            for: selectedBinSize,
            provider: provider,
            referenceDate: referenceDate,
            shouldScroll: true,
            animated: false
        )
        analyticsNeedsReloadOnAppear = false
    }

    private func displayCounts(
        for binSize: StatsBinSize,
        provider: StatsAnalyticsProvider,
        referenceDate: Date,
        shouldScroll: Bool,
        animated: Bool,
        focusOnActiveContent: Bool = true
    ) {
        shouldAnimateLegendNextUpdate = animated
        switch binSize {
        case .hourly:
            displayHourly(
                range: selectedRange,
                provider: provider,
                referenceDate: referenceDate,
                shouldScroll: shouldScroll,
                animated: animated,
                focusOnActiveContent: focusOnActiveContent
            )
        case .daily, .weekly:
            displayAggregated(
                binSize: binSize,
                provider: provider,
                referenceDate: referenceDate,
                shouldScroll: shouldScroll,
                animated: animated,
                focusOnActiveContent: focusOnActiveContent
            )
        }
    }

    private func displayHourly(
        range: StatsTimeRange,
        provider: StatsAnalyticsProvider,
        referenceDate: Date,
        shouldScroll: Bool,
        animated: Bool,
        focusOnActiveContent: Bool
    ) {
        let breakdowns = provider.hourlyBreakdowns(range: range, referenceDate: referenceDate)
        let activeDate = normalizedAnchorDate(for: .hourly, referenceDate: referenceDate)
        let totalLogs = breakdowns.reduce(into: 0) { partialResult, breakdown in
            partialResult += breakdown.totalCount
        }
        let viewModel = StatsBinView.ViewModel(
            breakdowns: breakdowns,
            displayTimeZone: UserConfiguration.timeZone,
            calendar: analyticsCalendar,
            binSize: .hourly,
            activeDate: activeDate
        )
        managerView.updateAggregated(
            viewModel: viewModel,
            animated: animated,
            focusOnActiveContent: focusOnActiveContent
        )
        managerView.completeAggregatedLoad(hasMore: false)
        managerView.updateRangeSelection(
            selectedRange: range,
            availableRanges: StatsTimeRange.allCases,
            totalLogs: totalLogs
        )
        updateBinSizeHintBubbleEligibility(totalLogs: totalLogs)

        if shouldScroll && focusOnActiveContent {
            performInitialScrollIfNeeded(for: .hourly, animated: false)
        }
    }

    private func displayAggregated(
        binSize: StatsBinSize,
        provider: StatsAnalyticsProvider,
        referenceDate: Date,
        shouldScroll: Bool,
        animated: Bool,
        focusOnActiveContent: Bool
    ) {
        // Pre-populate a few future bins so the bar chart doesn't abruptly re-layout when a new day/week arrives
        let futureCount = futurePlaceholderCount(for: binSize)
        let state = ensureAggregatedState(
            for: binSize,
            provider: provider,
            referenceDate: referenceDate,
            futureCount: futureCount
        )
        let viewModel = StatsBinView.ViewModel(
            breakdowns: state.breakdowns,
            displayTimeZone: UserConfiguration.timeZone,
            calendar: analyticsCalendar,
            binSize: binSize,
            activeDate: state.activeDate
        )
        managerView.updateAggregated(
            viewModel: viewModel,
            animated: animated,
            focusOnActiveContent: focusOnActiveContent
        )
        let totalLogs = state.breakdowns.reduce(into: 0) { partialResult, breakdown in
            partialResult += max(breakdown.totalCount, 0)
        }
        managerView.updateRangeSelection(
            selectedRange: selectedRange,
            availableRanges: StatsTimeRange.allCases,
            totalLogs: totalLogs
        )
        updateBinSizeHintBubbleEligibility(totalLogs: totalLogs)
        managerView.completeAggregatedLoad(hasMore: true)

        if shouldScroll && focusOnActiveContent {
            performInitialScrollIfNeeded(for: binSize, animated: false)
        }
    }

    private func handleBinSizeChange(_ binSize: StatsBinSize) {
        guard selectedBinSize != binSize else { return }
        selectedBinSize = binSize

        guard let provider = analyticsProvider else {
            reloadAnalytics()
            return
        }
        displayCounts(
            for: binSize,
            provider: provider,
            referenceDate: Date(),
            shouldScroll: true,
            animated: true
        )
    }

    private func loadMoreAggregatedData() {
        guard selectedBinSize != .hourly else { return }
        guard isLoadingOlderAggregated == false else { return }
        guard var state = aggregatedStates[selectedBinSize], let provider = analyticsProvider else {
            managerView.completeAggregatedLoad(hasMore: false)
            return
        }
        guard let earliestBreakdown = state.breakdowns.first else {
            managerView.completeAggregatedLoad(hasMore: false)
            return
        }

        let additionalCount = additionalAggregatedCount(for: selectedBinSize)
        guard additionalCount > 0 else {
            managerView.completeAggregatedLoad(hasMore: false)
            return
        }

        isLoadingOlderAggregated = true
        // The load is synchronous, but guard against future refactors by always clearing the flag.
        defer { isLoadingOlderAggregated = false }

        // Walk backward from the current earliest bucket so we request the exact window that precedes the visible data without
        // re-downloading overlapping bins.
        let referenceDate = previousReferenceDate(for: selectedBinSize, before: earliestBreakdown.date)
        let newBreakdowns = provider.aggregatedBreakdowns(
            binSize: selectedBinSize,
            count: additionalCount,
            referenceDate: referenceDate,
            futureBinCount: 0
        )
        guard newBreakdowns.isEmpty == false else {
            managerView.completeAggregatedLoad(hasMore: false)
            return
        }

        let uniqueBreakdowns = deduplicatedBreakdowns(newBreakdowns, existing: state.breakdowns, binSize: selectedBinSize)
        guard uniqueBreakdowns.isEmpty == false else {
            aggregatedStates[selectedBinSize] = state
            managerView.completeAggregatedLoad(hasMore: false)
            return
        }

        state.breakdowns.insert(contentsOf: uniqueBreakdowns, at: 0)
        aggregatedStates[selectedBinSize] = state
        managerView.prependAggregatedBreakdowns(uniqueBreakdowns)
        managerView.completeAggregatedLoad(hasMore: true)
    }

    // MARK: - Helpers

    private func ensureAggregatedState(
        for binSize: StatsBinSize,
        provider: StatsAnalyticsProvider,
        referenceDate: Date,
        futureCount: Int
    ) -> AggregatedState {
        let anchorDate = normalizedAnchorDate(for: binSize, referenceDate: referenceDate)

        if var state = aggregatedStates[binSize] {
            if state.activeDate != anchorDate {
                // Keep the cached data aligned to the latest anchor so placeholder bins stay in sync with the active day/week
                // and avoid jitter when the user's time zone or calendar changes while the view is visible.
                state.activeDate = anchorDate
                state.breakdowns = extendBreakdownsWithFuturePlaceholders(state.breakdowns, binSize: binSize, activeDate: anchorDate)
                aggregatedStates[binSize] = state
            }
            return state
        }

        let count = initialAggregatedCount(for: binSize)
        var breakdowns = provider.aggregatedBreakdowns(
            binSize: binSize,
            count: count,
            referenceDate: referenceDate,
            futureBinCount: futureCount
        )
        breakdowns = extendBreakdownsWithFuturePlaceholders(breakdowns, binSize: binSize, activeDate: anchorDate)
        let state = AggregatedState(breakdowns: breakdowns, activeDate: anchorDate)
        aggregatedStates[binSize] = state
        return state
    }

    private func updateLegend(with breakdowns: [StatsDailyBreakdown]) {
        defer { shouldAnimateLegendNextUpdate = false }

        let segments = breakdowns.flatMap { $0.segments }
        guard segments.isEmpty == false else {
            managerView.updateLegend(entries: [], animated: shouldAnimateLegendNextUpdate)
            return
        }

        var countsByActionType: [Int: (type: LogActionType, count: Int)] = [:]
        for segment in segments {
            let typeId = segment.logActionType.logActionTypeId
            let sanitizedCount = max(segment.count, 0)

            if let existing = countsByActionType[typeId] {
                countsByActionType[typeId] = (existing.type, existing.count + sanitizedCount)
            }
            else {
                countsByActionType[typeId] = (segment.logActionType, sanitizedCount)
            }
        }

        let sortedTypeCounts = countsByActionType.values.sorted { lhs, rhs in
            if lhs.count != rhs.count {
                return lhs.count > rhs.count
            }
            if lhs.type.sortOrder != rhs.type.sortOrder {
                return lhs.type.sortOrder < rhs.type.sortOrder
            }
            return lhs.type.logActionTypeId < rhs.type.logActionTypeId
        }

        let entries = sortedTypeCounts.map { item in
            StatsLegendView.Entry(
                title: item.type.convertToReadableName(customActionName: nil, includeMatchingEmoji: true),
                color: item.type.statsColor,
                count: item.count
            )
        }

        managerView.updateLegend(entries: entries, animated: shouldAnimateLegendNextUpdate)
    }

    private func updateBinSizeHintBubbleEligibility(totalLogs: Int) {
        latestTotalLogsForBinSizeHint = max(totalLogs, 0)

        guard HintBubbleManager.shared.hasShown(.statsCycleBins) == false else {
            shouldShowBinSizeHintBubbleOnAppear = false
            pendingBinSizeHintBubbleTask?.cancel()
            pendingBinSizeHintBubbleTask = nil
            return
        }

        guard latestTotalLogsForBinSizeHint > 0 else {
            pendingBinSizeHintBubbleTask?.cancel()
            pendingBinSizeHintBubbleTask = nil
            shouldShowBinSizeHintBubbleOnAppear = false
            managerView.hideBinSizeHintBubble(animated: true)
            return
        }

        if viewIfLoaded?.window != nil, MainTabBarController.isDisplayingTab(.stats) {
            scheduleBinSizeHintBubblePresentation()
        }
        else {
            shouldShowBinSizeHintBubbleOnAppear = true
        }
    }

    private func scheduleBinSizeHintBubblePresentation() {
        shouldShowBinSizeHintBubbleOnAppear = false

        pendingBinSizeHintBubbleTask?.cancel()

        let task = DispatchWorkItem { [weak self] in
            guard let self else { return }

            guard self.latestTotalLogsForBinSizeHint > 0 else { return }
            guard HintBubbleManager.shared.hasShown(.statsCycleBins) == false else { return }

            guard self.viewIfLoaded?.window != nil else {
                self.shouldShowBinSizeHintBubbleOnAppear = true
                return
            }

            guard MainTabBarController.isDisplayingTab(.stats) else {
                self.shouldShowBinSizeHintBubbleOnAppear = true
                return
            }

            self.managerView.showBinSizeHintBubble()
        }

        pendingBinSizeHintBubbleTask = task

        DispatchQueue.main.asyncAfter(
            deadline: .now() + Constant.Visual.HintBubble.showDelay,
            execute: task
        )
    }

    private func normalizedAnchorDate(for binSize: StatsBinSize, referenceDate: Date) -> Date {
        switch binSize {
        case .hourly:
            var components = analyticsCalendar.dateComponents([.year, .month, .day, .hour], from: referenceDate)
            components.minute = 0
            components.second = 0
            components.nanosecond = 0
            return analyticsCalendar.date(from: components) ?? referenceDate
        case .daily:
            return analyticsCalendar.startOfDay(for: referenceDate)
        case .weekly:
            return analyticsCalendar.startOfWeek(for: referenceDate, firstWeekday: StatsConstant.Week.firstWeekday)
        }
    }

    private func futurePlaceholderCount(for binSize: StatsBinSize) -> Int {
        switch binSize {
        case .daily:
            return LocalConstant.Analytics.futureDailyCount
        case .weekly:
            return LocalConstant.Analytics.futureWeeklyCount
        case .hourly:
            return 0
        }
    }

    private func extendBreakdownsWithFuturePlaceholders(_ breakdowns: [StatsDailyBreakdown], binSize: StatsBinSize, activeDate: Date) -> [StatsDailyBreakdown] {
        guard breakdowns.isEmpty == false else { return breakdowns }

        let futureCount = futurePlaceholderCount(for: binSize)
        guard futureCount > 0 else { return breakdowns }

        var extended = breakdowns
        var comparisonCalendar = analyticsCalendar
        comparisonCalendar.firstWeekday = StatsConstant.Week.firstWeekday
        comparisonCalendar.minimumDaysInFirstWeek = 1

        for offset in 1 ... futureCount {
            guard let futureDate = analyticsCalendar.date(byAdding: binSize.calendarComponent, value: offset, to: activeDate) else { continue }
            let normalizedFuture = normalizedAnchorDate(for: binSize, referenceDate: futureDate)

            let alreadyIncluded = extended.contains { breakdown in
                switch binSize {
                case .hourly:
                    // Hourly placeholders ensure the collection view retains enough height when the range expands back out.
                    return comparisonCalendar.isDate(breakdown.date, equalTo: normalizedFuture, toGranularity: .hour)
                case .daily:
                    return comparisonCalendar.isDate(breakdown.date, inSameDayAs: normalizedFuture)
                case .weekly:
                    return comparisonCalendar.isDate(breakdown.date, equalTo: normalizedFuture, toGranularity: .weekOfYear)
                }
            }

            guard alreadyIncluded == false else { continue }

            let placeholder = StatsDailyBreakdown(date: normalizedFuture, totalCount: 0, segments: [])
            extended.append(placeholder)
        }

        extended.sort { $0.date < $1.date }
        return extended
    }

    private func performInitialScrollIfNeeded(for binSize: StatsBinSize, animated: Bool) {
        guard performedInitialScroll[binSize] != true else { return }

        switch binSize {
        case .hourly:
            // Hourly data can shift while the user watches, so jump straight to the active bar.
            managerView.focusOnActiveContent(animated: animated)
        case .daily, .weekly:
            managerView.scrollAggregatedToActive(animated: animated)
        }

        performedInitialScroll[binSize] = true
    }

    private func previousReferenceDate(for binSize: StatsBinSize, before startDate: Date) -> Date {
        switch binSize {
        case .daily:
            return analyticsCalendar.date(byAdding: .day, value: -1, to: startDate) ?? startDate
        case .weekly:
            return analyticsCalendar.date(byAdding: .weekOfYear, value: -1, to: startDate) ?? startDate
        case .hourly:
            return startDate
        }
    }

    private func initialAggregatedCount(for binSize: StatsBinSize) -> Int {
        switch binSize {
        case .daily:
            return LocalConstant.Analytics.initialDailyCount
        case .weekly:
            return LocalConstant.Analytics.initialWeeklyCount
        case .hourly:
            return 0
        }
    }

    private func additionalAggregatedCount(for binSize: StatsBinSize) -> Int {
        switch binSize {
        case .daily:
            return LocalConstant.Analytics.additionalDailyCount
        case .weekly:
            return LocalConstant.Analytics.additionalWeeklyCount
        case .hourly:
            return 0
        }
    }

    private func deduplicatedBreakdowns(
        _ breakdowns: [StatsDailyBreakdown],
        existing: [StatsDailyBreakdown],
        binSize: StatsBinSize
    ) -> [StatsDailyBreakdown] {
        guard breakdowns.isEmpty == false else { return [] }

        // Normalize every date to the bin's anchor so we can compare across calendars/time zones safely.
        var existingKeys = Set(existing.map { normalizedAnchorDate(for: binSize, referenceDate: $0.date) })
        var unique: [StatsDailyBreakdown] = []

        for breakdown in breakdowns {
            let normalizedDate = normalizedAnchorDate(for: binSize, referenceDate: breakdown.date)
            guard existingKeys.contains(normalizedDate) == false else { continue }
            existingKeys.insert(normalizedDate)
            unique.append(breakdown)
        }

        return unique
    }

    // MARK: - Navigation

    func focusOnActiveSegment() {
        managerView.focusOnActiveContent(animated: true)
    }

    private func applyFilterSortControlsState(animated: Bool) {
        managerView.updateFilterSortControls(filter: storedLogsFilter, sort: storedLogsSort, animated: animated)
    }
}

// MARK: - LogsFilterSortControlsViewDelegate

extension StatsVC: LogsFilterSortControlsViewDelegate {
    func didUpdateLogsFilter(logsFilter: LogsFilter) {
        self.logsFilter = logsFilter
    }

    func didUpdateLogsSort(logsSort: LogsSort) {
        self.logsSort = logsSort
    }

    func logsFilterSortControlsViewCurrentFilter(_ view: LogsFilterSortControlsView) -> LogsFilter {
        return storedLogsFilter
    }

    func logsFilterSortControlsViewCurrentSort(_ view: LogsFilterSortControlsView) -> LogsSort {
        return storedLogsSort
    }
}
