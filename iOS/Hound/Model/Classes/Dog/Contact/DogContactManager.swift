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

    private(set) var dogContacts: [DogContact] = []

    // MARK: - Main

    init(contacts: [DogContact] = []) {
        super.init()
        addContacts(contacts: contacts)
    }

    convenience init(fromBody: [JSONResponseBody], toOverride: DogContactManager?) {
        self.init(contacts: toOverride?.dogContacts ?? [])

        for fromBody in fromBody {
            let contactUUID = UUID.fromString(UUIDString: fromBody[Constant.Key.dogContactUUID.rawValue].decodeAsString())
            let contactIsDeleted = fromBody[Constant.Key.dogContactIsDeleted.rawValue]?.decodeAsBool()

            guard let contactUUID = contactUUID, let contactIsDeleted = contactIsDeleted else {
                continue
            }

            guard contactIsDeleted == false else {
                removeContact(contactUUID: contactUUID)
                continue
            }

            if let contact = DogContact(fromBody: fromBody) {
                addContact(contact: contact)
            }
        }
    }

    // MARK: - Functions

    func findContact(contactUUID: UUID) -> DogContact? {
        dogContacts.first(where: { $0.dogContactUUID == contactUUID })
    }

    private func addContactWithoutSorting(contact: DogContact) {
        dogContacts.removeAll { $0.dogContactUUID == contact.dogContactUUID }
        dogContacts.append(contact)
    }

    func addContact(contact: DogContact) {
        addContactWithoutSorting(contact: contact)
        dogContacts.sort(by: { $0 <= $1 })
    }

    func addContacts(contacts: [DogContact]) {
        for contact in contacts {
            addContactWithoutSorting(contact: contact)
        }
        dogContacts.sort(by: { $0 <= $1 })
    }

    @discardableResult func removeContact(contactUUID: UUID) -> Bool {
        var didRemoveObject = false
        dogContacts.removeAll { contact in
            guard contact.dogContactUUID == contactUUID else {
                return false
            }
            didRemoveObject = true
            return true
        }
        return didRemoveObject
    }
}
