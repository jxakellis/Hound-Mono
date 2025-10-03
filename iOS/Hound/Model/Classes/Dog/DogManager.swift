//
//  DogManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/21/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

// TODO TESTS write test for this

final class DogManager: NSObject, NSCoding, NSCopying {
    // MARK: - NSCopying

    func copy(with _: NSZone? = nil) -> Any {
        let copy = DogManager()
        // IMPORTANT: The setter method for properties may modify values. We want to clone exactly what is stored, so access stored properties directly.
        for dog in dogs {
            if let dogCopy = dog.copy() as? Dog {
                copy.dogs.append(dogCopy)
            }
        }
        return copy
    }

    // MARK: - NSCoding

    required init?(coder aDecoder: NSCoder) {
        let decodedDogs = aDecoder.decodeOptionalArray(of: Dog.self, forKey: Constant.Key.dogs.rawValue)
        dogs = decodedDogs ?? dogs
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        aCoder.encodeRigid(dogs, forKey: Constant.Key.dogs.rawValue)
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? DogManager else {
            return false
        }
        if !dogs.isEqualIgnoringOrder(to: other.dogs) { return false }
        return true
    }

    // MARK: - Properties

    private(set) var dogs: [Dog] = []

    // MARK: - Main

    override init() {
        super.init()
    }

    /// initializes, sets dogs to []
    /// Provide an array of dictionary literal of dog properties to instantiate dogs. Provide a dogManager to have the dogs add themselves into, update themselves in, or delete themselves from.
    convenience init?(fromBody: [JSONResponseBody], toOverride: DogManager?) {
        self.init()
        addDogs(dogs: toOverride?.dogs ?? [])

        for fromBody in fromBody {
            // Don't pull these properties from overrideDog. A valid fromBody needs to provide this itself
            let dogId: Int? = fromBody[Constant.Key.dogId.rawValue].decodeAsInt()
            let dogUUID: UUID? = UUID.fromString(UUIDString: fromBody[Constant.Key.dogUUID.rawValue].decodeAsString())
            let dogIsDeleted: Bool? = fromBody[Constant.Key.dogIsDeleted.rawValue]?.decodeAsBool() ?? false

            guard dogId != nil, let dogUUID else {
                // couldn't construct essential components to intrepret dog
                continue
            }

            guard dogIsDeleted == false else {
                DogIconManager.shared.removeIcon(dogUUID: dogUUID)
                removeDog(dogUUID: dogUUID)
                continue
            }

            if let dog = Dog(fromBody: fromBody, toOverride: findDog(dogUUID: dogUUID)) {
                addDog(dog: dog)
            }
        }
    }

    // MARK: - Computed Properties

    /// Returns true if ANY the dogs present has at least 1 CREATED reminder
    var hasCreatedReminder: Bool {
        for dog in dogs where dog.reminderManager.dogReminders.isEmpty == false {
            return true
        }
        return false
    }

    // MARK: - Functions

    /// Returns reference of a dog with the given dogUUID
    func findDog(dogUUID: UUID) -> Dog? {
        dogs.first(where: { $0.dogUUID == dogUUID })
    }

    /// Helper function allows us to use the same logic for addDog and addDogs and allows us to only sort at the end. Without this function, addDogs would invoke addDog repeadly and sortDogs() with each call.
    func addDogWithoutSorting(dog: Dog) {
        // removes any existing dogs that have the same dogUUID as they would cause problems.
        dogs.removeAll { d in
            d.dogUUID == dog.dogUUID
        }

        dogs.append(dog)
    }

    /// Checks to see if a dog is already present. If its dogUUID is, then is removes the old dog and replaces it with the new.
    func addDog(dog: Dog) {
        addDogWithoutSorting(dog: dog)

        dogs.sort(by: { $0 <= $1 })
    }

    /// Adds array of dogs with addDog(dog: Dog) repition  (but only sorts once at the end to be more efficent)
    func addDogs(dogs: [Dog]) {
        for dog in dogs {
            addDogWithoutSorting(dog: dog)
        }

        self.dogs.sort(by: { $0 <= $1 })
    }

    /// Returns true if it removed at least one dog with the same dogUUID
    @discardableResult func removeDog(dogUUID: UUID) -> Bool {
        var didRemoveObject = false

        dogs.removeAll { d in
            guard d.dogUUID == dogUUID else {
                return false
            }

            didRemoveObject = true
            return true
        }

        return didRemoveObject
    }

