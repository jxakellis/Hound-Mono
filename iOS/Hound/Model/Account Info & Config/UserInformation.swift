//
//  UserInformation.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/7/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation
import KeychainSwift

/// Information specific to the user.
final class UserInformation: UserDefaultPersistable {
    // MARK: - UserDefaultPersistable

    static func persist() {
        let keychain = KeychainSwift()

        UserDefaults.standard.set(UserInformation.userId, forKey: Constant.Key.userId.rawValue)
        UserDefaults.standard.set(UserInformation.familyId, forKey: Constant.Key.familyId.rawValue)
        UserDefaults.standard.set(UserInformation.userAppAccountToken, forKey: Constant.Key.userAppAccountToken.rawValue)
        UserDefaults.standard.set(UserInformation.userNotificationToken, forKey: Constant.Key.userNotificationToken.rawValue)
        
        if let email = UserInformation.userEmail {
            keychain.set(email, forKey: Constant.Key.userEmail.rawValue)
        }
        if let firstName = UserInformation.userFirstName {
            keychain.set(firstName, forKey: Constant.Key.userFirstName.rawValue)
        }
        if let lastName = UserInformation.userLastName {
            keychain.set(lastName, forKey: Constant.Key.userLastName.rawValue)
        }

    }

    static func retrieve() {
        let keychain = KeychainSwift()

        UserInformation.userId = UserDefaults.standard.value(forKey: Constant.Key.userId.rawValue) as? String
        UserInformation.familyId = UserDefaults.standard.value(forKey: Constant.Key.familyId.rawValue) as? String
        UserInformation.userAppAccountToken = UserDefaults.standard.value(forKey: Constant.Key.userAppAccountToken.rawValue) as? String
        UserInformation.userNotificationToken = UserDefaults.standard.value(forKey: Constant.Key.userNotificationToken.rawValue) as? String
        
        UserInformation.userEmail = keychain.get(Constant.Key.userEmail.rawValue)
        UserInformation.userFirstName =
            keychain.get(Constant.Key.userFirstName.rawValue)
        UserInformation.userLastName =
            keychain.get(Constant.Key.userLastName.rawValue)
    }
    
    static func reset() {
        UserInformation.userId = nil
        UserInformation.familyId = nil
        UserInformation.userAppAccountToken = nil
        UserInformation.userNotificationToken = nil
        
        // Don't remove name/email. this is important as sign in with apple only provides this once.
//        UserInformation.userEmail
//        UserInformation.userFirstName
//        UserInformation.userLastName
        
        UserDefaults.standard.removeObject(forKey: Constant.Key.userId.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.familyId.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.userAppAccountToken.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.userNotificationToken.rawValue)
    }

    // MARK: - Properties

    static var userId: String?

    // TODO FUTURE this should live in family information, not user information
    static var familyId: String?

    static var userAppAccountToken: String?

    static var userNotificationToken: String?

    static var userEmail: String?

    static var userFirstName: String?

    static var userLastName: String?

    // MARK: - Main

    /// Sets the UserInformation values equal to all the values found in the body. The key for the each body value must match the name of the UserConfiguration property exactly in order to be used. The value must also be able to be converted into the proper data type.
    static func setup(fromBody body: JSONResponseBody) {
        if let userId = body[Constant.Key.userId.rawValue] as? String {
            self.userId = userId
        }
        if let familyId = body[Constant.Key.familyId.rawValue] as? String {
            self.familyId = familyId
        }
        if let userAppAccountToken = body[Constant.Key.userAppAccountToken.rawValue] as? String {
            self.userAppAccountToken = userAppAccountToken
        }
        if let userNotificationToken = body[Constant.Key.userNotificationToken.rawValue] as? String {
            self.userNotificationToken = userNotificationToken
        }
        if let userEmail = body[Constant.Key.userEmail.rawValue] as? String {
            self.userEmail = userEmail
        }
        if let userFirstName = body[Constant.Key.userFirstName.rawValue] as? String {
            self.userFirstName = userFirstName
        }
        if let userLastName = body[Constant.Key.userLastName.rawValue] as? String {
            self.userLastName = userLastName
        }
    }

    // MARK: - Computed Properties

    /// The users member's full name. Handles cases where the first name and/or last name may be ""
    static var displayFullName: String {
        let trimmedFirstName = userFirstName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let trimmedLastName = userLastName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        // check to see if anything is blank
        if trimmedFirstName.isEmpty && trimmedLastName.isEmpty {
            return Constant.Visual.Text.unknownName
        }
        // we know one of OR both of the trimmedFirstName and trimmedLast name are != nil &&.isEmpty == false
        else if trimmedFirstName.isEmpty {
            // no first name but has last name
            return trimmedLastName
        }
        else if trimmedLastName.isEmpty {
            // no last name but has first name
            return trimmedFirstName
        }
        else {
            return "\(trimmedFirstName) \(trimmedLastName)"
        }
    }

    static var isUserFamilyHead: Bool {
        return FamilyInformation.findFamilyMember(userId: UserInformation.userId)?.isUserFamilyHead ?? false
    }

    // MARK: - Function

    /// Returns an array literal of the user information's properties. This is suitable to be used as the JSON body for a HTTP request
    static func createBody(addingOntoBody: JSONRequestBody?) -> JSONRequestBody {
        var body: JSONRequestBody = addingOntoBody ?? [:]
        body[Constant.Key.userEmail.rawValue] = .string(UserInformation.userEmail)
        body[Constant.Key.userFirstName.rawValue] = .string(UserInformation.userFirstName)
        body[Constant.Key.userLastName.rawValue] = .string(UserInformation.userLastName)
        return body
    }
}
