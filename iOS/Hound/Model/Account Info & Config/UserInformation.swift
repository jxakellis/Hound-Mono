//
//  UserInformation.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/7/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation
import KeychainSwift
import Security

/// Information specific to the user.
final class UserInformation: UserDefaultPersistable {
    // MARK: - UserDefaultPersistable
    
    static func persist() {
        let keychain = KeychainSwift()

        if let userId = UserInformation.userId {
            UserDefaults.standard.set(userId, forKey: Constant.Key.userId.rawValue)
        }
        else {
            HoundLogger.Storage.Account.user.error("UserInformation.persist: userId is nil, cannot persist to UserDefaults")
        }

        if let userAppAccountToken = UserInformation.userAppAccountToken {
            UserDefaults.standard.set(userAppAccountToken, forKey: Constant.Key.userAppAccountToken.rawValue)
        }
        else {
            HoundLogger.Storage.Account.user.error("UserInformation.persist: userAppAccountToken is nil, cannot persist to UserDefaults")
        }

        if let email = UserInformation.userEmail {
            if keychain.set(email, forKey: Constant.Key.userEmail.rawValue) == false {
                HoundLogger.Storage.Account.user.error("UserInformation.persist: Failed to set userEmail in keychain")
            }
        }
        else {
            HoundLogger.Storage.Account.user.error("UserInformation.persist: userEmail is nil, cannot persist to keychain")
        }

        if let firstName = UserInformation.userFirstName {
            if keychain.set(firstName.clamped(toLength: Constant.Length.User.firstName), forKey: Constant.Key.userFirstName.rawValue) == false {
                HoundLogger.Storage.Account.user.error("UserInformation.persist: Failed to set userFirstName in keychain")
            }
        }
        else {
            HoundLogger.Storage.Account.user.error("UserInformation.persist: userFirstName is nil, cannot persist to keychain")
        }

        if let lastName = UserInformation.userLastName {
            if keychain.set(lastName.clamped(toLength: Constant.Length.User.lastName), forKey: Constant.Key.userLastName.rawValue) == false {
                HoundLogger.Storage.Account.user.error("UserInformation.persist: Failed to set userLastName in keychain")
            }
        }
        else {
            HoundLogger.Storage.Account.user.error("UserInformation.persist: userLastName is nil, cannot persist to keychain")
        }
    }

    static func persistNames() {
        let keychain = KeychainSwift()

        if let firstName = UserInformation.userFirstName {
            let clampedFirstName = firstName.clamped(toLength: Constant.Length.User.firstName)
            if keychain.set(clampedFirstName, forKey: Constant.Key.userFirstName.rawValue) == false {
                HoundLogger.Storage.Account.user.error("UserInformation.persistNames: Failed to set userFirstName in keychain")
            }
        }
        else {
            if keychain.delete(Constant.Key.userFirstName.rawValue) == false,
               keychain.lastResultCode != errSecItemNotFound {
                HoundLogger.Storage.Account.user.error("UserInformation.persistNames: Failed to delete userFirstName from keychain")
            }
        }

        if let lastName = UserInformation.userLastName {
            let clampedLastName = lastName.clamped(toLength: Constant.Length.User.lastName)
            if keychain.set(clampedLastName, forKey: Constant.Key.userLastName.rawValue) == false {
                HoundLogger.Storage.Account.user.error("UserInformation.persistNames: Failed to set userLastName in keychain")
            }
        }
        else {
            if keychain.delete(Constant.Key.userLastName.rawValue) == false,
               keychain.lastResultCode != errSecItemNotFound {
                HoundLogger.Storage.Account.user.error("UserInformation.persistNames: Failed to delete userLastName from keychain")
            }
        }
    }
    
