//
//  LogsTimelineSelectorView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/27/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol LogsTimelineSelectorViewDelegate: AnyObject {
    func logsTimelineSelectorView(_ view: LogsTimelineSelectorView, didSelectDate date: Date)
    func logsTimelineSelectorViewDidRequestDisplayModeToggle(_ view: LogsTimelineSelectorView)
    func logsTimelineSelectorView(_ view: LogsTimelineSelectorView, logCountsFor dates: [Date]) -> [Date: Int]
}

final class LogsTimelineSelectorView: HoundView {
    // MARK: - Local

    private enum LocalConstant {
        enum Layout {
            static let contentInsetHorizontal = Constant.Constraint.Spacing.absoluteHoriInset
            static let contentInsetVertical = Constant.Constraint.Spacing.contentIntraVert
            static let sectionSpacing = Constant.Constraint.Spacing.contentIntraVert
            static let headerItemSpacing = Constant.Constraint.Spacing.contentTightIntraHori
            static let rowSpacing = Constant.Constraint.Spacing.contentTightIntraVert
        }

        enum Style {
            static let backgroundColor = UIColor.systemBlue
            static let headerTitleColor = UIColor.systemBackground
            static let arrowAlpha: CGFloat = 0.75
            static let weekdayAlpha: CGFloat = 0.75
        }

        enum Header {
            static let arrowHeightMultiplier: CGFloat = 1.25
        }

        enum Animation {
            static let duration = Constant.Visual.Animation.moveMultipleElements
            static let curve: UIView.AnimationOptions = .curveEaseInOut
            static let crossDissolveOptions: UIView.AnimationOptions = [
                .transitionCrossDissolve,
                .allowAnimatedContent
            ]
        }

        enum Weekday {
            static let displaySymbols: [String] = ["S", "M", "T", "W", "T", "F", "S"]
            static let calendarSundayIndex = 1
        }
    }

    private enum AnimationDirection {
        case forward
        case backward

        var translationSign: CGFloat {
            switch self {
            case .forward:
                return 1.0
            case .backward:
                return -1.0
            }
        }
    }

    // MARK: - Delegate

    weak var delegate: LogsTimelineSelectorViewDelegate?

    // MARK: - Properties

    private var mode: LogsDisplayMode = .week
    private var referenceDate: Date = Calendar.user.startOfDay(for: Date())
    private var selectedDate: Date = Calendar.user.startOfDay(for: Date())
    private var rowViews: [LogsTimelineWeekRowView] = []
    private var isAnimatingTransition: Bool = false
    private var dayLogCounts: [Date: Int] = [:]

    // MARK: - Elements

