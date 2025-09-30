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

struct WidgetSnapshotStore<Snapshot: Codable> {
    enum StoreError: Error {
        case userDefaultsUnavailable
        case encodingFailed(underlyingError: Error)
    }

    private let userDefaults: UserDefaults?
    private let storageKey: String
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(
        userDefaults: UserDefaults?,
        storageKey: String,
        encoder: JSONEncoder = WidgetSnapshotStore.defaultEncoder(),
        decoder: JSONDecoder = WidgetSnapshotStore.defaultDecoder()
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
        self.encoder = encoder
        self.decoder = decoder
    }

    func loadSnapshot() -> Snapshot? {
        guard let userDefaults,
              let data = userDefaults.data(forKey: storageKey) else { return nil }
        return try? decoder.decode(Snapshot.self, from: data)
    }

    func persist(snapshot: Snapshot) throws {
        guard let userDefaults else { throw StoreError.userDefaultsUnavailable }
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        }
        catch {
            throw StoreError.encodingFailed(underlyingError: error)
        }
    }
}

private extension WidgetSnapshotStore {
    static func defaultEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    static func defaultDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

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
