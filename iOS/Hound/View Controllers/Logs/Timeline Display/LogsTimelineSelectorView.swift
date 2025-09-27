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
    private enum Constant {
        enum Layout {
            static let headerSpacing = Constant.Constraint.Spacing.contentIntraVert
            static let contentInset = Constant.Constraint.Spacing.absoluteHoriInset
            static let dayButtonSpacing = Constant.Constraint.Spacing.contentTightIntraHori
        }

        enum Accessibility {
            static let previousHint = "Show previous range"
            static let nextHint = "Show next range"
        }
    }

    private struct DayItem {
        let date: Date
        let button: HoundButton
    }

    weak var delegate: LogsTimelineSelectorViewDelegate?

    private var mode: LogsDisplayMode = .week
    private var referenceDate: Date = Calendar.user.startOfDay(for: Date())
    private var selectedDate: Date = Calendar.user.startOfDay(for: Date())
    private var dayItems: [DayItem] = []

    private let headerStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.distribution = .fill
        stack.spacing = Constant.Layout.dayButtonSpacing
        return stack
    }()

    private lazy var previousButton: HoundButton = {
        let button = HoundButton(huggingPriority: 240, compressionResistancePriority: 240)
        button.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .systemBackground))
        button.accessibilityHint = Constant.Accessibility.previousHint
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
        button.accessibilityHint = Constant.Accessibility.nextHint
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

    private let daysScrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.alwaysBounceHorizontal = true
        return scrollView
    }()

    private let daysStackView: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.distribution = .equalSpacing
        stack.spacing = Constant.Layout.dayButtonSpacing
        return stack
    }()

    private let weekdayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale.autoupdatingCurrent
        formatter.timeZone = UserConfiguration.timeZone
        formatter.setLocalizedDateFormatFromTemplate("EEE")
        return formatter
    }()

    private let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale.autoupdatingCurrent
        formatter.timeZone = UserConfiguration.timeZone
        formatter.setLocalizedDateFormatFromTemplate("d")
        return formatter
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

        addSubview(daysScrollView)
        daysScrollView.addSubview(daysStackView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        NSLayoutConstraint.activate([
            headerStack.topAnchor.constraint(equalTo: topAnchor, constant: Constant.Layout.headerSpacing),
            headerStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Constant.Layout.contentInset),
            headerStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Constant.Layout.contentInset)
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
            daysScrollView.topAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: Constant.Layout.headerSpacing),
            daysScrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            daysScrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            daysScrollView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -Constant.Layout.headerSpacing)
        ])

        NSLayoutConstraint.activate([
            daysStackView.topAnchor.constraint(equalTo: daysScrollView.contentLayoutGuide.topAnchor),
            daysStackView.bottomAnchor.constraint(equalTo: daysScrollView.contentLayoutGuide.bottomAnchor),
            daysStackView.leadingAnchor.constraint(equalTo: daysScrollView.contentLayoutGuide.leadingAnchor, constant: Constant.Layout.contentInset),
            daysStackView.trailingAnchor.constraint(equalTo: daysScrollView.contentLayoutGuide.trailingAnchor, constant: -Constant.Layout.contentInset),
            daysStackView.heightAnchor.constraint(equalTo: daysScrollView.frameLayoutGuide.heightAnchor)
        ])
    }

    func configure(mode: LogsDisplayMode, selectedDate: Date) {
        guard mode != .chronological else { return }

        self.mode = mode
        self.selectedDate = Calendar.user.startOfDay(for: selectedDate)
        referenceDate = referenceAnchor(for: self.selectedDate)

        rebuildDayButtons()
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

        rebuildDayButtons()
        updateTitle()
        notifySelectionChanged()
        scrollToSelectedDay(animated: true)
    }

    private func rebuildDayButtons() {
        for view in daysStackView.arrangedSubviews {
            daysStackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        dayItems.removeAll()

        let calendar = Calendar.user
        let generator = daySequence()

        for date in generator {
            let button = makeDayButton(for: date)
            daysStackView.addArrangedSubview(button)
            NSLayoutConstraint.activate([
                button.createSquareAspectRatio(),
                button.createHeightMultiplier(Constant.Constraint.Button.smallHeightMultiplier, relativeToWidthOf: self),
                button.createMaxHeight(Constant.Constraint.Button.smallMaxHeight)
            ])
            dayItems.append(DayItem(date: date, button: button))
        }

        updateButtonSelectionStates()
    }

    private func daySequence() -> [Date] {
        let calendar = Calendar.user
        switch mode {
        case .week:
            return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: referenceDate) }
        case .month:
            let range = calendar.range(of: .day, in: .month, for: referenceDate) ?? 1..<32
            return range.compactMap { day -> Date? in
                return calendar.date(byAdding: .day, value: day - range.lowerBound, to: referenceDate)
            }
        case .chronological:
            return []
        }
    }

    private func makeDayButton(for date: Date) -> HoundButton {
        let button = HoundButton(huggingPriority: 240, compressionResistancePriority: 240)
        button.shouldInsetText = true
        button.titleLabel?.font = Constant.Visual.Font.emphasizedTertiaryRegularLabel
        button.titleLabel?.numberOfLines = mode == .week ? 2 : 1
        button.titleLabel?.textAlignment = .center
        button.titleLabel?.lineBreakMode = .byWordWrapping

        let day = dayFormatter.string(from: date)
        if mode == .week {
            let weekday = weekdayFormatter.string(from: date)
            button.setTitle("\(weekday)\n\(day)", for: .normal)
        }
        else {
            button.setTitle(day, for: .normal)
        }

        let action = UIAction { [weak self] _ in
            guard let self else { return }
            self.selectedDate = Calendar.user.startOfDay(for: date)
            self.updateButtonSelectionStates()
            self.notifySelectionChanged()
        }
        button.addAction(action, for: .touchUpInside)

        button.applyStyle(.borderThinGray)
        return button
    }

    private func updateButtonSelectionStates() {
        let calendar = Calendar.user
        for item in dayItems {
            let isSelected = calendar.isDate(item.date, inSameDayAs: selectedDate)
            applySelectionStyle(isSelected: isSelected, for: item.button)
        }
    }

    private func applySelectionStyle(isSelected: Bool, for button: HoundButton) {
        if isSelected {
            button.backgroundColor = UIColor.systemBlue
            button.setTitleColor(UIColor.systemBackground, for: .normal)
            button.applyStyle(.noBorderRounded)
        }
        else {
            button.backgroundColor = UIColor.systemBackground
            button.setTitleColor(UIColor.label, for: .normal)
            button.applyStyle(.borderThinGray)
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
        guard let item = dayItems.first(where: { Calendar.user.isDate($0.date, inSameDayAs: selectedDate) }) else { return }
        layoutIfNeeded()
        let rect = daysScrollView.convert(item.button.bounds, from: item.button)
        daysScrollView.scrollRectToVisible(rect.insetBy(dx: -Constant.Layout.contentInset, dy: 0), animated: animated)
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
