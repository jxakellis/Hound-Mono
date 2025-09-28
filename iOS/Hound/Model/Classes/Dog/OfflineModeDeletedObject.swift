//
//  OfflineModeDeletedObject.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/11/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import Foundation

class OfflineModeDeletedObject: NSObject, NSCoding {
    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        let decodedDeletedDate = aDecoder.decodeOptionalObject(of: Date.self, forKey: Constant.Key.offlineModeDeletedObjectDeletedDate.rawValue)
        self.init(
            deletedDate: decodedDeletedDate ?? Date()
        )
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        aCoder.encodeRigid(deletedDate, forKey: Constant.Key.offlineModeDeletedObjectDeletedDate.rawValue)
    }

    // MARK: - Equatable

    /// Two OfflineModeDeletedObject are only equal if they are subclasses of OfflineModeDeletedObject whp's overriden == method says they are equal
    override func isEqual(_ rhs: Any?) -> Bool {
        guard let rhs = rhs as? OfflineModeDeletedObject else {
            return false
        }

        guard type(of: self) == type(of: rhs) else {
            return false
        }

        if let lhs = self as? OfflineModeDeletedDog, let rhs = rhs as? OfflineModeDeletedDog {
            return lhs == rhs
        }
        else if let lhs = self as? OfflineModeDeletedReminder, let rhs = rhs as? OfflineModeDeletedReminder {
            return lhs == rhs
        }
        else if let lhs = self as? OfflineModeDeletedLog, let rhs = rhs as? OfflineModeDeletedLog {
            return lhs == rhs
        }
        else if let lhs = self as? OfflineModeDeletedTrigger, let rhs = rhs as? OfflineModeDeletedTrigger {
            return lhs == rhs
        }
        else if let lhs = self as? OfflineModeDeletedDogContact, let rhs = rhs as? OfflineModeDeletedDogContact {
            return lhs == rhs
        }

        return false
    }

    // MARK: - Properties

    var deletedDate: Date

    // MARK: - Main

    init(deletedDate: Date) {
        self.deletedDate = deletedDate
    }
}

final class OfflineModeDeletedDog: OfflineModeDeletedObject {
    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        let decodedDogUUID: UUID? = UUID.fromString(UUIDString: aDecoder.decodeOptionalString(forKey: Constant.Key.dogUUID.rawValue))
        let decodedDeletedDate = aDecoder.decodeOptionalObject(of: Date.self, forKey: Constant.Key.offlineModeDeletedObjectDeletedDate.rawValue)
        self.init(
            dogUUID: decodedDogUUID ?? Constant.Visual.Text.unknownUUID,
            deletedDate: decodedDeletedDate ?? Date()
        )
    }

    override func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        aCoder.encodeRigid(dogUUID.uuidString, forKey: Constant.Key.dogUUID.rawValue)
        aCoder.encodeRigid(deletedDate, forKey: Constant.Key.offlineModeDeletedObjectDeletedDate.rawValue)
    }

    // MARK: - Equatable

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? OfflineModeDeletedDog else {
            return false
        }

        if dogUUID != other.dogUUID { return false }
        if !Date.areTolerantlyEqual(deletedDate, other.deletedDate) { return false }

        return true
    }

    // MARK: - Properties

    var dogUUID: UUID

    // MARK: - Main

    init(dogUUID: UUID, deletedDate: Date) {
        self.dogUUID = dogUUID
        super.init(deletedDate: deletedDate)
    }
}

final class OfflineModeDeletedReminder: OfflineModeDeletedObject {
    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        let decodedDogUUID: UUID? = UUID.fromString(UUIDString: aDecoder.decodeOptionalString(forKey: Constant.Key.dogUUID.rawValue))
        let decodedReminderUUID: UUID? = UUID.fromString(UUIDString: aDecoder.decodeOptionalString(forKey: Constant.Key.reminderUUID.rawValue))
        let decodedDeletedDate = aDecoder.decodeOptionalObject(of: Date.self, forKey: Constant.Key.offlineModeDeletedObjectDeletedDate.rawValue)
        self.init(
            dogUUID: decodedDogUUID ?? Constant.Visual.Text.unknownUUID,
            reminderUUID: decodedReminderUUID ?? Constant.Visual.Text.unknownUUID,
            deletedDate: decodedDeletedDate ?? Date()
        )
    }

    override func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        aCoder.encodeRigid(dogUUID.uuidString, forKey: Constant.Key.dogUUID.rawValue)
        aCoder.encodeRigid(reminderUUID.uuidString, forKey: Constant.Key.reminderUUID.rawValue)
        aCoder.encodeRigid(deletedDate, forKey: Constant.Key.offlineModeDeletedObjectDeletedDate.rawValue)
    }

    // MARK: - Equatable

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? OfflineModeDeletedReminder else {
            return false
        }

        if dogUUID != other.dogUUID { return false }
        if reminderUUID != other.reminderUUID { return false }
        if !Date.areTolerantlyEqual(deletedDate, other.deletedDate) { return false }

        return true
    }

    // MARK: - Properties

    var dogUUID: UUID
    var reminderUUID: UUID

    // MARK: - Main

    init(dogUUID: UUID, reminderUUID: UUID, deletedDate: Date) {
        self.dogUUID = dogUUID
        self.reminderUUID = reminderUUID
        super.init(deletedDate: deletedDate)
    }
}

