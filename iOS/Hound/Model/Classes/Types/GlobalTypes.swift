//
//  GlobalTypes.swift
//  Hound
//
//  Created by Jonathan Xakellis on 06/01/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class GlobalTypes: NSObject, NSCoding, UserDefaultPersistable {
    private enum CacheConstant {
        static let fallbackIndex = 0
    }
    // MARK: - NSCoding
    
    required convenience init?(coder aDecoder: NSCoder) {
        guard let logActionTypes = aDecoder.decodeOptionalArray(of: LogActionType.self, forKey: Constant.Key.logActionType.rawValue),
              let reminderActionTypes = aDecoder.decodeOptionalArray(of: ReminderActionType.self, forKey: Constant.Key.reminderActionType.rawValue),
              let mappingLogActionTypeReminderActionTypes = aDecoder.decodeOptionalArray(of: MappingLogActionTypeReminderActionType.self, forKey: Constant.Key.mappingLogActionTypeReminderActionType.rawValue),
              let logUnitTypes = aDecoder.decodeOptionalArray(of: LogUnitType.self, forKey: Constant.Key.logUnitType.rawValue),
              let mappingLogActionTypeLogUnitTypes = aDecoder.decodeOptionalArray(of: MappingLogActionTypeLogUnitType.self, forKey: Constant.Key.mappingLogActionTypeLogUnitType.rawValue),
              let logAttributeTypes = aDecoder.decodeOptionalArray(of: LogAttributeType.self, forKey: Constant.Key.logAttributeType.rawValue),
              // logAttributeOption depreciated after 4.3.0
              let logAttributeOptionTypes = aDecoder.decodeOptionalArray(of: LogAttributeOptionType.self, forKey: Constant.Key.logAttributeOptionType.rawValue)
                ?? aDecoder.decodeOptionalArray(of: LogAttributeOptionType.self, forKey: "logAttributeOption"),
              let mappingLogActionTypeLogAttributeTypes = aDecoder.decodeOptionalArray(of: MappingLogActionTypeLogAttributeType.self, forKey: Constant.Key.mappingLogActionTypeLogAttributeType.rawValue),
              let dogContactTypes = aDecoder.decodeOptionalArray(of: DogContactType.self, forKey: Constant.Key.dogContactType.rawValue) else {
            return nil
        }

        let decodedOverrides = ConstantOverrides.decode(from: aDecoder)

        self.init(
            logActionTypes: logActionTypes,
            reminderActionTypes: reminderActionTypes,
            mappingLogActionTypeReminderActionTypes: mappingLogActionTypeReminderActionTypes,
            logUnitTypes: logUnitTypes,
            mappingLogActionTypeLogUnitTypes: mappingLogActionTypeLogUnitTypes,
            logAttributeTypes: logAttributeTypes,
            logAttributeOptionTypes: logAttributeOptionTypes,
            mappingLogActionTypeLogAttributeTypes: mappingLogActionTypeLogAttributeTypes,
            dogContactTypes: dogContactTypes,
            constantOverrides: decodedOverrides
        )
    }
    
    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.
        
        aCoder.encodeRigid(logActionTypes, forKey: Constant.Key.logActionType.rawValue)
        aCoder.encodeRigid(reminderActionTypes, forKey: Constant.Key.reminderActionType.rawValue)
        aCoder.encodeRigid(mappingLogActionTypeReminderActionTypes, forKey: Constant.Key.mappingLogActionTypeReminderActionType.rawValue)
        aCoder.encodeRigid(logUnitTypes, forKey: Constant.Key.logUnitType.rawValue)
        aCoder.encodeRigid(mappingLogActionTypeLogUnitTypes, forKey: Constant.Key.mappingLogActionTypeLogUnitType.rawValue)
        aCoder.encodeRigid(logAttributeTypes, forKey: Constant.Key.logAttributeType.rawValue)
        aCoder.encodeRigid(logAttributeOptionTypes, forKey: Constant.Key.logAttributeOptionType.rawValue)
        aCoder.encodeRigid(mappingLogActionTypeLogAttributeTypes, forKey: Constant.Key.mappingLogActionTypeLogAttributeType.rawValue)
        aCoder.encodeRigid(dogContactTypes, forKey: Constant.Key.dogContactType.rawValue)
        constantOverrides.encode(with: aCoder)
    }
    
    // MARK: - UserDefaultPersistable
    
    /// Persists all of the LocalConfiguration variables and the globalGlobalTypes to the specified UserDefaults
    static func persist() {
        guard let globalTypes = GlobalTypes.shared else {
            HoundLogger.Storage.Global.types.error("GlobalTypes.persist: GlobalTypes.shared is nil, cannot persist to disk")
            return
        }

        do {
            let dataGlobalTypes = try NSKeyedArchiver.archivedData(withRootObject: globalTypes, requiringSecureCoding: false)
            do {
                try DiskStorageManager.shared.persist(.globalTypes, data: dataGlobalTypes)
            }
            catch {
                HoundLogger.Storage.Global.types.error("GlobalTypes.persist: Failed to persist globalTypes to disk: \(error)")
            }
        }
        catch {
            HoundLogger.Storage.Global.types.error("GlobalTypes.persist: Failed to persist globalTypes with NSKeyedArchiver: \(error)")
        }
    }

    /// Load all of the LocalConfiguration variables and the globalGlobalTypes from the specified UserDefaults
    static func retrieve() {
        func decodeGlobalTypes(data: Data) -> GlobalTypes? {
            if let decoded = try? NSKeyedUnarchiver.unarchivedObject(ofClass: GlobalTypes.self, from: data) {
                return decoded
            }

            do {
                let unarchiver = try NSKeyedUnarchiver(forReadingFrom: data)
                unarchiver.requiresSecureCoding = false
                defer { unarchiver.finishDecoding() }

                if let decoded = unarchiver.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? GlobalTypes {
                    return decoded
                }

                HoundLogger.Storage.Global.types.error("GlobalTypes.retrieve: Failed to unarchive globalTypes")
            }
            catch {
                HoundLogger.Storage.Global.types.error("GlobalTypes.retrieve: Failed to unarchive globalTypes: \(error)")
            }

            return nil
        }

        do {
            let dataGlobalTypes = try DiskStorageManager.shared.retrieve(.globalTypes)
            if let decoded = decodeGlobalTypes(data: dataGlobalTypes) {
                GlobalTypes.shared = decoded
            }
            else {
                GlobalTypes.reset()
            }
        }
        catch let storageError as DiskStorageManager.StorageError {
            HoundLogger.Storage.Global.types.error(storageError.logMessage(prefix: "GlobalTypes.retrieve"))
            switch storageError {
            case .dataNotFound:
                break
            default:
                GlobalTypes.reset()
            }
        }
        catch {
            HoundLogger.Storage.Global.types.error("GlobalTypes.retrieve: Failed to retrieve globalTypes from disk: \(error)")
            GlobalTypes.reset()
        }
    }

    static func reset() {
        HoundLogger.Storage.Global.types.debug("GlobalTypes.reset: Resetting to defaultGlobalTypes")
        Constant.Limit.reset()
        Constant.Length.reset()
        GlobalTypes.shared = GlobalTypes.defaultGlobalTypes()
        // Before 4.3.0, stored these properties in UserDefaults
        UserDefaults.standard.removeObject(forKey: "globalTypes")

        do {
            try DiskStorageManager.shared.remove(.globalTypes)
        }
        catch let storageError as DiskStorageManager.StorageError {
            switch storageError {
            case .dataNotFound:
                break
            default:
                HoundLogger.Storage.Global.types.error(storageError.logMessage(prefix: "GlobalTypes.reset"))
            }
        }
        catch {
            HoundLogger.Storage.Global.types.error("GlobalTypes.reset: Failed to remove globalTypes from disk: \(error)")
        }
        // clear dogManager and previousDogManagerSynchronization before assigning defaults
        LocalConfiguration.resetDogManager()
    }
    
    // MARK: - Properties
    
    private(set) var logActionTypes: [LogActionType]
    private(set) var reminderActionTypes: [ReminderActionType]
    private(set) var mappingLogActionTypeReminderActionTypes: [MappingLogActionTypeReminderActionType]
    private(set) var logUnitTypes: [LogUnitType]
    private(set) var mappingLogActionTypeLogUnitTypes: [MappingLogActionTypeLogUnitType]
    private(set) var logAttributeTypes: [LogAttributeType]
    private(set) var logAttributeOptionTypes: [LogAttributeOptionType]
    private(set) var mappingLogActionTypeLogAttributeTypes: [MappingLogActionTypeLogAttributeType]
    private(set) var dogContactTypes: [DogContactType]
    private(set) var constantOverrides: ConstantOverrides

    private var logActionTypeCache: [Int: LogActionType] = [:]
    private var reminderActionTypeCache: [Int: ReminderActionType] = [:]
    private var logUnitTypeCache: [Int: LogUnitType] = [:]
    private var logAttributeTypeCache: [Int: LogAttributeType] = [:]
    private var logAttributeOptionTypeCache: [Int: LogAttributeOptionType] = [:]
    private var dogContactTypeCache: [Int: DogContactType] = [:]

    private var reminderActionTypeByLogActionTypeId: [Int: ReminderActionType] = [:]
    private var logActionTypesByReminderActionTypeId: [Int: [LogActionType]] = [:]
    private var logUnitTypesByLogActionTypeId: [Int: [LogUnitType]] = [:]
    private var logAttributeTypesByLogActionTypeId: [Int: [LogAttributeType]] = [:]
    private var logAttributeOptionTypesByAttributeTypeId: [Int: [LogAttributeOptionType]] = [:]
    private var measurementFilteredLogUnitCache: [MeasurementSystem: [Int: [LogUnitType]]] = [:]

    static var shared: GlobalTypes!

    // MARK: - Cached Lookups

    func findLogActionType(logActionTypeId: Int) -> LogActionType {
        return cachedType(
            id: logActionTypeId,
            cacheKeyPath: \.logActionTypeCache,
            arrayKeyPath: \.logActionTypes,
            elementIdKeyPath: \.logActionTypeId,
            defaultArray: { GlobalTypes.defaultGlobalTypes().logActionTypes },
            logMessage: "LogActionType.find: No LogActionType found for id \(logActionTypeId). Returning default LogActionType"
        )
    }

    func findReminderActionType(reminderActionTypeId: Int) -> ReminderActionType {
        return cachedType(
            id: reminderActionTypeId,
            cacheKeyPath: \.reminderActionTypeCache,
            arrayKeyPath: \.reminderActionTypes,
            elementIdKeyPath: \.reminderActionTypeId,
            defaultArray: { GlobalTypes.defaultGlobalTypes().reminderActionTypes },
            logMessage: "ReminderActionType.find: No ReminderActionType found for id \(reminderActionTypeId). Returning default ReminderActionType"
        )
    }

    func findLogUnitType(logUnitTypeId: Int) -> LogUnitType {
        return cachedType(
            id: logUnitTypeId,
            cacheKeyPath: \.logUnitTypeCache,
            arrayKeyPath: \.logUnitTypes,
            elementIdKeyPath: \.logUnitTypeId,
            defaultArray: { GlobalTypes.defaultGlobalTypes().logUnitTypes },
            logMessage: "LogUnitType.find: No LogUnitType found for id \(logUnitTypeId). Returning default LogUnitType"
        )
    }

    func findLogAttributeType(logAttributeTypeId: Int) -> LogAttributeType {
        return cachedType(
            id: logAttributeTypeId,
            cacheKeyPath: \.logAttributeTypeCache,
            arrayKeyPath: \.logAttributeTypes,
            elementIdKeyPath: \.logAttributeTypeId,
            defaultArray: { GlobalTypes.defaultGlobalTypes().logAttributeTypes },
            logMessage: "LogAttributeType.find: No LogAttributeType found for id \(logAttributeTypeId). Returning default LogAttributeType"
        )
    }

    func findLogAttributeOptionType(logAttributeOptionTypeId: Int) -> LogAttributeOptionType {
        return cachedType(
            id: logAttributeOptionTypeId,
            cacheKeyPath: \.logAttributeOptionTypeCache,
            arrayKeyPath: \.logAttributeOptionTypes,
            elementIdKeyPath: \.logAttributeOptionTypeId,
            defaultArray: { GlobalTypes.defaultGlobalTypes().logAttributeOptionTypes },
            logMessage: "LogAttributeOptionType.find: No LogAttributeOptionType found for id \(logAttributeOptionTypeId). Returning default LogAttributeOptionType"
        )
    }

    func findDogContactType(contactTypeId: Int) -> DogContactType {
        return cachedType(
            id: contactTypeId,
            cacheKeyPath: \.dogContactTypeCache,
            arrayKeyPath: \.dogContactTypes,
            elementIdKeyPath: \.contactTypeId,
            defaultArray: { GlobalTypes.defaultGlobalTypes().dogContactTypes },
            logMessage: "DogContactType.find: No DogContactType found for id \(contactTypeId). Returning default DogContactType"
        )
    }

    // MARK: - Associated Lookups

    func associatedReminderActionType(logActionTypeId: Int) -> ReminderActionType? {
        return reminderActionTypeByLogActionTypeId[logActionTypeId]
    }

    func associatedLogActionTypes(reminderActionTypeId: Int) -> [LogActionType] {
        return logActionTypesByReminderActionTypeId[reminderActionTypeId] ?? []
    }

    func associatedLogUnitTypes(logActionTypeId: Int, measurementSystem: MeasurementSystem) -> [LogUnitType] {
        if let cached = measurementFilteredLogUnitCache[measurementSystem]?[logActionTypeId] {
            return cached
        }

        let baseUnits = logUnitTypesByLogActionTypeId[logActionTypeId] ?? []
        let filteredUnits = filterLogUnitTypes(baseUnits, for: measurementSystem)

        var measurementCache = measurementFilteredLogUnitCache[measurementSystem] ?? [:]
        measurementCache[logActionTypeId] = filteredUnits
        measurementFilteredLogUnitCache[measurementSystem] = measurementCache

        return filteredUnits
    }

    func associatedLogAttributeTypes(logActionTypeId: Int) -> [LogAttributeType] {
        return logAttributeTypesByLogActionTypeId[logActionTypeId] ?? []
    }

    func associatedLogAttributeOptionTypes(logAttributeTypeId: Int) -> [LogAttributeOptionType] {
        return logAttributeOptionTypesByAttributeTypeId[logAttributeTypeId] ?? []
    }

    private func filterLogUnitTypes(_ units: [LogUnitType], for measurementSystem: MeasurementSystem) -> [LogUnitType] {
        switch measurementSystem {
        case .imperial:
            return units.filter { $0.isImperial }
        case .metric:
            return units.filter { $0.isMetric }
        case .both:
            return units
        }
    }

    private func buildReminderActionTypeByLogActionTypeId() -> [Int: ReminderActionType] {
        var associations: [Int: ReminderActionType] = [:]
        associations.reserveCapacity(mappingLogActionTypeReminderActionTypes.count)

        for mapping in mappingLogActionTypeReminderActionTypes {
            associations[mapping.logActionTypeId] = findReminderActionType(reminderActionTypeId: mapping.reminderActionTypeId)
        }

        return associations
    }

    private func buildLogActionTypesByReminderActionTypeId() -> [Int: [LogActionType]] {
        var associations: [Int: [LogActionType]] = [:]
        associations.reserveCapacity(mappingLogActionTypeReminderActionTypes.count)

        for mapping in mappingLogActionTypeReminderActionTypes {
            let logActionType = findLogActionType(logActionTypeId: mapping.logActionTypeId)
            associations[mapping.reminderActionTypeId, default: []].append(logActionType)
        }

        for key in associations.keys {
            associations[key]?.sort()
        }

        return associations
    }

    private func buildLogUnitTypesByLogActionTypeId() -> [Int: [LogUnitType]] {
        var associations: [Int: [LogUnitType]] = [:]
        associations.reserveCapacity(mappingLogActionTypeLogUnitTypes.count)

        for mapping in mappingLogActionTypeLogUnitTypes {
            let unitType = findLogUnitType(logUnitTypeId: mapping.logUnitTypeId)
            associations[mapping.logActionTypeId, default: []].append(unitType)
        }

        for key in associations.keys {
            associations[key]?.sort()
        }

        return associations
    }

    private func buildLogAttributeTypesByLogActionTypeId() -> [Int: [LogAttributeType]] {
        var associations: [Int: [LogAttributeType]] = [:]
        associations.reserveCapacity(mappingLogActionTypeLogAttributeTypes.count)

        for mapping in mappingLogActionTypeLogAttributeTypes {
            let attributeType = findLogAttributeType(logAttributeTypeId: mapping.logAttributeTypeId)
            associations[mapping.logActionTypeId, default: []].append(attributeType)
        }

        for key in associations.keys {
            associations[key]?.sort()
        }

        return associations
    }

    private func buildLogAttributeOptionTypesByAttributeTypeId() -> [Int: [LogAttributeOptionType]] {
        var associations: [Int: [LogAttributeOptionType]] = [:]
        associations.reserveCapacity(logAttributeOptionTypes.count)

        for option in logAttributeOptionTypes {
            associations[option.logAttributeTypeId, default: []].append(option)
        }

        for key in associations.keys {
            associations[key]?.sort()
        }

        return associations
    }

    private func cachedType<Element>(
        id: Int,
        cacheKeyPath: ReferenceWritableKeyPath<GlobalTypes, [Int: Element]>,
        arrayKeyPath: KeyPath<GlobalTypes, [Element]>,
        elementIdKeyPath: KeyPath<Element, Int>,
        defaultArray: @escaping () -> [Element],
        logMessage: String
    ) -> Element {
        if let cached = self[keyPath: cacheKeyPath][id] {
            return cached
        }

        let array = self[keyPath: arrayKeyPath]
        if let matched = array.first(where: { $0[keyPath: elementIdKeyPath] == id }) {
            self[keyPath: cacheKeyPath][id] = matched
            return matched
        }

        let fallback = fallbackType(
            array: array,
            defaultArray: defaultArray,
            logMessage: logMessage
        )
        self[keyPath: cacheKeyPath][id] = fallback
        return fallback
    }

    private func applyConstantOverrides() {
        constantOverrides.apply()
    }

    private func setConstantOverrides(_ overrides: ConstantOverrides) {
        overrides.logChangesComparedTo(constantOverrides)
        constantOverrides = overrides
        applyConstantOverrides()
    }

    static func applyConstantOverrides(_ overrides: ConstantOverrides) {
        if let existing = GlobalTypes.shared {
            existing.setConstantOverrides(overrides)
            return
        }

        let defaults = GlobalTypes.defaultGlobalTypes()
        defaults.setConstantOverrides(overrides)
        GlobalTypes.shared = defaults
    }

    // MARK: - Initialization

    init(
        logActionTypes: [LogActionType],
        reminderActionTypes: [ReminderActionType],
        mappingLogActionTypeReminderActionTypes: [MappingLogActionTypeReminderActionType],
        logUnitTypes: [LogUnitType],
        mappingLogActionTypeLogUnitTypes: [MappingLogActionTypeLogUnitType],
        logAttributeTypes: [LogAttributeType],
        logAttributeOptionTypes: [LogAttributeOptionType],
        mappingLogActionTypeLogAttributeTypes: [MappingLogActionTypeLogAttributeType],
        dogContactTypes: [DogContactType],
        constantOverrides: ConstantOverrides = .empty
    ) {
        let sortedLogActionTypes = logActionTypes.sorted()
        let sortedReminderActionTypes = reminderActionTypes.sorted()
        let sortedMappingLogActionTypeReminderActionTypes = mappingLogActionTypeReminderActionTypes.sorted()
        let sortedLogUnitTypes = logUnitTypes.sorted()
        let sortedMappingLogActionTypeLogUnitTypes = mappingLogActionTypeLogUnitTypes.sorted()
        let sortedLogAttributeTypes = logAttributeTypes.sorted()
        let sortedLogAttributeOptionTypes = logAttributeOptionTypes.sorted()
        let sortedMappingLogActionTypeLogAttributeTypes = mappingLogActionTypeLogAttributeTypes.sorted()
        let sortedDogContactTypes = dogContactTypes.sorted()

        self.logActionTypes = sortedLogActionTypes
        self.reminderActionTypes = sortedReminderActionTypes
        self.mappingLogActionTypeReminderActionTypes = sortedMappingLogActionTypeReminderActionTypes
        self.logUnitTypes = sortedLogUnitTypes
        self.mappingLogActionTypeLogUnitTypes = sortedMappingLogActionTypeLogUnitTypes
        self.logAttributeTypes = sortedLogAttributeTypes
        self.logAttributeOptionTypes = sortedLogAttributeOptionTypes
        self.mappingLogActionTypeLogAttributeTypes = sortedMappingLogActionTypeLogAttributeTypes
        self.dogContactTypes = sortedDogContactTypes
        self.constantOverrides = constantOverrides

        var fallbackGlobalTypes: GlobalTypes?

        func resolvedFallbackArray<T>(for keyPath: KeyPath<GlobalTypes, [T]>) -> [T] {
            if let existingFallbackGlobalTypes = fallbackGlobalTypes {
                return existingFallbackGlobalTypes[keyPath: keyPath]
            }

            let defaultGlobalTypes = GlobalTypes.defaultGlobalTypes()
            fallbackGlobalTypes = defaultGlobalTypes
            return defaultGlobalTypes[keyPath: keyPath]
        }

        if sortedLogActionTypes.isEmpty {
            HoundLogger.Storage.Global.types.error("GlobalTypes.init: logActionTypes is empty for GlobalTypes")
            self.logActionTypes = resolvedFallbackArray(for: \.logActionTypes)
        }
        if sortedReminderActionTypes.isEmpty {
            HoundLogger.Storage.Global.types.error("GlobalTypes.init: reminderActionTypes is empty for GlobalTypes")
            self.reminderActionTypes = resolvedFallbackArray(for: \.reminderActionTypes)
        }
        if sortedMappingLogActionTypeReminderActionTypes.isEmpty {
            HoundLogger.Storage.Global.types.error("GlobalTypes.init: mappingLogActionTypeReminderActionTypes is empty for GlobalTypes")
            self.mappingLogActionTypeReminderActionTypes = resolvedFallbackArray(for: \.mappingLogActionTypeReminderActionTypes)
        }
        if sortedLogUnitTypes.isEmpty {
            HoundLogger.Storage.Global.types.error("GlobalTypes.init: logUnitTypes is empty for GlobalTypes")
            self.logUnitTypes = resolvedFallbackArray(for: \.logUnitTypes)
        }
        if sortedMappingLogActionTypeLogUnitTypes.isEmpty {
            HoundLogger.Storage.Global.types.error("GlobalTypes.init: mappingLogActionTypeLogUnitTypes is empty for GlobalTypes")
            self.mappingLogActionTypeLogUnitTypes = resolvedFallbackArray(for: \.mappingLogActionTypeLogUnitTypes)
        }
        if sortedLogAttributeTypes.isEmpty {
            HoundLogger.Storage.Global.types.error("GlobalTypes.init: logAttributeTypes is empty for GlobalTypes")
            self.logAttributeTypes = resolvedFallbackArray(for: \.logAttributeTypes)
            self.logAttributeOptionTypes = resolvedFallbackArray(for: \.logAttributeOptionTypes)
        }
        if sortedLogAttributeOptionTypes.isEmpty {
            if !sortedLogAttributeTypes.isEmpty {
                // options can be empty if no option-based attributes exist; still log for visibility
                HoundLogger.Storage.Global.types.error("GlobalTypes.init: logAttributeOptionTypes is empty for GlobalTypes")
            }
            self.logAttributeOptionTypes = resolvedFallbackArray(for: \.logAttributeOptionTypes)
        }
        if sortedMappingLogActionTypeLogAttributeTypes.isEmpty {
            HoundLogger.Storage.Global.types.error("GlobalTypes.init: mappingLogActionTypeLogAttributeTypes is empty for GlobalTypes")
            self.mappingLogActionTypeLogAttributeTypes = resolvedFallbackArray(for: \.mappingLogActionTypeLogAttributeTypes)
        }
        if sortedDogContactTypes.isEmpty {
            HoundLogger.Storage.Global.types.error("GlobalTypes.init: dogContactTypes is empty for GlobalTypes")
            self.dogContactTypes = resolvedFallbackArray(for: \.dogContactTypes)
        }
        super.init()
        rebuildLookupCaches()
        rebuildAssociationCaches()
        applyConstantOverrides()
    }

    convenience init?(fromBody: JSONResponseBody, existingOverrides: ConstantOverrides? = nil) {
        guard
            let logActionTypeArr = fromBody[Constant.Key.logActionType.rawValue] as? [JSONResponseBody],
            let reminderActionTypeArr = fromBody[Constant.Key.reminderActionType.rawValue] as? [JSONResponseBody],
            let mappingLogActionTypeReminderActionTypeArr = fromBody[Constant.Key.mappingLogActionTypeReminderActionType.rawValue] as? [JSONResponseBody],
            let logUnitTypesArr = fromBody[Constant.Key.logUnitType.rawValue] as? [JSONResponseBody],
            let mappingLogActionTypeLogUnitTypeArr = fromBody[Constant.Key.mappingLogActionTypeLogUnitType.rawValue] as? [JSONResponseBody],
            let logAttributeTypeArr = fromBody[Constant.Key.logAttributeType.rawValue] as? [JSONResponseBody],
            // logAttributeOption depreciated after 4.3.0
            let logAttributeOptionTypeArr = (fromBody[Constant.Key.logAttributeOptionType.rawValue] as? [JSONResponseBody])
            ?? (fromBody["logAttributeOption"] as? [JSONResponseBody]),
            let mappingLogActionTypeLogAttributeTypeArr = fromBody[Constant.Key.mappingLogActionTypeLogAttributeType.rawValue] as? [JSONResponseBody],
            let dogContactTypeArr = fromBody[Constant.Key.dogContactType.rawValue] as? [JSONResponseBody]
        else {
            HoundLogger.Storage.Global.types.error("GlobalTypes.init: Unable to decode types for GlobalTypes. fromBody is as follows \(fromBody)")
            return nil
        }

        let overrides = GlobalTypes.constantOverrides(from: fromBody, existingOverrides: existingOverrides)
        overrides.logChangesComparedTo(existingOverrides)
        let latMapped = logActionTypeArr.compactMap { LogActionType(fromBody: $0) }
        let ratMapped = reminderActionTypeArr.compactMap { ReminderActionType(fromBody: $0) }
        let mlatratMapped = mappingLogActionTypeReminderActionTypeArr.compactMap { MappingLogActionTypeReminderActionType(fromBody: $0) }
        let lutMapped = logUnitTypesArr.compactMap { LogUnitType(fromBody: $0) }
        let mlatlutMapped = mappingLogActionTypeLogUnitTypeArr.compactMap { MappingLogActionTypeLogUnitType(fromBody: $0) }
        let lattMapped = logAttributeTypeArr.compactMap { LogAttributeType(fromBody: $0) }
        let laoMapped = logAttributeOptionTypeArr.compactMap { LogAttributeOptionType(fromBody: $0) }
        let mlatlatMapped = mappingLogActionTypeLogAttributeTypeArr.compactMap { MappingLogActionTypeLogAttributeType(fromBody: $0) }
        let dctMapped = dogContactTypeArr.compactMap { DogContactType(fromBody: $0) }

        self.init(
            logActionTypes: latMapped,
            reminderActionTypes: ratMapped,
            mappingLogActionTypeReminderActionTypes: mlatratMapped,
            logUnitTypes: lutMapped,
            mappingLogActionTypeLogUnitTypes: mlatlutMapped,
            logAttributeTypes: lattMapped,
            logAttributeOptionTypes: laoMapped,
            mappingLogActionTypeLogAttributeTypes: mlatlatMapped,
            dogContactTypes: dctMapped,
            constantOverrides: overrides
        )
    }

    static func constantOverrides(
        from body: JSONResponseBody,
        existingOverrides: ConstantOverrides? = nil
    ) -> ConstantOverrides {
        return ConstantOverrides.fromGlobalTypes(body: body, existing: existingOverrides)
    }

    private func fallbackType<Element>(
        array: [Element],
        defaultArray: () -> [Element],
        logMessage: String
    ) -> Element {
        HoundLogger.Storage.Global.types.error(logMessage)

        if let fallback = array[safe: CacheConstant.fallbackIndex] {
            return fallback
        }

        HoundLogger.Storage.Global.types.error("GlobalTypes.fallbackType: Primary array missing for context '\(logMessage)'. Using defaultGlobalTypes fallback")
        let defaults = defaultArray()
        if let fallback = defaults[safe: CacheConstant.fallbackIndex] {
            return fallback
        }

        fatalError("GlobalTypes.fallbackType: Default fallback missing for context \(logMessage)")
    }

    private func rebuildLookupCaches() {
        logActionTypeCache = GlobalTypes.buildLookupDictionary(from: logActionTypes, keyPath: \.logActionTypeId)
        reminderActionTypeCache = GlobalTypes.buildLookupDictionary(from: reminderActionTypes, keyPath: \.reminderActionTypeId)
        logUnitTypeCache = GlobalTypes.buildLookupDictionary(from: logUnitTypes, keyPath: \.logUnitTypeId)
        logAttributeTypeCache = GlobalTypes.buildLookupDictionary(from: logAttributeTypes, keyPath: \.logAttributeTypeId)
        logAttributeOptionTypeCache = GlobalTypes.buildLookupDictionary(from: logAttributeOptionTypes, keyPath: \.logAttributeOptionTypeId)
        dogContactTypeCache = GlobalTypes.buildLookupDictionary(from: dogContactTypes, keyPath: \.contactTypeId)
    }

    private func rebuildAssociationCaches() {
        reminderActionTypeByLogActionTypeId = buildReminderActionTypeByLogActionTypeId()
        logActionTypesByReminderActionTypeId = buildLogActionTypesByReminderActionTypeId()
        logUnitTypesByLogActionTypeId = buildLogUnitTypesByLogActionTypeId()
        logAttributeTypesByLogActionTypeId = buildLogAttributeTypesByLogActionTypeId()
        logAttributeOptionTypesByAttributeTypeId = buildLogAttributeOptionTypesByAttributeTypeId()
        measurementFilteredLogUnitCache.removeAll(keepingCapacity: true)
    }

    private static func buildLookupDictionary<Element>(
        from array: [Element],
        keyPath: KeyPath<Element, Int>
    ) -> [Int: Element] {
        var lookup: [Int: Element] = [:]
        lookup.reserveCapacity(array.count)
        for element in array {
            lookup[element[keyPath: keyPath]] = element
        }
        return lookup
    }
}
