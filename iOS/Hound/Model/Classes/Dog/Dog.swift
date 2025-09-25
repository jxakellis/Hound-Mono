//
//  Dog.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/18/20.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class Dog: NSObject, NSCoding, NSCopying, Comparable {
    enum Default {
        static let name: String = "Ginger"
        // IMPORTANT: If you modify this value, change the value on Hound server's globalConstant LIMIT
        static let maximumNumberOfDogs = 10
        // IMPORTANT: If you modify this value, change the value on Hound server's globalConstant LIMIT
        static let maximumNumberOfLogs = 100_000
        // IMPORTANT: If you modify this value, change the value on Hound server's globalConstant LIMIT
        static let maximumNumberOfReminders = 100
        // IMPORTANT: If you modify this value, change the value on Hound server's globalConstant LIMIT
        static let maximumNumberOfTriggers = 25
    }

    // MARK: - NSCopying
    
    func copy(with _: NSZone? = nil) -> Any {
        let copy = Dog()
        // IMPORTANT: The setter method for properties may modify values. We want to clone exactly what is stored, so access stored properties directly.
        copy.dogId = dogId
        copy.dogUUID = dogUUID
        copy.dogName = dogName
        copy.dogCreated = dogCreated
        copy.dogCreatedBy = dogCreatedBy
        copy.dogLastModified = dogLastModified
        copy.dogLastModifiedBy = dogLastModifiedBy
        copy.dogBirthday = dogBirthday
        copy.dogSex = dogSex
        copy.dogMicrochip = dogMicrochip
        copy.dogLicenseNumber = dogLicenseNumber
        copy.dogNotes = dogNotes
        copy.dogIcon = dogIcon?.copy() as? UIImage
        copy.reminderManager = reminderManager.copy() as? DogReminderManager ?? DogReminderManager()
        copy.logManager = logManager.copy() as? DogLogManager ?? DogLogManager(parentDog: nil)
        copy.logManager.parentDog = copy
        copy.triggerManager = triggerManager.copy() as? DogTriggerManager ?? DogTriggerManager()
        copy.contactManager = contactManager.copy() as? DogContactManager ?? DogContactManager()
        copy.offlineModeComponents = offlineModeComponents.copy() as? OfflineModeComponents ?? OfflineModeComponents()
        
        return copy
    }
    
    // MARK: - NSCoding
    
    required convenience init?(coder aDecoder: NSCoder) {
        let decodedDogId: Int? = aDecoder.decodeOptionalInteger(forKey: Constant.Key.dogId.rawValue)
        let decodedDogUUID: UUID? = UUID.fromString(UUIDString: aDecoder.decodeOptionalString(forKey: Constant.Key.dogUUID.rawValue))
        let decodedDogName: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.dogName.rawValue)
        let decodedDogCreated: Date? = (aDecoder.decodeOptionalString(forKey: Constant.Key.dogCreated.rawValue)?.formatISO8601IntoDate())
        let decodedDogCreatedBy: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.dogCreatedBy.rawValue) ?? Log.Default.userId
        let decodedDogLastModified: Date? = (aDecoder.decodeOptionalString(forKey: Constant.Key.dogLastModified.rawValue)?.formatISO8601IntoDate())
        let decodedDogLastModifiedBy: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.dogLastModifiedBy.rawValue)
        let decodedDogBirthday = aDecoder.decodeOptionalObject(of: Date.self, forKey: Constant.Key.dogBirthday.rawValue)
        let decodedDogSex: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.dogSex.rawValue)
        let decodedDogMicrochip: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.dogMicrochip.rawValue)
        let decodedDogLicenseNumber: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.dogLicenseNumber.rawValue)
        let decodedDogNotes: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.dogNotes.rawValue)
        let decodedDogReminders = aDecoder.decodeOptionalObject(of: DogReminderManager.self, forKey: Constant.Key.dogReminders.rawValue)
        let decodedDogLogs = aDecoder.decodeOptionalObject(of: DogLogManager.self, forKey: Constant.Key.dogLogs.rawValue)
        let decodedDogTriggers = aDecoder.decodeOptionalObject(of: DogTriggerManager.self, forKey: Constant.Key.dogTriggers.rawValue)
        let decodedDogContacts = aDecoder.decodeOptionalObject(of: DogContactManager.self, forKey: Constant.Key.dogContacts.rawValue)
        let decodedOfflineModeComponents = aDecoder.decodeOptionalObject(of: OfflineModeComponents.self, forKey: Constant.Key.offlineModeComponents.rawValue)
        self.init(
            dogId: decodedDogId,
            dogUUID: decodedDogUUID,
            dogName: decodedDogName,
            dogCreated: decodedDogCreated,
            dogCreatedBy: decodedDogCreatedBy,
            dogLastModified: decodedDogLastModified,
            dogLastModifiedBy: decodedDogLastModifiedBy,
            dogBirthday: decodedDogBirthday,
            dogSex: decodedDogSex,
            dogMicrochip: decodedDogMicrochip,
            dogLicenseNumber: decodedDogLicenseNumber,
            dogNotes: decodedDogNotes,
            reminderManager: decodedDogReminders,
            logManager: decodedDogLogs,
            triggerManager: decodedDogTriggers,
            contactManager: decodedDogContacts,
            offlineModeComponents: decodedOfflineModeComponents
        )
    }
    
    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.
        
        if let dogId {
            aCoder.encodeRigid(dogId, forKey: Constant.Key.dogId.rawValue)
        }
        aCoder.encodeRigid(dogUUID.uuidString, forKey: Constant.Key.dogUUID.rawValue)
        aCoder.encodeRigid(dogCreated.ISO8601FormatWithFractionalSeconds(), forKey: Constant.Key.dogCreated.rawValue)
        aCoder.encodeRigid(dogCreatedBy, forKey: Constant.Key.dogCreatedBy.rawValue)
        if let dogLastModified {
            aCoder.encodeRigid(dogLastModified.ISO8601FormatWithFractionalSeconds(), forKey: Constant.Key.dogLastModified.rawValue)
        }
        if let dogLastModifiedBy {
            aCoder.encodeRigid(dogLastModifiedBy, forKey: Constant.Key.dogLastModifiedBy.rawValue)
        }
        aCoder.encodeRigid(dogName, forKey: Constant.Key.dogName.rawValue)
        if let dogBirthday {
            aCoder.encodeRigid(dogBirthday, forKey: Constant.Key.dogBirthday.rawValue)
        }
        if let dogSex {
            aCoder.encodeRigid(dogSex, forKey: Constant.Key.dogSex.rawValue)
        }
        if let dogMicrochip {
            aCoder.encodeRigid(dogMicrochip, forKey: Constant.Key.dogMicrochip.rawValue)
        }
        if let dogLicenseNumber {
            aCoder.encodeRigid(dogLicenseNumber, forKey: Constant.Key.dogLicenseNumber.rawValue)
        }
        if let dogNotes {
            aCoder.encodeRigid(dogNotes, forKey: Constant.Key.dogNotes.rawValue)
        }
        aCoder.encodeRigid(contactManager, forKey: Constant.Key.dogContacts.rawValue)
        aCoder.encodeRigid(reminderManager, forKey: Constant.Key.dogReminders.rawValue)
        aCoder.encodeRigid(logManager, forKey: Constant.Key.dogLogs.rawValue)
        aCoder.encodeRigid(triggerManager, forKey: Constant.Key.dogTriggers.rawValue)
        aCoder.encodeRigid(offlineModeComponents, forKey: Constant.Key.offlineModeComponents.rawValue)
    }
    
    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? Dog else {
            return false
        }
        if dogId != other.dogId { return false }
        if dogUUID != other.dogUUID { return false }
        if !Date.areTolerantlyEqual(dogCreated, other.dogCreated) { return false }
        if dogCreatedBy != other.dogCreatedBy { return false }
        if !Date.areTolerantlyEqual(dogLastModified, other.dogLastModified) { return false }
        if dogLastModifiedBy != other.dogLastModifiedBy { return false }
        if dogName != other.dogName { return false }
        if !Date.areTolerantlyEqual(dogBirthday, other.dogBirthday) { return false }
        if dogSex != other.dogSex { return false }
        if dogMicrochip != other.dogMicrochip { return false }
        if dogLicenseNumber != other.dogLicenseNumber { return false }
        if dogNotes != other.dogNotes { return false }
        if reminderManager != other.reminderManager { return false }
        if logManager != other.logManager { return false }
        if triggerManager != other.triggerManager { return false }
        if contactManager != other.contactManager { return false }
        if offlineModeComponents != other.offlineModeComponents { return false }
        return true
    }
    
    // MARK: - Comparable
    
    static func < (lhs: Dog, rhs: Dog) -> Bool {
        // Compare names first
        let lhsName = lhs.dogName.trimmingCharacters(in: .whitespacesAndNewlines)
        let rhsName = rhs.dogName.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if !lhsName.isEmpty || !rhsName.isEmpty {
            let compare = lhsName.localizedCaseInsensitiveCompare(rhsName)
            if compare == .orderedAscending {
                return true
            }
            else if compare == .orderedDescending {
                return false
            }
            // if names are equal, fall through to id check
        }
        
        // Compare dogId next
        if let lhsId = lhs.dogId, let rhsId = rhs.dogId {
            if lhsId != rhsId {
                return lhsId < rhsId
            }
            // if ids are equal, fall through to UUID
        }
        else if lhs.dogId != nil {
            // lhs has an id, rhs doesn’t → lhs comes first
            return true
        }
        else if rhs.dogId != nil {
            // rhs has an id, lhs doesn’t → rhs comes first
            return false
        }
        
        // Final fallback: UUID comparison
        return lhs.dogUUID.uuidString < rhs.dogUUID.uuidString
    }

    // MARK: - Properties
    
    var dogId: Int?
    
    var dogUUID: UUID = .init()
    
    private(set) var dogCreated: Date = .init()
    private(set) var dogCreatedBy: String = Log.Default.userId
    private(set) var dogLastModified: Date?
    private(set) var dogLastModifiedBy: String?
    
    var dogIcon: UIImage?
    
    private(set) var dogName: String = Default.name {
        didSet {
            let clampedName = dogName.clamped(toLength: Constant.Length.Dog.name)
            guard clampedName != dogName else { return }
            dogName = clampedName
        }
    }
    
    /// DogReminderManager that handles all specified reminders for a dog, e.g. being taken to the outside every time interval or being fed.
    private(set) var reminderManager: DogReminderManager = .init()
    
    /// DogLogManager that handles all the logs for a dog. delegate is set to nil, as it is set in the init method
    private(set) var logManager: DogLogManager = .init(parentDog: nil)
    
    /// DogTriggerManager that handles all the dogTriggers for a dog
    private(set) var triggerManager: DogTriggerManager = .init()
    
    /// DogContactManager that handles all the contacts for a dog
    private(set) var contactManager: DogContactManager = .init()
    
    /// Components that are used to track an object to determine whether it was synced with the Hound server and whether it needs to be when the device comes back online
    private(set) var offlineModeComponents: OfflineModeComponents = .init()
    
    // Basic dog info
    var dogBirthday: Date?
    var dogSex: String? {
        didSet {
            guard let dogSex else { return }
            let clampedSex = dogSex.clamped(toLength: Constant.Length.Dog.sex)
            guard clampedSex != dogSex else { return }
            self.dogSex = clampedSex
        }
    }
    var dogMicrochip: String? {
        didSet {
            guard let dogMicrochip else { return }
            let clampedMicrochip = dogMicrochip.clamped(toLength: Constant.Length.Dog.microchipNumber)
            guard clampedMicrochip != dogMicrochip else { return }
            self.dogMicrochip = clampedMicrochip
        }
    }
    var dogLicenseNumber: String? {
        didSet {
            guard let dogLicenseNumber else { return }
            let clampedLicenseNumber = dogLicenseNumber.clamped(toLength: Constant.Length.Dog.licenseNumber)
            guard clampedLicenseNumber != dogLicenseNumber else { return }
            self.dogLicenseNumber = clampedLicenseNumber
        }
    }
    var dogNotes: String? {
        didSet {
            guard let dogNotes else { return }
            let clampedNotes = dogNotes.clamped(toLength: Constant.Length.Dog.notes)
            guard clampedNotes != dogNotes else { return }
            self.dogNotes = clampedNotes
        }
    }
    
    var hasInfo: Bool {
        dogBirthday != nil ||
        dogSex != nil ||
        !(dogMicrochip ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        !(dogLicenseNumber ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        !(dogNotes ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        contactManager.dogContacts.isEmpty == false
    }
    
    // MARK: - Main
    
    init(
        dogId: Int? = nil,
        dogUUID: UUID? = nil,
        dogName: String? = nil,
        dogCreated: Date? = nil,
        dogCreatedBy: String? = nil,
        dogLastModified: Date? = nil,
        dogLastModifiedBy: String? = nil,
        dogBirthday: Date? = nil,
        dogSex: String? = nil,
        dogMicrochip: String? = nil,
        dogLicenseNumber: String? = nil,
        dogNotes: String? = nil,
        reminderManager: DogReminderManager? = nil,
        logManager: DogLogManager? = nil,
        triggerManager: DogTriggerManager? = nil,
        contactManager: DogContactManager? = nil,
        offlineModeComponents: OfflineModeComponents? = nil
    ) {
        super.init()
        self.dogId = dogId ?? self.dogId
        self.dogUUID = dogUUID ?? self.dogUUID
        changeDogName(dogName: dogName)
        self.dogCreated = dogCreated ?? self.dogCreated
        self.dogCreatedBy = dogCreatedBy ?? self.dogCreatedBy
        self.dogLastModified = dogLastModified ?? self.dogLastModified
        self.dogLastModifiedBy = dogLastModifiedBy ?? self.dogLastModifiedBy
        self.dogBirthday = dogBirthday ?? self.dogBirthday
        self.dogSex = dogSex ?? self.dogSex
        self.dogMicrochip = dogMicrochip ?? self.dogMicrochip
        self.dogLicenseNumber = dogLicenseNumber ?? self.dogLicenseNumber
        self.dogNotes = dogNotes ?? self.dogNotes
        dogIcon = DogIconManager.shared.getIcon(dogUUID: dogUUID ?? self.dogUUID)
        self.reminderManager = reminderManager ?? self.reminderManager
        self.logManager = logManager ?? self.logManager
        self.logManager.parentDog = self
        self.triggerManager = triggerManager ?? self.triggerManager
        self.contactManager = contactManager ?? self.contactManager
        self.offlineModeComponents = offlineModeComponents ?? self.offlineModeComponents
    }
    
    /// Provide a dictionary literal of dog properties to instantiate dog. Optionally, provide a dog to override with new properties from fromBody.
    convenience init?(fromBody: JSONResponseBody, toOverride: Dog?) {
        // Don't pull dogId or dogIsDeleted from toOverride. A valid fromBody needs to provide this itself
        let dogId: Int? = fromBody[Constant.Key.dogId.rawValue].decodeAsInt()
        let dogUUID: UUID? = UUID.fromString(UUIDString: fromBody[Constant.Key.dogUUID.rawValue].decodeAsString())
        let dogCreated: Date? = (fromBody[Constant.Key.dogCreated.rawValue].decodeAsString())?.formatISO8601IntoDate()
        let dogIsDeleted: Bool? = fromBody[Constant.Key.dogIsDeleted.rawValue]?.decodeAsBool()
        
        guard let dogId, let dogUUID, let dogCreated, let dogIsDeleted else {
            return nil
        }
        
        guard dogIsDeleted == false else {
            return nil
        }
        
        let dogLastModified: Date? = (fromBody[Constant.Key.dogLastModified.rawValue].decodeAsString())?.formatISO8601IntoDate()
        
        // If we have pulled an update from the server which is more outdated than our local change, then ignore the data from the server. Otherwise, the newer update takes precedence over our update
        if let toOverride, let initialAttemptedSyncDate = toOverride.offlineModeComponents.initialAttemptedSyncDate, initialAttemptedSyncDate >= dogLastModified ?? dogCreated {
            self.init(
                dogId: toOverride.dogId,
                dogUUID: toOverride.dogUUID,
                dogName: toOverride.dogName,
                dogCreated: toOverride.dogCreated,
                dogCreatedBy: toOverride.dogCreatedBy,
                dogLastModified: toOverride.dogLastModified,
                dogLastModifiedBy: toOverride.dogLastModifiedBy,
                reminderManager: toOverride.reminderManager,
                logManager: toOverride.logManager,
                triggerManager: toOverride.triggerManager,
                offlineModeComponents: toOverride.offlineModeComponents
            )
            return
        }
        
        // if the dog is the same, then we pull values from toOverride
        // if the dog is updated, then we pull values from fromBody
        let dogCreatedBy: String? = fromBody[Constant.Key.dogCreatedBy.rawValue].decodeAsString() ?? toOverride?.dogCreatedBy
        let dogLastModifiedBy: String? = fromBody[Constant.Key.dogLastModifiedBy.rawValue].decodeAsString() ?? toOverride?.dogLastModifiedBy
        let dogName: String? = fromBody[Constant.Key.dogName.rawValue].decodeAsString() ?? toOverride?.dogName
        let dogBirthday: Date? = (fromBody[Constant.Key.dogBirthday.rawValue].decodeAsString())?.formatYYYYMMDDIntoDate() ?? toOverride?.dogBirthday
        let dogSex: String? = fromBody[Constant.Key.dogSex.rawValue].decodeAsString() ?? toOverride?.dogSex
        let dogMicrochip: String? = fromBody[Constant.Key.dogMicrochip.rawValue].decodeAsString() ?? toOverride?.dogMicrochip
        let dogLicenseNumber: String? = fromBody[Constant.Key.dogLicenseNumber.rawValue].decodeAsString() ?? toOverride?.dogLicenseNumber
        let dogNotes: String? = fromBody[Constant.Key.dogNotes.rawValue].decodeAsString() ?? toOverride?.dogNotes
        
        let reminderManager: DogReminderManager? = {
            guard let reminderBodies = fromBody[Constant.Key.dogReminders.rawValue] as? [JSONResponseBody] else {
                return nil
            }
            
            return DogReminderManager(fromBody: reminderBodies, toOverride: toOverride?.reminderManager)
        }() ?? toOverride?.reminderManager
        
        let logManager: DogLogManager? = {
            guard let logBodies = fromBody[Constant.Key.dogLogs.rawValue] as? [JSONResponseBody] else {
                return nil
            }
            
            // delegate is set to nil, as it is set in the init method
            return DogLogManager(fromBody: logBodies, toOverride: toOverride?.logManager, parentDog: nil)
        }() ?? toOverride?.logManager
        
        let triggerManager: DogTriggerManager? = {
            guard let triggerBodies = fromBody[Constant.Key.dogTriggers.rawValue] as? [JSONResponseBody] else {
                return nil
            }
            
            return DogTriggerManager(fromBody: triggerBodies, toOverride: toOverride?.triggerManager)
        }() ?? toOverride?.triggerManager
        
        let contactManager: DogContactManager? = {
            guard let contactBodies = fromBody[Constant.Key.dogContacts.rawValue] as? [JSONResponseBody] else {
                return nil
            }
            return DogContactManager(fromBody: contactBodies, toOverride: toOverride?.contactManager)
        }() ?? toOverride?.contactManager
        
        self.init(
            dogId: dogId,
            dogUUID: dogUUID,
            dogName: dogName,
            dogCreated: dogCreated,
            dogCreatedBy: dogCreatedBy,
            dogLastModified: dogLastModified,
            dogLastModifiedBy: dogLastModifiedBy,
            dogBirthday: dogBirthday,
            dogSex: dogSex,
            dogMicrochip: dogMicrochip,
            dogLicenseNumber: dogLicenseNumber,
            dogNotes: dogNotes,
            reminderManager: reminderManager,
            logManager: logManager,
            triggerManager: triggerManager,
            contactManager: contactManager,
            // Verified that the update from the server happened more recently than our local changes, so no need to offline sync anymore
            offlineModeComponents: nil
        )
    }

    // MARK: - Function
    
    /// Overrides server generated metadata on this dog.
    func overrideWithServerMeta(
        dogId: Int?,
        dogCreated: Date,
        dogCreatedBy: String,
        dogLastModified: Date?,
        dogLastModifiedBy: String?,
        offlineModeComponents: OfflineModeComponents,
        serverDogBirthday: Date? = nil
    ) {
        self.dogId = dogId
        self.dogCreated = dogCreated
        self.dogCreatedBy = dogCreatedBy
        self.dogLastModified = dogLastModified
        self.dogLastModifiedBy = dogLastModifiedBy
        self.offlineModeComponents = offlineModeComponents

        if let serverDogBirthday, let originalDogBirthday = dogBirthday {
            let calendar = Calendar.houndUTC
            if calendar.isDate(originalDogBirthday, inSameDayAs: serverDogBirthday) {
                // The server truncates birthday timestamps to midnight UTC. Align our local copy when the
                // day matches so mismatch detection ignores inconsequential time differences.
                dogBirthday = serverDogBirthday
            }
        }
    }
    
    @discardableResult
    func changeDogName(dogName: String?) -> Bool {
        guard let dogName, dogName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false else {
            return false
        }

        self.dogName = dogName.clamped(toLength: Constant.Length.Dog.name)
        return true
    }
    
    /// For a given logActionType and logCustomActionName, finds all enabled reminders that match these two properties. We attempt to translate LogActionType into ReminderActionType, but that can possibly fail, as the mapping isn't 1:1 (some LogActionTypes have no corresponding ReminderActionType), therefore in that case we return nothing
    func matchingReminder(logActionType: LogActionType, logCustomActionName: String?) -> Reminder? {
        // Must have a reminder action and our conversion failed as no corresponding reminderActionType exists for the logActionType
        guard let associatedReminderActionType = logActionType.associatedReminderActionType else {
            return nil
        }
        
        let matchingReminders = reminderManager.dogReminders.filter { dogReminder in
            guard dogReminder.reminderIsEnabled == true else {
                // Reminder needs to be enabled to be considered
                return false
            }
            
            guard dogReminder.reminderActionTypeId == associatedReminderActionType.reminderActionTypeId else {
                // Both reminderActionTypes need to match
                return false
            }
            
            // If the reminderActionType can have customActionName, then the customActionName need to also match.
            return associatedReminderActionType.allowsCustom == false
            || (dogReminder.reminderCustomActionName == logCustomActionName)
        }
        
        // Filter out reminders that are already skipping
        let notSkipping = matchingReminders.filter { reminder in
            switch reminder.reminderType {
            case .weekly:
                return reminder.weeklyComponents.isSkipping == false
            case .monthly:
                return reminder.monthlyComponents.isSkipping == false
            default:
                return true
            }
        }
        
        // Find the reminder scheduled to execute soonest
        return notSkipping.min { r1, r2 in
            guard let d1 = r1.reminderExecutionDate, let d2 = r2.reminderExecutionDate else {
                return false
            }
            return d1 < d2
        }
    }
    
    /// Returns an array literal of the dog's properties (does not include nested properties, e.g. logs or reminders). This is suitable to be used as the JSON body for a HTTP request
    func createBody() -> JSONRequestBody {
        var body: JSONRequestBody = [:]
        body[Constant.Key.dogId.rawValue] = .int(dogId)
        body[Constant.Key.dogUUID.rawValue] = .string(dogUUID.uuidString)
        body[Constant.Key.dogName.rawValue] = .string(dogName)
        body[Constant.Key.dogCreated.rawValue] = .string(dogCreated.ISO8601FormatWithFractionalSeconds())
        body[Constant.Key.dogCreatedBy.rawValue] = .string(dogCreatedBy)
        body[Constant.Key.dogLastModified.rawValue] = .string(dogLastModified?.ISO8601FormatWithFractionalSeconds())
        body[Constant.Key.dogLastModifiedBy.rawValue] = .string(dogLastModifiedBy)
        body[Constant.Key.dogBirthday.rawValue] = .string(dogBirthday?.ISO8601FormatDateOnly())
        body[Constant.Key.dogSex.rawValue] = .string(dogSex)
        body[Constant.Key.dogMicrochip.rawValue] = .string(dogMicrochip)
        body[Constant.Key.dogLicenseNumber.rawValue] = .string(dogLicenseNumber)
        body[Constant.Key.dogNotes.rawValue] = .string(dogNotes)
        return body
    }
}
