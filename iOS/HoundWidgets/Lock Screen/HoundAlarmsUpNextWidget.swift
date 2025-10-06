//
//  HoundAlarmsUpNextWidget.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

#if canImport(WidgetKit)
import HoundConstants
import SwiftUI
import WidgetKit

@available(iOS 16.0, *)
private enum AlarmsUpNextWidgetConstant {
    static let countdownThreshold: TimeInterval = 60.0
    static let countdownUpdateInterval: TimeInterval = 1.0
}

@available(iOS 16.0, *)
struct AlarmsUpNextEntry: TimelineEntry {
    let date: Date
    let snapshot: AlarmsUpNextWidgetSnapshot
}

@available(iOS 16.0, *)
struct AlarmsUpNextProvider: TimelineProvider {
    func placeholder(in _: Context) -> AlarmsUpNextEntry {
        let now = Date()
        return AlarmsUpNextEntry(date: now, snapshot: .placeholder(date: now))
    }

    func getSnapshot(in _: Context, completion: @escaping (AlarmsUpNextEntry) -> Void) {
        let now = Date()
        let snapshot = AlarmsUpNextSnapshotLoader.snapshot() ?? .placeholder(date: now)
        let entry = AlarmsUpNextEntry(date: now, snapshot: snapshot)
        completion(entry)
    }

    func getTimeline(in _: Context, completion: @escaping (Timeline<AlarmsUpNextEntry>) -> Void) {
        let now = Date()
        let snapshot = AlarmsUpNextSnapshotLoader.snapshot() ?? .placeholder(date: now)
        let timeline = AlarmsUpNextTimelineCalculator.timeline(for: snapshot, referenceDate: now)
        completion(timeline)
    }
}

@available(iOS 16.0, *)
private enum AlarmsUpNextSnapshotLoader {
    static func snapshot() -> AlarmsUpNextWidgetSnapshot? {
        return snapshotStore.loadSnapshot()
    }

    private static let snapshotStore = SnapshotStore<AlarmsUpNextWidgetSnapshot>(
        userDefaults: UserDefaults(suiteName: Constant.Widget.appGroupIdentifier),
        storageKey: Constant.Widget.Storage.alarmsUpNextSnapshotKey
    )
}

@available(iOS 16.0, *)
private enum AlarmsUpNextTimelineCalculator {
    static func timeline(for snapshot: AlarmsUpNextWidgetSnapshot, referenceDate: Date) -> Timeline<AlarmsUpNextEntry> {
        let reloadDate = reloadDate(for: snapshot, relativeTo: referenceDate)
        return WidgetTimelineBuilder<AlarmsUpNextEntry>.timeline(
            referenceDate: referenceDate,
            reloadDate: reloadDate,
            refreshCadence: Constant.Widget.Timeline.entryRefreshCadence,
            maximumEntryCount: Constant.Widget.Timeline.maximumTimelineEntryCount
        ) { entryDate in
            AlarmsUpNextEntry(date: entryDate, snapshot: snapshot)
        }
    }

    static func reloadDate(for snapshot: AlarmsUpNextWidgetSnapshot, relativeTo referenceDate: Date) -> Date {
        let upcomingReminders = snapshot.upcomingReminders(relativeTo: referenceDate)
        let earliestReminder = upcomingReminders.first?.executionDate
        let base = earliestReminder?
            .addingTimeInterval(Constant.Widget.Timeline.reloadGracePeriod)
            ?? referenceDate.addingTimeInterval(
                upcomingReminders.isEmpty ? Constant.Widget.Timeline.noReminderReloadInterval : Constant.Widget.Timeline.defaultReloadInterval
            )

        let minimum = referenceDate.addingTimeInterval(Constant.Widget.Timeline.minimumReloadInterval)
        let maximum = referenceDate.addingTimeInterval(Constant.Widget.Timeline.maximumReloadInterval)

        if base < minimum {
            return minimum
        }
        if base > maximum {
            return maximum
        }
        return base
    }
}

@available(iOS 16.0, *)
struct AlarmsUpNextWidgetEntryView: View {
    let entry: AlarmsUpNextEntry

    private enum LocalConstant {
        static let rowSpacing: CGFloat = Constant.Constraint.Spacing.contentIntraVert
        static let noUpcomingRemindersLabel = "No upcoming alarms"
        static let staleSnapshotLabel = "Open Hound to refresh"
        static let dueLabel = "Now"
        static let soonLabel = "Soon"
        static let dueAccessibilityLabel = "Starting now"
        static let reminderMinimumScaleFactor: CGFloat = 0.5
        static let reminderLineLimit: Int = 1
        static let countdownFallbackFormat = "%llds"
        static let countdownAccessibilityFormat = "Starting in %lld seconds"

        static let durationFormatter: DateComponentsFormatter = {
            let formatter = DateComponentsFormatter()
            formatter.allowedUnits = [.day, .hour, .minute]
            formatter.unitsStyle = .abbreviated
            formatter.maximumUnitCount = 2
            formatter.zeroFormattingBehavior = [.dropLeading]
            return formatter
        }()

        static let countdownFormatter: DateComponentsFormatter = {
            let formatter = DateComponentsFormatter()
            formatter.allowedUnits = [.second]
            formatter.unitsStyle = .abbreviated
            formatter.maximumUnitCount = 1
            formatter.zeroFormattingBehavior = [.dropLeading]
            return formatter
        }()