    static func retrieve() {
        let keychain = KeychainSwift()

        let userIdValue = UserDefaults.standard.value(forKey: Constant.Key.userId.rawValue)
        if let userId = userIdValue.decodeAsString() {
            UserInformation.userId = userId
        }
        else if userIdValue != nil {
            HoundLogger.Storage.Account.user.error("UserInformation.retrieve: Failed to decode userId from UserDefaults")
        }
        else {
            HoundLogger.Storage.Account.user.error("UserInformation.retrieve: No data found for userId in UserDefaults")
        }

        let accountTokenValue = UserDefaults.standard.value(forKey: Constant.Key.userAppAccountToken.rawValue)
        if let token = accountTokenValue.decodeAsString() {
            UserInformation.userAppAccountToken = token
        }
        else if accountTokenValue != nil {
            HoundLogger.Storage.Account.user.error("UserInformation.retrieve: Failed to decode userAppAccountToken from UserDefaults")
        }
        else {
            HoundLogger.Storage.Account.user.error("UserInformation.retrieve: No data found for userAppAccountToken in UserDefaults")
        }

        if let email = keychain.get(Constant.Key.userEmail.rawValue) {
            UserInformation.userEmail = email
        }
        else if keychain.lastResultCode == errSecItemNotFound {
            HoundLogger.Storage.Account.user.error("UserInformation.retrieve: No userEmail found in keychain")
        }
        else {
            HoundLogger.Storage.Account.user.error("UserInformation.retrieve: Failed to get userEmail from keychain: \(keychain.lastResultCode)")
        }

        if let firstName = keychain.get(Constant.Key.userFirstName.rawValue) {
            UserInformation.userFirstName = firstName.clamped(toLength: Constant.Length.User.firstName)
        }
        else if keychain.lastResultCode == errSecItemNotFound {
            HoundLogger.Storage.Account.user.error("UserInformation.retrieve: No userFirstName found in keychain")
        }
        else {
            HoundLogger.Storage.Account.user.error("UserInformation.retrieve: Failed to get userFirstName from keychain: \(keychain.lastResultCode)")
        }

        if let lastName = keychain.get(Constant.Key.userLastName.rawValue) {
            UserInformation.userLastName = lastName.clamped(toLength: Constant.Length.User.lastName)
        }
        else if keychain.lastResultCode == errSecItemNotFound {
            HoundLogger.Storage.Account.user.error("UserInformation.retrieve: No userLastName found in keychain")
        }
        else {
            HoundLogger.Storage.Account.user.error("UserInformation.retrieve: Failed to get userLastName from keychain: \(keychain.lastResultCode)")
        }
    }
    
    static func reset() {
        HoundLogger.Storage.Account.user.debug("UserInformation.reset: Resetting")
        UserInformation.userId = nil
        UserInformation.userAppAccountToken = nil
        
        // Don't remove name/email. this is important as sign in with apple only provides this once.
        //        UserInformation.userEmail
        //        UserInformation.userFirstName
        //        UserInformation.userLastName
        
        UserDefaults.standard.removeObject(forKey: Constant.Key.userId.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.userAppAccountToken.rawValue)
    }
    
    // MARK: - Properties
    
    static var userId: String?
    static var userAppAccountToken: String?
    static var userEmail: String?
    static var userFirstName: String? {
        didSet {
            guard let userFirstName else { return }
            let clampedFirstName = userFirstName.clamped(toLength: Constant.Length.User.firstName)
            guard clampedFirstName != userFirstName else { return }
            self.userFirstName = clampedFirstName
        }
    }
    static var userLastName: String? {
        didSet {
            guard let userLastName else { return }
            let clampedLastName = userLastName.clamped(toLength: Constant.Length.User.lastName)
            guard clampedLastName != userLastName else { return }
            self.userLastName = clampedLastName
        }
    }
    
    static var hasRequiredInformation: Bool {
        guard let id = userId?.trimmingCharacters(in: .whitespacesAndNewlines),
              let token = userAppAccountToken?.trimmingCharacters(in: .whitespacesAndNewlines),
              id.isEmpty == false,
              token.isEmpty == false
        else {
            return false
        }
        return true
    }

    static var isMissingFirstAndLastName: Bool {
        let trimmedFirstName = userFirstName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let trimmedLastName = userLastName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmedFirstName.isEmpty && trimmedLastName.isEmpty
    }
    
    // MARK: - Main
    
    /// Sets the UserInformation values equal to all the values found in the body. The key for the each body value must match the name of the UserConfiguration property exactly in order to be used. The value must also be able to be converted into the proper data type.
    static func setup(fromBody body: JSONResponseBody) {
        if let userId = body[Constant.Key.userId.rawValue].decodeAsString() {
            self.userId = userId
        }
        if let userAppAccountToken = body[Constant.Key.userAppAccountToken.rawValue].decodeAsString() {
            self.userAppAccountToken = userAppAccountToken
        }
        if let userEmail = body[Constant.Key.userEmail.rawValue].decodeAsString() {
            self.userEmail = userEmail
        }
        if let userFirstName = body[Constant.Key.userFirstName.rawValue].decodeAsString() {
            self.userFirstName = userFirstName.clamped(toLength: Constant.Length.User.firstName)
        }
        if let userLastName = body[Constant.Key.userLastName.rawValue].decodeAsString() {
            self.userLastName = userLastName.clamped(toLength: Constant.Length.User.lastName)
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
