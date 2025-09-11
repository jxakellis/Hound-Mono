//
//  DogContactManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class DogContactManager: NSObject, NSCoding, NSCopying {
    
    // MARK: - NSCopying
    
    func copy(with _: NSZone? = nil) -> Any {
        let copy = DogContactManager()
        // IMPORTANT: The setter method for properties may modify values. We want to clone exactly what is stored, so access stored properties directly.
        for contact in dogContacts {
            if let contactCopy = contact.copy() as? DogContact {
                copy.dogContacts.append(contactCopy)
            }
        }
        return copy
    }
    
    // MARK: - NSCoding
    
    required init?(coder aDecoder: NSCoder) {
        dogContacts = aDecoder.decodeOptionalArray(of: DogContact.self, forKey: Constant.Key.dogContacts.rawValue) ?? dogContacts
    }
    
    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of errors will happen that results in a completely default dog being decoded.
        
        aCoder.encodeRigid(dogContacts, forKey: Constant.Key.dogContacts.rawValue)
    }
    
    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? DogContactManager else {
            return false
        }
        return dogContacts.isEqualIgnoringOrder(to: other.dogContacts)
    }
    
    // MARK: - Properties
    
    /// Array of dogContacts
    private(set) var dogContacts: [DogContact] = []
    
    // MARK: - Main
    
    override init() {
        super.init()
    }
    
    init(contacts: [DogContact] = []) {
        super.init()
        addContacts(contacts: contacts)
    }
    
    /// Provide an array of dictionary literal of contact properties to instantiate dogContacts. Provide a contactManager to have the contacts add themselves into, update themselves in, or delete themselves from.
    convenience init(fromBody: [JSONResponseBody], toOverride: DogContactManager?) {
        self.init(contacts: toOverride?.dogContacts ?? [])
        
        for body in fromBody {
            let contactUUID: UUID? = UUID.fromString(UUIDString: body[Constant.Key.contactUUID.rawValue].decodeAsString())
            let contactIsDeleted: Bool? = body[Constant.Key.contactIsDeleted.rawValue]?.decodeAsBool()
            
            guard let contactUUID = contactUUID, let contactIsDeleted = contactIsDeleted else {
                continue
            }
            
            guard contactIsDeleted == false else {
                removeContact(contactUUID: contactUUID)
                continue
            }
            
            if let contact = DogContact(fromBody: body, toOverride: findContact(contactUUID: contactUUID)) {
                addContact(contact: contact)
            }
        }
    }
    
    // MARK: - Functions
    
    /// finds and returns the reference of a contact matching the given contactUUID
    func findContact(contactUUID: UUID) -> DogContact? {
        dogContacts.first(where: { $0.contactUUID == contactUUID })
    }
    
    /// Helper function allows us to use the same logic for addContact and addContacts and allows us to only sort at the end.
    private func addContactWithoutSorting(contact: DogContact) {
        dogContacts.removeAll { $0.contactUUID == contact.contactUUID }
        dogContacts.append(contact)
    }
    
    /// If a contact with the same UUID is already present, removes it. Then adds the new contact
    func addContact(contact: DogContact) {
        addContactWithoutSorting(contact: contact)
        dogContacts.sort(by: { $0 <= $1 })
    }
    
    /// Invokes addContact(contact:) for contacts.count times (but only sorts once at the end to be more efficent)
    func addContacts(contacts: [DogContact]) {
        for contact in contacts {
            addContactWithoutSorting(contact: contact)
        }
        dogContacts.sort(by: { $0 <= $1 })
    }
    
    /// Returns true if it removed at least one contact with the same contactUUID
    @discardableResult func removeContact(contactUUID: UUID) -> Bool {
        var didRemoveObject = false
        dogContacts.removeAll { contact in
            guard contact.contactUUID == contactUUID else {
                return false
            }
            didRemoveObject = true
            return true
        }
        return didRemoveObject
    }
}
