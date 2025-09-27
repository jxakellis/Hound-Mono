//
//  LogsTimelineWeekRowView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/27/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class LogsTimelineWeekRowView: HoundView {
    // MARK: - Local

    struct DayConfiguration {
        let date: Date
        let isWithinDisplayedMonth: Bool
    }

    private enum LocalConstant {
        enum Layout {
            static let dayButtonSpacing = Constant.Constraint.Spacing.contentTightIntraHori
        }

        enum Style {
            static let outsideMonthAlpha: CGFloat = 0.45
        }
    }

    private struct DayItem {
        let configuration: DayConfiguration
        let button: HoundButton
    }

    // MARK: - Callback

    var selectionHandler: ((Date) -> Void)?

    // MARK: - Properties

    private var mode: LogsDisplayMode = .week
    private var selectedDate: Date = Calendar.user.startOfDay(for: Date())
    private var dayItems: [DayItem] = []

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

    // MARK: - Elements

    private let stackView: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.alignment = .fill
        stack.distribution = .fillEqually
        stack.spacing = LocalConstant.Layout.dayButtonSpacing
        return stack
    }()

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        addSubview(stackView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        stackView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    // MARK: - Configure

    func configure(mode: LogsDisplayMode, days: [DayConfiguration], selectedDate: Date) {
        guard days.count == 7 else { return }

        self.mode = mode
        self.selectedDate = Calendar.user.startOfDay(for: selectedDate)

        rebuildDayButtons(with: days)
    }

    func updateSelection(selectedDate: Date) {
        self.selectedDate = Calendar.user.startOfDay(for: selectedDate)
        refreshButtonStyles()
    }

    func contains(date: Date) -> Bool {
        return dayItems.contains { Calendar.user.isDate($0.configuration.date, inSameDayAs: date) }
    }

    func rectFor(date: Date) -> CGRect? {
        guard let item = dayItems.first(where: { Calendar.user.isDate($0.configuration.date, inSameDayAs: date) }) else {
            return nil
        }
        return item.button.frame
    }

    // MARK: - Functions

    private func rebuildDayButtons(with days: [DayConfiguration]) {
        for view in stackView.arrangedSubviews {
            stackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        dayItems.removeAll()

        for configuration in days {
            let button = makeDayButton(for: configuration)
            stackView.addArrangedSubview(button)
            applyLayoutConstraints(to: button)
            dayItems.append(DayItem(configuration: configuration, button: button))
        }

        refreshButtonStyles()
    }

    private func makeDayButton(for configuration: DayConfiguration) -> HoundButton {
        let button = HoundButton(huggingPriority: 240, compressionResistancePriority: 240)
        button.shouldInsetText = true
        button.titleLabel?.font = Constant.Visual.Font.emphasizedTertiaryRegularLabel
        button.titleLabel?.numberOfLines = mode == .week ? 2 : 1
        button.titleLabel?.textAlignment = .center
        button.titleLabel?.lineBreakMode = .byWordWrapping

        if mode == .week {
            let weekday = weekdayFormatter.string(from: configuration.date)
            let day = dayFormatter.string(from: configuration.date)
            button.setTitle("\(weekday)\n\(day)", for: .normal)
        }
        else {
            button.setTitle(dayFormatter.string(from: configuration.date), for: .normal)
        }

        button.applyStyle(.borderThinGray)

        let action = UIAction { [weak self] _ in
            self?.handleSelection(for: configuration.date)
        }
        button.addAction(action, for: .touchUpInside)

        return button
    }

    private func applyLayoutConstraints(to button: HoundButton) {
        button.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Button.smallHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.smallMaxHeight)
            make.width.equalTo(button.snp.height)
        }
    }

    private func handleSelection(for date: Date) {
        let normalizedDate = Calendar.user.startOfDay(for: date)
        guard Calendar.user.isDate(normalizedDate, inSameDayAs: selectedDate) == false else { return }
        selectedDate = normalizedDate
        refreshButtonStyles()
        selectionHandler?(normalizedDate)
    }

    private func refreshButtonStyles() {
        let calendar = Calendar.user
        for item in dayItems {
            let isSelected = calendar.isDate(item.configuration.date, inSameDayAs: selectedDate)
            applyStyle(for: item.button, dayConfiguration: item.configuration, isSelected: isSelected)
        }
    }

    private func applyStyle(for button: HoundButton, dayConfiguration: DayConfiguration, isSelected: Bool) {
        if isSelected {
            button.backgroundColor = UIColor.systemBlue
            button.setTitleColor(UIColor.systemBackground, for: .normal)
            button.applyStyle(.noBorderRounded)
            button.alpha = 1.0
        }
        else {
            button.backgroundColor = UIColor.systemBackground
            let titleColor: UIColor = dayConfiguration.isWithinDisplayedMonth || mode == .week ? .label : .secondaryLabel
            button.setTitleColor(titleColor, for: .normal)
            button.applyStyle(.borderThinGray)
            button.alpha = dayConfiguration.isWithinDisplayedMonth || mode == .week ? 1.0 : LocalConstant.Style.outsideMonthAlpha
        }
    }
}
