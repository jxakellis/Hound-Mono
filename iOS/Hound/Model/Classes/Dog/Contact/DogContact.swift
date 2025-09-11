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
            dogContactTypeId: dogContactTypeId,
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
        let decodedDogContactTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.dogContactTypeId.rawValue)
        let decodedName = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactName.rawValue)
        let decodedPolicyNumber = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactPolicyNumber.rawValue)
        let decodedAddress1 = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactAddress1.rawValue)
        let decodedAddress2 = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactAddress2.rawValue)
        let decodedCity = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactCity.rawValue)
        let decodedState = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactState.rawValue)
        let decodedZip = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactZipCode.rawValue)
        let decodedPhone = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactPhone.rawValue)
        let decodedEmail = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactEmail.rawValue)
        let decodedWebsite = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactWebsite.rawValue)
        let decodedNotes = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactNotes.rawValue)
        let decodedCreated = (aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactCreated.rawValue))?.formatISO8601IntoDate()
        let decodedCreatedBy = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactCreatedBy.rawValue)
        let decodedLastModified = (aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactLastModified.rawValue))?.formatISO8601IntoDate()
        let decodedLastModifiedBy = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactLastModifiedBy.rawValue)
        let decodedOffline = aDecoder.decodeOptionalObject(of: OfflineModeComponents.self, forKey: Constant.Key.offlineModeComponents.rawValue)

        self.init(
            dogContactId: decodedDogContactId,
            dogContactUUID: decodedDogContactUUID,
            dogContactTypeId: decodedDogContactTypeId ?? Constant.Class.DogContact.defaultDogContactTypeId,
            name: decodedName ?? Constant.Class.DogContact.defaultDogContactName,
            policyNumber: decodedPolicyNumber,
            address1: decodedAddress1,
            address2: decodedAddress2,
            city: decodedCity,
            state: decodedState,
            zipCode: decodedZip,
            phone: decodedPhone,
            email: decodedEmail,
            website: decodedWebsite,
            notes: decodedNotes,
            contactCreated: decodedCreated,
            contactCreatedBy: decodedCreatedBy,
            contactLastModified: decodedLastModified,
            contactLastModifiedBy: decodedLastModifiedBy,
            offlineModeComponents: decodedOffline
        )
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        if let dogContactId = dogContactId {
            aCoder.encodeRigid(dogContactId, forKey: Constant.Key.dogContactId.rawValue)
        }
        aCoder.encodeRigid(dogContactUUID.uuidString, forKey: Constant.Key.dogContactUUID.rawValue)
        aCoder.encodeRigid(dogContactTypeId, forKey: Constant.Key.dogContactTypeId.rawValue)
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
        if dogContactTypeId != other.dogContactTypeId { return false }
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
        if let lId = lhs.dogContactId, let rId = rhs.dogContactId, lId != rId {
            return lId < rId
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

    var dogContactTypeId: Int = Constant.Class.DogContact.defaultDogContactTypeId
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

    private(set) var offlineModeComponents: OfflineModeComponents = .init()

    // MARK: - Init

    override init() {
        super.init()
    }

    init(
        dogContactId: Int?,
        dogContactUUID: UUID?,
        dogContactTypeId: Int,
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
        self.dogContactTypeId = dogContactTypeId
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

    convenience init?(fromBody: JSONResponseBody) {
        let dogContactId = fromBody[Constant.Key.dogContactId.rawValue].decodeAsInt()
        let dogContactUUID = UUID.fromString(UUIDString: fromBody[Constant.Key.dogContactUUID.rawValue].decodeAsString())
        let dogContactIsDeleted = fromBody[Constant.Key.dogContactIsDeleted.rawValue]?.decodeAsBool()

        guard let contactUUID = dogContactUUID, let isDeleted = dogContactIsDeleted, isDeleted == false else {
            return nil
        }

        guard let contactTypeId = fromBody[Constant.Key.dogContactTypeId.rawValue].decodeAsInt(),
              let contactName = fromBody[Constant.Key.dogContactName.rawValue].decodeAsString() else {
            return nil
        }

        let policyNumber = fromBody[Constant.Key.dogContactPolicyNumber.rawValue].decodeAsString()
        let address1 = fromBody[Constant.Key.dogContactAddress1.rawValue].decodeAsString()
        let address2 = fromBody[Constant.Key.dogContactAddress2.rawValue].decodeAsString()
        let city = fromBody[Constant.Key.dogContactCity.rawValue].decodeAsString()
        let state = fromBody[Constant.Key.dogContactState.rawValue].decodeAsString()
        let zip = fromBody[Constant.Key.dogContactZipCode.rawValue].decodeAsString()
        let phone = fromBody[Constant.Key.dogContactPhone.rawValue].decodeAsString()
        let email = fromBody[Constant.Key.dogContactEmail.rawValue].decodeAsString()
        let website = fromBody[Constant.Key.dogContactWebsite.rawValue].decodeAsString()
        let notes = fromBody[Constant.Key.dogContactNotes.rawValue].decodeAsString()
        let created = fromBody[Constant.Key.dogContactCreated.rawValue].decodeAsString()?.formatISO8601IntoDate()
        let createdBy = fromBody[Constant.Key.dogContactCreatedBy.rawValue].decodeAsString()
        let lastModified = fromBody[Constant.Key.dogContactLastModified.rawValue].decodeAsString()?.formatISO8601IntoDate()
        let lastModifiedBy = fromBody[Constant.Key.dogContactLastModifiedBy.rawValue].decodeAsString()
        let offline = OfflineModeComponents(fromBody: fromBody[Constant.Key.offlineModeComponents.rawValue] as? JSONResponseBody)

        self.init(
            dogContactId: dogContactId,
            dogContactUUID: contactUUID,
            dogContactTypeId: contactTypeId,
            name: contactName,
            policyNumber: policyNumber,
            address1: address1,
            address2: address2,
            city: city,
            state: state,
            zipCode: zip,
            phone: phone,
            email: email,
            website: website,
            notes: notes,
            contactCreated: created,
            contactCreatedBy: createdBy,
            contactLastModified: lastModified,
            contactLastModifiedBy: lastModifiedBy,
            offlineModeComponents: offline
        )
    }

    // MARK: - Request

    func createBody() -> JSONRequestBody {
        var body: JSONRequestBody = [:]
        body[Constant.Key.dogContactUUID.rawValue] = .string(dogContactUUID.uuidString)
        body[Constant.Key.dogContactTypeId.rawValue] = .int(dogContactTypeId)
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
