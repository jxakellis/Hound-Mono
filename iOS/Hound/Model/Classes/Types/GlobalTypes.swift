//
//  GlobalTypes.swift
//  Hound
//
//  Created by Jonathan Xakellis on 06/01/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class GlobalTypes: NSObject, NSCoding, UserDefaultPersistable {
    // MARK: - NSCoding
    
    required convenience init?(coder aDecoder: NSCoder) {
        guard let logActionTypes = aDecoder.decodeOptionalArray(of: LogActionType.self, forKey: Constant.Key.logActionType.rawValue),
              let reminderActionTypes = aDecoder.decodeOptionalArray(of: ReminderActionType.self, forKey: Constant.Key.reminderActionType.rawValue),
              let mappingLogActionTypeReminderActionTypes = aDecoder.decodeOptionalArray(of: MappingLogActionTypeReminderActionType.self, forKey: Constant.Key.mappingLogActionTypeReminderActionType.rawValue),
              let logUnitTypes = aDecoder.decodeOptionalArray(of: LogUnitType.self, forKey: Constant.Key.logUnitType.rawValue),
              let mappingLogActionTypeLogUnitTypes = aDecoder.decodeOptionalArray(of: MappingLogActionTypeLogUnitType.self, forKey: Constant.Key.mappingLogActionTypeLogUnitType.rawValue),
              let logAttributeTypes = aDecoder.decodeOptionalArray(of: LogAttributeType.self, forKey: Constant.Key.logAttributeType.rawValue),
              let logAttributeOptions = aDecoder.decodeOptionalArray(of: LogAttributeOption.self, forKey: Constant.Key.logAttributeOption.rawValue),
              let mappingLogActionTypeLogAttributeTypes = aDecoder.decodeOptionalArray(of: MappingLogActionTypeLogAttributeType.self, forKey: Constant.Key.mappingLogActionTypeLogAttributeType.rawValue),
              let dogContactTypes = aDecoder.decodeOptionalArray(of: DogContactType.self, forKey: Constant.Key.dogContactType.rawValue) else {
            return nil
        }
        
        self.init(
            logActionTypes: logActionTypes,
            reminderActionTypes: reminderActionTypes,
            mappingLogActionTypeReminderActionTypes: mappingLogActionTypeReminderActionTypes,
            logUnitTypes: logUnitTypes,
            mappingLogActionTypeLogUnitTypes: mappingLogActionTypeLogUnitTypes,
            logAttributeTypes: logAttributeTypes,
            logAttributeOptions: logAttributeOptions,
            mappingLogActionTypeLogAttributeTypes: mappingLogActionTypeLogAttributeTypes,
            dogContactTypes: dogContactTypes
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
        aCoder.encodeRigid(logAttributeOptions, forKey: Constant.Key.logAttributeOption.rawValue)
        aCoder.encodeRigid(mappingLogActionTypeLogAttributeTypes, forKey: Constant.Key.mappingLogActionTypeLogAttributeType.rawValue)
        aCoder.encodeRigid(dogContactTypes, forKey: Constant.Key.dogContactType.rawValue)
    }
    
    // MARK: - UserDefaultPersistable
    
    /// Persists all of the LocalConfiguration variables and the globalGlobalTypes to the specified UserDefaults
    static func persist() {
        guard let globalTypes = GlobalTypes.shared else {
            HoundLogger.general.error("GlobalTypes.persist: GlobalTypes.shared is nil, cannot persist to UserDefaults")
            return
        }
        
        do {
            let dataGlobalTypes = try NSKeyedArchiver.archivedData(withRootObject: globalTypes, requiringSecureCoding: false)
            UserDefaults.standard.set(dataGlobalTypes, forKey: Constant.Key.globalTypes.rawValue)
        }
        catch {
            HoundLogger.general.error("GlobalTypes.persist: Failed to persist globalTypes with NSKeyedArchiver: \(error)")
        }
    }
    
    /// Load all of the LocalConfiguration variables and the globalGlobalTypes from the specified UserDefaults
    static func retrieve() {
        guard let dataGlobalTypes = UserDefaults.standard.data(forKey: Constant.Key.globalTypes.rawValue) else {
            HoundLogger.general.error("GlobalTypes.retrieve: No data found for globalTypes in UserDefaults")
            GlobalTypes.reset()
            return
        }
        
        if let globalTypes = try? NSKeyedUnarchiver.unarchivedObject(ofClass: GlobalTypes.self, from: dataGlobalTypes) {
            GlobalTypes.shared = globalTypes
        }
        else {
            do {
                let unarchiver = try NSKeyedUnarchiver(forReadingFrom: dataGlobalTypes)
                unarchiver.requiresSecureCoding = false
                if let globalTypes = unarchiver.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? GlobalTypes {
                    GlobalTypes.shared = globalTypes
                }
                else {
                    HoundLogger.general.error("GlobalTypes.retrieve: Failed to unarchive globalTypes")
                    GlobalTypes.reset()
                }
                unarchiver.finishDecoding()
            }
            catch {
                HoundLogger.general.error("GlobalTypes.retrieve: Failed to unarchive globalTypes: \(error)")
                GlobalTypes.reset()
            }
        }
    }
    
    static func reset() {
        HoundLogger.general.debug("GlobalTypes.reset: Resetting to defaultGlobalTypes")
        GlobalTypes.shared = GlobalTypes.defaultGlobalTypes()
        UserDefaults.standard.removeObject(forKey: Constant.Key.globalTypes.rawValue)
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
    private(set) var logAttributeOptions: [LogAttributeOption]
    private(set) var mappingLogActionTypeLogAttributeTypes: [MappingLogActionTypeLogAttributeType]
    private(set) var dogContactTypes: [DogContactType]
    
    static var shared: GlobalTypes!
    
    // MARK: - Initialization
    
    init(
        logActionTypes: [LogActionType],
        reminderActionTypes: [ReminderActionType],
        mappingLogActionTypeReminderActionTypes: [MappingLogActionTypeReminderActionType],
        logUnitTypes: [LogUnitType],
        mappingLogActionTypeLogUnitTypes: [MappingLogActionTypeLogUnitType],
        logAttributeTypes: [LogAttributeType],
        logAttributeOptions: [LogAttributeOption],
        mappingLogActionTypeLogAttributeTypes: [MappingLogActionTypeLogAttributeType],
        dogContactTypes: [DogContactType]
    ) {
        let sortedLogActionTypes = logActionTypes.sorted()
        let sortedReminderActionTypes = reminderActionTypes.sorted()
        let sortedMappingLogActionTypeReminderActionTypes = mappingLogActionTypeReminderActionTypes.sorted()
        let sortedLogUnitTypes = logUnitTypes.sorted()
        let sortedMappingLogActionTypeLogUnitTypes = mappingLogActionTypeLogUnitTypes.sorted()
        let sortedLogAttributeTypes = logAttributeTypes.sorted()
        let sortedLogAttributeOptions = logAttributeOptions.sorted()
        let sortedMappingLogActionTypeLogAttributeTypes = mappingLogActionTypeLogAttributeTypes.sorted()
        let sortedDogContactTypes = dogContactTypes.sorted()

        self.logActionTypes = sortedLogActionTypes
        self.reminderActionTypes = sortedReminderActionTypes
        self.mappingLogActionTypeReminderActionTypes = sortedMappingLogActionTypeReminderActionTypes
        self.logUnitTypes = sortedLogUnitTypes
        self.mappingLogActionTypeLogUnitTypes = sortedMappingLogActionTypeLogUnitTypes
        self.logAttributeTypes = sortedLogAttributeTypes
        self.logAttributeOptions = sortedLogAttributeOptions
        self.mappingLogActionTypeLogAttributeTypes = sortedMappingLogActionTypeLogAttributeTypes
        self.dogContactTypes = sortedDogContactTypes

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
            HoundLogger.general.error("GlobalTypes.init: logActionTypes is empty for GlobalTypes")
            self.logActionTypes = resolvedFallbackArray(for: \.logActionTypes)
        }
        if sortedReminderActionTypes.isEmpty {
            HoundLogger.general.error("GlobalTypes.init: reminderActionTypes is empty for GlobalTypes")
            self.reminderActionTypes = resolvedFallbackArray(for: \.reminderActionTypes)
        }
        if sortedMappingLogActionTypeReminderActionTypes.isEmpty {
            HoundLogger.general.error("GlobalTypes.init: mappingLogActionTypeReminderActionTypes is empty for GlobalTypes")
            self.mappingLogActionTypeReminderActionTypes = resolvedFallbackArray(for: \.mappingLogActionTypeReminderActionTypes)
        }
        if sortedLogUnitTypes.isEmpty {
            HoundLogger.general.error("GlobalTypes.init: logUnitTypes is empty for GlobalTypes")
            self.logUnitTypes = resolvedFallbackArray(for: \.logUnitTypes)
        }
        if sortedMappingLogActionTypeLogUnitTypes.isEmpty {
            HoundLogger.general.error("GlobalTypes.init: mappingLogActionTypeLogUnitTypes is empty for GlobalTypes")
            self.mappingLogActionTypeLogUnitTypes = resolvedFallbackArray(for: \.mappingLogActionTypeLogUnitTypes)
        }
        if sortedLogAttributeTypes.isEmpty {
            HoundLogger.general.error("GlobalTypes.init: logAttributeTypes is empty for GlobalTypes")
            self.logAttributeTypes = resolvedFallbackArray(for: \.logAttributeTypes)
            self.logAttributeOptions = resolvedFallbackArray(for: \.logAttributeOptions)
        }
        if sortedLogAttributeOptions.isEmpty {
            if !sortedLogAttributeTypes.isEmpty {
                // options can be empty if no option-based attributes exist; still log for visibility
                HoundLogger.general.error("GlobalTypes.init: logAttributeOptions is empty for GlobalTypes")
            }
            self.logAttributeOptions = resolvedFallbackArray(for: \.logAttributeOptions)
        }
        if sortedMappingLogActionTypeLogAttributeTypes.isEmpty {
            HoundLogger.general.error("GlobalTypes.init: mappingLogActionTypeLogAttributeTypes is empty for GlobalTypes")
            self.mappingLogActionTypeLogAttributeTypes = resolvedFallbackArray(for: \.mappingLogActionTypeLogAttributeTypes)
        }
        if sortedDogContactTypes.isEmpty {
            HoundLogger.general.error("GlobalTypes.init: dogContactTypes is empty for GlobalTypes")
            self.dogContactTypes = resolvedFallbackArray(for: \.dogContactTypes)
        }
        super.init()
    }
    
    convenience init?(fromBody: JSONResponseBody) {
        guard
            let logActionTypeArr = fromBody[Constant.Key.logActionType.rawValue] as? [JSONResponseBody],
            let reminderActionTypeArr = fromBody[Constant.Key.reminderActionType.rawValue] as? [JSONResponseBody],
            let mappingLogActionTypeReminderActionTypeArr = fromBody[Constant.Key.mappingLogActionTypeReminderActionType.rawValue] as? [JSONResponseBody],
            let logUnitTypesArr = fromBody[Constant.Key.logUnitType.rawValue] as? [JSONResponseBody],
            let mappingLogActionTypeLogUnitTypeArr = fromBody[Constant.Key.mappingLogActionTypeLogUnitType.rawValue] as? [JSONResponseBody],
            let logAttributeTypeArr = fromBody[Constant.Key.logAttributeType.rawValue] as? [JSONResponseBody],
            let logAttributeOptionArr = fromBody[Constant.Key.logAttributeOption.rawValue] as? [JSONResponseBody],
            let mappingLogActionTypeLogAttributeTypeArr = fromBody[Constant.Key.mappingLogActionTypeLogAttributeType.rawValue] as? [JSONResponseBody],
            let dogContactTypeArr = fromBody[Constant.Key.dogContactType.rawValue] as? [JSONResponseBody]
        else {
            HoundLogger.general.error("GlobalTypes.init: Unable to decode types for GlobalTypes. fromBody is as follows \(fromBody)")
            return nil
        }
        
        let latMapped = logActionTypeArr.compactMap { LogActionType(fromBody: $0) }
        let ratMapped = reminderActionTypeArr.compactMap { ReminderActionType(fromBody: $0) }
        let mlatratMapped = mappingLogActionTypeReminderActionTypeArr.compactMap { MappingLogActionTypeReminderActionType(fromBody: $0) }
        let lutMapped = logUnitTypesArr.compactMap { LogUnitType(fromBody: $0) }
        let mlatlutMapped = mappingLogActionTypeLogUnitTypeArr.compactMap { MappingLogActionTypeLogUnitType(fromBody: $0) }
        let lattMapped = logAttributeTypeArr.compactMap { LogAttributeType(fromBody: $0) }
        let laoMapped = logAttributeOptionArr.compactMap { LogAttributeOption(fromBody: $0) }
        let mlatlatMapped = mappingLogActionTypeLogAttributeTypeArr.compactMap { MappingLogActionTypeLogAttributeType(fromBody: $0) }
        let dctMapped = dogContactTypeArr.compactMap { DogContactType(fromBody: $0) }
        
        self.init(
            logActionTypes: latMapped,
            reminderActionTypes: ratMapped,
            mappingLogActionTypeReminderActionTypes: mlatratMapped,
            logUnitTypes: lutMapped,
            mappingLogActionTypeLogUnitTypes: mlatlutMapped,
            logAttributeTypes: lattMapped,
            logAttributeOptions: laoMapped,
            mappingLogActionTypeLogAttributeTypes: mlatlatMapped,
            dogContactTypes: dctMapped
        )
    }
}
