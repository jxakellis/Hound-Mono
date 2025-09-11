//
//  OfflineModeComponents.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/9/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import Foundation

final class OfflineModeComponents: NSObject, NSCoding, NSCopying {
    // MARK: - NSCopying

    func copy(with _: NSZone? = nil) -> Any {
        let copy = OfflineModeComponents()
        // IMPORTANT: The setter method for properties may modify values. We want to clone exactly what is stored, so access stored properties directly.
        copy.initialAttemptedSyncDate = initialAttemptedSyncDate
        copy.initialCreationDate = initialCreationDate
        return copy
    }

    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        let decodedInitialAttemptedSyncDate = aDecoder.decodeOptionalObject(of: Date.self, forKey: Constant.Key.offlineModeComponentsInitialAttemptedSyncDate.rawValue)
        let decodedInitialCreationDate = aDecoder.decodeOptionalObject(of: Date.self, forKey: Constant.Key.offlineModeComponentsInitialCreationDate.rawValue)

        self.init(
            initialAttemptedSyncDate: decodedInitialAttemptedSyncDate,
            initialCreationDate: decodedInitialCreationDate
        )
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        if let initialAttemptedSyncDate = initialAttemptedSyncDate {
            aCoder.encodeRigid(initialAttemptedSyncDate, forKey: Constant.Key.offlineModeComponentsInitialAttemptedSyncDate.rawValue)
        }
        aCoder.encodeRigid(initialCreationDate, forKey: Constant.Key.offlineModeComponentsInitialCreationDate.rawValue)
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? OfflineModeComponents else {
            return false
        }

        if !Date.areTolerantlyEqual(initialAttemptedSyncDate, other.initialAttemptedSyncDate) { return false }
        if !Date.areTolerantlyEqual(initialCreationDate, other.initialCreationDate) { return false }
        return true
    }

    // MARK: - Properties

    /// If this flag is true, the offline manager will attempt to sync this object at a later date when connectivity is restored. The values of this flag depends on whether or not initialAttemptedSyncDate is nil
    var needsSyncedWithHoundServer: Bool {
        return initialAttemptedSyncDate != nil
    }

    /// This is the date which the object was attempted to be synced with the Hound server but failed due to no connection. If this is set to a
    private(set) var initialAttemptedSyncDate: Date?
    /// Function used externally to manage initialAttemptedSyncDate
    func updateInitialAttemptedSyncDate(initialAttemptedSyncDate: Date?) {
        guard let initialAttemptedSyncDate = initialAttemptedSyncDate else {
            // Override initialAttemptedSyncDate to set it to nil
            self.initialAttemptedSyncDate = initialAttemptedSyncDate
            return
        }

        guard self.initialAttemptedSyncDate != nil else {
            // initialAttemptedSyncDate isn't nil but initialAttemptedSyncDate is, override initialAttemptedSyncDate with the value
            self.initialAttemptedSyncDate = initialAttemptedSyncDate
            return
        }

        // Both initialAttemptedSyncDate and initialAttemptedSyncDate aren't nil, therefore do nothing as the initialAttemptedSyncDate shouldn't be overriden with another value.
    }

    /// This is the date which the object was created by the user
    private(set) var initialCreationDate: Date = .init()

    // MARK: - Main

    init(
        initialAttemptedSyncDate: Date? = nil,
        initialCreationDate: Date? = nil
    ) {
        self.initialAttemptedSyncDate = initialAttemptedSyncDate ?? self.initialAttemptedSyncDate
        self.initialCreationDate = initialCreationDate ?? self.initialCreationDate
    }
}