    private let contentStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.alignment = .fill
        stack.distribution = .fill
        stack.spacing = LocalConstant.Layout.sectionSpacing
        return stack
    }()

    private let headerStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.distribution = .fill
        stack.spacing = LocalConstant.Layout.headerItemSpacing
        return stack
    }()

    private lazy var previousButton: HoundButton = {
        let button = HoundButton(huggingPriority: 240, compressionResistancePriority: 240)
        button.staticCornerRadius = nil
        button.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        button.applyStyle(.noBorderRounded)
        button.backgroundColor = .clear
        button.tintColor = UIColor.systemBackground.withAlphaComponent(LocalConstant.Style.arrowAlpha)
        let action = UIAction { [weak self] _ in
            self?.shiftRange(by: -1)
        }
        button.addAction(action, for: .touchUpInside)
        return button
    }()

    private lazy var nextButton: HoundButton = {
        let button = HoundButton(huggingPriority: 240, compressionResistancePriority: 240)
        button.staticCornerRadius = nil
        button.setImage(UIImage(systemName: "chevron.right"), for: .normal)
        button.applyStyle(.noBorderRounded)
        button.backgroundColor = .clear
        button.tintColor = UIColor.systemBackground.withAlphaComponent(LocalConstant.Style.arrowAlpha)
        let action = UIAction { [weak self] _ in
            self?.shiftRange(by: 1)
        }
        button.addAction(action, for: .touchUpInside)
        return button
    }()

    private let titleLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedPrimaryRegularLabel
        label.textAlignment = .center
        label.numberOfLines = 1
        label.textColor = LocalConstant.Style.headerTitleColor
        label.isUserInteractionEnabled = true
        return label
    }()

    private let weekdaysStackView: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.alignment = .fill
        stack.distribution = .fillEqually
        stack.spacing = LocalConstant.Layout.headerItemSpacing
        return stack
    }()

    private lazy var weekdayLabels: [HoundLabel] = LocalConstant.Weekday.displaySymbols.map { symbol in
        let label = HoundLabel()
        label.text = symbol
        label.font = Constant.Visual.Font.emphasizedTertiaryRegularLabel
        label.textAlignment = .center
        label.textColor = LocalConstant.Style.headerTitleColor.withAlphaComponent(LocalConstant.Style.weekdayAlpha)
        label.numberOfLines = 1
        return label
    }

    private let rowsStackView: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.alignment = .fill
        stack.distribution = .fill
        stack.spacing = LocalConstant.Layout.rowSpacing
        return stack
    }()

    private lazy var swipeLeftGesture: UISwipeGestureRecognizer = {
        let gesture = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipe(_:)))
        gesture.direction = .left
        gesture.cancelsTouchesInView = false
        return gesture
    }()

    private lazy var swipeRightGesture: UISwipeGestureRecognizer = {
        let gesture = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipe(_:)))
        gesture.direction = .right
        gesture.cancelsTouchesInView = false
        return gesture
    }()

    private lazy var titleTapGestureRecognizer: UITapGestureRecognizer = {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(handleTitleTap))
        return gesture
    }()

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        backgroundColor = LocalConstant.Style.backgroundColor
        roundedCorners = .all
        addGestureRecognizer(swipeLeftGesture)
        addGestureRecognizer(swipeRightGesture)
        titleLabel.addGestureRecognizer(titleTapGestureRecognizer)
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()

        addSubview(contentStack)
        contentStack.addArrangedSubview(headerStack)
        contentStack.addArrangedSubview(weekdaysStackView)
        contentStack.addArrangedSubview(rowsStackView)

        headerStack.addArrangedSubview(previousButton)
        headerStack.addArrangedSubview(titleLabel)
        headerStack.addArrangedSubview(nextButton)

        for label in weekdayLabels {
            weekdaysStackView.addArrangedSubview(label)
        }
    }

    override func setupConstraints() {
        super.setupConstraints()

        contentStack.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(LocalConstant.Layout.contentInsetVertical)
                .priority(.high)
            make.leading.equalToSuperview().offset(LocalConstant.Layout.contentInsetHorizontal)
            make.trailing.equalToSuperview().inset(LocalConstant.Layout.contentInsetHorizontal)
            make.bottom.equalToSuperview().inset(LocalConstant.Layout.contentInsetVertical)
                .priority(.high)
        }

        previousButton.snp.makeConstraints { make in
            make.height.equalTo(
                Constant.Constraint.Button.chevronHeight(
                    for: self,
                    multiplier: LocalConstant.Header.arrowHeightMultiplier
                )
            )
            make.width.equalTo(previousButton.snp.height)
                .multipliedBy(Constant.Constraint.Button.chevronAspectRatio)
        }

        nextButton.snp.makeConstraints { make in
            make.height.equalTo(
                Constant.Constraint.Button.chevronHeight(
                    for: self,
                    multiplier: LocalConstant.Header.arrowHeightMultiplier
                )
            )
            make.width.equalTo(nextButton.snp.height)
                .multipliedBy(Constant.Constraint.Button.chevronAspectRatio)
        }
    }

    // MARK: - Configuration

    func configure(mode: LogsDisplayMode, selectedDate: Date, animated: Bool = false) {
        guard mode != .chronological else { return }

        let normalizedSelectedDate = Calendar.user.startOfDay(for: selectedDate)
        let previousMode = self.mode
        let previousReferenceDate = referenceDate
        let shouldAnchorToSelection: Bool = {
            guard previousMode != .chronological else { return true }
            return isDate(
                normalizedSelectedDate,
                withinDisplayRangeFor: previousMode,
                referenceDate: previousReferenceDate
            )
        }()

        self.mode = mode
        self.selectedDate = normalizedSelectedDate
        referenceDate = shouldAnchorToSelection
            ? referenceAnchor(for: normalizedSelectedDate)
            : fallbackReferenceDate(for: mode, previousReferenceDate: previousReferenceDate)

        rebuildRows(animated: animated)
        updateTitle(animated: animated)
        updateWeekdayHighlight()
        scrollToSelectedDay(animated: false)
    }

    // MARK: - Updates

    func updateSelectedDate(_ date: Date, animated: Bool) {
        guard mode != .chronological else { return }

        let normalized = Calendar.user.startOfDay(for: date)
        guard Calendar.user.isDate(normalized, inSameDayAs: selectedDate) == false else { return }

        let calendar = Calendar.user
        let isWithinDisplayedRange: Bool = {
            switch mode {
            case .week:
                return calendar.isDate(normalized, equalTo: referenceDate, toGranularity: .weekOfYear)
            case .month:
                return calendar.isDate(normalized, equalTo: referenceDate, toGranularity: .month)
            case .chronological:
                return false
            }
        }()

        selectedDate = normalized

        if isWithinDisplayedRange {
            updateRowSelections(animated: animated)
            updateWeekdayHighlight()
            scrollToSelectedDay(animated: animated)
            return
        }

        referenceDate = referenceAnchor(for: normalized)
        rebuildRows(animated: animated)
        updateTitle(animated: animated)
        updateWeekdayHighlight()
        scrollToSelectedDay(animated: animated)
    }

    private func shiftRange(by value: Int) {
        guard value != 0 else { return }
        guard isAnimatingTransition == false else { return }

        let calendar = Calendar.user
        let direction: AnimationDirection = value > 0 ? .forward : .backward
        let previousSelectedDate = selectedDate

        switch mode {
        case .week:
            guard let newReference = calendar.date(byAdding: .weekOfYear, value: value, to: referenceDate) else { return }
            referenceDate = calendar.startOfDay(for: newReference)
        case .month:
            guard let newReference = calendar.date(byAdding: .month, value: value, to: referenceDate) else { return }
            referenceDate = calendar.startOfDay(for: newReference)
        case .chronological:
            return
        }

        rebuildRows(animated: true, direction: direction)
        updateTitle(animated: true)
        if previousSelectedDate != selectedDate {
            notifySelectionChanged()
        }
        scrollToSelectedDay(animated: true)
    }

    private func rebuildRows(animated: Bool = false, direction: AnimationDirection? = nil) {
        let performUpdates = { [self] in
            for view in rowViews {
                rowsStackView.removeArrangedSubview(view)
                view.removeFromSuperview()
            }
            rowViews.removeAll()

            let groups = dayGroups()
            rowsStackView.isHidden = groups.isEmpty
            weekdaysStackView.isHidden = groups.isEmpty
            guard groups.isEmpty == false else { return }

            for days in groups {
                let rowView = LogsTimelineWeekRowView()
                rowView.selectionHandler = { [weak self] date in
                    guard let self else { return }
                    let normalized = Calendar.user.startOfDay(for: date)
                    guard Calendar.user.isDate(normalized, inSameDayAs: self.selectedDate) == false else { return }
                    self.selectedDate = normalized
                    self.updateRowSelections(animated: true)
                    self.notifySelectionChanged()
                    self.scrollToSelectedDay(animated: true)
                    self.updateWeekdayHighlight()
                }
                rowView.configure(mode: mode, days: days, selectedDate: selectedDate)
                rowsStackView.addArrangedSubview(rowView)
                rowViews.append(rowView)
            }

            updateRowSelections(animated: false)
            dayLogCounts = [:]
            refreshLogCounts()
        }

        if isAnimatingTransition {
            performUpdates()
            return
        }

        guard animated else {
            performUpdates()
            return
        }

        isAnimatingTransition = true

        if let direction,
           bounds.width > 0,
           let snapshot = contentStack.snapshotView(afterScreenUpdates: false) {
            snapshot.frame = contentStack.frame
            snapshot.isUserInteractionEnabled = false
            addSubview(snapshot)

            performUpdates()
            layoutIfNeeded()
            bringSubviewToFront(snapshot)

            let translation = bounds.width * direction.translationSign
            contentStack.transform = CGAffineTransform(translationX: translation, y: 0)
            contentStack.alpha = 0.0

            UIView.animate(
                withDuration: LocalConstant.Animation.duration,
                delay: 0.0,
                options: LocalConstant.Animation.curve,
                animations: {
                    snapshot.transform = CGAffineTransform(translationX: -translation, y: 0)
                    snapshot.alpha = 0.0
                    self.contentStack.transform = .identity
                    self.contentStack.alpha = 1.0
                },
                completion: { [weak self, weak snapshot] _ in
                    snapshot?.removeFromSuperview()
                    guard let self else { return }
                    contentStack.transform = .identity
                    contentStack.alpha = 1.0
                    isAnimatingTransition = false
                }
            )
        }
        else {
            UIView.transition(
                with: contentStack,
                duration: LocalConstant.Animation.duration,
                options: LocalConstant.Animation.crossDissolveOptions,
                animations: {
                    performUpdates()
                    self.layoutIfNeeded()
                },
                completion: { [weak self] _ in
                    guard let self else { return }
                    contentStack.transform = .identity
                    contentStack.alpha = 1.0
                    isAnimatingTransition = false
                }
            )
        }
    }

    private func updateRowSelections(animated: Bool) {
        for row in rowViews {
            row.updateSelection(selectedDate: selectedDate, animated: animated)
        }
        updateWeekdayHighlight()
    }

    func refreshLogCounts() {
        guard mode != .chronological else { return }
        guard rowViews.isEmpty == false else {
            dayLogCounts = [:]
            return
        }

        let calendar = Calendar.user
        let uniqueDates = Set(
            rowViews.flatMap { row in
                row.displayedDayConfigurations.map { calendar.startOfDay(for: $0.date) }
            }
        )
        guard uniqueDates.isEmpty == false else {
            dayLogCounts = [:]
            rowViews.forEach { $0.updateLogCounts([:]) }
            return
        }

        let sortedDates = uniqueDates.sorted()
        let counts = delegate?.logsTimelineSelectorView(self, logCountsFor: sortedDates) ?? [:]
        dayLogCounts = counts

        for row in rowViews {
            row.updateLogCounts(dayLogCounts)
        }
    }

    // MARK: - Actions

    @objc private func handleSwipe(_ gesture: UISwipeGestureRecognizer) {
        guard mode != .chronological else { return }
        switch gesture.direction {
        case .left:
            shiftRange(by: 1)
        case .right:
            shiftRange(by: -1)
        default:
            break
        }
    }

    @objc private func handleTitleTap() {
        delegate?.logsTimelineSelectorViewDidRequestDisplayModeToggle(self)
    }

    // MARK: - Helpers

    private func dayGroups() -> [[LogsTimelineWeekRowView.DayConfiguration]] {
        let calendar = Calendar.user
        switch mode {
        case .week:
            let start = referenceDate
            let daysPerWeek = LocalConstant.Weekday.displaySymbols.count
            let days = (0 ..< daysPerWeek).compactMap { offset -> LogsTimelineWeekRowView.DayConfiguration? in
                guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
                return LogsTimelineWeekRowView.DayConfiguration(date: date, isWithinDisplayedMonth: true)
            }
            return days.isEmpty ? [] : [days]
        case .month:
            let monthStart = referenceDate
            guard let range = calendar.range(of: .day, in: .month, for: monthStart) else { return [] }

            let daysPerWeek = LocalConstant.Weekday.displaySymbols.count
            let firstWeekday = calendar.component(.weekday, from: monthStart)
            let leadingDays = (firstWeekday - LocalConstant.Weekday.calendarSundayIndex + daysPerWeek) % daysPerWeek

            let daysInMonth = range.count
            guard let lastDay = calendar.date(byAdding: .day, value: daysInMonth - 1, to: monthStart) else { return [] }
            let lastWeekday = calendar.component(.weekday, from: lastDay)
            let trailingDays = (daysPerWeek - 1) - ((lastWeekday - LocalConstant.Weekday.calendarSundayIndex + daysPerWeek) % daysPerWeek)

            let totalDays = leadingDays + daysInMonth + trailingDays
            guard let firstDisplayDate = calendar.date(byAdding: .day, value: -leadingDays, to: monthStart) else { return [] }

            var groups: [[LogsTimelineWeekRowView.DayConfiguration]] = []
            for index in 0 ..< totalDays {
                guard let date = calendar.date(byAdding: .day, value: index, to: firstDisplayDate) else { continue }
                let isWithinMonth = calendar.isDate(date, equalTo: monthStart, toGranularity: .month)
                let configuration = LogsTimelineWeekRowView.DayConfiguration(date: date, isWithinDisplayedMonth: isWithinMonth)
                if index % daysPerWeek == 0 {
                    groups.append([])
                }
                groups[groups.count - 1].append(configuration)
            }
            return groups
        case .chronological:
            return []
        }
    }

    private func updateTitle(animated: Bool = false) {
        let calendar = Calendar.user
        let now = Date()
        let displayTimeZone = UserConfiguration.timeZone
        let newText: String? = {
            switch mode {
            case .week:
                guard let weekEnd = calendar.date(byAdding: .day, value: 6, to: referenceDate) else { return titleLabel.text }
                let currentWeekStart = startOfWeek(containing: now)
                if calendar.isDate(referenceDate, inSameDayAs: currentWeekStart) {
                    return "This Week"
                }

                let startString = referenceDate.houndFormatted(.template("MMM d"), displayTimeZone: displayTimeZone)
                let endString = weekEnd.houndFormatted(.template("MMM d"), displayTimeZone: displayTimeZone)
                let baseString = "\(startString) – \(endString)"

                let referenceYear = calendar.component(.year, from: referenceDate)
                let currentYear = calendar.component(.year, from: now)
                guard referenceYear != currentYear else {
                    return baseString
                }

                return "\(baseString), \(referenceYear)"
            case .month:
                let referenceYear = calendar.component(.year, from: referenceDate)
                let currentYear = calendar.component(.year, from: now)
                let template = referenceYear == currentYear ? "MMMM" : "MMMM yyyy"
                return referenceDate.houndFormatted(.template(template), displayTimeZone: displayTimeZone)
            case .chronological:
                return nil
            }
        }()

        guard animated else {
            titleLabel.text = newText
            return
        }

        UIView.transition(
            with: titleLabel,
            duration: LocalConstant.Animation.duration,
            options: .transitionCrossDissolve,
            animations: {
                self.titleLabel.text = newText
            },
            completion: nil
        )
    }

    private func updateWeekdayHighlight() {
        guard weekdayLabels.isEmpty == false else { return }

        let calendar = Calendar.user
        let weekday = calendar.component(.weekday, from: selectedDate)
        let count = weekdayLabels.count
        let index = (weekday - LocalConstant.Weekday.calendarSundayIndex + count) % count

        for (position, label) in weekdayLabels.enumerated() {
            let alpha: CGFloat = position == index ? 1.0 : LocalConstant.Style.weekdayAlpha
            label.textColor = LocalConstant.Style.headerTitleColor.withAlphaComponent(alpha)
        }
    }

    private func scrollToSelectedDay(animated: Bool) {
        _ = animated
    }

    private func notifySelectionChanged() {
        delegate?.logsTimelineSelectorView(self, didSelectDate: selectedDate)
    }

    private func referenceAnchor(for date: Date) -> Date {
        switch mode {
        case .week:
            return startOfWeek(containing: date)
        case .month:
            return startOfMonth(containing: date)
        case .chronological:
            return date
        }
    }

    private func isDate(_ date: Date, withinDisplayRangeFor mode: LogsDisplayMode, referenceDate: Date) -> Bool {
        let calendar = Calendar.user
        switch mode {
        case .week:
            return calendar.isDate(date, equalTo: referenceDate, toGranularity: .weekOfYear)
        case .month:
            return calendar.isDate(date, equalTo: referenceDate, toGranularity: .month)
        case .chronological:
            return false
        }
    }

    private func fallbackReferenceDate(for mode: LogsDisplayMode, previousReferenceDate: Date) -> Date {
        switch mode {
        case .week:
            return startOfWeek(containing: previousReferenceDate)
        case .month:
            return startOfMonth(containing: previousReferenceDate)
        case .chronological:
            return previousReferenceDate
        }
    }

    private func startOfWeek(containing date: Date) -> Date {
        let calendar = Calendar.user
        let normalized = calendar.startOfDay(for: date)
        let weekday = calendar.component(.weekday, from: normalized)
        let daysPerWeek = LocalConstant.Weekday.displaySymbols.count
        let offset = (weekday - LocalConstant.Weekday.calendarSundayIndex + daysPerWeek) % daysPerWeek
        return calendar.date(byAdding: .day, value: -offset, to: normalized) ?? normalized
    }

    private func startOfMonth(containing date: Date) -> Date {
        let calendar = Calendar.user
        let comps = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: comps).map { calendar.startOfDay(for: $0) } ?? calendar.startOfDay(for: date)
    }
}
