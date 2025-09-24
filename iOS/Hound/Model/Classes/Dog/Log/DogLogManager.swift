//
//  DogLogManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/4/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

/// Manages a collection of logs for a dog and provides efficient sorted access.
/// Sorted arrays are cached and incrementally updated whenever the underlying
/// data changes to avoid resorting large collections.
final class DogLogManager: NSObject, NSCoding, NSCopying {
    // MARK: - NSCopying
    
    func copy(with _: NSZone? = nil) -> Any {
        let copy = DogLogManager(parentDog: parentDog)
        // IMPORTANT: The setter method for properties may modify values. We want to clone exactly what is stored, so access stored properties directly.
        for dogLog in dogLogs {
            if let logCopy = dogLog.copy() as? Log {
                copy.dogLogs.append(logCopy)
            }
        }
        return copy
    }
    
    // MARK: - NSCoding
    
    required convenience init?(coder aDecoder: NSCoder) {
        let decodedDogLogs = aDecoder.decodeOptionalArray(of: Log.self, forKey: Constant.Key.dogLogs.rawValue)
        self.init(logs: decodedDogLogs ?? [], parentDog: nil)
    }
    
    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.
        
        aCoder.encodeRigid(dogLogs, forKey: Constant.Key.dogLogs.rawValue)
    }
    
    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? DogLogManager else {
            return false
        }
        if !dogLogs.isEqualIgnoringOrder(to: other.dogLogs) { return false }
        return true
    }
    
    // MARK: - Properties
    
    private(set) var dogLogs: [Log] = []
    
    /// Cache of sorted logs keyed by date type and direction.
    ///
    /// Each date type stores an ascending and descending array. When a log is
    /// added or removed, existing cached arrays are updated in place rather than
    /// rebuilt to prevent repeated sorting of large collections.
    private var sortedDogLogsCache: [LogsDateType: [LogsSortDirection: [Log]]] = [:]
    
    weak var parentDog: Dog?
    
    // MARK: - Main
    
    init(logs: [Log] = [], parentDog: Dog?) {
        self.parentDog = parentDog
        super.init()
        _ = addLogs(logs: logs, invokeDogTriggers: false)
    }
    
    /// Provide an array of dictionary literal of log properties to instantiate dogLogs. Provide a logManager to have the dogLogs add themselves into, update themselves in, or delete themselves from.
    convenience init(fromBody: [JSONResponseBody], toOverride: DogLogManager?, parentDog: Dog?) {
        self.init(logs: toOverride?.dogLogs ?? [], parentDog: parentDog)
        
        for fromBody in fromBody {
            // Don't pull logId or logIsDeleted from toOverride. A valid fromBody needs to provide this itself
            let logId: Int? = fromBody[Constant.Key.logId.rawValue].decodeAsInt()
            let logUUID: UUID? = UUID.fromString(UUIDString: fromBody[Constant.Key.logUUID.rawValue].decodeAsString())
            let logIsDeleted: Bool? = fromBody[Constant.Key.logIsDeleted.rawValue]?.decodeAsBool()
            
            guard logId != nil, let logUUID, let logIsDeleted else {
                // couldn't construct essential components to intrepret log
                continue
            }
            
            guard logIsDeleted == false else {
                removeLog(logUUID: logUUID)
                continue
            }
            
            if let log = Log(fromBody: fromBody, toOverride: findLog(logUUID: logUUID)) {
                _ = addLog(log: log, invokeDogTriggers: false)
            }
        }
    }
    
    // MARK: - Functions
    
    /// finds and returns the reference of a log matching the given logUUID
    func findLog(logUUID: UUID) -> Log? {
        dogLogs.first(where: { $0.logUUID == logUUID })
    }
    
    /// Inserts logs into all existing sorted caches.
    private func insertIntoSortedCaches(_ logs: [Log]) {
        guard logs.isEmpty == false else { return }
        for dateType in Array(sortedDogLogsCache.keys) {
            var directionMap = sortedDogLogsCache[dateType] ?? [:]

            if var ascending = directionMap[.ascending] {
                for log in logs {
                    ascending.insertSorted(log) { lhs, rhs in
                        dateType.compare(lhs: lhs, rhs: rhs) == .orderedAscending
                    }
                }
                directionMap[.ascending] = ascending
            }

            if var descending = directionMap[.descending] {
                for log in logs {
                    descending.insertSorted(log) { lhs, rhs in
                        dateType.compare(lhs: lhs, rhs: rhs) == .orderedDescending
                    }
                }
                directionMap[.descending] = descending
            }

            sortedDogLogsCache[dateType] = directionMap
        }
    }

    private func insertIntoSortedCaches(_ log: Log) {
        insertIntoSortedCaches([log])
    }

    /// Removes logs from all existing sorted caches.
    private func removeFromSortedCaches(logUUIDs: Set<UUID>) {
        guard logUUIDs.isEmpty == false else { return }
        for dateType in Array(sortedDogLogsCache.keys) {
            var directionMap = sortedDogLogsCache[dateType] ?? [:]

            if var ascending = directionMap[.ascending] {
                ascending.removeAll { logUUIDs.contains($0.logUUID) }
                directionMap[.ascending] = ascending
            }

            if var descending = directionMap[.descending] {
                descending.removeAll { logUUIDs.contains($0.logUUID) }
                directionMap[.descending] = descending
            }

            sortedDogLogsCache[dateType] = directionMap
        }
    }

    private func removeFromSortedCaches(logUUID: UUID) {
        removeFromSortedCaches(logUUIDs: Set([logUUID]))
    }
    
    func sortedDogLogs(dateType: LogsDateType, sortDirection: LogsSortDirection) -> [Log] {
        if let cached = sortedDogLogsCache[dateType]?[sortDirection] {
            return cached
        }
        
        let ascending = LogsSort.sort(dogLogs, dateType: dateType, sortDirection: .ascending)
        let descending = Array(ascending.reversed())
        var map = sortedDogLogsCache[dateType] ?? [:]
        map[.ascending] = ascending
        map[.descending] = descending
        sortedDogLogsCache[dateType] = map
        
        return sortDirection == .ascending ? ascending : descending
    }
    
    private static let triggerReminderDuplicateTolerance: TimeInterval = 60 * 5
    
    /// To prevent spamming of triggers, we dont allow triggers to create identical reminders within 5 minutes of each other
    private func triggerReminderIsDuplicate(_ newReminder: Reminder, existingReminders: [Reminder]) -> Bool {
        guard newReminder.reminderIsTriggerResult,
              let newDate = newReminder.reminderExecutionDate else {
            return false
        }
        
        return existingReminders.contains { existing in
            guard existing.reminderIsTriggerResult,
                  existing.reminderActionTypeId == newReminder.reminderActionTypeId,
                  existing.reminderCustomActionName == newReminder.reminderCustomActionName,
                  let existingDate = existing.reminderExecutionDate else {
                return false
            }
            
            return abs(existingDate.timeIntervalSince(newDate)) <= DogLogManager.triggerReminderDuplicateTolerance
        }
    }
    
    /// Adds a log and updates caches. If invokeDogTriggers is true, the dog is
    /// checked for trigger activations (which may create reminders).
    @discardableResult
    func addLog(log: Log, invokeDogTriggers: Bool, currentDate: Date = Date()) -> (reminders: [Reminder], triggers: [Trigger]) {
        removeLog(logUUID: log.logUUID)

        dogLogs.insertSorted(log, using: { $0 < $1 })
        insertIntoSortedCaches(log)
        
        var generatedReminders: [Reminder] = []
        var activatedTriggers: [Trigger] = []
        if invokeDogTriggers {
            if let dog = parentDog {
                let triggers = dog.triggerManager.matchingActivatedTriggers(log: log)
                for trigger in triggers {
                    if let reminder = trigger.createTriggerResultReminder(afterLog: log, currentDate: currentDate) {
                        let existing = dog.reminderManager.dogReminders + generatedReminders
                        if !triggerReminderIsDuplicate(reminder, existingReminders: existing) {
                            generatedReminders.append(reminder)
                            activatedTriggers.append(trigger)
                        }
                    }
                }
            }
            else {
                HoundLogger.DataStore.persistence.error("DogLogManager.addLog\t: Dog is nil & invokeDogTriggers is true, cannot invoke dog triggers for log: \(log.logUUID) \(log.logActionTypeId) \(log.logCustomActionName)")
            }
        }
        
        return (reminders: generatedReminders, triggers: activatedTriggers)
    }
    
    /// Adds logs and updates caches. If invokeDogTriggers is true, the dog is
    /// checked for trigger activations (which may create reminders).
    @discardableResult
    func addLogs(logs: [Log], invokeDogTriggers: Bool, currentDate: Date = Date()) -> (reminders: [Reminder], triggers: [Trigger]) {
        removeLogs(logUUIDs: logs.map { $0.logUUID })

        for log in logs {
            dogLogs.insertSorted(log, using: { $0 < $1 })
        }
        insertIntoSortedCaches(logs)
        
        var generatedReminders: [Reminder] = []
        var activatedTriggers: [Trigger] = []
        if invokeDogTriggers {
            if let dog = parentDog {
                for log in logs {
                    let triggers = dog.triggerManager.matchingActivatedTriggers(log: log)
                    for trigger in triggers {
                        if let reminder = trigger.createTriggerResultReminder(afterLog: log, currentDate: currentDate) {
                            let existing = dog.reminderManager.dogReminders + generatedReminders
                            if !triggerReminderIsDuplicate(reminder, existingReminders: existing) {
                                generatedReminders.append(reminder)
                                activatedTriggers.append(trigger)
                            }
                        }
                    }
                }
            }
            else {
                HoundLogger.DataStore.persistence.error("DogLogManager.addLogs\t: Dog is nil & invokeDogTriggers is true, cannot invoke dog triggers for logs: \(logs.map { $0.logUUID })")
            }
        }
        
        return (reminders: generatedReminders, triggers: activatedTriggers)
    }
    
    @discardableResult func removeLog(logUUID: UUID) -> Bool {
        let originalCount = dogLogs.count
        dogLogs.removeAll { $0.logUUID == logUUID }
        let didRemoveObject = dogLogs.count != originalCount
        if didRemoveObject {
            removeFromSortedCaches(logUUID: logUUID)
        }
        return didRemoveObject
    }
    
    @discardableResult func removeLogs(logUUIDs: [UUID]) -> Bool {
        let logUUIDSet = Set(logUUIDs)
        let originalCount = dogLogs.count
        dogLogs.removeAll { logUUIDSet.contains($0.logUUID) }
        
        let didRemoveObject = dogLogs.count != originalCount
        if didRemoveObject {
            removeFromSortedCaches(logUUIDs: logUUIDSet)
        }
        return didRemoveObject
    }
}
