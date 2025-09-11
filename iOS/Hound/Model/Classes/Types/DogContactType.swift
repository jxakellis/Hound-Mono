//
//  DogContactType.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

final class DogContactType: NSObject, NSCoding, Comparable {

    // MARK: - Comparable

    static func < (lhs: DogContactType, rhs: DogContactType) -> Bool {
        if lhs.dogContactTypeId != rhs.dogContactTypeId {
            return lhs.dogContactTypeId < rhs.dogContactTypeId
        }
        return lhs.readableValue < rhs.readableValue
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? DogContactType else {
            return false
        }
        return dogContactTypeId == other.dogContactTypeId
    }

    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        guard
            let decodedDogContactTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.dogContactTypeId.rawValue),
            let decodedInternalValue = aDecoder.decodeOptionalString(forKey: Constant.Key.internalValue.rawValue),
            let decodedReadableValue = aDecoder.decodeOptionalString(forKey: Constant.Key.readableValue.rawValue),
            let decodedPolicyNumberEnabled = aDecoder.decodeOptionalBool(forKey: Constant.Key.policyNumberEnabled.rawValue),
            let decodedAddressEnabled = aDecoder.decodeOptionalBool(forKey: Constant.Key.addressEnabled.rawValue),
            let decodedPhoneEnabled = aDecoder.decodeOptionalBool(forKey: Constant.Key.phoneEnabled.rawValue),
            let decodedEmailEnabled = aDecoder.decodeOptionalBool(forKey: Constant.Key.emailEnabled.rawValue),
            let decodedWebsiteEnabled = aDecoder.decodeOptionalBool(forKey: Constant.Key.websiteEnabled.rawValue),
            let decodedNotesEnabled = aDecoder.decodeOptionalBool(forKey: Constant.Key.notesEnabled.rawValue)
        else {
            return nil
        }

        self.init(
            dogContactTypeId: decodedDogContactTypeId,
            internalValue: decodedInternalValue,
            readableValue: decodedReadableValue,
            policyNumberEnabled: decodedPolicyNumberEnabled,
            addressEnabled: decodedAddressEnabled,
            phoneEnabled: decodedPhoneEnabled,
            emailEnabled: decodedEmailEnabled,
            websiteEnabled: decodedWebsiteEnabled,
            notesEnabled: decodedNotesEnabled
        )
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        aCoder.encodeRigid(dogContactTypeId, forKey: Constant.Key.dogContactTypeId.rawValue)
        aCoder.encodeRigid(internalValue, forKey: Constant.Key.internalValue.rawValue)
        aCoder.encodeRigid(readableValue, forKey: Constant.Key.readableValue.rawValue)
        aCoder.encodeRigid(policyNumberEnabled, forKey: Constant.Key.policyNumberEnabled.rawValue)
        aCoder.encodeRigid(addressEnabled, forKey: Constant.Key.addressEnabled.rawValue)
        aCoder.encodeRigid(phoneEnabled, forKey: Constant.Key.phoneEnabled.rawValue)
        aCoder.encodeRigid(emailEnabled, forKey: Constant.Key.emailEnabled.rawValue)
        aCoder.encodeRigid(websiteEnabled, forKey: Constant.Key.websiteEnabled.rawValue)
        aCoder.encodeRigid(notesEnabled, forKey: Constant.Key.notesEnabled.rawValue)
    }

    // MARK: - Properties

    private(set) var dogContactTypeId: Int
    private(set) var internalValue: String
    private(set) var readableValue: String
    private(set) var policyNumberEnabled: Bool
    private(set) var addressEnabled: Bool
    private(set) var phoneEnabled: Bool
    private(set) var emailEnabled: Bool
    private(set) var websiteEnabled: Bool
    private(set) var notesEnabled: Bool

    // MARK: - Init

    init(
        dogContactTypeId: Int,
        internalValue: String,
        readableValue: String,
        policyNumberEnabled: Bool,
        addressEnabled: Bool,
        phoneEnabled: Bool,
        emailEnabled: Bool,
        websiteEnabled: Bool,
        notesEnabled: Bool
    ) {
        self.dogContactTypeId = dogContactTypeId
        self.internalValue = internalValue
        self.readableValue = readableValue
        self.policyNumberEnabled = policyNumberEnabled
        self.addressEnabled = addressEnabled
        self.phoneEnabled = phoneEnabled
        self.emailEnabled = emailEnabled
        self.websiteEnabled = websiteEnabled
        self.notesEnabled = notesEnabled
        super.init()
    }

    convenience init?(fromBody: JSONResponseBody) {
        guard
            let idVal = fromBody[Constant.Key.dogContactTypeId.rawValue].decodeAsInt(),
            let internalVal = fromBody[Constant.Key.internalValue.rawValue].decodeAsString(),
            let readableVal = fromBody[Constant.Key.readableValue.rawValue].decodeAsString(),
            let policyVal = fromBody[Constant.Key.policyNumberEnabled.rawValue]?.decodeAsBool(),
            let addressVal = fromBody[Constant.Key.addressEnabled.rawValue]?.decodeAsBool(),
            let phoneVal = fromBody[Constant.Key.phoneEnabled.rawValue]?.decodeAsBool(),
            let emailVal = fromBody[Constant.Key.emailEnabled.rawValue]?.decodeAsBool(),
            let websiteVal = fromBody[Constant.Key.websiteEnabled.rawValue]?.decodeAsBool(),
            let notesVal = fromBody[Constant.Key.notesEnabled.rawValue]?.decodeAsBool()
        else {
            return nil
        }

        self.init(
            dogContactTypeId: idVal,
            internalValue: internalVal,
            readableValue: readableVal,
            policyNumberEnabled: policyVal,
            addressEnabled: addressVal,
            phoneEnabled: phoneVal,
            emailEnabled: emailVal,
            websiteEnabled: websiteVal,
            notesEnabled: notesVal
        )
    }

    // MARK: - Functions

    static func find(dogContactTypeId: Int) -> DogContactType {
        guard let found = GlobalTypes.shared.dogContactTypes.first(where: { $0.dogContactTypeId == dogContactTypeId }) else {
            HoundLogger.general.error("DogContactType.find: No DogContactType found for id \(dogContactTypeId). Returning default DogContactType.")
            return GlobalTypes.shared.dogContactTypes[0]
        }
        return found
    }

}