    /// Returns an array of tuples [[(dogUUID, log)]]. This array has all of the logs for all of the dogs grouped by the unique day/month/year they occurred on.
    ///
    /// The previous implementation collected every matching log and performed an additional sort before grouping. For large
    /// datasets this required sorting many more elements than were ultimately displayed. The logic below performs a k-way
    /// merge across each dog's already‑sorted logs and only materializes up to `limit` entries. This
    /// drastically reduces the amount of work when the total log count is high while keeping the result deterministic and
    /// free of cache invalidation concerns.
    func allLogsGroupedByDate(filter: LogsFilter, sort: LogsSort, limit: Int, restrictToDay: Date? = nil) -> [[(UUID, Log)]] {
        guard limit > 0 else { return [] }

        let evaluator = filter.makeEvaluator()

        if let restrictToDay {
            return allLogsGroupedByDate(filter: filter, sort: sort, day: restrictToDay, limit: limit, evaluator: evaluator)
        }

        let sequences = filteredLogSequences(
            filter: filter,
            sort: sort,
            limitPerDog: limit,
            evaluator: evaluator
        )
        let dogUUIDLogPairs = mergedLogPairs(from: sequences, sort: sort, limit: limit)
        return groupLogsByDay(dogUUIDLogPairs: dogUUIDLogPairs, sort: sort)
    }

    private func allLogsGroupedByDate(
        filter: LogsFilter,
        sort: LogsSort,
        day: Date,
        limit: Int,
        evaluator: LogsFilterEvaluator
    ) -> [[(UUID, Log)]] {
        let calendar = Calendar.user
        let startOfDay = calendar.startOfDay(for: day)
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else { return [] }

        let sequences = filteredLogSequences(
            filter: filter,
            sort: sort,
            limitPerDog: limit,
            evaluator: evaluator,
            additionalFilter: { log in
                let dateValue = sort.dateType.dateForDateType(log)

                if sort.sortDirection == .descending {
                    if dateValue < startOfDay { return .excludeAndStop }
                    if dateValue >= endOfDay { return .excludeAndContinue }
                }
                else {
                    if dateValue >= endOfDay { return .excludeAndStop }
                    if dateValue < startOfDay { return .excludeAndContinue }
                }

                return .include
            }
        )

        let dogUUIDLogPairs = mergedLogPairs(from: sequences, sort: sort, limit: limit)
        return groupLogsByDay(dogUUIDLogPairs: dogUUIDLogPairs, sort: sort)
    }

    func logCountsByDay(filter: LogsFilter, sort: LogsSort, days: [Date]) -> [Date: Int] {
        guard days.isEmpty == false else { return [:] }

        let calendar = Calendar.user
        let normalizedDays = days.map { calendar.startOfDay(for: $0) }
        let uniqueDays = Array(Set(normalizedDays)).sorted()
        guard let earliestDay = uniqueDays.first,
              let latestDay = uniqueDays.last,
              let rangeEndExclusive = calendar.date(byAdding: .day, value: 1, to: latestDay)
        else {
            return [:]
        }

        var counts: [Date: Int] = [:]
        counts.reserveCapacity(uniqueDays.count)
        for day in uniqueDays {
            counts[day] = 0
        }

        let daySet = Set(uniqueDays)
        let evaluator = filter.makeEvaluator()

        let sequences = filteredLogSequences(
            filter: filter,
            sort: sort,
            limitPerDog: nil,
            evaluator: evaluator,
            additionalFilter: { log in
                let dateValue = sort.dateType.dateForDateType(log)

                if sort.sortDirection == .descending {
                    if dateValue < earliestDay { return .excludeAndStop }
                    if dateValue >= rangeEndExclusive { return .excludeAndContinue }
                }
                else {
                    if dateValue >= rangeEndExclusive { return .excludeAndStop }
                    if dateValue < earliestDay { return .excludeAndContinue }
                }

                return .include
            }
        )

        for sequence in sequences {
            for log in sequence.logs {
                let dateValue = sort.dateType.dateForDateType(log)
                let normalized = calendar.startOfDay(for: dateValue)
                guard daySet.contains(normalized) else { continue }

                counts[normalized, default: 0] += 1
            }
        }

        return counts
    }

    private func groupLogsByDay(
        dogUUIDLogPairs: [(UUID, Log)],
        sort: LogsSort
    ) -> [[(UUID, Log)]] {
        var allLogsGroupedByDate: [[(UUID, Log)]] = []

        for (dogUUID, log) in dogUUIDLogPairs {
            if let lastDateGroup = allLogsGroupedByDate.last,
               let (_, lastLog) = lastDateGroup.last,
               Calendar.user.isDate(sort.dateType.dateForDateType(log), inSameDayAs: sort.dateType.dateForDateType(lastLog)) {
                allLogsGroupedByDate[allLogsGroupedByDate.count - 1].append((dogUUID, log))
            }
            else {
                allLogsGroupedByDate.append([(dogUUID, log)])
            }
        }

        return allLogsGroupedByDate
    }

    // MARK: - Filtered Logs

    /// Represents how `filteredLogSequences` should handle a log when applying an additional filter.
    enum AdditionalLogFilterResult {
        case include
        case excludeAndContinue
        case excludeAndStop
    }

    typealias AdditionalLogFilter = (Log) -> AdditionalLogFilterResult

    struct FilteredLogSequence {
        let dogUUID: UUID
        let logs: [Log]
    }

