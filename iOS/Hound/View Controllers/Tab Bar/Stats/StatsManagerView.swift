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
    var onSelectRange: (() -> Void)?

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
        Segment.allCases.enumerated().forEach { index, segment in
            control.insertSegment(withTitle: segment.title, at: index, animated: false)
        }
        control.selectedSegmentIndex = Segment.dailyCounts.rawValue
        return control
    }()

    private let legendView = StatsLegendView()
    private let dailyCountsView = StatsDailyCountsView()
    private let hourlyBinsView = StatsHourlyBinsView()

    // MARK: - Overrides

    override func addSubViews() {
        super.addSubViews()
        addSubview(scrollView)
        scrollView.addSubview(contentStack)

        contentStack.addArrangedSubview(segmentedControl)
        contentStack.addArrangedSubview(legendView)
        contentStack.addArrangedSubview(dailyCountsView)
        contentStack.addArrangedSubview(hourlyBinsView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        scrollView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        contentStack.snp.makeConstraints { make in
            make.edges.equalTo(scrollView.contentLayoutGuide).inset(LocalConstant.Layout.contentInsets)
            make.width.equalTo(scrollView.frameLayoutGuide).offset(
                -(LocalConstant.Layout.contentInsets.left + LocalConstant.Layout.contentInsets.right)
            )
        }

        segmentedControl.snp.makeConstraints { make in
            make.height.equalTo(Constant.Constraint.Input.segmentedMaxHeight)
        }
    }

    override func setupGeneratedViews() {
        super.setupGeneratedViews()

        segmentedControl.addTarget(self, action: #selector(didChangeSegment(_:)), for: .valueChanged)
        hourlyBinsView.onSelectRange = { [weak self] in
            self?.onSelectRange?()
        }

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

    // MARK: - Accessors

    var rangeButtonView: UIView {
        hourlyBinsView.rangeButtonView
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
        dailyCountsView.isHidden = segment != .dailyCounts
        hourlyBinsView.isHidden = segment != .hourlyBins
        updateLegendVisibility()
    }

    private func updateLegendVisibility() {
        let shouldShowLegend = legendHasContent && resolvedSegment() == .dailyCounts
        legendView.isHidden = shouldShowLegend == false
    }
}
