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
            static let daysPerWeek = 7
        }

        enum Style {
            static let outsideMonthAlpha: CGFloat = 0.45
            static let unselectedBackgroundAlpha: CGFloat = 0.18

            static var selectedBackgroundColor: UIColor { UIColor.systemBackground }
            static var selectedTitleColor: UIColor { UIColor.systemBlue }
            static var unselectedTitleColor: UIColor { UIColor.systemBackground }
            static var unselectedBackgroundColor: UIColor {
                UIColor.systemBackground.withAlphaComponent(unselectedBackgroundAlpha)
            }
        }

        enum Animation {
            static let duration = Constant.Visual.Animation.selectSingleElement
            static let options: UIView.AnimationOptions = [.transitionCrossDissolve, .allowAnimatedContent]
        }

        enum DayBadge {
            static let overflowThreshold = 99
            static let overflowText = "99+"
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
    private var dayLogCounts: [Date: Int] = [:]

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
        guard days.count == LocalConstant.Layout.daysPerWeek else { return }

        self.mode = mode
        self.selectedDate = Calendar.user.startOfDay(for: selectedDate)

        rebuildDayButtons(with: days)
    }

    func updateSelection(selectedDate: Date, animated: Bool = false) {
        self.selectedDate = Calendar.user.startOfDay(for: selectedDate)
        refreshButtonStyles(animated: animated)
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

        refreshButtonStyles(animated: false)
        updateLogCounts(dayLogCounts)
    }

    private func makeDayButton(for configuration: DayConfiguration) -> HoundButton {
        let button = HoundButton(huggingPriority: 240, compressionResistancePriority: 240)
        button.staticCornerRadius = nil
        button.shouldInsetText = false
        button.titleLabel?.font = Constant.Visual.Font.emphasizedTertiaryRegularLabel
        button.titleLabel?.numberOfLines = 1
        button.titleLabel?.textAlignment = .center
        button.titleLabel?.lineBreakMode = .byWordWrapping

        let day = dayFormatter.string(from: configuration.date)
        button.setTitle(day, for: .normal)

        button.applyStyle(.noBorderRounded)
        button.allowsRoundedCornerOverflow = true

        let action = UIAction { [weak self] _ in
            self?.handleSelection(for: configuration.date)
        }
        button.addAction(action, for: .touchUpInside)

        applyBadge(for: configuration.date, to: button)

        return button
    }

    private func applyLayoutConstraints(to button: HoundButton) {
        button.snp.makeConstraints { make in
            make.width.equalTo(self.snp.width)
                .multipliedBy(Constant.Constraint.Button.smallHeightMultiplier)
                .priority(.high)
            make.width.lessThanOrEqualTo(Constant.Constraint.Button.smallMaxHeight)
        }
    }

    private func handleSelection(for date: Date) {
        let normalizedDate = Calendar.user.startOfDay(for: date)
        guard Calendar.user.isDate(normalizedDate, inSameDayAs: selectedDate) == false else { return }
        selectedDate = normalizedDate
        refreshButtonStyles(animated: true)
        selectionHandler?(normalizedDate)
    }

    private func refreshButtonStyles(animated: Bool) {
        let calendar = Calendar.user
        for item in dayItems {
            let isSelected = calendar.isDate(item.configuration.date, inSameDayAs: selectedDate)
            applyStyle(
                for: item.button,
                dayConfiguration: item.configuration,
                isSelected: isSelected,
                animated: animated
            )
        }
    }

    private func applyStyle(for button: HoundButton,
                            dayConfiguration: DayConfiguration,
                            isSelected: Bool,
                            animated: Bool) {
        let updates = {
            button.isSelected = isSelected
            if isSelected {
                button.backgroundColor = LocalConstant.Style.selectedBackgroundColor
                button.setTitleColor(LocalConstant.Style.selectedTitleColor, for: .normal)
                button.alpha = 1.0
            }
            else {
                let isWithinMonth = dayConfiguration.isWithinDisplayedMonth || self.mode == .week
                button.backgroundColor = isWithinMonth
                    ? LocalConstant.Style.unselectedBackgroundColor
                    : .clear
                let titleColor: UIColor = isWithinMonth
                    ? LocalConstant.Style.unselectedTitleColor
                    : LocalConstant.Style.unselectedTitleColor.withAlphaComponent(LocalConstant.Style.outsideMonthAlpha)
                button.setTitleColor(titleColor, for: .normal)
                button.alpha = isWithinMonth ? 1.0 : LocalConstant.Style.outsideMonthAlpha
            }
        }

        let shouldAnimate = animated && button.isSelected != isSelected
        if shouldAnimate {
            UIView.transition(
                with: button,
                duration: LocalConstant.Animation.duration,
                options: LocalConstant.Animation.options,
                animations: updates,
                completion: nil
            )
        }
        else {
            updates()
        }
    }

    // MARK: - Log Counts

    func updateLogCounts(_ counts: [Date: Int]) {
        dayLogCounts = counts

        let calendar = Calendar.user
        for item in dayItems {
            let normalizedDate = calendar.startOfDay(for: item.configuration.date)
            let count = counts[normalizedDate] ?? 0
            applyBadge(count, to: item.button)
        }
    }

    var displayedDayConfigurations: [DayConfiguration] {
        return dayItems.map { $0.configuration }
    }

    private func applyBadge(for date: Date, to button: HoundButton) {
        let normalizedDate = Calendar.user.startOfDay(for: date)
        let count = dayLogCounts[normalizedDate] ?? 0
        applyBadge(count, to: button)
    }

    private func applyBadge(_ count: Int, to button: HoundButton) {
        guard count > 0 else {
            button.badgeVisible = false
            button.badgeValue = nil
            button.badgeText = nil
            return
        }

        button.badgeVisible = true
        if count > LocalConstant.DayBadge.overflowThreshold {
            button.badgeValue = nil
            button.badgeText = LocalConstant.DayBadge.overflowText
        }
        else {
            button.badgeText = nil
            button.badgeValue = count
        }
    }
}
