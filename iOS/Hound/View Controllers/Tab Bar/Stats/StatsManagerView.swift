//
//  StatsManagerView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class StatsManagerView: HoundView {
    // MARK: - Segment

    enum Segment: Int, CaseIterable {
        case dailyCounts
        case hourlyBins

        var title: String {
            switch self {
            case .dailyCounts:
                return "Daily"
            case .hourlyBins:
                return "Hourly"
            }
        }
    }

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

    var onSegmentChange: ((Segment) -> Void)?
    var onRangeChange: ((StatsTimeRange) -> Void)?

    private var legendHasContent = false

    private let segmentedControl: HoundSegmentedControl = {
        let control = HoundSegmentedControl()
        Segment.allCases.enumerated().forEach { index, segment in
            control.insertSegment(withTitle: segment.title, at: index, animated: false)
        }
        control.selectedSegmentIndex = Segment.dailyCounts.rawValue
        return control
    }()

    private let dailyContainer = UIView()
    private let hourlyContainer = UIView()

    private let legendView = StatsLegendView()
    private let dailyCountsView = StatsDailyCountsView()
    private let hourlyBinsView = StatsHourlyBinsView()

    private var dailyCountsToLegendConstraint: Constraint?
    private var dailyCountsToContainerConstraint: Constraint?

    // MARK: - Overrides

    override func addSubViews() {
        super.addSubViews()
        addSubview(segmentedControl)
        addSubview(dailyContainer)
        addSubview(hourlyContainer)

        dailyContainer.addSubview(dailyCountsView)
        dailyContainer.addSubview(legendView)

        hourlyContainer.addSubview(hourlyBinsView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        segmentedControl.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(LocalConstant.Layout.contentInsets.top)
            make.leading.equalToSuperview().inset(LocalConstant.Layout.contentInsets.left)
            make.trailing.equalToSuperview().inset(LocalConstant.Layout.contentInsets.right)
            make.height.equalTo(segmentedControl.snp.width)
                .multipliedBy(Constant.Constraint.Input.segmentedHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.segmentedMaxHeight)
        }

        dailyContainer.snp.makeConstraints { make in
            make.top.equalTo(segmentedControl.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.equalToSuperview().inset(LocalConstant.Layout.contentInsets.left)
            make.trailing.equalToSuperview().inset(LocalConstant.Layout.contentInsets.right)
            make.bottom.equalToSuperview().inset(LocalConstant.Layout.contentInsets.bottom)
        }

        hourlyContainer.snp.makeConstraints { make in
            make.edges.equalTo(dailyContainer)
        }

        dailyCountsView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.height.greaterThanOrEqualTo(StatsDailyCountsView.LocalConstant.Layout.minimumHeight)
            dailyCountsToLegendConstraint = make.bottom.equalTo(legendView.snp.top)
                .offset(-Constant.Constraint.Spacing.contentTallIntraVert)
                .constraint
            dailyCountsToContainerConstraint = make.bottom.equalToSuperview().constraint
        }
        dailyCountsToContainerConstraint?.deactivate()

        legendView.snp.makeConstraints { make in
            make.leading.trailing.bottom.equalToSuperview()
        }

        hourlyBinsView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    override func setupGeneratedViews() {
        super.setupGeneratedViews()

        segmentedControl.addTarget(self, action: #selector(didChangeSegment(_:)), for: .valueChanged)
        hourlyBinsView.onRangeChange = { [weak self] range in
            self?.onRangeChange?(range)
        }

        hourlyContainer.isHidden = true
        updateActiveContentVisibility()
    }

    // MARK: - Configuration

    func updateDaily(viewModel: StatsDailyCountsView.ViewModel) {
        dailyCountsView.update(viewModel: viewModel)
    }

    func updateLegend(entries: [StatsLegendView.Entry]) {
        legendHasContent = entries.isEmpty == false
        legendView.update(entries: entries)
        updateLegendVisibility()
    }

    func updateHourly(viewModel: StatsHourlyBinsView.ViewModel) {
        hourlyBinsView.update(viewModel: viewModel)
    }

    func scrollDailyToLatest(animated: Bool) {
        dailyCountsView.scrollToLatestDay(animated: animated)
    }

    func focusOnActiveSegment(animated: Bool) {
        switch resolvedSegment() {
        case .dailyCounts:
            dailyCountsView.scrollToLatestDay(animated: animated)
        case .hourlyBins:
            hourlyBinsView.scrollToTop(animated: animated)
        }
    }

    func setSelectedSegment(_ segment: Segment) {
        guard segmentedControl.selectedSegmentIndex != segment.rawValue else {
            updateActiveContentVisibility()
            return
        }

        segmentedControl.selectedSegmentIndex = segment.rawValue
        updateActiveContentVisibility()
    }

    // MARK: - Actions

    @objc private func didChangeSegment(_ sender: UISegmentedControl) {
        updateActiveContentVisibility()
        focusOnActiveSegment(animated: true)
        onSegmentChange?(resolvedSegment())
    }

    // MARK: - Helpers

    private func resolvedSegment() -> Segment {
        Segment(rawValue: segmentedControl.selectedSegmentIndex) ?? .dailyCounts
    }

    private func updateActiveContentVisibility() {
        let segment = resolvedSegment()
        dailyContainer.isHidden = segment != .dailyCounts
        hourlyContainer.isHidden = segment != .hourlyBins
        updateLegendVisibility()
    }

    private func updateLegendVisibility() {
        let shouldShowLegend = legendHasContent && resolvedSegment() == .dailyCounts
        legendView.isHidden = shouldShowLegend == false

        if shouldShowLegend {
            dailyCountsToContainerConstraint?.deactivate()
            dailyCountsToLegendConstraint?.activate()
        }
        else {
            dailyCountsToLegendConstraint?.deactivate()
            dailyCountsToContainerConstraint?.activate()
        }
    }
}
