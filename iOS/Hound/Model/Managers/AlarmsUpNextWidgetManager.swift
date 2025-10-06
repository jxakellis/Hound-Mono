//
//  AlarmWidgetManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import HoundConstants
import Foundation
import WidgetKit

final class AlarmsUpNextWidgetManager: HoundManagerProtocol {
    // MARK: - Properties

    static let shared = AlarmsUpNextWidgetManager()

    private enum LocalConstant {
        static let queueLabel = "com.hound.widget.next-alarm"
    }

    private let queue: DispatchQueue
    private let snapshotStore: SnapshotStore<AlarmsUpNextWidgetSnapshot>
    private let snapshotBuilder: AlarmsUpNextSnapshotBuilding
    private let dateProvider: () -> Date

    private var cachedSnapshot: AlarmsUpNextWidgetSnapshot?

    // MARK: - Initialization

    init(
        snapshotStore: SnapshotStore<AlarmsUpNextWidgetSnapshot> = SnapshotStore(
            userDefaults: UserDefaults(suiteName: Constant.Widget.appGroupIdentifier),
            storageKey: Constant.Widget.Storage.alarmsUpNextSnapshotKey
        ),
        dateProvider: @escaping () -> Date = Date.init,
        snapshotBuilder: AlarmsUpNextSnapshotBuilding = AlarmsUpNextSnapshotBuilder()
    ) {
        queue = DispatchQueue(label: LocalConstant.queueLabel)
        self.snapshotStore = snapshotStore
        self.dateProvider = dateProvider
        self.snapshotBuilder = snapshotBuilder

        cachedSnapshot = snapshotStore.loadSnapshot()
    }

    // MARK: - HoundManagerProtocol

    func initialize() {
        queue.async { [weak self] in
            guard let self else { return }
            if self.cachedSnapshot == nil {
                let referenceDate = self.dateProvider()
                let snapshot = self.snapshotBuilder.buildSnapshot(
                    dogManager: LocalConfiguration.globalDogManager,
                    referenceDate: referenceDate
                )
                self.persist(snapshot: snapshot)
            }
        }
    }

    // MARK: - Public

    func synchronize(dogManager: DogManager?) {
        queue.async { [weak self] in
            guard let self else { return }
            let referenceDate = self.dateProvider()
            let snapshot = self.snapshotBuilder.buildSnapshot(dogManager: dogManager, referenceDate: referenceDate)
            guard snapshot != self.cachedSnapshot else { return }
            self.persist(snapshot: snapshot)
            self.reloadWidgetTimelines()
        }
    }

    // MARK: - Private

    private func persist(snapshot: AlarmsUpNextWidgetSnapshot) {
        do {
            try snapshotStore.persist(snapshot: snapshot)
            cachedSnapshot = snapshot
        }
        catch let storeError as SnapshotStore<AlarmsUpNextWidgetSnapshot>.StoreError {
            switch storeError {
            case .userDefaultsUnavailable:
                HoundLogger.Features.widgets.error("AlarmsUpNextWidgetManager.persist: App group UserDefaults unavailable")
                cachedSnapshot = snapshot
            case .encodingFailed(let underlyingError):
                HoundLogger.Features.widgets.error("AlarmsUpNextWidgetManager.persist: Failed to encode snapshot: \(underlyingError.localizedDescription)")
            }
        }
        catch {
            HoundLogger.Features.widgets.error("AlarmsUpNextWidgetManager.persist: Failed to persist snapshot: \(error.localizedDescription)")
        }
    }

    private func reloadWidgetTimelines() {
        guard #available(iOS 14.0, *) else { return }
        WidgetCenter.shared.reloadTimelines(ofKind: Constant.Widget.Kind.alarmsUpNext)
    }
}

// MARK: - Snapshot Builder

protocol AlarmsUpNextSnapshotBuilding {
    func buildSnapshot(dogManager: DogManager?, referenceDate: Date) -> AlarmsUpNextWidgetSnapshot
}

struct AlarmsUpNextSnapshotBuilder: AlarmsUpNextSnapshotBuilding {
    private enum LocalConstant {
        static let maximumPersistedAlarmCount = Constant.Widget.maximumPersistedAlarmCount
    }

