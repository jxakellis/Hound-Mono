//
//  Log.swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/25/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class Log: NSObject, NSCoding, NSCopying, Comparable {
    enum Default {
        static var userId: String {
            UserInformation.userId ?? Constant.Visual.Text.unknownHash
        }
        static let logActionTypeId = 1
        static var logStartDate: Date { Date() }
    }

    // MARK: - NSCopying
    
    func copy(with _: NSZone? = nil) -> Any {
        let copy = Log()
        // IMPORTANT: The setter method for properties may modify values. We want to clone exactly what is stored, so access stored properties directly.
        copy.logId = logId
        copy.logUUID = logUUID
        copy.logCreated = logCreated
        copy.logCreatedBy = logCreatedBy
        copy.logLastModified = logLastModified
        copy.logLastModifiedBy = logLastModifiedBy
        copy.logActionTypeId = logActionTypeId
        copy.logCustomActionName = logCustomActionName
        copy.logStartDate = logStartDate
        copy.logEndDate = logEndDate
        copy.logNote = logNote
        copy.logUnitTypeId = logUnitTypeId
        copy.logNumberOfLogUnits = logNumberOfLogUnits
        copy.logCreatedByReminderUUID = logCreatedByReminderUUID
        copy.offlineModeComponents = offlineModeComponents.copy() as? OfflineModeComponents ?? OfflineModeComponents()
        copy.likedByUserIds = likedByUserIds
        copy.attributeValues = attributeValues.compactMap { $0.copy() as? LogAttributeValue }
        
        return copy
    }
    
    // MARK: - NSCoding
    
    required convenience init?(coder aDecoder: NSCoder) {
        let decodedLogId: Int? = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logId.rawValue)
        let decodedLogUUID: UUID? = UUID.fromString(UUIDString: aDecoder.decodeOptionalString(forKey: Constant.Key.logUUID.rawValue))
        let decodedLogCreated: Date? = (aDecoder.decodeOptionalString(forKey: Constant.Key.logCreated.rawValue)?.formatISO8601IntoDate())
        let decodedLogCreatedBy: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.logCreatedBy.rawValue)
        let decodedLogLastModified: Date? = (aDecoder.decodeOptionalString(forKey: Constant.Key.logLastModified.rawValue)?.formatISO8601IntoDate())
        let decodedLogLastModifiedBy: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.logLastModifiedBy.rawValue)
        let decodedLogActionTypeId: Int? = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logActionTypeId.rawValue)
        let decodedLogCustomActionName: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.logCustomActionName.rawValue)
        let decodedLogStartDate = aDecoder.decodeOptionalObject(of: Date.self, forKey: Constant.Key.logStartDate.rawValue)
        let decodedLogEndDate = aDecoder.decodeOptionalObject(of: Date.self, forKey: Constant.Key.logEndDate.rawValue)
        let decodedLogNote: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.logNote.rawValue)
        let decodedLogUnitTypeId: Int? = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logUnitTypeId.rawValue)
        let decodedLogNumberOfLogUnits: Double? = aDecoder.decodeOptionalDouble(forKey: Constant.Key.logNumberOfLogUnits.rawValue)
        let decodedLogCreatedByReminderUUID: UUID? = UUID.fromString(UUIDString: aDecoder.decodeOptionalString(forKey: Constant.Key.logCreatedByReminderUUID.rawValue))
        let decodedLikedByUserIds = aDecoder.decodeOptionalArray(of: NSString.self, forKey: Constant.Key.logLikedByUserIds.rawValue) as? [String]
        let decodedAttributeValues = aDecoder.decodeOptionalArray(of: LogAttributeValue.self, forKey: Constant.Key.logAttributeValues.rawValue)
        let decodedOfflineModeComponents = aDecoder.decodeOptionalObject(of: OfflineModeComponents.self, forKey: Constant.Key.offlineModeComponents.rawValue)
        
        self.init(
            logId: decodedLogId,
            logUUID: decodedLogUUID,
            logCreated: decodedLogCreated,
            logCreatedBy: decodedLogCreatedBy,
            logLastModified: decodedLogLastModified,
            logLastModifiedBy: decodedLogLastModifiedBy,
            logActionTypeId: decodedLogActionTypeId,
            logCustomActionName: decodedLogCustomActionName,
            logStartDate: decodedLogStartDate,
            logEndDate: decodedLogEndDate,
            logNote: decodedLogNote,
            logUnitTypeId: decodedLogUnitTypeId,
            logNumberOfUnits: decodedLogNumberOfLogUnits,
            logCreatedByReminderUUID: decodedLogCreatedByReminderUUID,
            likedByUserIds: Set(decodedLikedByUserIds ?? []),
            attributeValues: decodedAttributeValues,
            offlineModeComponents: decodedOfflineModeComponents
        )
    }
    
    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.
        
        if let logId = logId {
            aCoder.encodeRigid(logId, forKey: Constant.Key.logId.rawValue)
        }
        aCoder.encodeRigid(logUUID.uuidString, forKey: Constant.Key.logUUID.rawValue)
        aCoder.encodeRigid(logCreated.ISO8601FormatWithFractionalSeconds(), forKey: Constant.Key.logCreated.rawValue)
        aCoder.encodeRigid(logCreatedBy, forKey: Constant.Key.logCreatedBy.rawValue)
        if let logLastModified = logLastModified {
            aCoder.encodeRigid(logLastModified.ISO8601FormatWithFractionalSeconds(), forKey: Constant.Key.logLastModified.rawValue)
        }
        if let logLastModifiedBy = logLastModifiedBy {
            aCoder.encodeRigid(logLastModifiedBy, forKey: Constant.Key.logLastModifiedBy.rawValue)
        }
        aCoder.encodeRigid(logActionTypeId, forKey: Constant.Key.logActionTypeId.rawValue)
        aCoder.encodeRigid(logCustomActionName, forKey: Constant.Key.logCustomActionName.rawValue)
        aCoder.encodeRigid(logStartDate, forKey: Constant.Key.logStartDate.rawValue)
        if let logEndDate = logEndDate {
            aCoder.encodeRigid(logEndDate, forKey: Constant.Key.logEndDate.rawValue)
        }
        aCoder.encodeRigid(logNote, forKey: Constant.Key.logNote.rawValue)
        if let logUnitTypeId = logUnitTypeId {
            aCoder.encodeRigid(logUnitTypeId, forKey: Constant.Key.logUnitTypeId.rawValue)
        }
        if let logNumberOfLogUnits = logNumberOfLogUnits {
            aCoder.encodeRigid(logNumberOfLogUnits, forKey: Constant.Key.logNumberOfLogUnits.rawValue)
        }
        if let logCreatedByReminderUUID = logCreatedByReminderUUID {
            aCoder.encodeRigid(logCreatedByReminderUUID.uuidString, forKey: Constant.Key.logCreatedByReminderUUID.rawValue)
        }
        aCoder.encodeRigid(Array(likedByUserIds), forKey: Constant.Key.logLikedByUserIds.rawValue)
        aCoder.encodeRigid(attributeValues, forKey: Constant.Key.logAttributeValues.rawValue)
        aCoder.encodeRigid(offlineModeComponents, forKey: Constant.Key.offlineModeComponents.rawValue)
    }
    
    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? Log else {
            return false
        }
        if logId != other.logId { return false }
        if logUUID != other.logUUID { return false }
        if !Date.areTolerantlyEqual(logCreated, other.logCreated) { return false }
        if logCreatedBy != other.logCreatedBy { return false }
        if !Date.areTolerantlyEqual(logLastModified, other.logLastModified) { return false }
        if logLastModifiedBy != other.logLastModifiedBy { return false }
        if logActionTypeId != other.logActionTypeId { return false }
        if logCustomActionName != other.logCustomActionName { return false }
        if !Date.areTolerantlyEqual(logStartDate, other.logStartDate) { return false }
        if !Date.areTolerantlyEqual(logEndDate, other.logEndDate) { return false }
        if logNote != other.logNote { return false }
        if logUnitTypeId != other.logUnitTypeId { return false }
        if logNumberOfLogUnits != other.logNumberOfLogUnits { return false }
        if logCreatedByReminderUUID != other.logCreatedByReminderUUID { return false }
        if likedByUserIds != other.likedByUserIds { return false }
        if !attributeValues.isEqualIgnoringOrder(to: other.attributeValues) { return false }
        if offlineModeComponents != other.offlineModeComponents { return false }
        return true
    }
    
    // MARK: - Comparable
    
    static func < (lhs: Log, rhs: Log) -> Bool {
        // this sort is purposefully "wrong"
        // there are many ways logs can be sorted, so we do a simple sort that is consistent here
        if let lhsId = lhs.logId, let rhsId = rhs.logId, lhsId != rhsId {
            return lhsId < rhsId
        }
        return lhs.logUUID.uuidString < rhs.logUUID.uuidString
    }
    
    // MARK: - Properties
    
    /// The logId given to this log from the Hound database
    var logId: Int?
    
    /// The UUID of this log that is generated locally upon creation. Useful in identifying the log before/in the process of creating it
    private(set) var logUUID: UUID = .init()
    func setUUID(_ logUUID: UUID) {
        self.logUUID = logUUID
    }
    
    private(set) var logCreated: Date = .init()
    private(set) var logCreatedBy: String = Default.userId
    private(set) var logLastModified: Date?
    private(set) var logLastModifiedBy: String?

    private(set) var logActionTypeId: Int = Default.logActionTypeId
    func setLogActionType(_ logActionTypeId: Int) {
        self.logActionTypeId = logActionTypeId
        // Check to see if logUnitTypeId are compatible with the new logActionTypeId
        let logUnitTypeIds = LogActionType.find(logActionTypeId: logActionTypeId).associatedLogUnitTypes.map { $0.logUnitTypeId }
        
        if let logUnitTypeId = logUnitTypeId {
            if !logUnitTypeIds.contains(logUnitTypeId) {
                logNumberOfLogUnits = nil
                self.logUnitTypeId = nil
            }
        }
        else {
            logNumberOfLogUnits = nil
            logUnitTypeId = nil
        }
        
        let validLogAttributeTypes = LogActionType.find(logActionTypeId: logActionTypeId).associatedLogAttributeTypes
        attributeValues = attributeValues.filter { attributeValue in validLogAttributeTypes.contains(where: { logAttributeType in
            attributeValue.logAttributeTypeId == logAttributeType.logAttributeTypeId
        })
        }
    }
    
    var logActionType: LogActionType {
        return LogActionType.find(logActionTypeId: logActionTypeId)
    }
    
    private(set) var logCustomActionName: String = ""
    func setLogCustomActionName(_ logCustomActionName: String?) {
        guard let logCustomActionName = logCustomActionName else {
            self.logCustomActionName = ""
            return
        }
        self.logCustomActionName = logCustomActionName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .clamped(toLength: Constant.Length.Log.customActionName)
    }
    
    private(set) var logStartDate: Date = Default.logStartDate
    private(set) var logEndDate: Date?
    var readableDuration: String? {
        guard let logEndDate = logEndDate, logActionType.supportsEndDate else {
            return nil
        }
        return logStartDate.distance(to: logEndDate).readable(capitalizeWords: false, abbreviationLevel: .short, maxComponents: 2, enforceSequentialComponents: true)
    }
    
    /// logStartDate takes precendence over logEndDate. Therefore, if the times overlap incorrectly, i.e. logStartDate is after logEndDate, then logStartDate is set its value, then logEndDate is adjusted so that it is later than logStartDate.
    func setLogDate(logStartDate: Date, logEndDate: Date?) {
        self.logStartDate = logStartDate
        
        if let logEndDate = logEndDate {
            // If logStartDate is after logEndDate, that is incorrect. Therefore, disregard it
            self.logEndDate = logStartDate >= logEndDate ? nil : logEndDate
        }
        else {
            self.logEndDate = nil
        }
    }
    
    private(set) var logNote: String = ""
    func setLogNote(_ logNote: String?) {
        guard let logNote = logNote else {
            self.logNote = ""
            return
        }
        self.logNote = logNote
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .clamped(toLength: Constant.Length.Log.note)
    }
    
    private(set) var logUnitTypeId: Int?
    
    var logUnitType: LogUnitType? {
        guard let logUnitTypeId = logUnitTypeId else {
            return nil
        }
        return LogUnitType.find(logUnitTypeId: logUnitTypeId)
    }
    
    private(set) var logNumberOfLogUnits: Double?
    /// If numberOfUnits or logUnitTypeId is nil, both are set to nil. The logUnitTypeId provided must be in the array of LogUnitTypes that are valid for this log's logActionTypeId.
    func setLogUnit(logUnitTypeId: Int?, logNumberOfLogUnits: Double?) {
        guard let logUnitTypeId = logUnitTypeId, let logNumberOfLogUnits = logNumberOfLogUnits else {
            self.logNumberOfLogUnits = nil
            self.logUnitTypeId = nil
            return
        }
        
        let logUnitTypeIds = logActionType
            .associatedLogUnitTypes
            .map { $0.logUnitTypeId }
        
        guard logUnitTypeIds.contains(logUnitTypeId) else {
            self.logNumberOfLogUnits = nil
            self.logUnitTypeId = nil
            return
        }
        
        self.logNumberOfLogUnits = round(logNumberOfLogUnits * 100.0) / 100.0
        self.logUnitTypeId = logUnitTypeId
    }
    
    var logCreatedByReminderUUID: UUID?
    
    private(set) var likedByUserIds: Set<String> = []
    func setLogLike(_ liked: Bool) {
        if liked {
            likedByUserIds.insert(Default.userId)
        }
        else {
            likedByUserIds.remove(Default.userId)
        }
    }
    
    func setLogLikes(_ userIds: Set<String>) {
        likedByUserIds = userIds
    }
    
    private(set) var attributeValues: [LogAttributeValue] = []
    var readableAttributeValues: [String] {
        var typesAndOptions: [(type: LogAttributeType, option: LogAttributeOption)] = attributeValues.compactMap { attributeValue in
            guard attributeValue.valueType == .option, let logAttributeOptionId = attributeValue.logAttributeOptionId else {
                return nil
            }
            let attributeType = LogAttributeType.find(logAttributeTypeId: attributeValue.logAttributeTypeId)
            let option = LogAttributeOption.find(logAttributeOptionId: logAttributeOptionId)
            return (attributeType, option)
        }
        typesAndOptions.sort { lhs, rhs in
            guard lhs.type != rhs.type else {
                return lhs.option < rhs.option
            }
            return lhs.type < rhs.type
        }
        return typesAndOptions.map { (type: LogAttributeType, option: LogAttributeOption) in
            "\(type.readableValue): \(option.readableValue)"
        }
    }
    
    func setAttributeValues(_ attributeValues: [LogAttributeValue]) {
        self.attributeValues = attributeValues.filter { attributeValue in
            self.logActionType.associatedLogAttributeTypes.contains(where: { $0.logAttributeTypeId == attributeValue.logAttributeTypeId })
        }
        self.attributeValues.sort(by: { $0 <= $1 })
    }
    
    /// Components that are used to track an object to determine whether it was synced with the Hound server and whether it needs to be when the device comes back online
    private(set) var offlineModeComponents: OfflineModeComponents = .init()
    
    // MARK: - Main
    
    init(
        logId: Int? = nil,
        logUUID: UUID? = nil,
        logCreated: Date? = nil,
        logCreatedBy: String? = nil,
        logLastModified: Date? = nil,
        logLastModifiedBy: String? = nil,
        logActionTypeId: Int? = nil,
        logCustomActionName: String? = nil,
        logStartDate: Date? = nil,
        logEndDate: Date? = nil,
        logNote: String? = nil,
        logUnitTypeId: Int? = nil,
        logNumberOfUnits: Double? = nil,
        logCreatedByReminderUUID: UUID? = nil,
        likedByUserIds: Set<String>? = nil,
        attributeValues: [LogAttributeValue]? = nil,
        offlineModeComponents: OfflineModeComponents? = nil
    ) {
        super.init()
        self.logId = logId ?? self.logId
        self.logUUID = logUUID ?? self.logUUID
        self.logCreated = logCreated ?? self.logCreated
        self.logCreatedBy = logCreatedBy ?? self.logCreatedBy
        self.logLastModified = logLastModified ?? self.logLastModified
        self.logLastModifiedBy = logLastModifiedBy ?? self.logLastModifiedBy
        self.logActionTypeId = logActionTypeId ?? self.logActionTypeId
        self.logCustomActionName = logCustomActionName ?? self.logCustomActionName
        self.logStartDate = logStartDate ?? self.logStartDate
        self.logEndDate = logEndDate ?? self.logEndDate
        self.logNote = logNote ?? self.logNote
        setLogUnit(logUnitTypeId: logUnitTypeId, logNumberOfLogUnits: logNumberOfUnits)
        self.logCreatedByReminderUUID = logCreatedByReminderUUID ?? logCreatedByReminderUUID
        self.likedByUserIds = likedByUserIds ?? self.likedByUserIds
        self.attributeValues = attributeValues ?? []
        self.attributeValues.sort(by: { $0 <= $1 })
        self.offlineModeComponents = offlineModeComponents ?? self.offlineModeComponents
    }
    
    /// Provide a dictionary literal of log properties to instantiate log. Optionally, provide a log to override with new properties from fromBody.
    convenience init?(fromBody: JSONResponseBody, toOverride: Log?) {
        // Don't pull logId or logIsDeleted from toOverride. A valid fromBody needs to provide this itself
        let logId: Int? = fromBody[Constant.Key.logId.rawValue].decodeAsInt()
        let logUUID: UUID? = UUID.fromString(UUIDString: fromBody[Constant.Key.logUUID.rawValue].decodeAsString())
        let logCreated: Date? = (fromBody[Constant.Key.logCreated.rawValue].decodeAsString())?.formatISO8601IntoDate()
        let logIsDeleted: Bool? = fromBody[Constant.Key.logIsDeleted.rawValue]?.decodeAsBool()
        
        guard let logId = logId, let logUUID = logUUID, let logCreated = logCreated, let logIsDeleted = logIsDeleted else {
            return nil
        }
        
        guard logIsDeleted == false else {
            return nil
        }
        
        let logLastModified: Date? = (fromBody[Constant.Key.logLastModified.rawValue].decodeAsString())?.formatISO8601IntoDate()
        
        // If we have pulled an update from the server which is more outdated than our local change, then ignore the data from the server. Otherwise, the newer server update takes precedence over our offline update
        if let toOverride = toOverride, let initialAttemptedSyncDate = toOverride.offlineModeComponents.initialAttemptedSyncDate, initialAttemptedSyncDate >= logLastModified ?? logCreated {
            self.init(
                logId: toOverride.logId,
                logUUID: toOverride.logUUID,
                logCreated: toOverride.logCreated,
                logCreatedBy: toOverride.logCreatedBy,
                logLastModified: toOverride.logLastModified,
                logLastModifiedBy: toOverride.logLastModifiedBy,
                logActionTypeId: toOverride.logActionTypeId,
                logCustomActionName: toOverride.logCustomActionName,
                logStartDate: toOverride.logStartDate,
                logEndDate: toOverride.logEndDate,
                logNote: toOverride.logNote,
                logUnitTypeId: toOverride.logUnitTypeId,
                logNumberOfUnits: toOverride.logNumberOfLogUnits,
                logCreatedByReminderUUID: toOverride.logCreatedByReminderUUID,
                likedByUserIds: toOverride.likedByUserIds,
                attributeValues: toOverride.attributeValues,
                offlineModeComponents: toOverride.offlineModeComponents
            )
            return
        }
        
        // if the log is the same, then we pull values from toOverride
        // if the log is updated, then we pull values from fromBody
        let logCreatedBy = fromBody[Constant.Key.logCreatedBy.rawValue].decodeAsString() ?? toOverride?.logCreatedBy
        let logLastModifiedBy: String? = fromBody[Constant.Key.logLastModifiedBy.rawValue].decodeAsString() ?? toOverride?.logLastModifiedBy
        
        let logActionTypeId: Int? = fromBody[Constant.Key.logActionTypeId.rawValue].decodeAsInt() ?? toOverride?.logActionTypeId
        
        let logCustomActionName: String? = fromBody[Constant.Key.logCustomActionName.rawValue].decodeAsString() ?? toOverride?.logCustomActionName
        
        let logStartDate: Date? = {
            if let logStartDateString = fromBody[Constant.Key.logStartDate.rawValue].decodeAsString() {
                return logStartDateString.formatISO8601IntoDate()
            }
            return nil
        }() ?? toOverride?.logStartDate
        
        let logEndDate: Date? = {
            if let logEndDateString = fromBody[Constant.Key.logEndDate.rawValue].decodeAsString() {
                return logEndDateString.formatISO8601IntoDate()
            }
            return nil
        }() ?? toOverride?.logEndDate
        
        let logNote: String? = fromBody[Constant.Key.logNote.rawValue].decodeAsString() ?? toOverride?.logNote
        
        let logUnitTypeId: Int? = fromBody[Constant.Key.logUnitTypeId.rawValue].decodeAsInt() ?? toOverride?.logUnitTypeId
        
        let logNumberOfLogUnits: Double? = fromBody[Constant.Key.logNumberOfLogUnits.rawValue]?.decodeAsDouble() ?? toOverride?.logNumberOfLogUnits
        let logCreatedByReminderUUID: UUID? = UUID.fromString(UUIDString: fromBody[Constant.Key.logCreatedByReminderUUID.rawValue].decodeAsString()) ?? toOverride?.logCreatedByReminderUUID
        
        let likedByUserIds: Set<String>? = {
            if let arr = fromBody[Constant.Key.logLikedByUserIds.rawValue] as? [String] {
                return Set(arr)
            }
            return nil
        }() ?? toOverride?.likedByUserIds
        
        let attributeValues: [LogAttributeValue]? = {
            if let arr = fromBody[Constant.Key.logAttributeValues.rawValue] as? [JSONResponseBody] {
                return arr.compactMap { LogAttributeValue(fromBody: $0) }
            }
            return nil
        }() ?? toOverride?.attributeValues
        
        self.init(
            logId: logId,
            logUUID: logUUID,
            logCreated: logCreated,
            logCreatedBy: logCreatedBy,
            logLastModified: logLastModified,
            logLastModifiedBy: logLastModifiedBy,
            logActionTypeId: logActionTypeId,
            logCustomActionName: logCustomActionName,
            logStartDate: logStartDate,
            logEndDate: logEndDate,
            logNote: logNote,
            logUnitTypeId: logUnitTypeId,
            logNumberOfUnits: logNumberOfLogUnits,
            logCreatedByReminderUUID: logCreatedByReminderUUID,
            likedByUserIds: likedByUserIds,
            attributeValues: attributeValues,
            // Verified that the update from the server happened more recently than our local changes, so no need to offline sync anymore
            offlineModeComponents: nil
        )
    }
    
    // MARK: - Functions
    
    func overrideWithServerMeta(
        logId: Int?,
        logCreated: Date,
        logCreatedBy: String,
        logLastModified: Date?,
        logLastModifiedBy: String?,
        attributeValues serverAttributeValues: [LogAttributeValue],
        offlineModeComponents: OfflineModeComponents
    ) {
        self.logId = logId
        self.logCreated = logCreated
        self.logCreatedBy = logCreatedBy
        self.logLastModified = logLastModified
        self.logLastModifiedBy = logLastModifiedBy
        self.offlineModeComponents = offlineModeComponents
        
        // Link server-assigned attributeValueIds to our local attributes by exact value match (ignoring id).
        // We do NOT replace our array; we only stamp the ids where we find a precise match.
        guard serverAttributeValues.isEmpty == false else { return }
        
        var unmatched: [LogAttributeValue] = []
        
        for serverAV in serverAttributeValues {
            // Only meaningful if the server provided an id.
            guard let newId = serverAV.attributeValueId else { continue }
            
            if let local = self.attributeValues.first(where: { $0.equalsIgnoringId(serverAV) }) {
                // Stamp the id onto the matching local value.
                local.overrideWithServerMeta(attributeValueId: newId)
            }
            else {
                unmatched.append(serverAV)
            }
        }
        
        if unmatched.isEmpty == false {
            HoundLogger.apiResponse.warning(
                "overrideWithServerMeta: \(unmatched.count) server attributeValues had no exact local match to stamp ids onto.\nServer-only (sample):\n\(HoundLogger.describe(Array(unmatched.prefix(3))))"
            )
        }
        
        // Keep local ordering rules intact after any id changes.
        self.attributeValues.sort(by: { $0 <= $1 })
    }
    
    /// Returns true if any major property of the log matches the provided search text
    func matchesSearchText(_ searchText: String) -> Bool {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard trimmed.isEmpty == false else { return true }
        
        if logActionType.readableValue.lowercased().contains(trimmed) { return true }
        if logCustomActionName.lowercased().contains(trimmed) { return true }
        if logActionType.convertToReadableName(customActionName: logCustomActionName, includeMatchingEmoji: true).lowercased().contains(trimmed) { return true }
        
        if readableAttributeValues.contains(where: { $0.lowercased().contains(trimmed) }) { return true }
        
        if logNote.lowercased().contains(trimmed) { return true }
        
        if let logUnitType = logUnitType, let num = logNumberOfLogUnits {
            if logUnitType.pluralReadableValueWithNumUnits(logNumberOfLogUnits: num)?.lowercased().contains(trimmed) ?? false { return true }
        }
        
        return false
    }
    
    /// Returns an array literal of the logs's properties. This is suitable to be used as the JSON body for a HTTP request
    func createBody(dogUUID: UUID) -> JSONRequestBody {
        var body: JSONRequestBody = [:]
        body[Constant.Key.dogUUID.rawValue] = .string(dogUUID.uuidString)
        body[Constant.Key.logId.rawValue] = .int(logId)
        body[Constant.Key.logUUID.rawValue] = .string(logUUID.uuidString)
        body[Constant.Key.logCreated.rawValue] = .string(logCreated.ISO8601FormatWithFractionalSeconds())
        body[Constant.Key.logCreatedBy.rawValue] = .string(logCreatedBy)
        body[Constant.Key.logLastModified.rawValue] = .string(logLastModified?.ISO8601FormatWithFractionalSeconds())
        body[Constant.Key.logLastModifiedBy.rawValue] = .string(logLastModifiedBy)
        body[Constant.Key.logActionTypeId.rawValue] = .int(logActionTypeId)
        body[Constant.Key.logCustomActionName.rawValue] = .string(logCustomActionName)
        body[Constant.Key.logStartDate.rawValue] = .string(logStartDate.ISO8601FormatWithFractionalSeconds())
        body[Constant.Key.logEndDate.rawValue] = .string(logEndDate?.ISO8601FormatWithFractionalSeconds())
        body[Constant.Key.logNote.rawValue] = .string(logNote)
        body[Constant.Key.logUnitTypeId.rawValue] = .int(logUnitTypeId)
        body[Constant.Key.logNumberOfLogUnits.rawValue] = .double(logNumberOfLogUnits)
        body[Constant.Key.logCreatedByReminderUUID.rawValue] = .string(logCreatedByReminderUUID?.uuidString)
        body[Constant.Key.logLikedByUserIds.rawValue] = .array(likedByUserIds.map { .string($0) })
        body[Constant.Key.logAttributeValues.rawValue] = .array(attributeValues.map { .object($0.createBody()) })
        return body
    }
}
