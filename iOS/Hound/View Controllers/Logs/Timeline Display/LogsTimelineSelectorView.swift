//
//  LogsTimelineSelectorView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/27/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol LogsTimelineSelectorViewDelegate: AnyObject {
    func logsTimelineSelectorView(_ view: LogsTimelineSelectorView, didSelectDate date: Date)
}

final class LogsTimelineSelectorView: HoundView {
    private enum LocalConstant {
        enum Layout {
            static let headerSpacing = Constant.Constraint.Spacing.contentIntraVert
            static let contentInset = Constant.Constraint.Spacing.absoluteHoriInset
            static let headerItemSpacing = Constant.Constraint.Spacing.contentTightIntraHori
            static let rowSpacing = Constant.Constraint.Spacing.contentTightIntraVert
        }

        enum Accessibility {
            static let previousHint = "Show previous range"
            static let nextHint = "Show next range"
        }
    }

    weak var delegate: LogsTimelineSelectorViewDelegate?

    private var mode: LogsDisplayMode = .week
    private var referenceDate: Date = Calendar.user.startOfDay(for: Date())
    private var selectedDate: Date = Calendar.user.startOfDay(for: Date())
    private var rowViews: [LogsTimelineWeekRowView] = []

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
        button.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .systemBackground))
        button.accessibilityHint = LocalConstant.Accessibility.previousHint
        let action = UIAction { [weak self] _ in
            self?.shiftRange(by: -1)
        }
        button.addAction(action, for: .touchUpInside)
        return button
    }()

    private lazy var nextButton: HoundButton = {
        let button = HoundButton(huggingPriority: 240, compressionResistancePriority: 240)
        button.setImage(UIImage(systemName: "chevron.right"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .systemBackground))
        button.accessibilityHint = LocalConstant.Accessibility.nextHint
        let action = UIAction { [weak self] _ in
            self?.shiftRange(by: 1)
        }
        button.addAction(action, for: .touchUpInside)
        return button
    }()

    private let titleLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textAlignment = .center
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.numberOfLines = 1
        return label
    }()

    private let rowsScrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.alwaysBounceVertical = false
        return scrollView
    }()

    private let rowsStackView: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.alignment = .fill
        stack.distribution = .fill
        stack.spacing = LocalConstant.Layout.rowSpacing
        return stack
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupGeneratedViews()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("NIB/Storyboard is not supported")
    }

    override func setupGeneratedViews() {
        backgroundColor = UIColor.secondarySystemBackground
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        addSubview(headerStack)
        headerStack.addArrangedSubview(previousButton)
        headerStack.addArrangedSubview(titleLabel)
        headerStack.addArrangedSubview(nextButton)

        addSubview(rowsScrollView)
        rowsScrollView.addSubview(rowsStackView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        NSLayoutConstraint.activate([
            headerStack.topAnchor.constraint(equalTo: topAnchor, constant: LocalConstant.Layout.headerSpacing),
            headerStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: LocalConstant.Layout.contentInset),
            headerStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -LocalConstant.Layout.contentInset)
        ])

        NSLayoutConstraint.activate([
            previousButton.createSquareAspectRatio(),
            previousButton.createHeightMultiplier(Constant.Constraint.Button.smallHeightMultiplier, relativeToWidthOf: self),
            previousButton.createMaxHeight(Constant.Constraint.Button.smallMaxHeight)
        ])

        NSLayoutConstraint.activate([
            nextButton.createSquareAspectRatio(),
            nextButton.createHeightMultiplier(Constant.Constraint.Button.smallHeightMultiplier, relativeToWidthOf: self),
            nextButton.createMaxHeight(Constant.Constraint.Button.smallMaxHeight)
        ])

        NSLayoutConstraint.activate([
            rowsScrollView.topAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: LocalConstant.Layout.headerSpacing),
            rowsScrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            rowsScrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            rowsScrollView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -LocalConstant.Layout.headerSpacing)
        ])

        NSLayoutConstraint.activate([
            rowsStackView.topAnchor.constraint(equalTo: rowsScrollView.contentLayoutGuide.topAnchor, constant: LocalConstant.Layout.headerSpacing),
            rowsStackView.bottomAnchor.constraint(equalTo: rowsScrollView.contentLayoutGuide.bottomAnchor, constant: -LocalConstant.Layout.headerSpacing),
            rowsStackView.leadingAnchor.constraint(equalTo: rowsScrollView.contentLayoutGuide.leadingAnchor, constant: LocalConstant.Layout.contentInset),
            rowsStackView.trailingAnchor.constraint(equalTo: rowsScrollView.contentLayoutGuide.trailingAnchor, constant: -LocalConstant.Layout.contentInset),
            rowsStackView.widthAnchor.constraint(equalTo: rowsScrollView.frameLayoutGuide.widthAnchor, constant: -2 * LocalConstant.Layout.contentInset).withPriority(.defaultHigh)
        ])
    }

    func configure(mode: LogsDisplayMode, selectedDate: Date) {
        guard mode != .chronological else { return }

        self.mode = mode
        self.selectedDate = Calendar.user.startOfDay(for: selectedDate)
        referenceDate = referenceAnchor(for: self.selectedDate)

        rebuildRows()
        updateTitle()
        scrollToSelectedDay(animated: false)
    }

    private func shiftRange(by value: Int) {
        let calendar = Calendar.user
        switch mode {
        case .week:
            guard let newReference = calendar.date(byAdding: .weekOfYear, value: value, to: referenceDate) else { return }
            referenceDate = calendar.startOfDay(for: newReference)
            selectedDate = calendar.date(byAdding: .day, value: weekdayOffset(), to: referenceDate) ?? referenceDate
        case .month:
            guard let newReference = calendar.date(byAdding: .month, value: value, to: referenceDate) else { return }
            referenceDate = calendar.startOfDay(for: newReference)
            let currentDay = calendar.component(.day, from: selectedDate)
            let range = calendar.range(of: .day, in: .month, for: referenceDate) ?? 1..<32
            let clampedDay = min(max(range.lowerBound, currentDay), range.upperBound - 1)
            selectedDate = calendar.date(byAdding: .day, value: clampedDay - range.lowerBound, to: referenceDate) ?? referenceDate
        case .chronological:
            return
        }

        rebuildRows()
        updateTitle()
        notifySelectionChanged()
        scrollToSelectedDay(animated: true)
    }

    private func rebuildRows() {
        for view in rowViews {
            rowsStackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        rowViews.removeAll()

        let groups = dayGroups()
        guard groups.isEmpty == false else { return }

        rowsScrollView.alwaysBounceVertical = (mode == .month)

        for days in groups {
            let rowView = LogsTimelineWeekRowView()
            rowView.selectionHandler = { [weak self] date in
                guard let self else { return }
                let normalized = Calendar.user.startOfDay(for: date)
                guard Calendar.user.isDate(normalized, inSameDayAs: self.selectedDate) == false else { return }
                self.selectedDate = normalized
                self.updateRowSelections()
                self.notifySelectionChanged()
                self.scrollToSelectedDay(animated: true)
            }
            rowView.configure(mode: mode, days: days, selectedDate: selectedDate)
            rowsStackView.addArrangedSubview(rowView)
            rowViews.append(rowView)
        }

        updateRowSelections()
    }

    private func dayGroups() -> [[LogsTimelineWeekRowView.DayConfiguration]] {
        let calendar = Calendar.user
        switch mode {
        case .week:
            let start = referenceDate
            let days = (0..<7).compactMap { offset -> LogsTimelineWeekRowView.DayConfiguration? in
                guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
                return LogsTimelineWeekRowView.DayConfiguration(date: date, isWithinDisplayedMonth: true)
            }
            return days.isEmpty ? [] : [days]
        case .month:
            let monthStart = referenceDate
            guard let range = calendar.range(of: .day, in: .month, for: monthStart) else { return [] }

            let sundayIndex = 1
            let firstWeekday = calendar.component(.weekday, from: monthStart)
            let leadingDays = (firstWeekday - sundayIndex + 7) % 7

            let daysInMonth = range.count
            guard let lastDay = calendar.date(byAdding: .day, value: daysInMonth - 1, to: monthStart) else { return [] }
            let lastWeekday = calendar.component(.weekday, from: lastDay)
            let trailingDays = 6 - ((lastWeekday - sundayIndex + 7) % 7)

            let totalDays = leadingDays + daysInMonth + trailingDays
            guard let firstDisplayDate = calendar.date(byAdding: .day, value: -leadingDays, to: monthStart) else { return [] }

            var groups: [[LogsTimelineWeekRowView.DayConfiguration]] = []
            for index in 0..<totalDays {
                guard let date = calendar.date(byAdding: .day, value: index, to: firstDisplayDate) else { continue }
                let isWithinMonth = calendar.isDate(date, equalTo: monthStart, toGranularity: .month)
                let configuration = LogsTimelineWeekRowView.DayConfiguration(date: date, isWithinDisplayedMonth: isWithinMonth)
                if index % 7 == 0 {
                    groups.append([])
                }
                groups[groups.count - 1].append(configuration)
            }
            return groups
        case .chronological:
            return []
        }
    }

    private func updateRowSelections() {
        for row in rowViews {
            row.updateSelection(selectedDate: selectedDate)
        }
    }

    private func updateTitle() {
        let calendar = Calendar.user
        switch mode {
        case .week:
            guard let weekEnd = calendar.date(byAdding: .day, value: 6, to: referenceDate) else { return }
            let startTemplate = "MMM d"
            let endTemplate: String = {
                let startYear = calendar.component(.year, from: referenceDate)
                let endYear = calendar.component(.year, from: weekEnd)
                return startYear == endYear ? "MMM d" : "MMM d yyyy"
            }()
            let startString = referenceDate.houndFormatted(.template(startTemplate), displayTimeZone: UserConfiguration.timeZone)
            let endString = weekEnd.houndFormatted(.template(endTemplate), displayTimeZone: UserConfiguration.timeZone)
            titleLabel.text = "\(startString) – \(endString)"
        case .month:
            titleLabel.text = referenceDate.houndFormatted(.template("MMMM yyyy"), displayTimeZone: UserConfiguration.timeZone)
        case .chronological:
            titleLabel.text = nil
        }
    }

    private func scrollToSelectedDay(animated: Bool) {
        layoutIfNeeded()
        rowsScrollView.layoutIfNeeded()
        guard let row = rowViews.first(where: { $0.contains(date: selectedDate) }),
              let rectInRow = row.rectFor(date: selectedDate) else { return }
        let convertedRect = row.convert(rectInRow, to: rowsScrollView)
        let paddedRect = convertedRect.insetBy(dx: -LocalConstant.Layout.contentInset, dy: -LocalConstant.Layout.headerSpacing)
        rowsScrollView.scrollRectToVisible(paddedRect, animated: animated)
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

    private func startOfWeek(containing date: Date) -> Date {
        let calendar = Calendar.user
        let normalized = calendar.startOfDay(for: date)
        let weekday = calendar.component(.weekday, from: normalized)
        let sundayIndex = 1
        let offset = (weekday - sundayIndex + 7) % 7
        return calendar.date(byAdding: .day, value: -offset, to: normalized) ?? normalized
    }

    private func startOfMonth(containing date: Date) -> Date {
        let calendar = Calendar.user
        let comps = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: comps).map { calendar.startOfDay(for: $0) } ?? calendar.startOfDay(for: date)
    }

    private func weekdayOffset() -> Int {
        let calendar = Calendar.user
        let referenceWeekday = calendar.component(.weekday, from: referenceDate)
        let selectedWeekday = calendar.component(.weekday, from: selectedDate)
        return (selectedWeekday - referenceWeekday + 7) % 7
    }
}
