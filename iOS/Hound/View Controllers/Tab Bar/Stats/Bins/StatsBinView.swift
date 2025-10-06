//
//  StatsBinView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class StatsBinView: HoundView, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    // MARK: - View Model

    struct ViewModel {
        var breakdowns: [StatsDailyBreakdown]
        let displayTimeZone: TimeZone
        let calendar: Calendar
        let binSize: StatsBinSize
        let activeDate: Date
    }

    // MARK: - Local Constant

    enum LocalConstant {
        enum Layout {
            static let minimumHeight: CGFloat = 180.0
            // TODO STATS this is messy. think of a better way
            // The chart widths are tuned for the 375pt design baseline and scaled from there.
            static let referenceWidth: CGFloat = 375.0
            static let referenceItemWidth: CGFloat = 68.0
            static let minimumItemWidth: CGFloat = 52.0
            static let maximumItemWidth: CGFloat = 110.0

            static let loadTriggerContentOffsetBuffer: CGFloat = Constant.Constraint.Spacing.contentIntraHori
            static let loadTriggerVisibleItemBufferCount = 6
        }

        enum Format {
            static let weekdayTemplate = "EEE"
            static let numericMonthDayTemplate = "Md"
            static let numericMonthDayYearTemplate = "Mdyy"
            static let weekRangeSeparator = " - "
            static let weekRangeEndOffsetDays = 6
        }
    }

    // MARK: - Properties

    var onRequestOlderBreakdowns: (() -> Void)?
    var onVisibleBreakdownsChange: (([StatsDailyBreakdown]) -> Void)?

    private var viewModel = ViewModel(
        breakdowns: [],
        displayTimeZone: UserConfiguration.timeZone,
        calendar: Calendar.user,
        binSize: .daily,
        activeDate: Date()
    )
    private var currentMaxVisibleCount: Int = 0
    private lazy var visibleMaximumUpdateCoordinator = HoundScrollIdleUpdateCoordinator { [weak self] shouldAnimate in
        self?.performVisibleMaximumUpdate(animated: shouldAnimate)
    }
    private var isRequestingOlderBreakdowns = false
    private var canRequestOlderBreakdowns = true
    private var currentItemWidth: CGFloat = LocalConstant.Layout.referenceItemWidth
    private var cachedCollectionWidth: CGFloat = 0.0
    private var cachedCollectionHeight: CGFloat = 0.0
    private var lastVisibleItemIndexes: Set<Int>?
    private var pendingActiveScroll = false
    private var needsDeferredHeightResolution = false
    // Hold onto an outgoing snapshot so the new data can animate in without tearing when the collection view reloads.
    private weak var transitionSnapshotView: UIView?
    private var suppressVisibleMaximumAnimations = false

    private lazy var collectionView: HoundIntrinsicCollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumInteritemSpacing = 0.0
        layout.minimumLineSpacing = Constant.Constraint.Spacing.contentIntraHori

        let collectionView = HoundIntrinsicCollectionView(frame: .zero, collectionViewLayout: layout)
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
        collectionView.register(StatsBinBarCell.self, forCellWithReuseIdentifier: StatsBinBarCell.reuseIdentifier)
        return collectionView
    }()

    // MARK: - Overrides

    override func addSubViews() {
        super.addSubViews()
        addSubview(collectionView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        collectionView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateItemWidthIfNeeded()
        let didChangeHeight = updateItemHeightIfNeeded()
        if didChangeHeight,
           (window == nil || collectionView.bounds.height <= .ulpOfOne) {
            needsDeferredHeightResolution = true
        }

        let shouldResolveHeightImmediately = (didChangeHeight || needsDeferredHeightResolution)
            && window != nil
            && collectionView.bounds.height > .ulpOfOne

        if shouldResolveHeightImmediately {
            needsDeferredHeightResolution = false
            collectionView.performBatchUpdates(nil) { [weak self] _ in
                guard let self else { return }
                setNeedsVisibleMaximumUpdate(animated: false, deferIfScrolling: false)
            }
        }
        performPendingActiveScrollIfNeeded()
    }

    // MARK: - Configuration

    func update(
        viewModel incomingViewModel: ViewModel,
        animated: Bool = false,
        focusOnActiveContent: Bool = true
    ) {
        transitionSnapshotView?.removeFromSuperview()
        transitionSnapshotView = nil
        suppressVisibleMaximumAnimations = false

        let shouldAnimateTransition = animated && window != nil && bounds.width > .ulpOfOne
        var snapshot: UIView?
        if shouldAnimateTransition, let superview {
            layoutIfNeeded()
            superview.layoutIfNeeded()
            if let generatedSnapshot = snapshotView(afterScreenUpdates: false) {
                // Use a static snapshot so the new collection view can animate in while the old content slides away cleanly.
                generatedSnapshot.frame = convert(bounds, to: superview)
                generatedSnapshot.isUserInteractionEnabled = false
                superview.addSubview(generatedSnapshot)
                superview.bringSubviewToFront(generatedSnapshot)
                generatedSnapshot.transform = .identity
                snapshot = generatedSnapshot
            }
        }

        suppressVisibleMaximumAnimations = shouldAnimateTransition

        var sanitizedViewModel = incomingViewModel
        sanitizedViewModel.breakdowns = sanitizedBreakdowns(
            incomingViewModel.breakdowns,
            calendar: incomingViewModel.calendar,
            timeZone: incomingViewModel.displayTimeZone,
            binSize: incomingViewModel.binSize
        )

        viewModel = sanitizedViewModel
        currentMaxVisibleCount = 0
        canRequestOlderBreakdowns = true
        isRequestingOlderBreakdowns = false
        cachedCollectionWidth = 0.0
        cachedCollectionHeight = 0.0
        needsDeferredHeightResolution = window == nil
        lastVisibleItemIndexes = nil
        collectionView.reloadData()
        setNeedsLayout()
        pendingActiveScroll = focusOnActiveContent

        let hasData = viewModel.breakdowns.contains(where: { $0.totalCount > 0 })
        if hasData == false {
            onVisibleBreakdownsChange?([])
        }

        DispatchQueue.main.async { [weak self] in
            self?.setNeedsVisibleMaximumUpdate(animated: false, deferIfScrolling: false)
        }

        guard shouldAnimateTransition, let snapshot else {
            suppressVisibleMaximumAnimations = false
            return
        }

        layoutIfNeeded()
        transitionSnapshotView = snapshot

        let translation = bounds.width
        transform = CGAffineTransform(translationX: translation, y: 0.0)
        alpha = 0.0

        UIView.animate(
            withDuration: Constant.Visual.Animation.moveMultipleElements,
            delay: 0.0,
            options: [.curveEaseInOut, .allowUserInteraction, .beginFromCurrentState],
            animations: { [weak self, weak snapshot] in
                guard let self else { return }
                snapshot?.transform = CGAffineTransform(translationX: -translation, y: 0.0)
                snapshot?.alpha = 0.0
                self.transform = .identity
                self.alpha = 1.0
            },
            completion: { [weak self, weak snapshot] _ in
                snapshot?.removeFromSuperview()
                guard let self else { return }
                self.transitionSnapshotView = nil
                self.transform = .identity
                self.alpha = 1.0
                self.suppressVisibleMaximumAnimations = false
            }
        )
    }

    func prepend(breakdowns: [StatsDailyBreakdown]) {
        let sanitizedBreakdowns = sanitizedPrependedBreakdowns(breakdowns)
        guard sanitizedBreakdowns.isEmpty == false else { return }

        let existingCount = viewModel.breakdowns.count
        collectionView.layoutIfNeeded()
        let anchorIndexPath = leadingVisibleIndexPath()
        // Capture the current visual window so we can restore it after we insert historical data at the front.
        let anchorOffset = anchorIndexPath.flatMap { relativeLeadingOffset(for: $0) }
        viewModel.breakdowns.insert(contentsOf: sanitizedBreakdowns, at: 0)
        lastVisibleItemIndexes = nil

        let previousOffset = collectionView.contentOffset
        let layoutSpacing = (collectionView.collectionViewLayout as? UICollectionViewFlowLayout)?.minimumLineSpacing ?? 0.0
        let indexPaths = sanitizedBreakdowns.indices.map { IndexPath(item: $0, section: 0) }

        collectionView.performBatchUpdates {
            collectionView.insertItems(at: indexPaths)
        } completion: { [weak self] _ in
            guard let self else { return }
            collectionView.layoutIfNeeded()
            if let anchorIndexPath,
               let anchorOffset,
               let adjustedAnchor = self.adjustedIndexPath(anchorIndexPath, forPrependedCount: sanitizedBreakdowns.count),
               let restoredOffset = self.resolvedContentOffset(for: adjustedAnchor, preservingLeadingOffset: anchorOffset) {
                // Preserve the visible window so prepending historical data doesn't cause a visible jump.
                collectionView.setContentOffset(restoredOffset, animated: false)
            }
            else if existingCount > 0 {
                let insertedWidth = CGFloat(sanitizedBreakdowns.count) * (currentItemWidth + layoutSpacing)
                let adjustedOffset = CGPoint(x: previousOffset.x + insertedWidth, y: previousOffset.y)
                collectionView.setContentOffset(adjustedOffset, animated: false)
            }
            self.setNeedsVisibleMaximumUpdate(animated: true, deferIfScrolling: true)
        }
    }

    func completeLoadingOlderData(hasMore: Bool) {
        canRequestOlderBreakdowns = hasMore
        isRequestingOlderBreakdowns = false
    }

    func scrollToActiveEntry(animated: Bool) {
        guard let indexPath = activeIndexPath() else { return }
        if animated == false, collectionView.bounds.width <= .ulpOfOne {
            pendingActiveScroll = true
            setNeedsLayout()
            return
        }

        pendingActiveScroll = false
        performScroll(to: indexPath, animated: animated)
    }

    // MARK: - UICollectionViewDataSource

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return viewModel.breakdowns.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: StatsBinBarCell.reuseIdentifier, for: indexPath) as? StatsBinBarCell else {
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
        let width = resolvedItemWidth(for: collectionView.bounds.width)
        if abs(width - currentItemWidth) > .ulpOfOne {
            currentItemWidth = width
        }
        // Use the actual available height; do not clamp here
        return CGSize(width: currentItemWidth, height: collectionView.bounds.height)
    }

    func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        setNeedsVisibleMaximumUpdate(animated: true, deferIfScrolling: true)
    }

    func collectionView(_ collectionView: UICollectionView, didEndDisplaying cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        setNeedsVisibleMaximumUpdate(animated: true, deferIfScrolling: true)
    }

    // MARK: - UIScrollViewDelegate

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        setNeedsVisibleMaximumUpdate(animated: true, deferIfScrolling: true)
        evaluateLoadRequestIfNeeded()
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        handleScrollCompletion()
        evaluateLoadRequestIfNeeded()
    }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        guard decelerate == false else { return }
        handleScrollCompletion()
        evaluateLoadRequestIfNeeded()
    }

    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        handleScrollCompletion()
    }

    // MARK: - Helpers

    private func setNeedsVisibleMaximumUpdate(animated: Bool, deferIfScrolling: Bool, forceDefer: Bool = false) {
        let sanitizedAnimation = animated && suppressVisibleMaximumAnimations == false
        let isScrolling = collectionView.isDragging || collectionView.isDecelerating
        let shouldDefer = forceDefer || (deferIfScrolling && isScrolling)
        let allowIdleResolution = forceDefer == false && deferIfScrolling

        visibleMaximumUpdateCoordinator.requestUpdate(
            shouldAnimate: sanitizedAnimation,
            shouldDefer: shouldDefer,
            allowIdleResolution: allowIdleResolution,
            isStillScrolling: { [weak self] in
                guard let self else { return false }
                return self.collectionView.isDragging || self.collectionView.isDecelerating
            }
        )

    }

    private func handleScrollCompletion() {
        visibleMaximumUpdateCoordinator.executePendingUpdateIfNeeded()
    }

    private func performVisibleMaximumUpdate(animated: Bool) {
        let visibleIndexPaths = collectionView.indexPathsForVisibleItems
        let maxCount = visibleIndexPaths
            .compactMap { indexPath -> Int? in
                guard indexPath.item < viewModel.breakdowns.count else { return nil }
                return viewModel.breakdowns[indexPath.item].totalCount
            }
            .max() ?? 0

        let shouldAnimateUpdate = animated && suppressVisibleMaximumAnimations == false && maxCount != currentMaxVisibleCount
        currentMaxVisibleCount = maxCount

        for indexPath in visibleIndexPaths {
            guard indexPath.item < viewModel.breakdowns.count,
                  let cell = collectionView.cellForItem(at: indexPath) as? StatsBinBarCell
            else {
                continue
            }
            cell.updateMaximum(totalCount: currentMaxVisibleCount, animated: shouldAnimateUpdate)
        }

        notifyVisibleBreakdownsChange(indexPaths: visibleIndexPaths)
    }

    private func label(for breakdown: StatsDailyBreakdown) -> StatsBinBarCell.Label {
        let calendar = resolvedCalendar()
        return LabelFormatter.label(
            for: breakdown,
            binSize: viewModel.binSize,
            calendar: calendar,
            displayTimeZone: viewModel.displayTimeZone
        )
    }

    private func resolvedItemWidth(for boundsWidth: CGFloat) -> CGFloat {
        guard boundsWidth > 0 else { return currentItemWidth }

        let referenceWidth = LocalConstant.Layout.referenceWidth
        guard referenceWidth > 0 else { return LocalConstant.Layout.referenceItemWidth }

        // Maintain roughly the same visual density as the 375pt design while respecting min/max widths.
        let widthScale = boundsWidth / referenceWidth
        let clampedScale = min(max(widthScale, 0.85), 1.35)
        let scaledWidth = LocalConstant.Layout.referenceItemWidth * clampedScale
        let clampedWidth = min(max(scaledWidth, LocalConstant.Layout.minimumItemWidth), LocalConstant.Layout.maximumItemWidth)
        return clampedWidth
    }

    private func updateItemWidthIfNeeded() {
        let boundsWidth = collectionView.bounds.width
        guard boundsWidth > 0 else { return }

        if abs(boundsWidth - cachedCollectionWidth) > .ulpOfOne {
            cachedCollectionWidth = boundsWidth
            let width = resolvedItemWidth(for: boundsWidth)
            if abs(width - currentItemWidth) > .ulpOfOne {
                currentItemWidth = width
                collectionView.collectionViewLayout.invalidateLayout()
            }
        }
    }

    @discardableResult
    private func updateItemHeightIfNeeded() -> Bool {
        let boundsHeight = collectionView.bounds.height
        guard abs(boundsHeight - cachedCollectionHeight) > .ulpOfOne else {
            return false
        }

        cachedCollectionHeight = boundsHeight
        collectionView.collectionViewLayout.invalidateLayout()
        return true
    }

    private func activeIndexPath() -> IndexPath? {
        guard viewModel.breakdowns.isEmpty == false else { return nil }

        let calendar = resolvedCalendar()

        switch viewModel.binSize {
        case .hourly:
            if let index = viewModel.breakdowns.firstIndex(where: { calendar.isDate($0.date, equalTo: viewModel.activeDate, toGranularity: .hour) }) {
                return IndexPath(item: index, section: 0)
            }
        case .daily:
            if let index = viewModel.breakdowns.firstIndex(where: { calendar.isDate($0.date, inSameDayAs: viewModel.activeDate) }) {
                return IndexPath(item: index, section: 0)
            }
        case .weekly:
            if let index = viewModel.breakdowns.firstIndex(where: { calendar.isDate($0.date, equalTo: viewModel.activeDate, toGranularity: .weekOfYear) }) {
                return IndexPath(item: index, section: 0)
            }
        }

        return IndexPath(item: viewModel.breakdowns.count - 1, section: 0)
    }

    private func evaluateLoadRequestIfNeeded() {
        guard canRequestOlderBreakdowns, isRequestingOlderBreakdowns == false else { return }
        guard collectionView.numberOfItems(inSection: 0) > 0 else { return }
        // Use both the visible item index and the raw content offset so pagination behaves predictably for both fast flicks
        // and precise scroll gestures.
        let shouldTriggerByVisibleIndex = shouldTriggerLoadByVisibleIndex()
        let shouldTriggerByOffset = shouldTriggerLoadByContentOffset()
        guard shouldTriggerByVisibleIndex || shouldTriggerByOffset else { return }

        isRequestingOlderBreakdowns = true
        // Notify once so callers can kick off pagination without double-requests.
        onRequestOlderBreakdowns?()
    }

    private func notifyVisibleBreakdownsChange(indexPaths: [IndexPath]) {
        let orderedIndexes = indexPaths
            .sorted { lhs, rhs in lhs.item < rhs.item }
            .compactMap { indexPath -> Int? in
                guard indexPath.item < viewModel.breakdowns.count else { return nil }
                return indexPath.item
            }

        let indexSet = Set(orderedIndexes)
        if lastVisibleItemIndexes == indexSet { return }
        lastVisibleItemIndexes = indexSet

        let breakdowns = orderedIndexes
            .compactMap { index -> StatsDailyBreakdown? in
                guard index < viewModel.breakdowns.count else { return nil }
                return viewModel.breakdowns[index]
            }
            .filter { $0.totalCount > 0 }

        // Only propagate non-empty breakdowns; the legend uses this to decide which colors to display.
        onVisibleBreakdownsChange?(breakdowns)
    }

    private func performPendingActiveScrollIfNeeded() {
        guard pendingActiveScroll else { return }
        guard collectionView.bounds.width > .ulpOfOne else { return }

        pendingActiveScroll = false
        guard let indexPath = activeIndexPath() else { return }
        performScroll(to: indexPath, animated: false)
    }

    private func performScroll(to indexPath: IndexPath, animated: Bool) {
        let executeScroll: () -> Void = { [weak self] in
            guard let self else { return }
            collectionView.layoutIfNeeded()
            if animated {
                collectionView.scrollToItem(at: indexPath, at: .right, animated: true)
                setNeedsVisibleMaximumUpdate(animated: true, deferIfScrolling: true, forceDefer: true)
                // Wait for the scroll animation to settle before finalizing bar heights; otherwise we may animate twice and
                // cause jarring flashes when the user taps "jump to latest" rapidly.
                DispatchQueue.main.asyncAfter(deadline: .now() + Constant.Visual.Animation.moveMultipleElements) { [weak self] in
                    guard let self else { return }
                    guard visibleMaximumUpdateCoordinator.hasPendingUpdate,
                          collectionView.isDragging == false,
                          collectionView.isDecelerating == false
                    else {
                        return
                    }
                    handleScrollCompletion()
                }
            }
            else {
                guard let targetOffset = targetContentOffsetForRightAlignment(of: indexPath) else { return }
                collectionView.setContentOffset(targetOffset, animated: false)
                setNeedsVisibleMaximumUpdate(animated: false, deferIfScrolling: false)
            }
        }

        if animated {
            // Run on the next run loop so the layout changes settle before we issue the scroll command.
            DispatchQueue.main.async(execute: executeScroll)
        }
        else {
            executeScroll()
        }
    }

    private func targetContentOffsetForRightAlignment(of indexPath: IndexPath) -> CGPoint? {
        guard indexPath.section < collectionView.numberOfSections,
              indexPath.item < collectionView.numberOfItems(inSection: indexPath.section) else { return nil }
        guard let attributes = collectionView.layoutAttributesForItem(at: indexPath) else { return nil }

        let boundsWidth = collectionView.bounds.width
        guard boundsWidth > .ulpOfOne else { return nil }

        let inset = collectionView.contentInset
        let desiredOffsetX = attributes.frame.maxX - boundsWidth + inset.right
        let minimumOffsetX = -inset.left
        let maximumOffsetX = max(collectionView.contentSize.width - boundsWidth + inset.right, minimumOffsetX)
        let clampedOffsetX = min(max(desiredOffsetX, minimumOffsetX), maximumOffsetX)
        let offsetY = -inset.top
        return CGPoint(x: clampedOffsetX, y: offsetY)
    }

    private func leadingVisibleIndexPath() -> IndexPath? {
        return collectionView.indexPathsForVisibleItems.min { lhs, rhs in lhs.item < rhs.item }
    }

    private func relativeLeadingOffset(for indexPath: IndexPath) -> CGFloat? {
        guard let attributes = collectionView.layoutAttributesForItem(at: indexPath) else { return nil }
        return attributes.frame.minX - collectionView.contentOffset.x
    }

    private func adjustedIndexPath(_ indexPath: IndexPath, forPrependedCount count: Int) -> IndexPath? {
        guard count >= 0 else { return nil }
        let newItem = indexPath.item + count
        guard newItem < collectionView.numberOfItems(inSection: indexPath.section) else { return nil }
        return IndexPath(item: newItem, section: indexPath.section)
    }

    private func resolvedContentOffset(for indexPath: IndexPath, preservingLeadingOffset leadingOffset: CGFloat) -> CGPoint? {
        guard let attributes = collectionView.layoutAttributesForItem(at: indexPath) else { return nil }
        let inset = collectionView.contentInset
        let desiredOffsetX = attributes.frame.minX - leadingOffset
        let minimumOffsetX = -inset.left
        let maximumOffsetX = max(collectionView.contentSize.width - collectionView.bounds.width + inset.right, minimumOffsetX)
        let clampedOffsetX = min(max(desiredOffsetX, minimumOffsetX), maximumOffsetX)
        return CGPoint(x: clampedOffsetX, y: collectionView.contentOffset.y)
    }

    private func shouldTriggerLoadByVisibleIndex() -> Bool {
        guard let indexPath = leadingVisibleIndexPath() else { return false }
        return indexPath.item <= LocalConstant.Layout.loadTriggerVisibleItemBufferCount
    }

    private func shouldTriggerLoadByContentOffset() -> Bool {
        let inset = collectionView.contentInset
        let threshold = -inset.left + LocalConstant.Layout.loadTriggerContentOffsetBuffer
        return collectionView.contentOffset.x <= threshold
    }

    private func sanitizedBreakdowns(
        _ breakdowns: [StatsDailyBreakdown],
        calendar: Calendar,
        timeZone: TimeZone,
        binSize: StatsBinSize
    ) -> [StatsDailyBreakdown] {
        guard breakdowns.isEmpty == false else { return [] }

        var normalizedCalendar = calendar
        normalizedCalendar.timeZone = timeZone
        normalizedCalendar.firstWeekday = StatsConstant.Week.firstWeekday
        normalizedCalendar.minimumDaysInFirstWeek = 1

        // Deduplicate using a calendar normalized to the display time zone so cross-day DST shifts do not produce duplicates.
        var uniqueDates: Set<Date> = []
        return deduplicatedBreakdowns(
            breakdowns.sorted(by: { $0.date < $1.date }),
            calendar: normalizedCalendar,
            binSize: binSize,
            existingDates: &uniqueDates
        )
    }

    private func sanitizedPrependedBreakdowns(_ breakdowns: [StatsDailyBreakdown]) -> [StatsDailyBreakdown] {
        guard breakdowns.isEmpty == false else { return [] }

        let calendar = resolvedCalendar()
        // Start with the normalized dates that are already visible so prepending data never creates duplicate bars when the
        // server returns overlapping bins.
        var existingDates = Set(
            viewModel.breakdowns.map { normalizedDate(for: $0.date, calendar: calendar, binSize: viewModel.binSize) }
        )

        return deduplicatedBreakdowns(
            breakdowns.sorted(by: { $0.date < $1.date }),
            calendar: calendar,
            binSize: viewModel.binSize,
            existingDates: &existingDates
        )
    }

    private func deduplicatedBreakdowns(
        _ breakdowns: [StatsDailyBreakdown],
        calendar: Calendar,
        binSize: StatsBinSize,
        existingDates: inout Set<Date>
    ) -> [StatsDailyBreakdown] {
        var sanitized: [StatsDailyBreakdown] = []

        for breakdown in breakdowns {
            let key = normalizedDate(for: breakdown.date, calendar: calendar, binSize: binSize)
            guard existingDates.contains(key) == false else { continue }
            existingDates.insert(key)
            sanitized.append(breakdown)
        }

        return sanitized
    }

    private func normalizedDate(for date: Date, calendar: Calendar, binSize: StatsBinSize) -> Date {
        switch binSize {
        case .hourly:
            var components = calendar.dateComponents([.year, .month, .day, .hour], from: date)
            components.minute = 0
            components.second = 0
            components.nanosecond = 0
            return calendar.date(from: components) ?? date
        case .daily:
            return calendar.startOfDay(for: date)
        case .weekly:
            return calendar.startOfWeek(for: date, firstWeekday: StatsConstant.Week.firstWeekday)
        }
    }

    private func resolvedCalendar() -> Calendar {
        var calendar = viewModel.calendar
        calendar.timeZone = viewModel.displayTimeZone
        calendar.firstWeekday = StatsConstant.Week.firstWeekday
        calendar.minimumDaysInFirstWeek = 1
        return calendar
    }

    private func formattedDate(_ date: Date, template: String) -> String {
        date.houndFormatted(.template(template), displayTimeZone: viewModel.displayTimeZone)
    }

    private enum LabelFormatter {
        private static let relativeDayFormatter: RelativeDateTimeFormatter = {
            let formatter = RelativeDateTimeFormatter()
            formatter.unitsStyle = .full
            formatter.dateTimeStyle = .named
            return formatter
        }()

        static func label(
            for breakdown: StatsDailyBreakdown,
            binSize: StatsBinSize,
            calendar: Calendar,
            displayTimeZone: TimeZone
        ) -> StatsBinBarCell.Label {
            switch binSize {
            case .hourly:
                return hourlyLabel(for: breakdown, displayTimeZone: displayTimeZone)
            case .daily:
                return dailyLabel(for: breakdown, calendar: calendar, displayTimeZone: displayTimeZone)
            case .weekly:
                return weeklyLabel(for: breakdown, calendar: calendar, displayTimeZone: displayTimeZone)
            }
        }

        private static func hourlyLabel(for breakdown: StatsDailyBreakdown, displayTimeZone: TimeZone) -> StatsBinBarCell.Label {
            let timeText = breakdown.date.houndFormatted(
                .formatStyle(date: .omitted, time: .shortened),
                displayTimeZone: displayTimeZone
            )
            return StatsBinBarCell.Label(topText: timeText, bottomText: "")
        }

        private static func dailyLabel(
            for breakdown: StatsDailyBreakdown,
            calendar: Calendar,
            displayTimeZone: TimeZone
        ) -> StatsBinBarCell.Label {
            var calendar = calendar
            calendar.timeZone = displayTimeZone
            let today = calendar.startOfDay(for: Date())
            let dayStart = calendar.startOfDay(for: breakdown.date)

            if calendar.isDate(dayStart, inSameDayAs: today) {
                return StatsBinBarCell.Label(topText: "Today", bottomText: "")
            }

            let dayDifference = calendar.dateComponents([.day], from: today, to: dayStart).day ?? 0
            if abs(dayDifference) == 1 {
                let relativeText = relativeDayFormatter.localizedString(for: dayStart, relativeTo: today).capitalized
                return StatsBinBarCell.Label(topText: relativeText, bottomText: "")
            }

            if abs(dayDifference) < 7 {
                let weekdayText = formatted(breakdown.date, template: LocalConstant.Format.weekdayTemplate, timeZone: displayTimeZone)
                return StatsBinBarCell.Label(topText: weekdayText, bottomText: "")
            }

            let weekdayText = formatted(breakdown.date, template: LocalConstant.Format.weekdayTemplate, timeZone: displayTimeZone)
            let dateText = formatted(breakdown.date, template: LocalConstant.Format.numericMonthDayTemplate, timeZone: displayTimeZone)
            return StatsBinBarCell.Label(topText: weekdayText, bottomText: dateText)
        }

        private static func weeklyLabel(
            for breakdown: StatsDailyBreakdown,
            calendar: Calendar,
            displayTimeZone: TimeZone
        ) -> StatsBinBarCell.Label {
            var calendar = calendar
            calendar.timeZone = displayTimeZone

            if calendar.isDate(Date(), equalTo: breakdown.date, toGranularity: .weekOfYear) {
                return StatsBinBarCell.Label(topText: "This", bottomText: "Week")
            }

            let weekStart = calendar.startOfDay(for: breakdown.date)
            let startText = formatted(weekStart, template: LocalConstant.Format.numericMonthDayTemplate, timeZone: displayTimeZone)
            let endDate = calendar.date(
                byAdding: .day,
                value: LocalConstant.Format.weekRangeEndOffsetDays,
                to: weekStart
            ) ?? weekStart

            let yearsWithinWeek: Set<Int> = [
                calendar.component(.year, from: weekStart),
                calendar.component(.year, from: endDate)
            ]
            let currentYear = calendar.component(.year, from: Date())
            let shouldAppendYear = yearsWithinWeek.contains { $0 != currentYear }
            let endTemplate = shouldAppendYear
            ? LocalConstant.Format.numericMonthDayYearTemplate
            : LocalConstant.Format.numericMonthDayTemplate
            let endText = formatted(endDate, template: endTemplate, timeZone: displayTimeZone)
            let rangeText = startText + LocalConstant.Format.weekRangeSeparator + endText
            return StatsBinBarCell.Label(topText: rangeText, bottomText: "")
        }

        private static func formatted(_ date: Date, template: String, timeZone: TimeZone) -> String {
            date.houndFormatted(.template(template), displayTimeZone: timeZone)
        }
    }
}