    /// Returns sorted sequences of logs for each dog that satisfies the provided filter constraints.
    /// - Parameters:
    ///   - filter: The base `LogsFilter` to evaluate.
    ///   - sort: The sort order used to obtain each dog's logs.
    ///   - limitPerDog: Optional maximum number of logs to include per dog after filtering.
    ///   - evaluator: A prebuilt evaluator used to check each log against `filter`.
    ///   - additionalFilter: Optional, more granular filter that can skip or halt iteration for individual logs.
    func filteredLogSequences(
        filter: LogsFilter,
        sort: LogsSort,
        limitPerDog: Int?,
        evaluator: LogsFilterEvaluator,
        additionalFilter: AdditionalLogFilter? = nil
    ) -> [FilteredLogSequence] {
        let normalizedLimit = (limitPerDog ?? 0) > 0 ? limitPerDog : nil
        let requiresEvaluation = evaluator.requiresEvaluation
        let filteredDogUUIDs = filter.filteredDogsUUIDs

        var sequences: [FilteredLogSequence] = []
        sequences.reserveCapacity(dogs.count)

        for dog in dogs {
            if filteredDogUUIDs.isEmpty == false,
               filteredDogUUIDs.contains(dog.dogUUID) == false {
                continue
            }

            var sortedLogs = dog.logManager.sortedDogLogs(dateType: sort.dateType, sortDirection: sort.sortDirection)

            if requiresEvaluation == false, additionalFilter == nil {
                if let limit = normalizedLimit, sortedLogs.count > limit {
                    sortedLogs = Array(sortedLogs.prefix(limit))
                }

                guard sortedLogs.isEmpty == false else { continue }
                sequences.append(FilteredLogSequence(dogUUID: dog.dogUUID, logs: sortedLogs))
                continue
            }

            var filteredLogs: [Log] = []
            filteredLogs.reserveCapacity(normalizedLimit ?? sortedLogs.count)
            var shouldTerminateSequence = false

            for log in sortedLogs {
                if let additionalFilter {
                    let evaluation = additionalFilter(log)
                    switch evaluation {
                    case .include:
                        break
                    case .excludeAndContinue:
                        continue
                    case .excludeAndStop:
                        shouldTerminateSequence = true
                    }
                }

                if shouldTerminateSequence {
                    break
                }

                if requiresEvaluation && evaluator.matches(log) == false {
                    continue
                }

                filteredLogs.append(log)
                if let limit = normalizedLimit, filteredLogs.count >= limit {
                    break
                }
            }

            guard filteredLogs.isEmpty == false else { continue }
            sequences.append(FilteredLogSequence(dogUUID: dog.dogUUID, logs: filteredLogs))
        }

        return sequences
    }

    private func mergedLogPairs(
        from sequences: [FilteredLogSequence],
        sort: LogsSort,
        limit: Int
    ) -> [(UUID, Log)] {
        typealias SequenceState = (uuid: UUID, logs: [Log], index: Int)
        var sequenceStates: [SequenceState] = sequences.map { sequence in
            return SequenceState(uuid: sequence.dogUUID, logs: sequence.logs, index: 0)
        }

        var dogUUIDLogPairs: [(UUID, Log)] = []
        dogUUIDLogPairs.reserveCapacity(limit)

        while dogUUIDLogPairs.count < limit {
            var bestSequenceIndex: Int?

            for i in sequenceStates.indices {
                guard sequenceStates[i].index < sequenceStates[i].logs.count else { continue }

                if let currentBest = bestSequenceIndex {
                    let currentBestLog = sequenceStates[currentBest].logs[sequenceStates[currentBest].index]
                    let candidateLog = sequenceStates[i].logs[sequenceStates[i].index]
                    let comparison = sort.dateType.compare(lhs: candidateLog, rhs: currentBestLog)
                    let replace = sort.sortDirection == .ascending
                        ? (comparison == .orderedAscending)
                        : (comparison == .orderedDescending)
                    if replace { bestSequenceIndex = i }
                }
                else {
                    bestSequenceIndex = i
                }
            }

            guard let sequenceIndex = bestSequenceIndex else { break }

            let sequence = sequenceStates[sequenceIndex]
            let log = sequence.logs[sequence.index]
            dogUUIDLogPairs.append((sequence.uuid, log))
            sequenceStates[sequenceIndex].index += 1
        }

        return dogUUIDLogPairs
    }

    /// Iterates through all dogs for a given array of dogUUIDs. Finds all reminders for each of those dogs where the reminder is enabled, its reminderActionType matches, and its reminderCustomActionName matches.
    func matchingReminders(dogUUIDs: [UUID], logActionType: LogActionType, logCustomActionName: String?) -> [(UUID, Reminder)] {
        var allMatchingReminders: [(UUID, Reminder)] = []
        let dogUUIDSet = Set(dogUUIDs)

        // Search through all of the dogs currently selected. For each dog, find the matching reminder
        for dog in dogs where dogUUIDSet.contains(dog.dogUUID) {
            if let matchingReminder = dog.matchingReminder(logActionType: logActionType, logCustomActionName: logCustomActionName) {
                allMatchingReminders.append((dog.dogUUID, matchingReminder))
            }
        }

        return allMatchingReminders
    }
}
