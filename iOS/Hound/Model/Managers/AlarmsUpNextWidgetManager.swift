//
//  AlarmWidgetManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
import WidgetKit

// TODO WIDGETS make sure this is testable
// TODO WIDGETS write tests

final class AlarmsUpNextWidgetManager: HoundManagerProtocol {
    // MARK: - Properties

    static let shared = AlarmsUpNextWidgetManager()

    private enum LocalConstant {
        static let queueLabel = "com.hound.widget.next-alarm"
    }

    private let queue: DispatchQueue
    private let userDefaults: UserDefaults?
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let dateProvider: () -> Date

    private var cachedSnapshot: AlarmsUpNextWidgetSnapshot?

    // MARK: - Initialization

    init(
        userDefaults: UserDefaults? = UserDefaults(suiteName: Constant.Widget.appGroupIdentifier),
        dateProvider: @escaping () -> Date = Date.init
    ) {
        queue = DispatchQueue(label: LocalConstant.queueLabel)
        self.userDefaults = userDefaults
        self.dateProvider = dateProvider

        encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601

        decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        if let userDefaults,
           let data = userDefaults.data(forKey: Constant.Widget.Storage.alarmsUpNextSnapshotKey),
           let snapshot = try? decoder.decode(AlarmsUpNextWidgetSnapshot.self, from: data) {
            cachedSnapshot = snapshot
        }
        else {
            cachedSnapshot = nil
        }
    }

    // MARK: - HoundManagerProtocol

    func initialize() {
        queue.async { [weak self] in
            guard let self else { return }
            if self.cachedSnapshot == nil {
                let referenceDate = self.dateProvider()
                let snapshot = self.buildSnapshot(dogManager: LocalConfiguration.globalDogManager, referenceDate: referenceDate)
                self.persist(snapshot: snapshot)
            }
        }
    }

    // MARK: - Public

    func synchronize(dogManager: DogManager?) {
        queue.async { [weak self] in
            guard let self else { return }
            let referenceDate = self.dateProvider()
            let snapshot = self.buildSnapshot(dogManager: dogManager, referenceDate: referenceDate)
            guard snapshot != self.cachedSnapshot else { return }
            self.persist(snapshot: snapshot)
            self.reloadWidgetTimelines()
        }
    }

    // MARK: - Private

    private func buildSnapshot(dogManager: DogManager?, referenceDate: Date) -> AlarmsUpNextWidgetSnapshot {
        guard let dogManager else {
            return AlarmsUpNextWidgetSnapshot(
                generatedAt: referenceDate,
                familyHasMultipleDogs: false,
                reminders: []
            )
        }

        let hasMultipleDogs = dogManager.dogs.count > 1
        var reminders: [AlarmsUpNextWidgetSnapshot.Reminder] = []
        reminders.reserveCapacity(Constant.Widget.maximumPersistedAlarmCount)

        for dog in dogManager.dogs {
            for reminder in dog.reminderManager.dogReminders {
                guard reminder.reminderIsEnabled else { continue }
                guard let executionDate = reminder.reminderExecutionDate else { continue }
                guard referenceDate < executionDate else { continue }

                let reminderSnapshot = AlarmsUpNextWidgetSnapshot.Reminder(
                    reminderUUID: reminder.reminderUUID,
                    dogName: dog.dogName,
                    emoji: reminder.reminderActionType.emoji,
                    actionName: reminder.reminderActionType.convertToReadableName(customActionName: reminder.reminderCustomActionName),
                    isSnoozing: reminder.snoozeComponents.isSnoozing,
                    executionDate: executionDate
                )
                reminders.append(reminderSnapshot)
            }
        }

        reminders.sort { $0.executionDate < $1.executionDate }
        if reminders.count > Constant.Widget.maximumPersistedAlarmCount {
            reminders = Array(reminders.prefix(Constant.Widget.maximumPersistedAlarmCount))
        }

        return AlarmsUpNextWidgetSnapshot(
            generatedAt: referenceDate,
            familyHasMultipleDogs: hasMultipleDogs,
            reminders: reminders
        )
    }

    private func persist(snapshot: AlarmsUpNextWidgetSnapshot) {
        guard let userDefaults else {
            HoundLogger.Features.widgets.error("AlarmsUpNextWidgetManager.persist: App group UserDefaults unavailable")
            cachedSnapshot = snapshot
            return
        }

        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: Constant.Widget.Storage.alarmsUpNextSnapshotKey)
            cachedSnapshot = snapshot
        }
        catch {
            HoundLogger.Features.widgets.error("AlarmsUpNextWidgetManager.persist: Failed to encode snapshot: \(error.localizedDescription)")
        }
    }

    private func reloadWidgetTimelines() {
        guard #available(iOS 14.0, *) else { return }
        WidgetCenter.shared.reloadTimelines(ofKind: Constant.Widget.Kind.alarmsUpNext)
    }
}
