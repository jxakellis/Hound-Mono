//
//  DogContactType.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class DogContactType: NSObject, NSCoding, Comparable {
    
    // MARK: - Comparable
    
    static func < (lhs: DogContactType, rhs: DogContactType) -> Bool {
        if lhs.sortOrder != rhs.sortOrder {
            return lhs.sortOrder < rhs.sortOrder
        }
        if lhs.contactTypeId != rhs.contactTypeId {
            return lhs.contactTypeId < rhs.contactTypeId
        }
        return lhs.readableValue < rhs.readableValue
    }
    
    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? DogContactType else {
            return false
        }
        return contactTypeId == other.contactTypeId
    }
    
    // MARK: - NSCoding
    
    required convenience init?(coder aDecoder: NSCoder) {
        guard
            let decodedContactTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.contactTypeId.rawValue),
            let decodedInternalValue = aDecoder.decodeOptionalString(forKey: Constant.Key.internalValue.rawValue),
            let decodedReadableValue = aDecoder.decodeOptionalString(forKey: Constant.Key.readableValue.rawValue),
            let decodedEmoji = aDecoder.decodeOptionalString(forKey: Constant.Key.emoji.rawValue),
            let decodedSortOrder = aDecoder.decodeOptionalInteger(forKey: Constant.Key.sortOrder.rawValue),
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
            contactTypeId: decodedContactTypeId,
            internalValue: decodedInternalValue,
            readableValue: decodedReadableValue,
            emoji: decodedEmoji,
            sortOrder: decodedSortOrder,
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
        
        aCoder.encodeRigid(contactTypeId, forKey: Constant.Key.contactTypeId.rawValue)
        aCoder.encodeRigid(internalValue, forKey: Constant.Key.internalValue.rawValue)
        aCoder.encodeRigid(readableValue, forKey: Constant.Key.readableValue.rawValue)
        aCoder.encodeRigid(emoji, forKey: Constant.Key.emoji.rawValue)
        aCoder.encodeRigid(sortOrder, forKey: Constant.Key.sortOrder.rawValue)
        aCoder.encodeRigid(policyNumberEnabled, forKey: Constant.Key.policyNumberEnabled.rawValue)
        aCoder.encodeRigid(addressEnabled, forKey: Constant.Key.addressEnabled.rawValue)
        aCoder.encodeRigid(phoneEnabled, forKey: Constant.Key.phoneEnabled.rawValue)
        aCoder.encodeRigid(emailEnabled, forKey: Constant.Key.emailEnabled.rawValue)
        aCoder.encodeRigid(websiteEnabled, forKey: Constant.Key.websiteEnabled.rawValue)
        aCoder.encodeRigid(notesEnabled, forKey: Constant.Key.notesEnabled.rawValue)
    }
    
    // MARK: - Properties
    
    private(set) var contactTypeId: Int
    private(set) var internalValue: String
    private(set) var readableValue: String
    private(set) var emoji: String
    private(set) var sortOrder: Int
    private(set) var policyNumberEnabled: Bool
    private(set) var addressEnabled: Bool
    private(set) var phoneEnabled: Bool
    private(set) var emailEnabled: Bool
    private(set) var websiteEnabled: Bool
    private(set) var notesEnabled: Bool
    
    // MARK: - Init
    
    init(
        contactTypeId: Int,
        internalValue: String,
        readableValue: String,
        emoji: String,
        sortOrder: Int,
        policyNumberEnabled: Bool,
        addressEnabled: Bool,
        phoneEnabled: Bool,
        emailEnabled: Bool,
        websiteEnabled: Bool,
        notesEnabled: Bool
    ) {
        self.contactTypeId = contactTypeId
        self.internalValue = internalValue
        self.readableValue = readableValue
        self.emoji = emoji
        self.sortOrder = sortOrder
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
            let contactTypeIdVal = fromBody[Constant.Key.contactTypeId.rawValue].decodeAsInt(),
            let internalVal = fromBody[Constant.Key.internalValue.rawValue].decodeAsString(),
            let readableVal = fromBody[Constant.Key.readableValue.rawValue].decodeAsString(),
            let emojiVal = fromBody[Constant.Key.emoji.rawValue].decodeAsString(),
            let sortOrderVal = fromBody[Constant.Key.sortOrder.rawValue].decodeAsInt(),
            let policyNumberEnabledVal = fromBody[Constant.Key.policyNumberEnabled.rawValue]?.decodeAsBool(),
            let addressEnabledVal = fromBody[Constant.Key.addressEnabled.rawValue]?.decodeAsBool(),
            let phoneEnabledVal = fromBody[Constant.Key.phoneEnabled.rawValue]?.decodeAsBool(),
            let emailEnabledVal = fromBody[Constant.Key.emailEnabled.rawValue]?.decodeAsBool(),
            let websiteEnabledVal = fromBody[Constant.Key.websiteEnabled.rawValue]?.decodeAsBool(),
            let notesEnabledVal = fromBody[Constant.Key.notesEnabled.rawValue]?.decodeAsBool()
        else {
            return nil
        }
        
        self.init(
            contactTypeId: contactTypeIdVal,
            internalValue: internalVal,
            readableValue: readableVal,
            emoji: emojiVal,
            sortOrder: sortOrderVal,
            policyNumberEnabled: policyNumberEnabledVal,
            addressEnabled: addressEnabledVal,
            phoneEnabled: phoneEnabledVal,
            emailEnabled: emailEnabledVal,
            websiteEnabled: websiteEnabledVal,
            notesEnabled: notesEnabledVal
        )
    }
    
    // MARK: - Functions
    
    static func find(contactTypeId: Int) -> DogContactType {
        guard let found = GlobalTypes.shared.dogContactTypes.first(where: { $0.contactTypeId == contactTypeId }) else {
            HoundLogger.general.error("DogContactType.find: No DogContactType found for id \(contactTypeId). Returning default DogContactType.")
            return GlobalTypes.shared.dogContactTypes[0]
        }
        return found
    }
    
}
