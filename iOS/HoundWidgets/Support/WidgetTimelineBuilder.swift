//
//  WidgetSnapshotStore.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
import HoundConstants
#if canImport(WidgetKit)
import WidgetKit
#endif

#if canImport(WidgetKit)
@available(iOS 16.0, *)
enum WidgetTimelineBuilder<Entry: TimelineEntry> {
    static func timeline(
        referenceDate: Date,
        reloadDate: Date,
        refreshCadence: TimeInterval,
        maximumEntryCount: Int,
        entryBuilder: (Date) -> Entry
    ) -> Timeline<Entry> {
        let entries = entries(
            referenceDate: referenceDate,
            reloadDate: reloadDate,
            refreshCadence: refreshCadence,
            maximumEntryCount: maximumEntryCount,
            entryBuilder: entryBuilder
        )
        return Timeline(entries: entries, policy: .after(reloadDate))
    }

    static func entries(
        referenceDate: Date,
        reloadDate: Date,
        refreshCadence: TimeInterval,
        maximumEntryCount: Int,
        entryBuilder: (Date) -> Entry
    ) -> [Entry] {
        guard maximumEntryCount > 0 else {
            return [entryBuilder(referenceDate)]
        }

        let cadence = max(refreshCadence, Constant.Widget.Timeline.minimumReloadInterval)
        guard cadence > 0 else {
            return [entryBuilder(referenceDate)]
        }

        let effectiveReloadDate = max(reloadDate, referenceDate)
        var entries: [Entry] = []

        var currentDate = referenceDate
        for _ in 0..<maximumEntryCount {
            if currentDate > effectiveReloadDate { break }
            entries.append(entryBuilder(currentDate))
            currentDate = currentDate.addingTimeInterval(cadence)
        }

        if entries.isEmpty {
            entries.append(entryBuilder(referenceDate))
        }

        if let lastDate = entries.last?.date, lastDate < effectiveReloadDate, entries.count < maximumEntryCount {
            entries.append(entryBuilder(effectiveReloadDate))
        }

        return entries
    }
}
#endif
