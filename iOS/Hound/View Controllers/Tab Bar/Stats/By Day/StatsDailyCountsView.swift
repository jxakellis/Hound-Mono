//
//  StatsDailyCountsView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class StatsDailyCountsView: HoundView, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    // MARK: - View Model

    struct ViewModel {
        var breakdowns: [StatsDailyBreakdown]
        let displayTimeZone: TimeZone
        let calendar: Calendar
        let binSize: StatsBinSize
    }

    // MARK: - Local Constant

    enum LocalConstant {
        enum Layout {
            static let minimumHeight: CGFloat = 180.0
            static let itemWidth: CGFloat = 72.0
            static let loadTriggerBuffer: CGFloat = Constant.Constraint.Spacing.contentIntraHori
        }

        enum Style {
            static let emptyMessage = "No logs recorded yet"
        }
    }

    // MARK: - Properties

    var onRequestOlderBreakdowns: (() -> Void)?

    private var viewModel = ViewModel(
        breakdowns: [],
        displayTimeZone: UserConfiguration.timeZone,
        calendar: Calendar.user,
        binSize: .daily
    )
    private var currentMaxVisibleCount: Int = 0
    private var isRequestingOlderBreakdowns = false
    private var canRequestOlderBreakdowns = true

    private lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumInteritemSpacing = 0.0
        layout.minimumLineSpacing = Constant.Constraint.Spacing.contentIntraHori

        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = UIColor.clear
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.alwaysBounceHorizontal = true
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.contentInset = UIEdgeInsets(
            top: 0.0,
            left: Constant.Constraint.Spacing.absoluteHoriInset,
            bottom: 0.0,
            right: Constant.Constraint.Spacing.absoluteHoriInset
        )
        collectionView.register(StatsDailyBarCell.self, forCellWithReuseIdentifier: StatsDailyBarCell.reuseIdentifier)
        return collectionView
    }()

    private let noDataLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textColor = UIColor.secondaryLabel
        label.text = LocalConstant.Style.emptyMessage
        label.numberOfLines = 0
        label.isHidden = true
        return label
    }()

    // MARK: - Overrides

    override func addSubViews() {
        super.addSubViews()
        addSubview(collectionView)
        addSubview(noDataLabel)
    }

    override func setupConstraints() {
        super.setupConstraints()

        collectionView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
            make.height.greaterThanOrEqualTo(LocalConstant.Layout.minimumHeight)
        }

        noDataLabel.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.leading.greaterThanOrEqualToSuperview().inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
    }

    // MARK: - Configuration

    func update(viewModel: ViewModel) {
        self.viewModel = viewModel
        currentMaxVisibleCount = 0
        canRequestOlderBreakdowns = true
        isRequestingOlderBreakdowns = false
        collectionView.reloadData()

        let hasData = viewModel.breakdowns.contains(where: { $0.totalCount > 0 })
        noDataLabel.isHidden = hasData

        DispatchQueue.main.async { [weak self] in
            self?.recalculateVisibleMaximum()
        }
    }

    func prepend(breakdowns: [StatsDailyBreakdown]) {
        guard breakdowns.isEmpty == false else { return }

        let existingCount = viewModel.breakdowns.count
        viewModel.breakdowns.insert(contentsOf: breakdowns, at: 0)

        let previousOffset = collectionView.contentOffset
        let layoutSpacing = (collectionView.collectionViewLayout as? UICollectionViewFlowLayout)?.minimumLineSpacing ?? 0.0
        let indexPaths = breakdowns.enumerated().map { IndexPath(item: $0.offset, section: 0) }

        collectionView.performBatchUpdates {
            collectionView.insertItems(at: indexPaths)
        } completion: { [weak self] _ in
            guard let self else { return }
            if existingCount > 0 {
                let insertedWidth = CGFloat(breakdowns.count) * (LocalConstant.Layout.itemWidth + layoutSpacing)
                let adjustedOffset = CGPoint(x: previousOffset.x + insertedWidth, y: previousOffset.y)
                collectionView.setContentOffset(adjustedOffset, animated: false)
            }
            self.recalculateVisibleMaximum()
        }
    }

    func completeLoadingOlderData(hasMore: Bool) {
        canRequestOlderBreakdowns = hasMore
        isRequestingOlderBreakdowns = false
    }

    func scrollToLatestEntry(animated: Bool) {
        guard viewModel.breakdowns.isEmpty == false else { return }
        let indexPath = IndexPath(item: viewModel.breakdowns.count - 1, section: 0)
        DispatchQueue.main.async { [weak self] in
            self?.collectionView.scrollToItem(at: indexPath, at: .right, animated: animated)
            self?.recalculateVisibleMaximum()
        }
    }

    // MARK: - UICollectionViewDataSource

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return viewModel.breakdowns.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: StatsDailyBarCell.reuseIdentifier, for: indexPath) as? StatsDailyBarCell else {
            return UICollectionViewCell()
        }

        let breakdown = viewModel.breakdowns[indexPath.item]
        let appliedMaximum = max(currentMaxVisibleCount, breakdown.totalCount)
        let label = label(for: breakdown)
        cell.configure(breakdown: breakdown, label: label, maxVisibleTotal: appliedMaximum)
        return cell
    }

    // MARK: - UICollectionViewDelegateFlowLayout

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let height = max(collectionView.bounds.height, LocalConstant.Layout.minimumHeight)
        return CGSize(width: LocalConstant.Layout.itemWidth, height: height)
    }

    func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        recalculateVisibleMaximum()
    }

    func collectionView(_ collectionView: UICollectionView, didEndDisplaying cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        recalculateVisibleMaximum()
    }

    // MARK: - UIScrollViewDelegate

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        recalculateVisibleMaximum()
        evaluateLoadRequestIfNeeded()
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        recalculateVisibleMaximum()
        evaluateLoadRequestIfNeeded()
    }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        guard decelerate == false else { return }
        recalculateVisibleMaximum()
        evaluateLoadRequestIfNeeded()
    }

    // MARK: - Helpers

    private func recalculateVisibleMaximum() {
        let visibleIndexPaths = collectionView.indexPathsForVisibleItems
        guard visibleIndexPaths.isEmpty == false else { return }

        let maxCount = visibleIndexPaths
            .compactMap { indexPath -> Int? in
                guard indexPath.item < viewModel.breakdowns.count else { return nil }
                return viewModel.breakdowns[indexPath.item].totalCount
            }
            .max() ?? 0

        currentMaxVisibleCount = maxCount

        for indexPath in visibleIndexPaths {
            guard indexPath.item < viewModel.breakdowns.count,
                  let cell = collectionView.cellForItem(at: indexPath) as? StatsDailyBarCell
            else {
                continue
            }
            cell.updateMaximum(totalCount: currentMaxVisibleCount)
        }
    }

    private func label(for breakdown: StatsDailyBreakdown) -> StatsDailyBarCell.Label {
        switch viewModel.binSize {
        case .hourly:
            let startText = breakdown.date.houndFormatted(.formatStyle(date: .omitted, time: .shortened), displayTimeZone: viewModel.displayTimeZone)
            let endDate = viewModel.calendar.date(byAdding: .hour, value: 1, to: breakdown.date) ?? breakdown.date
            let endText = endDate.houndFormatted(.formatStyle(date: .omitted, time: .shortened), displayTimeZone: viewModel.displayTimeZone)
            return StatsDailyBarCell.Label(topText: startText, bottomText: endText)
        case .daily:
            let weekdayText = breakdown.date.houndFormatted(.template("EEE"), displayTimeZone: viewModel.displayTimeZone)
            let dateText = breakdown.date.houndFormatted(.template("MMM d"), displayTimeZone: viewModel.displayTimeZone)
            return StatsDailyBarCell.Label(topText: weekdayText, bottomText: dateText)
        case .weekly:
            let startText = breakdown.date.houndFormatted(.template("MMM d"), displayTimeZone: viewModel.displayTimeZone)
            let endDate = viewModel.calendar.date(byAdding: .day, value: 6, to: breakdown.date) ?? breakdown.date
            let endText = endDate.houndFormatted(.template("MMM d"), displayTimeZone: viewModel.displayTimeZone)
            return StatsDailyBarCell.Label(topText: startText, bottomText: endText)
        }
    }

    private func evaluateLoadRequestIfNeeded() {
        guard canRequestOlderBreakdowns, isRequestingOlderBreakdowns == false else { return }
        guard collectionView.numberOfItems(inSection: 0) > 0 else { return }

        let threshold = -collectionView.contentInset.left + LocalConstant.Layout.loadTriggerBuffer
        guard collectionView.contentOffset.x <= threshold else { return }

        isRequestingOlderBreakdowns = true
        onRequestOlderBreakdowns?()
    }
}
