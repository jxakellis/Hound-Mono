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
        let copy = DogContact(
            dogContactId: dogContactId,
            dogContactUUID: dogContactUUID,
            contactTypeId: contactTypeId,
            name: name,
            policyNumber: policyNumber,
            address1: address1,
            address2: address2,
            city: city,
            state: state,
            zipCode: zipCode,
            phone: phone,
            email: email,
            website: website,
            notes: notes,
            contactCreated: contactCreated,
            contactCreatedBy: contactCreatedBy,
            contactLastModified: contactLastModified,
            contactLastModifiedBy: contactLastModifiedBy,
            offlineModeComponents: offlineModeComponents
        )
        return copy
    }

    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        let decodedDogContactId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.dogContactId.rawValue)
        let decodedDogContactUUID = UUID.fromString(UUIDString: aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactUUID.rawValue))
        let decodedContactTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.contactTypeId.rawValue)
        let decodedContactName = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactName.rawValue)
        let decodedPolicyNumber = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactPolicyNumber.rawValue)
        let decodedAddress1 = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactAddress1.rawValue)
        let decodedAddress2 = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactAddress2.rawValue)
        let decodedContactCity = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactCity.rawValue)
        let decodedContactState = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactState.rawValue)
        let decodedContactZipCode = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactZipCode.rawValue)
        let decodedContactPhone = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactPhone.rawValue)
        let decodedContactEmail = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactEmail.rawValue)
        let decodedContactWebsite = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactWebsite.rawValue)
        let decodedContactNotes = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactNotes.rawValue)
        let decodedContactCreated = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactCreated.rawValue)?.formatISO8601IntoDate()
        let decodedContactCreatedBy = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactCreatedBy.rawValue)
        let decodedContactLastModified = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactLastModified.rawValue)?.formatISO8601IntoDate()
        let decodedContactLastModifiedBy = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactLastModifiedBy.rawValue)
        let decodedOfflineModeComponents = aDecoder.decodeOptionalObject(of: OfflineModeComponents.self, forKey: Constant.Key.offlineModeComponents.rawValue)

        self.init(
            dogContactId: decodedDogContactId,
            dogContactUUID: decodedDogContactUUID,
            contactTypeId: decodedContactTypeId ?? Constant.Class.DogContact.defaultContactTypeId,
            name: decodedContactName ?? Constant.Class.DogContact.defaultDogContactName,
            policyNumber: decodedPolicyNumber,
            address1: decodedAddress1,
            address2: decodedAddress2,
            city: decodedContactCity,
            state: decodedContactState,
            zipCode: decodedContactZipCode,
            phone: decodedContactPhone,
            email: decodedContactEmail,
            website: decodedContactWebsite,
            notes: decodedContactNotes,
            contactCreated: decodedContactCreated,
            contactCreatedBy: decodedContactCreatedBy,
            contactLastModified: decodedContactLastModified,
            contactLastModifiedBy: decodedContactLastModifiedBy,
            offlineModeComponents: decodedOfflineModeComponents
        )
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        if let dogContactId = dogContactId {
            aCoder.encodeRigid(dogContactId, forKey: Constant.Key.dogContactId.rawValue)
        }
        aCoder.encodeRigid(dogContactUUID.uuidString, forKey: Constant.Key.dogContactUUID.rawValue)
        aCoder.encodeRigid(contactTypeId, forKey: Constant.Key.contactTypeId.rawValue)
        aCoder.encodeRigid(name, forKey: Constant.Key.dogContactName.rawValue)
        aCoder.encodeRigid(policyNumber, forKey: Constant.Key.dogContactPolicyNumber.rawValue)
        aCoder.encodeRigid(address1, forKey: Constant.Key.dogContactAddress1.rawValue)
        aCoder.encodeRigid(address2, forKey: Constant.Key.dogContactAddress2.rawValue)
        aCoder.encodeRigid(city, forKey: Constant.Key.dogContactCity.rawValue)
        aCoder.encodeRigid(state, forKey: Constant.Key.dogContactState.rawValue)
        aCoder.encodeRigid(zipCode, forKey: Constant.Key.dogContactZipCode.rawValue)
        aCoder.encodeRigid(phone, forKey: Constant.Key.dogContactPhone.rawValue)
        aCoder.encodeRigid(email, forKey: Constant.Key.dogContactEmail.rawValue)
        aCoder.encodeRigid(website, forKey: Constant.Key.dogContactWebsite.rawValue)
        aCoder.encodeRigid(notes, forKey: Constant.Key.dogContactNotes.rawValue)
        aCoder.encodeRigid(contactCreated.ISO8601FormatWithFractionalSeconds(), forKey: Constant.Key.dogContactCreated.rawValue)
        aCoder.encodeRigid(contactCreatedBy, forKey: Constant.Key.dogContactCreatedBy.rawValue)
        if let contactLastModified = contactLastModified {
            aCoder.encodeRigid(contactLastModified.ISO8601FormatWithFractionalSeconds(), forKey: Constant.Key.dogContactLastModified.rawValue)
        }
        if let contactLastModifiedBy = contactLastModifiedBy {
            aCoder.encodeRigid(contactLastModifiedBy, forKey: Constant.Key.dogContactLastModifiedBy.rawValue)
        }
        aCoder.encodeRigid(offlineModeComponents, forKey: Constant.Key.offlineModeComponents.rawValue)
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? DogContact else {
            return false
        }
        if dogContactId != other.dogContactId { return false }
        if dogContactUUID != other.dogContactUUID { return false }
        if contactTypeId != other.contactTypeId { return false }
        if name != other.name { return false }
        if policyNumber != other.policyNumber { return false }
        if address1 != other.address1 { return false }
        if address2 != other.address2 { return false }
        if city != other.city { return false }
        if state != other.state { return false }
        if zipCode != other.zipCode { return false }
        if phone != other.phone { return false }
        if email != other.email { return false }
        if website != other.website { return false }
        if notes != other.notes { return false }
        if !Date.areTolerantlyEqual(contactCreated, other.contactCreated) { return false }
        if contactCreatedBy != other.contactCreatedBy { return false }
        if !Date.areTolerantlyEqual(contactLastModified, other.contactLastModified) { return false }
        if contactLastModifiedBy != other.contactLastModifiedBy { return false }
        if offlineModeComponents != other.offlineModeComponents { return false }
        return true
    }

    // MARK: - Comparable

    static func < (lhs: DogContact, rhs: DogContact) -> Bool {
        if let lhsContactId = lhs.dogContactId, let rhsContactId = rhs.dogContactId, lhsContactId != rhsContactId {
            return lhsContactId < rhsContactId
        }
        return lhs.dogContactUUID.uuidString < rhs.dogContactUUID.uuidString
    }

    // MARK: - Properties

    var dogContactId: Int?

    private(set) var dogContactUUID: UUID = .init()

    private(set) var contactCreated: Date = .init()
    private(set) var contactCreatedBy: String = Constant.Class.Log.defaultUserId
    private(set) var contactLastModified: Date?
    private(set) var contactLastModifiedBy: String?

    var contactTypeId: Int = Constant.Class.DogContact.defaultContactTypeId
    var name: String = Constant.Class.DogContact.defaultDogContactName
    var policyNumber: String?
    var address1: String?
    var address2: String?
    var city: String?
    var state: String?
    var zipCode: String?
    var phone: String?
    var email: String?
    var website: String?
    var notes: String?

    /// Components that are used to track an object to determine whether it was synced with the Hound server and whether it needs to be when the device comes back online
    private(set) var offlineModeComponents: OfflineModeComponents = .init()

    // MARK: - Init

    override init() {
        super.init()
    }

    init(
        dogContactId: Int?,
        dogContactUUID: UUID?,
        contactTypeId: Int,
        name: String,
        policyNumber: String?,
        address1: String?,
        address2: String?,
        city: String?,
        state: String?,
        zipCode: String?,
        phone: String?,
        email: String?,
        website: String?,
        notes: String?,
        contactCreated: Date?,
        contactCreatedBy: String?,
        contactLastModified: Date?,
        contactLastModifiedBy: String?,
        offlineModeComponents: OfflineModeComponents?
    ) {
        self.dogContactId = dogContactId
        self.dogContactUUID = dogContactUUID ?? self.dogContactUUID
        self.contactTypeId = contactTypeId
        self.name = name
        self.policyNumber = policyNumber
        self.address1 = address1
        self.address2 = address2
        self.city = city
        self.state = state
        self.zipCode = zipCode
        self.phone = phone
        self.email = email
        self.website = website
        self.notes = notes
        self.contactCreated = contactCreated ?? self.contactCreated
        self.contactCreatedBy = contactCreatedBy ?? self.contactCreatedBy
        self.contactLastModified = contactLastModified
        self.contactLastModifiedBy = contactLastModifiedBy
        self.offlineModeComponents = offlineModeComponents ?? self.offlineModeComponents
        super.init()
    }

    /// Provide a dictionary literal of contact properties to instantiate DogContact. Optionally, provide a contact to override with new properties from fromBody.
    convenience init?(fromBody: JSONResponseBody, toOverride: DogContact?) {
        // Don't pull dogContactId, dogContactIsDeleted, or dogContactCreated from toOverride. A valid fromBody needs to provide this itself
        let contactId = fromBody[Constant.Key.dogContactId.rawValue].decodeAsInt()
        let contactUUID = UUID.fromString(UUIDString: fromBody[Constant.Key.dogContactUUID.rawValue].decodeAsString())
        let contactCreated = fromBody[Constant.Key.dogContactCreated.rawValue].decodeAsString()?.formatISO8601IntoDate()
        let contactIsDeleted = fromBody[Constant.Key.dogContactIsDeleted.rawValue]?.decodeAsBool()

        guard let contactId = contactId, let contactUUID = contactUUID, let contactCreated = contactCreated, let contactIsDeleted = contactIsDeleted else {
            return nil
        }

        guard contactIsDeleted == false else {
            return nil
        }

        let contactLastModified = fromBody[Constant.Key.dogContactLastModified.rawValue].decodeAsString()?.formatISO8601IntoDate()

        // If we have pulled an update from the server which is more outdated than our local change, then ignore the data from the server. Otherwise, the newer update takes precedence over our update
        if let toOverride = toOverride, let initialAttemptedSyncDate = toOverride.offlineModeComponents.initialAttemptedSyncDate, initialAttemptedSyncDate >= contactLastModified ?? contactCreated {
            self.init(
                dogContactId: toOverride.dogContactId,
                dogContactUUID: toOverride.dogContactUUID,
                contactTypeId: toOverride.contactTypeId,
                name: toOverride.name,
                policyNumber: toOverride.policyNumber,
                address1: toOverride.address1,
                address2: toOverride.address2,
                city: toOverride.city,
                state: toOverride.state,
                zipCode: toOverride.zipCode,
                phone: toOverride.phone,
                email: toOverride.email,
                website: toOverride.website,
                notes: toOverride.notes,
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
        let contactCreatedBy = fromBody[Constant.Key.dogContactCreatedBy.rawValue].decodeAsString() ?? toOverride?.contactCreatedBy
        let contactLastModifiedBy = fromBody[Constant.Key.dogContactLastModifiedBy.rawValue].decodeAsString() ?? toOverride?.contactLastModifiedBy
        let contactTypeId = fromBody[Constant.Key.contactTypeId.rawValue].decodeAsInt() ?? toOverride?.contactTypeId
        let contactName = fromBody[Constant.Key.dogContactName.rawValue].decodeAsString() ?? toOverride?.name
        let policyNumber = fromBody[Constant.Key.dogContactPolicyNumber.rawValue].decodeAsString() ?? toOverride?.policyNumber
        let address1 = fromBody[Constant.Key.dogContactAddress1.rawValue].decodeAsString() ?? toOverride?.address1
        let address2 = fromBody[Constant.Key.dogContactAddress2.rawValue].decodeAsString() ?? toOverride?.address2
        let city = fromBody[Constant.Key.dogContactCity.rawValue].decodeAsString() ?? toOverride?.city
        let state = fromBody[Constant.Key.dogContactState.rawValue].decodeAsString() ?? toOverride?.state
        let zipCode = fromBody[Constant.Key.dogContactZipCode.rawValue].decodeAsString() ?? toOverride?.zipCode
        let phone = fromBody[Constant.Key.dogContactPhone.rawValue].decodeAsString() ?? toOverride?.phone
        let email = fromBody[Constant.Key.dogContactEmail.rawValue].decodeAsString() ?? toOverride?.email
        let website = fromBody[Constant.Key.dogContactWebsite.rawValue].decodeAsString() ?? toOverride?.website
        let notes = fromBody[Constant.Key.dogContactNotes.rawValue].decodeAsString() ?? toOverride?.notes
        let offlineModeComponents = OfflineModeComponents(fromBody: fromBody[Constant.Key.offlineModeComponents.rawValue] as? JSONResponseBody) ?? toOverride?.offlineModeComponents

        guard let contactTypeId = contactTypeId, let contactName = contactName else {
            return nil
        }

        self.init(
            dogContactId: contactId,
            dogContactUUID: contactUUID,
            contactTypeId: contactTypeId,
            name: contactName,
            policyNumber: policyNumber,
            address1: address1,
            address2: address2,
            city: city,
            state: state,
            zipCode: zipCode,
            phone: phone,
            email: email,
            website: website,
            notes: notes,
            contactCreated: contactCreated,
            contactCreatedBy: contactCreatedBy,
            contactLastModified: contactLastModified,
            contactLastModifiedBy: contactLastModifiedBy,
            offlineModeComponents: offlineModeComponents
        )
    }

    // MARK: - Request

    /// Returns an array literal of the contact's properties. This is suitable to be used as the JSON body for a HTTP request
    func createBody() -> JSONRequestBody {
        var body: JSONRequestBody = [:]
        body[Constant.Key.dogContactUUID.rawValue] = .string(dogContactUUID.uuidString)
        body[Constant.Key.contactTypeId.rawValue] = .int(contactTypeId)
        body[Constant.Key.dogContactName.rawValue] = .string(name)
        body[Constant.Key.dogContactPolicyNumber.rawValue] = .string(policyNumber)
        body[Constant.Key.dogContactAddress1.rawValue] = .string(address1)
        body[Constant.Key.dogContactAddress2.rawValue] = .string(address2)
        body[Constant.Key.dogContactCity.rawValue] = .string(city)
        body[Constant.Key.dogContactState.rawValue] = .string(state)
        body[Constant.Key.dogContactZipCode.rawValue] = .string(zipCode)
        body[Constant.Key.dogContactPhone.rawValue] = .string(phone)
        body[Constant.Key.dogContactEmail.rawValue] = .string(email)
        body[Constant.Key.dogContactWebsite.rawValue] = .string(website)
        body[Constant.Key.dogContactNotes.rawValue] = .string(notes)
        return body
    }
}
