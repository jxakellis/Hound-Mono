//
//  AlarmsUpNextWidget.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

#if canImport(WidgetKit)
import SwiftUI
import HoundConstants
import WidgetKit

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
        let entry = AlarmsUpNextEntry(date: now, snapshot: snapshot)

        let reloadDate = AlarmsUpNextTimelineCalculator.reloadDate(for: snapshot, relativeTo: now)
        let timeline = Timeline(entries: [entry], policy: .after(reloadDate))
        completion(timeline)
    }
}

@available(iOS 16.0, *)
private enum AlarmsUpNextSnapshotLoader {
    static func snapshot() -> AlarmsUpNextWidgetSnapshot? {
        return snapshotStore.loadSnapshot()
    }

    private static let snapshotStore = WidgetSnapshotStore<AlarmsUpNextWidgetSnapshot>(
        userDefaults: UserDefaults(suiteName: Constant.Widget.appGroupIdentifier),
        storageKey: Constant.Widget.Storage.alarmsUpNextSnapshotKey
    )
}

@available(iOS 16.0, *)
private enum AlarmsUpNextTimelineCalculator {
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
        static let rowSpacing: CGFloat = 2.0
        static let snoozingLabel = "Snoozing"
        static let noUpcomingRemindersLabel = "No upcoming alarms"
        static let staleSnapshotLabel = "Open Hound to refresh"
        static let soonLabel = "Soon"

        static let durationFormatter: DateComponentsFormatter = {
            let formatter = DateComponentsFormatter()
            formatter.allowedUnits = [.day, .hour, .minute]
            formatter.unitsStyle = .abbreviated
            formatter.maximumUnitCount = 2
            formatter.zeroFormattingBehavior = [.dropLeading]
            return formatter
        }()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: LocalConstant.rowSpacing) {
            if displayedReminders.isEmpty {
                Text(emptyStateText)
                    .font(Font(Constant.Visual.Font.emphasizedTertiaryRegularLabel))
                    .foregroundStyle(Color.primary)
            }
            else {
                ForEach(displayedReminders) { reminder in
                    reminderText(reminder)
                        .font(Font(Constant.Visual.Font.emphasizedTertiaryRegularLabel))
                        .foregroundStyle(Color.primary)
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

    private func reminderText(_ reminder: AlarmsUpNextWidgetSnapshot.Reminder) -> Text {
        let base = Text("\(reminder.emoji) \(reminder.actionName)")
        let dog = includeDogName ? Text(" - \(reminder.dogName)") : Text("")
        let snoozing = reminder.isSnoozing ? Text(" (") + Text(LocalConstant.snoozingLabel) + Text(")") : Text("")
        let duration = formattedDuration(until: reminder.executionDate)
        let time = Text(" - ") + Text(duration).monospacedDigit()
        return base + dog + snoozing + time
    }

    private func formattedDuration(until targetDate: Date) -> String {
        let interval = max(targetDate.timeIntervalSince(entry.date), 0)
        if let formatted = LocalConstant.durationFormatter.string(from: interval), formatted.isEmpty == false {
            return formatted
        }
        return LocalConstant.soonLabel
    }
}

@available(iOS 16.0, *)
struct AlarmsUpNextWidget: Widget {
    let kind: String = Constant.Widget.Kind.alarmsUpNext

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AlarmsUpNextProvider()) { entry in
            AlarmsUpNextWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("AlarmsUpNext")
        .description("See when your next Hound alarms will ring.")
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