    func buildSnapshot(dogManager: DogManager?, referenceDate: Date) -> AlarmsUpNextWidgetSnapshot {
        guard let dogManager else {
            return AlarmsUpNextWidgetSnapshot(
                generatedAt: referenceDate,
                familyHasMultipleDogs: false,
                reminders: []
            )
        }

        let hasMultipleDogs = dogManager.dogs.count > 1
        var reminders: [AlarmsUpNextWidgetSnapshot.Reminder] = []
        reminders.reserveCapacity(LocalConstant.maximumPersistedAlarmCount)

        var reminderIndexByUUID: [UUID: Int] = [:]
        reminderIndexByUUID.reserveCapacity(LocalConstant.maximumPersistedAlarmCount)

        for dog in dogManager.dogs {
            for reminder in dog.reminderManager.dogReminders {
                guard reminder.reminderIsEnabled else { continue }
                guard let executionDate = reminder.reminderExecutionDate else { continue }
                guard executionDate >= referenceDate else { continue }

                let reminderSnapshot = AlarmsUpNextWidgetSnapshot.Reminder(
                    reminderUUID: reminder.reminderUUID,
                    dogName: dog.dogName,
                    emoji: reminder.reminderActionType.emoji,
                    actionName: reminder.reminderActionType.convertToReadableName(customActionName: reminder.reminderCustomActionName),
                    isSnoozing: reminder.snoozeComponents.isSnoozing,
                    executionDate: executionDate
                )
                mergeReminder(reminderSnapshot, into: &reminders, indexByUUID: &reminderIndexByUUID)
            }
        }

        reminders.sort { lhs, rhs in
            return reminderSortPredicate(lhs: lhs, rhs: rhs)
        }
        if reminders.count > LocalConstant.maximumPersistedAlarmCount {
            reminders = Array(reminders.prefix(LocalConstant.maximumPersistedAlarmCount))
        }

        return AlarmsUpNextWidgetSnapshot(
            generatedAt: referenceDate,
            familyHasMultipleDogs: hasMultipleDogs,
            reminders: reminders
        )
    }
}

private extension AlarmsUpNextSnapshotBuilder {
    func mergeReminder(
        _ snapshot: AlarmsUpNextWidgetSnapshot.Reminder,
        into reminders: inout [AlarmsUpNextWidgetSnapshot.Reminder],
        indexByUUID: inout [UUID: Int]
    ) {
        if let index = indexByUUID[snapshot.reminderUUID] {
            let existing = reminders[index]
            let preferred = preferredReminder(existing: existing, candidate: snapshot)

            let resolvedIsSnoozing: Bool
            if Date.areTolerantlyEqual(existing.executionDate, snapshot.executionDate) {
                resolvedIsSnoozing = existing.isSnoozing || snapshot.isSnoozing
            }
            else {
                resolvedIsSnoozing = preferred.isSnoozing
            }

            reminders[index] = preferred.updating(isSnoozing: resolvedIsSnoozing)
            return
        }

        indexByUUID[snapshot.reminderUUID] = reminders.count
        reminders.append(snapshot)
    }

    func preferredReminder(
        existing: AlarmsUpNextWidgetSnapshot.Reminder,
        candidate: AlarmsUpNextWidgetSnapshot.Reminder
    ) -> AlarmsUpNextWidgetSnapshot.Reminder {
        if reminderSortPredicate(lhs: candidate, rhs: existing) {
            return candidate
        }
        return existing
    }

    func reminderSortPredicate(
        lhs: AlarmsUpNextWidgetSnapshot.Reminder,
        rhs: AlarmsUpNextWidgetSnapshot.Reminder
    ) -> Bool {
        if lhs.executionDate != rhs.executionDate {
            return lhs.executionDate < rhs.executionDate
        }

        let dogComparison = lhs.dogName.localizedCaseInsensitiveCompare(rhs.dogName)
        if dogComparison != .orderedSame {
            return dogComparison == .orderedAscending
        }

        let actionComparison = lhs.actionName.localizedCaseInsensitiveCompare(rhs.actionName)
        if actionComparison != .orderedSame {
            return actionComparison == .orderedAscending
        }

        return lhs.reminderUUID.uuidString.localizedCaseInsensitiveCompare(rhs.reminderUUID.uuidString) == .orderedAscending
    }
}
