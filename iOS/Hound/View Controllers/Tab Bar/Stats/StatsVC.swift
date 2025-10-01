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

// TODO add MARK statements
// TODO split into StatsVC and StatsManagerView

final class StatsVC: HoundViewController {
    private enum LocalConstant {
        enum Analytics {
            static let dayCount = 30
        }

        enum Layout {
            static let contentInsets = UIEdgeInsets(
                top: Constant.Constraint.Spacing.absoluteVertInset,
                left: Constant.Constraint.Spacing.absoluteHoriInset,
                bottom: Constant.Constraint.Spacing.absoluteVertInset,
                right: Constant.Constraint.Spacing.absoluteHoriInset
            )
        }
    }

    weak var delegate: StatsVCDelegate?

    private var dogManager: DogManager = LocalConfiguration.globalDogManager ?? DogManager()
    private var selectedRange: StatsTimeRange = .pastWeek
    private var hasPerformedInitialScroll = false
    private var legendHasContent = false

    private let scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.alwaysBounceVertical = true
        scrollView.showsVerticalScrollIndicator = true
        scrollView.keyboardDismissMode = .interactive
        return scrollView
    }()

    private let contentStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        return stack
    }()

    private let segmentedControl: HoundSegmentedControl = {
        let control = HoundSegmentedControl()
        control.insertSegment(withTitle: "Daily", at: 0, animated: false)
        control.insertSegment(withTitle: "Hourly", at: 1, animated: false)
        control.selectedSegmentIndex = 0
        return control
    }()

    private let legendView = StatsLegendView()
    private let dailyCountsView = StatsDailyCountsView()
    private let hourlyBinsView = StatsHourlyBinsView()

    // MARK: - Setup

    func setup(delegate: StatsVCDelegate) {
        self.delegate = delegate
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        title = "Stats"

        segmentedControl.addTarget(self, action: #selector(didChangeSegment(_:)), for: .valueChanged)
        hourlyBinsView.onSelectRange = { [weak self] in
            self?.presentRangeSelector()
        }

        updateActiveContentVisibility()
        reloadAnalytics()
    }

    override func addSubViews() {
        super.addSubViews()
        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)

        contentStack.addArrangedSubview(segmentedControl)
        contentStack.addArrangedSubview(legendView)
        contentStack.addArrangedSubview(dailyCountsView)
        contentStack.addArrangedSubview(hourlyBinsView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        scrollView.snp.makeConstraints { make in
            make.edges.equalTo(view.safeAreaLayoutGuide)
        }

        contentStack.snp.makeConstraints { make in
            make.edges.equalTo(scrollView.contentLayoutGuide).inset(LocalConstant.Layout.contentInsets)
            make.width.equalTo(scrollView.frameLayoutGuide).offset(-(LocalConstant.Layout.contentInsets.left + LocalConstant.Layout.contentInsets.right))
        }

        segmentedControl.snp.makeConstraints { make in
            make.height.equalTo(Constant.Constraint.Input.segmentedMaxHeight)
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

    @objc private func didChangeSegment(_ sender: UISegmentedControl) {
        updateActiveContentVisibility()
        focusOnActiveSegment()
    }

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
            popover.sourceView = hourlyBinsView.rangeButtonView
            popover.sourceRect = hourlyBinsView.rangeButtonView.bounds
        }

        present(alertController, animated: true)
    }

    // MARK: - Helpers

    private func updateActiveContentVisibility() {
        let isDailySelected = segmentedControl.selectedSegmentIndex == 0
        dailyCountsView.isHidden = isDailySelected == false
        hourlyBinsView.isHidden = isDailySelected
        legendView.isHidden = (legendHasContent == false) || (isDailySelected == false)
    }

    private func reloadAnalytics() {
        let calendar = Calendar.user
        let referenceDate = Date()
        let provider = StatsAnalyticsProvider(dogManager: dogManager, calendar: calendar)

        let dailyBreakdowns = provider.dailyBreakdowns(last: LocalConstant.Analytics.dayCount, referenceDate: referenceDate)
        let dailyViewModel = StatsDailyCountsView.ViewModel(
            breakdowns: dailyBreakdowns,
            displayTimeZone: UserConfiguration.timeZone
        )
        dailyCountsView.update(viewModel: dailyViewModel)
        updateLegend(with: dailyBreakdowns)

        if hasPerformedInitialScroll == false {
            dailyCountsView.scrollToLatestDay(animated: false)
            hasPerformedInitialScroll = true
        }

        reloadHourlyBins(referenceDate: referenceDate, provider: provider)
        updateActiveContentVisibility()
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
        hourlyBinsView.update(viewModel: viewModel)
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

        legendHasContent = entries.isEmpty == false
        legendView.update(entries: entries)
        legendView.isHidden = (legendHasContent == false) || (segmentedControl.selectedSegmentIndex != 0)
    }

    func focusOnActiveSegment() {
        if segmentedControl.selectedSegmentIndex == 0 {
            dailyCountsView.scrollToLatestDay(animated: true)
        }
        else {
            hourlyBinsView.scrollToTop(animated: true)
        }
    }
}