final class OfflineModeDeletedLog: OfflineModeDeletedObject {
    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        let decodedDogUUID: UUID? = UUID.fromString(UUIDString: aDecoder.decodeOptionalString(forKey: Constant.Key.dogUUID.rawValue))
        let decodedLogUUID: UUID? = UUID.fromString(UUIDString: aDecoder.decodeOptionalString(forKey: Constant.Key.logUUID.rawValue))
        let decodedDeletedDate = aDecoder.decodeOptionalObject(of: Date.self, forKey: Constant.Key.offlineModeDeletedObjectDeletedDate.rawValue)
        self.init(
            dogUUID: decodedDogUUID ?? Constant.Visual.Text.unknownUUID,
            logUUID: decodedLogUUID ?? Constant.Visual.Text.unknownUUID,
            deletedDate: decodedDeletedDate ?? Date()
        )
    }

    override func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        aCoder.encodeRigid(dogUUID.uuidString, forKey: Constant.Key.dogUUID.rawValue)
        aCoder.encodeRigid(logUUID.uuidString, forKey: Constant.Key.logUUID.rawValue)
        aCoder.encodeRigid(deletedDate, forKey: Constant.Key.offlineModeDeletedObjectDeletedDate.rawValue)
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? OfflineModeDeletedLog else {
            return false
        }

        if dogUUID != other.dogUUID { return false }
        if logUUID != other.logUUID { return false }
        if !Date.areTolerantlyEqual(deletedDate, other.deletedDate) { return false }

        return true
    }

    // MARK: - Properties

    var dogUUID: UUID
    var logUUID: UUID

    // MARK: - Main

    init(dogUUID: UUID, logUUID: UUID, deletedDate: Date) {
        self.dogUUID = dogUUID
        self.logUUID = logUUID
        super.init(deletedDate: deletedDate)
    }
}

final class OfflineModeDeletedTrigger: OfflineModeDeletedObject {
    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        let decodedDogUUID: UUID? = UUID.fromString(UUIDString: aDecoder.decodeOptionalString(forKey: Constant.Key.dogUUID.rawValue))
        let decodedTriggerUUID: UUID? = UUID.fromString(UUIDString: aDecoder.decodeOptionalString(forKey: Constant.Key.triggerUUID.rawValue))
        let decodedDeletedDate = aDecoder.decodeOptionalObject(of: Date.self, forKey: Constant.Key.offlineModeDeletedObjectDeletedDate.rawValue)
        self.init(
            dogUUID: decodedDogUUID ?? Constant.Visual.Text.unknownUUID,
            triggerUUID: decodedTriggerUUID ?? Constant.Visual.Text.unknownUUID,
            deletedDate: decodedDeletedDate ?? Date()
        )
    }

    override func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        aCoder.encodeRigid(dogUUID.uuidString, forKey: Constant.Key.dogUUID.rawValue)
        aCoder.encodeRigid(triggerUUID.uuidString, forKey: Constant.Key.triggerUUID.rawValue)
        aCoder.encodeRigid(deletedDate, forKey: Constant.Key.offlineModeDeletedObjectDeletedDate.rawValue)
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? OfflineModeDeletedTrigger else {
            return false
        }

        if dogUUID != other.dogUUID { return false }
        if triggerUUID != other.triggerUUID { return false }
        if !Date.areTolerantlyEqual(deletedDate, other.deletedDate) { return false }

        return true
    }

    // MARK: - Properties

    var dogUUID: UUID
    var triggerUUID: UUID

    // MARK: - Main

    init(dogUUID: UUID, triggerUUID: UUID, deletedDate: Date) {
        self.dogUUID = dogUUID
        self.triggerUUID = triggerUUID
        super.init(deletedDate: deletedDate)
    }
}

final class OfflineModeDeletedDogContact: OfflineModeDeletedObject {
    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        let decodedDogUUID: UUID? = UUID.fromString(UUIDString: aDecoder.decodeOptionalString(forKey: Constant.Key.dogUUID.rawValue))
        let decodedContactUUID: UUID? = UUID.fromString(UUIDString: aDecoder.decodeOptionalString(forKey: Constant.Key.contactUUID.rawValue))
        let decodedDeletedDate = aDecoder.decodeOptionalObject(of: Date.self, forKey: Constant.Key.offlineModeDeletedObjectDeletedDate.rawValue)
        self.init(
            dogUUID: decodedDogUUID ?? Constant.Visual.Text.unknownUUID,
            contactUUID: decodedContactUUID ?? Constant.Visual.Text.unknownUUID,
            deletedDate: decodedDeletedDate ?? Date()
        )
    }

    override func encode(with aCoder: NSCoder) {
        aCoder.encodeRigid(dogUUID.uuidString, forKey: Constant.Key.dogUUID.rawValue)
        aCoder.encodeRigid(contactUUID.uuidString, forKey: Constant.Key.contactUUID.rawValue)
        aCoder.encodeRigid(deletedDate, forKey: Constant.Key.offlineModeDeletedObjectDeletedDate.rawValue)
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? OfflineModeDeletedDogContact else {
            return false
        }

        if dogUUID != other.dogUUID { return false }
        if contactUUID != other.contactUUID { return false }
        if !Date.areTolerantlyEqual(deletedDate, other.deletedDate) { return false }

        return true
    }

    // MARK: - Properties

    var dogUUID: UUID
    var contactUUID: UUID

    // MARK: - Main

    init(dogUUID: UUID, contactUUID: UUID, deletedDate: Date) {
        self.dogUUID = dogUUID
        self.contactUUID = contactUUID
        super.init(deletedDate: deletedDate)
    }
}
