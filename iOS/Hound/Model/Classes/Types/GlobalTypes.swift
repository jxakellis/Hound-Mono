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
              let mappingLogActionTypeReminderActionType = aDecoder.decodeOptionalArray(of: MappingLogActionTypeReminderActionType.self, forKey: Constant.Key.mappingLogActionTypeReminderActionType.rawValue),
              let logUnitTypes = aDecoder.decodeOptionalArray(of: LogUnitType.self, forKey: Constant.Key.logUnitType.rawValue),
              let mappingLogActionTypeLogUnitType = aDecoder.decodeOptionalArray(of: MappingLogActionTypeLogUnitType.self, forKey: Constant.Key.mappingLogActionTypeLogUnitType.rawValue),
              let logAttributeTypes = aDecoder.decodeOptionalArray(of: LogAttributeType.self, forKey: Constant.Key.logAttributeType.rawValue),
              let logAttributeOptions = aDecoder.decodeOptionalArray(of: LogAttributeOption.self, forKey: Constant.Key.logAttributeOption.rawValue),
              let mappingLogActionTypeLogAttributeType = aDecoder.decodeOptionalArray(of: MappingLogActionTypeLogAttributeType.self, forKey: Constant.Key.mappingLogActionTypeLogAttributeType.rawValue),
              let dogContactTypes = aDecoder.decodeOptionalArray(of: DogContactType.self, forKey: Constant.Key.dogContactType.rawValue) else {
            return nil
        }
        
        self.init(
            logActionTypes: logActionTypes,
            reminderActionTypes: reminderActionTypes,
            mappingLogActionTypeReminderActionType: mappingLogActionTypeReminderActionType,
            logUnitTypes: logUnitTypes,
            mappingLogActionTypeLogUnitType: mappingLogActionTypeLogUnitType,
            logAttributeTypes: logAttributeTypes,
            logAttributeOptions: logAttributeOptions,
            mappingLogActionTypeLogAttributeType: mappingLogActionTypeLogAttributeType,
            dogContactTypes: dogContactTypes
        )
    }
    
    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.
        
        aCoder.encodeRigid(logActionTypes, forKey: Constant.Key.logActionType.rawValue)
        aCoder.encodeRigid(reminderActionTypes, forKey: Constant.Key.reminderActionType.rawValue)
        aCoder.encodeRigid(mappingLogActionTypeReminderActionType, forKey: Constant.Key.mappingLogActionTypeReminderActionType.rawValue)
        aCoder.encodeRigid(logUnitTypes, forKey: Constant.Key.logUnitType.rawValue)
        aCoder.encodeRigid(mappingLogActionTypeLogUnitType, forKey: Constant.Key.mappingLogActionTypeLogUnitType.rawValue)
        aCoder.encodeRigid(logAttributeTypes, forKey: Constant.Key.logAttributeType.rawValue)
        aCoder.encodeRigid(logAttributeOptions, forKey: Constant.Key.logAttributeOption.rawValue)
        aCoder.encodeRigid(mappingLogActionTypeLogAttributeType, forKey: Constant.Key.mappingLogActionTypeLogAttributeType.rawValue)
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
        HoundLogger.general.debug("GlobalTypes.reset: Resetting")
        GlobalTypes.shared = nil
        UserDefaults.standard.removeObject(forKey: Constant.Key.globalTypes.rawValue)
        // clear dogManager and previousDogManagerSynchronization as if those try to init without global types, the app will crash
        // client needs to fetch global types from server
        LocalConfiguration.resetDogManager()
    }
    
    // MARK: - Properties
    
    private(set) var logActionTypes: [LogActionType]
    private(set) var reminderActionTypes: [ReminderActionType]
    private(set) var mappingLogActionTypeReminderActionType: [MappingLogActionTypeReminderActionType]
    private(set) var logUnitTypes: [LogUnitType]
    private(set) var mappingLogActionTypeLogUnitType: [MappingLogActionTypeLogUnitType]
    private(set) var logAttributeTypes: [LogAttributeType]
    private(set) var logAttributeOptions: [LogAttributeOption]
    private(set) var mappingLogActionTypeLogAttributeType: [MappingLogActionTypeLogAttributeType]
    private(set) var dogContactTypes: [DogContactType]
    
    static var shared: GlobalTypes!
    
    // MARK: - Initialization
    
    init(
        logActionTypes: [LogActionType],
        reminderActionTypes: [ReminderActionType],
        mappingLogActionTypeReminderActionType: [MappingLogActionTypeReminderActionType],
        logUnitTypes: [LogUnitType],
        mappingLogActionTypeLogUnitType: [MappingLogActionTypeLogUnitType],
        logAttributeTypes: [LogAttributeType],
        logAttributeOptions: [LogAttributeOption],
        mappingLogActionTypeLogAttributeType: [MappingLogActionTypeLogAttributeType],
        dogContactTypes: [DogContactType]
    ) {
        self.logActionTypes = logActionTypes.sorted()
        self.reminderActionTypes = reminderActionTypes.sorted()
        self.mappingLogActionTypeReminderActionType = mappingLogActionTypeReminderActionType.sorted()
        self.logUnitTypes = logUnitTypes.sorted()
        self.mappingLogActionTypeLogUnitType = mappingLogActionTypeLogUnitType.sorted()
        self.logAttributeTypes = logAttributeTypes.sorted()
        self.logAttributeOptions = logAttributeOptions.sorted()
        self.mappingLogActionTypeLogAttributeType = mappingLogActionTypeLogAttributeType.sorted()
        self.dogContactTypes = dogContactTypes.sorted()
        if logActionTypes.isEmpty {
            HoundLogger.general.error("GlobalTypes.init: logActionTypes is empty for GlobalTypes")
        }
        if reminderActionTypes.isEmpty {
            HoundLogger.general.error("GlobalTypes.init: reminderActionTypes is empty for GlobalTypes")
        }
        if mappingLogActionTypeReminderActionType.isEmpty {
            HoundLogger.general.error("GlobalTypes.init: mappingLogActionTypeReminderActionType is empty for GlobalTypes")
        }
        if logUnitTypes.isEmpty {
            HoundLogger.general.error("GlobalTypes.init: logUnitTypes is empty for GlobalTypes")
        }
        if mappingLogActionTypeLogUnitType.isEmpty {
            HoundLogger.general.error("GlobalTypes.init: mappingLogActionTypeLogUnitType is empty for GlobalTypes")
        }
        if logAttributeTypes.isEmpty {
            HoundLogger.general.error("GlobalTypes.init: logAttributeTypes is empty for GlobalTypes")
        }
        if logAttributeOptions.isEmpty, !logAttributeTypes.isEmpty {
            // options can be empty if no option-based attributes exist; still log for visibility
            HoundLogger.general.error("GlobalTypes.init: logAttributeOptions is empty for GlobalTypes")
        }
        if mappingLogActionTypeLogAttributeType.isEmpty {
            HoundLogger.general.error("GlobalTypes.init: mappingLogActionTypeLogAttributeType is empty for GlobalTypes")
        }
        if dogContactTypes.isEmpty {
            HoundLogger.general.error("GlobalTypes.init: dogContactTypes is empty for GlobalTypes")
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
            mappingLogActionTypeReminderActionType: mlatratMapped,
            logUnitTypes: lutMapped,
            mappingLogActionTypeLogUnitType: mlatlutMapped,
            logAttributeTypes: lattMapped,
            logAttributeOptions: laoMapped,
            mappingLogActionTypeLogAttributeType: mlatlatMapped,
            dogContactTypes: dctMapped
        )
    }
}
