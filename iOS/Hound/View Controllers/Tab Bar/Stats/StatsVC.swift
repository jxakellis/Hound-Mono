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

final class StatsVC: HoundViewController {
    // MARK: - Local Constant

    private enum LocalConstant {
        enum Analytics {
            static let initialDailyCount = 30
            static let additionalDailyCount = 30
            static let initialWeeklyCount = 26
            static let additionalWeeklyCount = 26
            static let initialMonthlyCount = 24
            static let additionalMonthlyCount = 24
        }
    }

    // MARK: - State

    private struct AggregatedState {
        var breakdowns: [StatsDailyBreakdown]
    }

    // MARK: - Properties

    weak var delegate: StatsVCDelegate?

    private var dogManager: DogManager = LocalConfiguration.globalDogManager ?? DogManager()
    private var selectedRange: StatsTimeRange = .pastWeek
    private var selectedBinSize: StatsBinSize = .daily
    private var analyticsProvider: StatsAnalyticsProvider?
    private var analyticsCalendar: Calendar = Calendar.user
    private var aggregatedStates: [StatsBinSize: AggregatedState] = [:]
    private var performedInitialScroll: [StatsBinSize: Bool] = [:]
    private var isLoadingOlderAggregated = false

    private let managerView = StatsManagerView()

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
            self?.selectedRange = range
            self?.reloadHourlyBins()
        }
        managerView.onRequestOlderAggregatedData = { [weak self] in
            self?.loadMoreAggregatedData()
        }
        managerView.setSelectedBinSize(selectedBinSize)

        reloadAnalytics()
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
        let provider = StatsAnalyticsProvider(dogManager: dogManager, calendar: analyticsCalendar)
        analyticsProvider = provider
        aggregatedStates = [:]
        performedInitialScroll = [:]
        managerView.setSelectedBinSize(selectedBinSize)

        if selectedBinSize != .hourly {
            displayAggregated(binSize: selectedBinSize, provider: provider, referenceDate: referenceDate, shouldScroll: true)
        }
        else {
            managerView.updateLegend(entries: [])
        }

        reloadHourlyBins(referenceDate: referenceDate, provider: provider)
    }

    private func reloadHourlyBins(referenceDate: Date = Date(), provider: StatsAnalyticsProvider? = nil) {
        let resolvedProvider = provider ?? StatsAnalyticsProvider(dogManager: dogManager, calendar: analyticsCalendar)
        let timezone = UserConfiguration.timeZone
        let bins = resolvedProvider.hourlyBins(range: selectedRange, referenceDate: referenceDate)

        let startOfDay = analyticsCalendar.startOfDay(for: referenceDate)
        let rows: [StatsHourlyBinsView.Row] = bins.map { bin in
            let startHourDate = analyticsCalendar.date(bySettingHour: bin.hour, minute: 0, second: 0, of: startOfDay) ?? startOfDay
            let endHourDate = analyticsCalendar.date(byAdding: .hour, value: 1, to: startHourDate) ?? startOfDay
            let startText = startHourDate.houndFormatted(.formatStyle(date: .omitted, time: .shortened), displayTimeZone: timezone)
            let endText = endHourDate.houndFormatted(.formatStyle(date: .omitted, time: .shortened), displayTimeZone: timezone)
            let title = "\(startText) – \(endText)"
            return StatsHourlyBinsView.Row(title: title, count: bin.count)
        }

        let viewModel = StatsHourlyBinsView.ViewModel(
            selectedRange: selectedRange,
            availableRanges: StatsTimeRange.allCases,
            rangeDescription: selectedRange.description,
            rows: rows
        )
        managerView.updateHourly(viewModel: viewModel)

        if selectedBinSize == .hourly {
            performInitialScrollIfNeeded(for: .hourly, animated: false)
        }
    }

    private func displayAggregated(binSize: StatsBinSize, provider: StatsAnalyticsProvider, referenceDate: Date, shouldScroll: Bool) {
        let state = ensureAggregatedState(for: binSize, provider: provider, referenceDate: referenceDate)
        let viewModel = StatsDailyCountsView.ViewModel(
            breakdowns: state.breakdowns,
            displayTimeZone: UserConfiguration.timeZone,
            calendar: analyticsCalendar,
            binSize: binSize
        )
        managerView.updateAggregated(viewModel: viewModel)
        updateLegend(with: state.breakdowns)
        managerView.completeAggregatedLoad(hasMore: true)

        if shouldScroll {
            performInitialScrollIfNeeded(for: binSize, animated: false)
        }
    }

    private func handleBinSizeChange(_ binSize: StatsBinSize) {
        guard selectedBinSize != binSize else { return }
        selectedBinSize = binSize

        switch binSize {
        case .hourly:
            managerView.updateLegend(entries: [])
            performInitialScrollIfNeeded(for: .hourly, animated: true)
        case .daily, .weekly, .monthly:
            guard let provider = analyticsProvider else {
                reloadAnalytics()
                return
            }
            displayAggregated(binSize: binSize, provider: provider, referenceDate: Date(), shouldScroll: true)
        }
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
        defer { isLoadingOlderAggregated = false }

        let referenceDate = previousReferenceDate(for: selectedBinSize, before: earliestBreakdown.date)
        let newBreakdowns = provider.aggregatedBreakdowns(binSize: selectedBinSize, count: additionalCount, referenceDate: referenceDate)
        guard newBreakdowns.isEmpty == false else {
            managerView.completeAggregatedLoad(hasMore: false)
            return
        }

        state.breakdowns.insert(contentsOf: newBreakdowns, at: 0)
        aggregatedStates[selectedBinSize] = state
        managerView.prependAggregatedBreakdowns(newBreakdowns)
        updateLegend(with: state.breakdowns)
        managerView.completeAggregatedLoad(hasMore: true)
    }

    // MARK: - Helpers

    private func ensureAggregatedState(for binSize: StatsBinSize, provider: StatsAnalyticsProvider, referenceDate: Date) -> AggregatedState {
        if let state = aggregatedStates[binSize] {
            return state
        }

        let count = initialAggregatedCount(for: binSize)
        let breakdowns = provider.aggregatedBreakdowns(binSize: binSize, count: count, referenceDate: referenceDate)
        let state = AggregatedState(breakdowns: breakdowns)
        aggregatedStates[binSize] = state
        return state
    }

    private func updateLegend(with breakdowns: [StatsDailyBreakdown]) {
        var uniqueActionTypes: [Int: LogActionType] = [:]
        for segment in breakdowns.flatMap({ $0.segments }) {
            uniqueActionTypes[segment.logActionType.logActionTypeId] = segment.logActionType
        }

        let sortedActionTypes = uniqueActionTypes.values.sorted { lhs, rhs in
            if lhs.sortOrder != rhs.sortOrder {
                return lhs.sortOrder < rhs.sortOrder
            }
            return lhs.logActionTypeId < rhs.logActionTypeId
        }

        let entries = sortedActionTypes.map { type in
            StatsLegendView.Entry(
                title: type.convertToReadableName(customActionName: nil, includeMatchingEmoji: true),
                color: type.statsColor
            )
        }

        managerView.updateLegend(entries: entries)
    }

    private func performInitialScrollIfNeeded(for binSize: StatsBinSize, animated: Bool) {
        guard performedInitialScroll[binSize] != true else { return }

        switch binSize {
        case .hourly:
            managerView.focusOnActiveContent(animated: animated)
        case .daily, .weekly, .monthly:
            managerView.scrollAggregatedToLatest(animated: animated)
        }

        performedInitialScroll[binSize] = true
    }

    private func previousReferenceDate(for binSize: StatsBinSize, before startDate: Date) -> Date {
        switch binSize {
        case .daily:
            return analyticsCalendar.date(byAdding: .day, value: -1, to: startDate) ?? startDate
        case .weekly:
            return analyticsCalendar.date(byAdding: .weekOfYear, value: -1, to: startDate) ?? startDate
        case .monthly:
            return analyticsCalendar.date(byAdding: .month, value: -1, to: startDate) ?? startDate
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
        case .monthly:
            return LocalConstant.Analytics.initialMonthlyCount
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
        case .monthly:
            return LocalConstant.Analytics.additionalMonthlyCount
        case .hourly:
            return 0
        }
    }

    // MARK: - Navigation

    func focusOnActiveSegment() {
        managerView.focusOnActiveContent(animated: true)
    }
}
