//
//  DogContact.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class DogContact: NSObject, NSCoding, NSCopying, Comparable {
    
    // MARK: - NSCopying
    
    func copy(with _: NSZone? = nil) -> Any {
        let copy = DogContact()
        // IMPORTANT: The setter method for properties may modify values. We want to clone exactly what is stored, so access stored properties directly.
        copy.contactId = contactId
        copy.contactUUID = contactUUID
        copy.contactTypeId = contactTypeId
        copy.contactName = contactName
        copy.contactPolicyNumber = contactPolicyNumber
        copy.contactAddress1 = contactAddress1
        copy.contactAddress2 = contactAddress2
        copy.contactCity = contactCity
        copy.contactState = contactState
        copy.contactZip = contactZip
        copy.contactPhone = contactPhone
        copy.contactEmail = contactEmail
        copy.contactWebsite = contactWebsite
        copy.contactNotes = contactNotes
        copy.contactCreated = contactCreated
        copy.contactCreatedBy = contactCreatedBy
        copy.contactLastModified = contactLastModified
        copy.contactLastModifiedBy = contactLastModifiedBy
        copy.offlineModeComponents = offlineModeComponents.copy() as? OfflineModeComponents ?? OfflineModeComponents()
        return copy
    }
    
    // MARK: - NSCoding
    
    required convenience init?(coder aDecoder: NSCoder) {
        let decodedContactId: Int? = aDecoder.decodeOptionalInteger(forKey: Constant.Key.contactId.rawValue)
        let decodedContactUUID: UUID? = UUID.fromString(UUIDString: aDecoder.decodeOptionalString(forKey: Constant.Key.contactUUID.rawValue))
        let decodedContactTypeId: Int? = aDecoder.decodeOptionalInteger(forKey: Constant.Key.contactTypeId.rawValue)
        let decodedContactName: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.contactName.rawValue)
        let decodedPolicyNumber: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.contactPolicyNumber.rawValue)
        let decodedAddress1: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.contactAddress1.rawValue)
        let decodedAddress2: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.contactAddress2.rawValue)
        let decodedCity: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.contactCity.rawValue)
        let decodedState: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.contactState.rawValue)
        let decodedZip: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.contactZip.rawValue)
        let decodedPhone: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.contactPhone.rawValue)
        let decodedEmail: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.contactEmail.rawValue)
        let decodedWebsite: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.contactWebsite.rawValue)
        let decodedNotes: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.contactNotes.rawValue)
        let decodedContactCreated: Date? = aDecoder.decodeOptionalString(forKey: Constant.Key.contactCreated.rawValue)?.formatISO8601IntoDate()
        let decodedContactCreatedBy: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.contactCreatedBy.rawValue)
        let decodedContactLastModified: Date? = aDecoder.decodeOptionalString(forKey: Constant.Key.contactLastModified.rawValue)?.formatISO8601IntoDate()
        let decodedContactLastModifiedBy: String? = aDecoder.decodeOptionalString(forKey: Constant.Key.contactLastModifiedBy.rawValue)
        let decodedOfflineModeComponents = aDecoder.decodeOptionalObject(of: OfflineModeComponents.self, forKey: Constant.Key.offlineModeComponents.rawValue)
        
        self.init(
            contactId: decodedContactId,
            contactUUID: decodedContactUUID,
            contactTypeId: decodedContactTypeId ?? Constant.Class.DogContact.defaultContactTypeId,
            contactName: decodedContactName ?? Constant.Class.DogContact.defaultContactName,
            contactPolicyNumber: decodedPolicyNumber,
            contactAddress1: decodedAddress1,
            contactAddress2: decodedAddress2,
            contactCity: decodedCity,
            contactState: decodedState,
            contactZip: decodedZip,
            contactPhone: decodedPhone,
            contactEmail: decodedEmail,
            contactWebsite: decodedWebsite,
            contactNotes: decodedNotes,
            contactCreated: decodedContactCreated,
            contactCreatedBy: decodedContactCreatedBy,
            contactLastModified: decodedContactLastModified,
            contactLastModifiedBy: decodedContactLastModifiedBy,
            offlineModeComponents: decodedOfflineModeComponents
        )
    }
    
    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.
        
        if let contactId = contactId {
            aCoder.encodeRigid(contactId, forKey: Constant.Key.contactId.rawValue)
        }
        aCoder.encodeRigid(contactUUID.uuidString, forKey: Constant.Key.contactUUID.rawValue)
        aCoder.encodeRigid(contactTypeId, forKey: Constant.Key.contactTypeId.rawValue)
        aCoder.encodeRigid(contactName, forKey: Constant.Key.contactName.rawValue)
        if let contactPolicyNumber = contactPolicyNumber {
            aCoder.encodeRigid(contactPolicyNumber, forKey: Constant.Key.contactPolicyNumber.rawValue)
        }
        if let contactAddress1 = contactAddress1 {
            aCoder.encodeRigid(contactAddress1, forKey: Constant.Key.contactAddress1.rawValue)
        }
        if let contactAddress2 = contactAddress2 {
            aCoder.encodeRigid(contactAddress2, forKey: Constant.Key.contactAddress2.rawValue)
        }
        if let contactCity = contactCity {
            aCoder.encodeRigid(contactCity, forKey: Constant.Key.contactCity.rawValue)
        }
        if let contactState = contactState {
            aCoder.encodeRigid(contactState, forKey: Constant.Key.contactState.rawValue)
        }
        if let contactZip = contactZip {
            aCoder.encodeRigid(contactZip, forKey: Constant.Key.contactZip.rawValue)
        }
        if let contactPhone = contactPhone {
            aCoder.encodeRigid(contactPhone, forKey: Constant.Key.contactPhone.rawValue)
        }
        if let contactEmail = contactEmail {
            aCoder.encodeRigid(contactEmail, forKey: Constant.Key.contactEmail.rawValue)
        }
        if let contactWebsite = contactWebsite {
            aCoder.encodeRigid(contactWebsite, forKey: Constant.Key.contactWebsite.rawValue)
        }
        if let contactNotes = contactNotes {
            aCoder.encodeRigid(contactNotes, forKey: Constant.Key.contactNotes.rawValue)
        }
        aCoder.encodeRigid(contactCreated.ISO8601FormatWithFractionalSeconds(), forKey: Constant.Key.contactCreated.rawValue)
        aCoder.encodeRigid(contactCreatedBy, forKey: Constant.Key.contactCreatedBy.rawValue)
        if let contactLastModified = contactLastModified {
            aCoder.encodeRigid(contactLastModified.ISO8601FormatWithFractionalSeconds(), forKey: Constant.Key.contactLastModified.rawValue)
        }
        if let contactLastModifiedBy = contactLastModifiedBy {
            aCoder.encodeRigid(contactLastModifiedBy, forKey: Constant.Key.contactLastModifiedBy.rawValue)
        }
        aCoder.encodeRigid(offlineModeComponents, forKey: Constant.Key.offlineModeComponents.rawValue)
    }
    
    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? DogContact else {
            return false
        }
        if contactId != other.contactId { return false }
        if contactUUID != other.contactUUID { return false }
        if contactTypeId != other.contactTypeId { return false }
        if contactName != other.contactName { return false }
        if contactPolicyNumber != other.contactPolicyNumber { return false }
        if contactAddress1 != other.contactAddress1 { return false }
        if contactAddress2 != other.contactAddress2 { return false }
        if contactCity != other.contactCity { return false }
        if contactState != other.contactState { return false }
        if contactZip != other.contactZip { return false }
        if contactPhone != other.contactPhone { return false }
        if contactEmail != other.contactEmail { return false }
        if contactWebsite != other.contactWebsite { return false }
        if contactNotes != other.contactNotes { return false }
        if !Date.areTolerantlyEqual(contactCreated, other.contactCreated) { return false }
        if contactCreatedBy != other.contactCreatedBy { return false }
        if !Date.areTolerantlyEqual(contactLastModified, other.contactLastModified) { return false }
        if contactLastModifiedBy != other.contactLastModifiedBy { return false }
        if offlineModeComponents != other.offlineModeComponents { return false }
        return true
    }
    
    // MARK: - Comparable
    
    static func < (lhs: DogContact, rhs: DogContact) -> Bool {
        if let lhsId = lhs.contactId, let rhsId = rhs.contactId, lhsId != rhsId {
            return lhsId < rhsId
        }
        return lhs.contactUUID.uuidString < rhs.contactUUID.uuidString
    }
    
    // MARK: - Properties
    
    var contactId: Int?
    
    private(set) var contactUUID: UUID = .init()
    
    private(set) var contactCreated: Date = .init()
    private(set) var contactCreatedBy: String = Constant.Class.Log.defaultUserId
    private(set) var contactLastModified: Date?
    private(set) var contactLastModifiedBy: String?
    
    var contactTypeId: Int = Constant.Class.DogContact.defaultContactTypeId
    var contactName: String = Constant.Class.DogContact.defaultContactName {
        didSet {
            contactName = clamp(contactName, limit: Constant.Length.DogContact.name) ?? Constant.Class.DogContact.defaultContactName
        }
    }
    var contactPolicyNumber: String? {
        didSet { contactPolicyNumber = clamp(contactPolicyNumber, limit: Constant.Length.DogContact.policyNumber) }
    }
    var contactAddress1: String? {
        didSet { contactAddress1 = clamp(contactAddress1, limit: Constant.Length.DogContact.address) }
    }
    var contactAddress2: String? {
        didSet { contactAddress2 = clamp(contactAddress2, limit: Constant.Length.DogContact.address) }
    }
    var contactCity: String? {
        didSet { contactCity = clamp(contactCity, limit: Constant.Length.DogContact.city) }
    }
    var contactState: String? {
        didSet { contactState = clamp(contactState, limit: Constant.Length.DogContact.state) }
    }
    var contactZip: String? {
        didSet { contactZip = clamp(contactZip, limit: Constant.Length.DogContact.zip) }
    }
    var contactPhone: String? {
        didSet { contactPhone = clamp(contactPhone, limit: Constant.Length.DogContact.phone) }
    }
    var contactEmail: String? {
        didSet { contactEmail = clamp(contactEmail, limit: Constant.Length.DogContact.email) }
    }
    var contactWebsite: String? {
        didSet { contactWebsite = clamp(contactWebsite, limit: Constant.Length.DogContact.website) }
    }
    var contactNotes: String? {
        didSet { contactNotes = clamp(contactNotes, limit: Constant.Length.DogContact.notes) }
    }
    
    /// Components that are used to track an object to determine whether it was synced with the Hound server and whether it needs to be when the device comes back online
    private(set) var offlineModeComponents: OfflineModeComponents = .init()
    
    // MARK: - Init
    
    override init() {
        super.init()
    }
    
    init(
        contactId: Int?,
        contactUUID: UUID?,
        contactTypeId: Int,
        contactName: String,
        contactPolicyNumber: String?,
        contactAddress1: String?,
        contactAddress2: String?,
        contactCity: String?,
        contactState: String?,
        contactZip: String?,
        contactPhone: String?,
        contactEmail: String?,
        contactWebsite: String?,
        contactNotes: String?,
        contactCreated: Date?,
        contactCreatedBy: String?,
        contactLastModified: Date?,
        contactLastModifiedBy: String?,
        offlineModeComponents: OfflineModeComponents?
    ) {
        super.init()
        self.contactId = contactId
        self.contactUUID = contactUUID ?? self.contactUUID
        self.contactTypeId = contactTypeId
        self.contactName = contactName
        self.contactPolicyNumber = contactPolicyNumber
        self.contactAddress1 = contactAddress1
        self.contactAddress2 = contactAddress2
        self.contactCity = contactCity
        self.contactState = contactState
        self.contactZip = contactZip
        self.contactPhone = contactPhone
        self.contactEmail = contactEmail
        self.contactWebsite = contactWebsite
        self.contactNotes = contactNotes
        self.contactCreated = contactCreated ?? self.contactCreated
        self.contactCreatedBy = contactCreatedBy ?? self.contactCreatedBy
        self.contactLastModified = contactLastModified
        self.contactLastModifiedBy = contactLastModifiedBy
        self.offlineModeComponents = offlineModeComponents ?? self.offlineModeComponents
    }
    
    // MARK: - Helpers
    
    private func clamp(_ value: String?, limit: Int) -> String? {
        guard let value = value else { return nil }
        return String(value.prefix(limit))
    }
    
    /// Provide a dictionary literal of contact properties to instantiate DogContact. Optionally, provide a contact to override with new properties from fromBody.
    convenience init?(fromBody: JSONResponseBody, toOverride: DogContact?) {
        // Don't pull contactId, contactIsDeleted, or contactCreated from toOverride. A valid fromBody needs to provide this itself
        let contactId: Int? = fromBody[Constant.Key.contactId.rawValue].decodeAsInt()
        let contactUUID: UUID? = UUID.fromString(UUIDString: fromBody[Constant.Key.contactUUID.rawValue].decodeAsString())
        let contactCreated: Date? = fromBody[Constant.Key.contactCreated.rawValue].decodeAsString()?.formatISO8601IntoDate()
        let contactIsDeleted: Bool? = fromBody[Constant.Key.contactIsDeleted.rawValue]?.decodeAsBool()
        
        guard let contactId = contactId, let contactUUID = contactUUID, let contactCreated = contactCreated, let contactIsDeleted = contactIsDeleted else {
            return nil
        }
        
        guard contactIsDeleted == false else {
            return nil
        }
        
        let contactLastModified: Date? = fromBody[Constant.Key.contactLastModified.rawValue].decodeAsString()?.formatISO8601IntoDate()
        
        // If we have pulled an update from the server which is more outdated than our local change, then ignore the data from the server. Otherwise, the newer update takes precedence over our update
        if let toOverride = toOverride, let initialAttemptedSyncDate = toOverride.offlineModeComponents.initialAttemptedSyncDate, initialAttemptedSyncDate >= contactLastModified ?? contactCreated {
            self.init(
                contactId: toOverride.contactId,
                contactUUID: toOverride.contactUUID,
                contactTypeId: toOverride.contactTypeId,
                contactName: toOverride.contactName,
                contactPolicyNumber: toOverride.contactPolicyNumber,
                contactAddress1: toOverride.contactAddress1,
                contactAddress2: toOverride.contactAddress2,
                contactCity: toOverride.contactCity,
                contactState: toOverride.contactState,
                contactZip: toOverride.contactZip,
                contactPhone: toOverride.contactPhone,
                contactEmail: toOverride.contactEmail,
                contactWebsite: toOverride.contactWebsite,
                contactNotes: toOverride.contactNotes,
                contactCreated: toOverride.contactCreated,
                contactCreatedBy: toOverride.contactCreatedBy,
                contactLastModified: toOverride.contactLastModified,
                contactLastModifiedBy: toOverride.contactLastModifiedBy,
                offlineModeComponents: toOverride.offlineModeComponents
            )
            return
        }
        
        // if the contact is the same, then we pull values from toOverride
        // if the contact is updated, then we pull values from fromBody
        let contactCreatedBy: String? = fromBody[Constant.Key.contactCreatedBy.rawValue].decodeAsString() ?? toOverride?.contactCreatedBy
        let contactLastModifiedBy: String? = fromBody[Constant.Key.contactLastModifiedBy.rawValue].decodeAsString() ?? toOverride?.contactLastModifiedBy
        let contactTypeId: Int? = fromBody[Constant.Key.contactTypeId.rawValue].decodeAsInt() ?? toOverride?.contactTypeId
        let contactName: String? = fromBody[Constant.Key.contactName.rawValue].decodeAsString() ?? toOverride?.contactName
        let contactPolicyNumber: String? = fromBody[Constant.Key.contactPolicyNumber.rawValue].decodeAsString() ?? toOverride?.contactPolicyNumber
        let contactAddress1: String? = fromBody[Constant.Key.contactAddress1.rawValue].decodeAsString() ?? toOverride?.contactAddress1
        let contactAddress2: String? = fromBody[Constant.Key.contactAddress2.rawValue].decodeAsString() ?? toOverride?.contactAddress2
        let contactCity: String? = fromBody[Constant.Key.contactCity.rawValue].decodeAsString() ?? toOverride?.contactCity
        let contactState: String? = fromBody[Constant.Key.contactState.rawValue].decodeAsString() ?? toOverride?.contactState
        let contactZip: String? = fromBody[Constant.Key.contactZip.rawValue].decodeAsString() ?? toOverride?.contactZip
        let contactPhone: String? = fromBody[Constant.Key.contactPhone.rawValue].decodeAsString() ?? toOverride?.contactPhone
        let contactEmail: String? = fromBody[Constant.Key.contactEmail.rawValue].decodeAsString() ?? toOverride?.contactEmail
        let contactWebsite: String? = fromBody[Constant.Key.contactWebsite.rawValue].decodeAsString() ?? toOverride?.contactWebsite
        let contactNotes: String? = fromBody[Constant.Key.contactNotes.rawValue].decodeAsString() ?? toOverride?.contactNotes
        
        guard let contactTypeId = contactTypeId, let contactName = contactName else {
            return nil
        }
        
        self.init(
            contactId: contactId,
            contactUUID: contactUUID,
            contactTypeId: contactTypeId,
            contactName: contactName,
            contactPolicyNumber: contactPolicyNumber,
            contactAddress1: contactAddress1,
            contactAddress2: contactAddress2,
            contactCity: contactCity,
            contactState: contactState,
            contactZip: contactZip,
            contactPhone: contactPhone,
            contactEmail: contactEmail,
            contactWebsite: contactWebsite,
            contactNotes: contactNotes,
            contactCreated: contactCreated,
            contactCreatedBy: contactCreatedBy,
            contactLastModified: contactLastModified,
            contactLastModifiedBy: contactLastModifiedBy,
            // Verified that the update from the server happened more recently than our local changes, so no need to offline sync anymore
            offlineModeComponents: nil
        )
    }
    
    // MARK: - Functions
    
    /// Overrides server generated metadata on this contact.
    func overrideWithServerMeta(
        contactId: Int?,
        contactCreated: Date,
        contactCreatedBy: String,
        contactLastModified: Date?,
        contactLastModifiedBy: String?,
        offlineModeComponents: OfflineModeComponents
    ) {
        self.contactId = contactId
        self.contactCreated = contactCreated
        self.contactCreatedBy = contactCreatedBy
        self.contactLastModified = contactLastModified
        self.contactLastModifiedBy = contactLastModifiedBy
        self.offlineModeComponents = offlineModeComponents
    }
    
    // MARK: - Request
    
    /// Returns an array literal of the contact's properties. This is suitable to be used as the JSON body for a HTTP request
    func createBody(dogUUID: UUID) -> JSONRequestBody {
        var body: JSONRequestBody = [:]
        body[Constant.Key.dogUUID.rawValue] = .string(dogUUID.uuidString)
        body[Constant.Key.contactId.rawValue] = .int(contactId)
        body[Constant.Key.contactUUID.rawValue] = .string(contactUUID.uuidString)
        body[Constant.Key.contactCreated.rawValue] = .string(contactCreated.ISO8601FormatWithFractionalSeconds())
        body[Constant.Key.contactCreatedBy.rawValue] = .string(contactCreatedBy)
        body[Constant.Key.contactLastModified.rawValue] = .string(contactLastModified?.ISO8601FormatWithFractionalSeconds())
        body[Constant.Key.contactLastModifiedBy.rawValue] = .string(contactLastModifiedBy)
        body[Constant.Key.contactTypeId.rawValue] = .int(contactTypeId)
        body[Constant.Key.contactName.rawValue] = .string(contactName)
        body[Constant.Key.contactPolicyNumber.rawValue] = .string(contactPolicyNumber)
        body[Constant.Key.contactAddress1.rawValue] = .string(contactAddress1)
        body[Constant.Key.contactAddress2.rawValue] = .string(contactAddress2)
        body[Constant.Key.contactCity.rawValue] = .string(contactCity)
        body[Constant.Key.contactState.rawValue] = .string(contactState)
        body[Constant.Key.contactZip.rawValue] = .string(contactZip)
        body[Constant.Key.contactPhone.rawValue] = .string(contactPhone)
        body[Constant.Key.contactEmail.rawValue] = .string(contactEmail)
        body[Constant.Key.contactWebsite.rawValue] = .string(contactWebsite)
        body[Constant.Key.contactNotes.rawValue] = .string(contactNotes)
        return body
    }
}
