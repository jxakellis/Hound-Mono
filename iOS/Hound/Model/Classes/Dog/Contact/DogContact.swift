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
    func copy(with zone: NSZone? = nil) -> Any {
        let copy = DogContact(
            dogContactId: dogContactId,
            dogContactUUID: dogContactUUID,
            dogContactTypeId: dogContactTypeId,
            name: name,
            policyNumber: policyNumber,
            address: address,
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
        let dogContactId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.dogContactId.rawValue)
        let dogContactUUID = UUID.fromString(UUIDString: aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactUUID.rawValue))
        let dogContactTypeId = aDecoder.decodeInteger(forKey: Constant.Key.dogContactTypeId.rawValue)
        let name = aDecoder.decodeObject(forKey: Constant.Key.dogContactName.rawValue) as? String ?? ""
        let policyNumber = aDecoder.decodeObject(forKey: Constant.Key.dogContactPolicyNumber.rawValue) as? String
        let address = aDecoder.decodeObject(forKey: Constant.Key.dogContactAddress.rawValue) as? String
        let city = aDecoder.decodeObject(forKey: Constant.Key.dogContactCity.rawValue) as? String
        let state = aDecoder.decodeObject(forKey: Constant.Key.dogContactState.rawValue) as? String
        let zip = aDecoder.decodeObject(forKey: Constant.Key.dogContactZipCode.rawValue) as? String
        let phone = aDecoder.decodeObject(forKey: Constant.Key.dogContactPhone.rawValue) as? String
        let email = aDecoder.decodeObject(forKey: Constant.Key.dogContactEmail.rawValue) as? String
        let website = aDecoder.decodeObject(forKey: Constant.Key.dogContactWebsite.rawValue) as? String
        let notes = aDecoder.decodeObject(forKey: Constant.Key.dogContactNotes.rawValue) as? String
        let created = aDecoder.decodeOptionalObject(of: Date.self, forKey: Constant.Key.dogContactCreated.rawValue)
        let createdBy = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactCreatedBy.rawValue)
        let lastModified = aDecoder.decodeOptionalObject(of: Date.self, forKey: Constant.Key.dogContactLastModified.rawValue)
        let lastModifiedBy = aDecoder.decodeOptionalString(forKey: Constant.Key.dogContactLastModifiedBy.rawValue)
        let offline = aDecoder.decodeOptionalObject(of: OfflineModeComponents.self, forKey: Constant.Key.offlineModeComponents.rawValue)
        self.init(dogContactId: dogContactId,
                  dogContactUUID: dogContactUUID,
                  dogContactTypeId: dogContactTypeId,
                  name: name,
                  policyNumber: policyNumber,
                  address: address,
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
                  offlineModeComponents: offline)
    }

    func encode(with aCoder: NSCoder) {
        if let dogContactId = dogContactId {
            aCoder.encodeRigid(dogContactId, forKey: Constant.Key.dogContactId.rawValue)
        }
        aCoder.encodeRigid(dogContactUUID.uuidString, forKey: Constant.Key.dogContactUUID.rawValue)
        aCoder.encodeRigid(dogContactTypeId, forKey: Constant.Key.dogContactTypeId.rawValue)
        aCoder.encodeRigid(name, forKey: Constant.Key.dogContactName.rawValue)
        aCoder.encodeRigid(policyNumber, forKey: Constant.Key.dogContactPolicyNumber.rawValue)
        aCoder.encodeRigid(address, forKey: Constant.Key.dogContactAddress.rawValue)
        aCoder.encodeRigid(city, forKey: Constant.Key.dogContactCity.rawValue)
        aCoder.encodeRigid(state, forKey: Constant.Key.dogContactState.rawValue)
        aCoder.encodeRigid(zipCode, forKey: Constant.Key.dogContactZipCode.rawValue)
        aCoder.encodeRigid(phone, forKey: Constant.Key.dogContactPhone.rawValue)
        aCoder.encodeRigid(email, forKey: Constant.Key.dogContactEmail.rawValue)
        aCoder.encodeRigid(website, forKey: Constant.Key.dogContactWebsite.rawValue)
        aCoder.encodeRigid(notes, forKey: Constant.Key.dogContactNotes.rawValue)
        aCoder.encodeRigid(contactCreated, forKey: Constant.Key.dogContactCreated.rawValue)
        if let contactLastModified = contactLastModified {
            aCoder.encodeRigid(contactLastModified, forKey: Constant.Key.dogContactLastModified.rawValue)
        }
        if let contactLastModifiedBy = contactLastModifiedBy {
            aCoder.encodeRigid(contactLastModifiedBy, forKey: Constant.Key.dogContactLastModifiedBy.rawValue)
        }
        aCoder.encodeRigid(contactCreatedBy, forKey: Constant.Key.dogContactCreatedBy.rawValue)
        aCoder.encodeRigid(offlineModeComponents, forKey: Constant.Key.offlineModeComponents.rawValue)
    }
    
    // TODO DC add isEqual comparison for
    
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
    
    // TODO DC have dogContactTypeId and name equal a Constant.Class.xxx default
    var dogContactTypeId: Int
    var name: String
    var policyNumber: String?
    // TODO DC this shoud be address1 and address2
    var address: String?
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

    init(dogContactId: Int?,
         dogContactUUID: UUID?,
         dogContactTypeId: Int,
         name: String,
         policyNumber: String?,
         address: String?,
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
         offlineModeComponents: OfflineModeComponents?) {
        self.dogContactId = dogContactId
        self.dogContactUUID = dogContactUUID ?? self.dogContactUUID
        self.dogContactTypeId = dogContactTypeId
        self.name = name
        self.policyNumber = policyNumber
        self.address = address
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
        // TODO DC fix this logic. this isn't decoding with the proper order of from the server. it needs to follow standard convention
        let dogContactId = fromBody[Constant.Key.dogContactId.rawValue].decodeAsInt()
        let dogContactUUID = UUID.fromString(UUIDString: fromBody[Constant.Key.dogContactUUID.rawValue].decodeAsString())
        guard let dogContactTypeId = fromBody[Constant.Key.dogContactTypeId.rawValue].decodeAsInt(),
              let name = fromBody[Constant.Key.dogContactName.rawValue].decodeAsString() else {
            return nil
        }
        let policyNumber = fromBody[Constant.Key.dogContactPolicyNumber.rawValue].decodeAsString()
        let address = fromBody[Constant.Key.dogContactAddress.rawValue].decodeAsString()
        let city = fromBody[Constant.Key.dogContactCity.rawValue].decodeAsString()
        let state = fromBody[Constant.Key.dogContactState.rawValue].decodeAsString()
        let zip = fromBody[Constant.Key.dogContactZipCode.rawValue].decodeAsString()
        let phone = fromBody[Constant.Key.dogContactPhone.rawValue].decodeAsString()
        let email = fromBody[Constant.Key.dogContactEmail.rawValue].decodeAsString()
        let website = fromBody[Constant.Key.dogContactWebsite.rawValue].decodeAsString()
        let notes = fromBody[Constant.Key.dogContactNotes.rawValue].decodeAsString()
        let created = (fromBody[Constant.Key.dogContactCreated.rawValue].decodeAsString())?.formatISO8601IntoDate()
        let createdBy = fromBody[Constant.Key.dogContactCreatedBy.rawValue].decodeAsString()
        let lastModified = (fromBody[Constant.Key.dogContactLastModified.rawValue].decodeAsString())?.formatISO8601IntoDate()
        let lastModifiedBy = fromBody[Constant.Key.dogContactLastModifiedBy.rawValue].decodeAsString()
        let offline = OfflineModeComponents(fromBody: fromBody[Constant.Key.offlineModeComponents.rawValue] as? JSONResponseBody)
        self.init(dogContactId: dogContactId,
                  dogContactUUID: dogContactUUID,
                  dogContactTypeId: dogContactTypeId,
                  name: name,
                  policyNumber: policyNumber,
                  address: address,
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
                  offlineModeComponents: offline)
    }
    // MARK: - Request
    
    func createBody() -> JSONRequestBody {
        var body: JSONRequestBody = [:]
        body[Constant.Key.dogContactUUID.rawValue] = .string(dogContactUUID.uuidString)
        body[Constant.Key.dogContactTypeId.rawValue] = .int(dogContactUUID)
        body[Constant.Key.dogContactName.rawValue] = .string(name.uuidString)
        body[Constant.Key.dogContactPolicyNumber.rawValue] = .string(policyNumber)
        body[Constant.Key.dogContactAddress.rawValue] = .string(address)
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
