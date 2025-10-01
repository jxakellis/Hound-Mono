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
            static let dayCount = 30
        }
    }

    // MARK: - Properties

    weak var delegate: StatsVCDelegate?

    private var dogManager: DogManager = LocalConfiguration.globalDogManager ?? DogManager()
    private var selectedRange: StatsTimeRange = .pastWeek
    private var hasPerformedInitialScroll = false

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

        managerView.onSelectRange = { [weak self] in
            self?.presentRangeSelector()
        }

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
        hasPerformedInitialScroll = false
        reloadAnalytics()

        if (sender.lastLocation is MainTabBarController) == false {
            delegate?.didUpdateDogManager(
                sender: Sender(source: sender, lastLocation: self),
                dogManager: dogManager
            )
        }
    }

    // MARK: - Actions

    private func presentRangeSelector() {
        let alertController = UIAlertController(title: "Select Time Range", message: nil, preferredStyle: .actionSheet)

        for range in StatsTimeRange.allCases {
            let action = UIAlertAction(title: range.displayName, style: .default) { [weak self] _ in
                self?.selectedRange = range
                self?.reloadHourlyBins()
            }
            alertController.addAction(action)
        }

        alertController.addAction(UIAlertAction(title: "Cancel", style: .cancel))

        if let popover = alertController.popoverPresentationController {
            popover.sourceView = managerView.rangeButtonView
            popover.sourceRect = managerView.rangeButtonView.bounds
        }

        present(alertController, animated: true)
    }

    // MARK: - Analytics

    private func reloadAnalytics() {
        let calendar = Calendar.user
        let referenceDate = Date()
        let provider = StatsAnalyticsProvider(dogManager: dogManager, calendar: calendar)

        let dailyBreakdowns = provider.dailyBreakdowns(last: LocalConstant.Analytics.dayCount, referenceDate: referenceDate)
        let dailyViewModel = StatsDailyCountsView.ViewModel(
            breakdowns: dailyBreakdowns,
            displayTimeZone: UserConfiguration.timeZone
        )
        managerView.updateDaily(viewModel: dailyViewModel)
        updateLegend(with: dailyBreakdowns)

        if hasPerformedInitialScroll == false {
            managerView.scrollDailyToLatest(animated: false)
            hasPerformedInitialScroll = true
        }

        reloadHourlyBins(referenceDate: referenceDate, provider: provider)
    }

    private func reloadHourlyBins(referenceDate: Date = Date(), provider: StatsAnalyticsProvider? = nil) {
        let calendar = Calendar.user
        let timezone = UserConfiguration.timeZone
        let resolvedProvider = provider ?? StatsAnalyticsProvider(dogManager: dogManager, calendar: calendar)
        let bins = resolvedProvider.hourlyBins(range: selectedRange, referenceDate: referenceDate)

        let startOfDay = calendar.startOfDay(for: referenceDate)
        let rows: [StatsHourlyBinsView.Row] = bins.map { bin in
            let startHourDate = calendar.date(bySettingHour: bin.hour, minute: 0, second: 0, of: startOfDay) ?? startOfDay
            let endHourDate = calendar.date(byAdding: .hour, value: 1, to: startHourDate) ?? startHourDate
            let startText = startHourDate.houndFormatted(.formatStyle(date: .omitted, time: .shortened), displayTimeZone: timezone)
            let endText = endHourDate.houndFormatted(.formatStyle(date: .omitted, time: .shortened), displayTimeZone: timezone)
            let title = "\(startText) – \(endText)"
            return StatsHourlyBinsView.Row(title: title, count: bin.count)
        }

        let viewModel = StatsHourlyBinsView.ViewModel(
            rangeTitle: selectedRange.displayName,
            rangeDescription: selectedRange.description,
            rows: rows
        )
        managerView.updateHourly(viewModel: viewModel)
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

    // MARK: - Navigation

    func focusOnActiveSegment() {
        managerView.focusOnActiveSegment(animated: true)
    }
}