        static let relativeFormatter: RelativeDateTimeFormatter = {
            let formatter = RelativeDateTimeFormatter()
            formatter.unitsStyle = .full
            return formatter
        }()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: LocalConstant.rowSpacing) {
            if displayedReminders.isEmpty {
                Text(emptyStateText)
                    .font(Font(Constant.Visual.Font.emphasizedTertiaryRegularLabel))
                    .foregroundStyle(Color.primary)
                    .lineLimit(LocalConstant.reminderLineLimit)
                    .minimumScaleFactor(LocalConstant.reminderMinimumScaleFactor)
                    .truncationMode(.middle)
            }
            else {
                ForEach(displayedReminders) { reminder in
                    reminderText(reminder)
                        .font(Font(Constant.Visual.Font.emphasizedTertiaryRegularLabel))
                        .foregroundStyle(Color.primary)
                        .lineLimit(LocalConstant.reminderLineLimit)
                        .minimumScaleFactor(LocalConstant.reminderMinimumScaleFactor)
                        .truncationMode(.middle)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetAccentable()
        .widgetURL(Constant.Link.openApp)
    }

    private var displayedReminders: [AlarmsUpNextWidgetSnapshot.Reminder] {
        entry.snapshot.upcomingReminders(
            relativeTo: entry.date,
            maximumCount: Constant.Widget.maximumDisplayedAlarmCount
        )
    }

    private var includeDogName: Bool {
        entry.snapshot.familyHasMultipleDogs
    }

    private var isSnapshotStale: Bool {
        entry.snapshot.isStale(
            relativeTo: entry.date,
            allowedAge: Constant.Widget.Timeline.staleSnapshotInterval
        )
    }

    private var emptyStateText: String {
        isSnapshotStale ? LocalConstant.staleSnapshotLabel : LocalConstant.noUpcomingRemindersLabel
    }

    private func reminderText(_ reminder: AlarmsUpNextWidgetSnapshot.Reminder) -> some View {
        TimelineView(.periodic(from: entry.date, by: AlarmsUpNextWidgetConstant.countdownUpdateInterval)) { context in
            let referenceDate = max(context.date, entry.date)

            let base: Text
            if includeDogName {
                base = Text("\(reminder.emoji) \(reminder.dogName)")
            }
            else {
                base = Text("\(reminder.emoji) \(reminder.actionName)")
            }

            let duration = formattedDuration(
                until: reminder.executionDate,
                relativeTo: referenceDate
            )
            let time = Text(duration).monospacedDigit()
            let combined = base + Text(" - ") + time
            return combined
                .accessibilityLabel(
                    accessibilityLabel(
                        for: reminder,
                        relativeTo: referenceDate
                    )
                )
        }
    }

    private func formattedDuration(
        until targetDate: Date,
        relativeTo referenceDate: Date
    ) -> String {
        let interval = targetDate.timeIntervalSince(referenceDate)
        if interval <= 0 {
            return LocalConstant.dueLabel
        }
        if interval < AlarmsUpNextWidgetConstant.countdownThreshold {
            let safeInterval = max(interval, 0)
            let secondsRemaining = max(Int64(ceil(safeInterval)), 1)
            if let formatted = LocalConstant.countdownFormatter.string(
                from: TimeInterval(secondsRemaining)
            ),
                formatted.isEmpty == false
            {
                return formatted
            }
            return String.localizedStringWithFormat(
                LocalConstant.countdownFallbackFormat,
                secondsRemaining
            )
        }

        let safeInterval = max(interval, 0)
        if let formatted = LocalConstant.durationFormatter.string(from: safeInterval), formatted.isEmpty == false {
            return formatted
        }
        return LocalConstant.soonLabel
    }

    private func accessibilityLabel(
        for reminder: AlarmsUpNextWidgetSnapshot.Reminder,
        relativeTo referenceDate: Date
    ) -> Text {
        let actionDescription = "\(reminder.emoji) \(reminder.actionName)"
        let dogDescription = "\(reminder.emoji) \(reminder.dogName)"
        let baseDescription = includeDogName ? dogDescription : actionDescription
        var components: [String] = [baseDescription]

        if includeDogName {
            components.append(reminder.actionName)
        }

        components.append(
            accessibilityDuration(
                until: reminder.executionDate,
                relativeTo: referenceDate
            )
        )
        return Text(components.joined(separator: ", "))
    }

    private func accessibilityDuration(
        until targetDate: Date,
        relativeTo referenceDate: Date
    ) -> String {
        let interval = targetDate.timeIntervalSince(referenceDate)
        if interval <= 0 {
            return LocalConstant.dueAccessibilityLabel
        }
        if interval < AlarmsUpNextWidgetConstant.countdownThreshold {
            let safeInterval = max(interval, 0)
            let secondsRemaining = max(Int64(ceil(safeInterval)), 1)
            return String.localizedStringWithFormat(
                LocalConstant.countdownAccessibilityFormat,
                secondsRemaining
            )
        }
        return LocalConstant.relativeFormatter.localizedString(fromTimeInterval: interval)
    }
}

@available(iOS 16.0, *)
struct HoundAlarmsUpNextWidget: Widget {
    let kind: String = Constant.Widget.Kind.alarmsUpNext

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AlarmsUpNextProvider()) { entry in
            AlarmsUpNextWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Reminders")
        .description("See when your next Hound alarms will ring")
        .supportedFamilies([.accessoryRectangular])
    }
}

@available(iOS 16.0, *)
struct AlarmsUpNextWidget_Previews: PreviewProvider {
    static var previews: some View {
        AlarmsUpNextWidgetEntryView(entry: AlarmsUpNextEntry(date: Date(), snapshot: .placeholder()))
            .previewContext(WidgetPreviewContext(family: .accessoryRectangular))
    }
}

#endif
