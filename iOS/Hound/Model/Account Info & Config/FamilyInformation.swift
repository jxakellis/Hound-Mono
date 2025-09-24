//
//  FamilyInformation.swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/5/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

/// Configuration that is local to the app only. If the app is reinstalled then this data should be pulled down from the cloud
final class FamilyInformation: UserDefaultPersistable {
    // MARK: - UserDefaultPersistable
    
    static func persist() {
        if let familyId {
            UserDefaults.standard.set(familyId, forKey: Constant.Key.familyId.rawValue)
        }
        else {
            HoundLogger.DataStore.Account.family.error("FamilyInformation.persist: familyId is nil, cannot persist to UserDefaults")
        }

        if let familyHeadUserId {
            UserDefaults.standard.set(familyHeadUserId, forKey: Constant.Key.familyHeadUserId.rawValue)
        }
        else {
            HoundLogger.DataStore.Account.family.error("FamilyInformation.persist: familyHeadUserId is nil, cannot persist to UserDefaults")
        }

        if let familyCode {
            UserDefaults.standard.set(familyCode, forKey: Constant.Key.familyCode.rawValue)
        }
        else {
            HoundLogger.DataStore.Account.family.error("FamilyInformation.persist: familyCode is nil, cannot persist to UserDefaults")
        }
        
        do {
            let dataPreviousFamilyMembers = try NSKeyedArchiver.archivedData(withRootObject: previousFamilyMembers, requiringSecureCoding: false)
            UserDefaults.standard.set(dataPreviousFamilyMembers, forKey: Constant.Key.previousFamilyMembers.rawValue)
        }
        catch {
            HoundLogger.DataStore.Account.family.error("FamilyInformation.persist: Failed to persist previousFamilyMembers with NSKeyedArchiver: \(error)")
        }
        do {
            let dataFamilyMembers = try NSKeyedArchiver.archivedData(withRootObject: familyMembers, requiringSecureCoding: false)
            UserDefaults.standard.set(dataFamilyMembers, forKey: Constant.Key.familyMembers.rawValue)
        }
        catch {
            HoundLogger.DataStore.Account.family.error("FamilyInformation.persist: Failed to persist familyMembers with NSKeyedArchiver: \(error)")
        }
        do {
            let dataActiveFamilySubscription = try NSKeyedArchiver.archivedData(withRootObject: familyActiveSubscription, requiringSecureCoding: false)
            UserDefaults.standard.set(dataActiveFamilySubscription, forKey: Constant.Key.familyActiveSubscription.rawValue)
        }
        catch {
            HoundLogger.DataStore.Account.family.error("FamilyInformation.persist: Failed to persist familyActiveSubscription with NSKeyedArchiver: \(error)")
        }
    }
    
    static func retrieve() {
        let familyIdValue = UserDefaults.standard.value(forKey: Constant.Key.familyId.rawValue)
        if let familyId = familyIdValue.decodeAsString() {
            FamilyInformation.familyId = familyId
        }
        else if familyIdValue != nil {
            HoundLogger.DataStore.Account.family.error("FamilyInformation.retrieve: Failed to decode familyId from UserDefaults")
        }
        else {
            HoundLogger.DataStore.Account.family.error("FamilyInformation.retrieve: No data found for familyId in UserDefaults")
        }

        let familyHeadUserIdValue = UserDefaults.standard.value(forKey: Constant.Key.familyHeadUserId.rawValue)
        if let familyHeadUserId = familyHeadUserIdValue.decodeAsString() {
            FamilyInformation.familyHeadUserId = familyHeadUserId
        }
        else if familyHeadUserIdValue != nil {
            HoundLogger.DataStore.Account.family.error("FamilyInformation.retrieve: Failed to decode familyHeadUserId from UserDefaults")
        }
        else {
            HoundLogger.DataStore.Account.family.error("FamilyInformation.retrieve: No data found for familyHeadUserId in UserDefaults")
        }

        let familyCodeValue = UserDefaults.standard.value(forKey: Constant.Key.familyCode.rawValue)
        if let familyCode = familyCodeValue.decodeAsString() {
            FamilyInformation.familyCode = familyCode.clamped(toLength: Constant.Length.Family.code)
        }
        else if familyCodeValue != nil {
            HoundLogger.DataStore.Account.family.error("FamilyInformation.retrieve: Failed to decode familyCode from UserDefaults")
        }
        else {
            HoundLogger.DataStore.Account.family.error("FamilyInformation.retrieve: No data found for familyCode in UserDefaults")
        }
        
        if let dataPreviousFamilyMembers: Data = UserDefaults.standard.data(forKey: Constant.Key.previousFamilyMembers.rawValue) {
            do {
                let unarchiver = try NSKeyedUnarchiver(forReadingFrom: dataPreviousFamilyMembers)
                unarchiver.requiresSecureCoding = false
                if let previousFamilyMembers = unarchiver.decodeObject(of: [NSArray.self, FamilyMember.self], forKey: NSKeyedArchiveRootObjectKey) as? [FamilyMember] {
                    FamilyInformation.previousFamilyMembers = previousFamilyMembers
                }
                else {
                    HoundLogger.DataStore.Account.family.error("FamilyInformation.retrieve: Failed to decode previousFamilyMembers with unarchiver")
                }
            }
            catch {
                HoundLogger.DataStore.Account.family.error("FamilyInformation.retrieve: Failed to unarchive previousFamilyMembers: \(error)")
            }
        }
        else {
            HoundLogger.DataStore.Account.family.error("FamilyInformation.retrieve: No data found for previousFamilyMembers in UserDefaults")
        }

        if let dataFamilyMembers: Data = UserDefaults.standard.data(forKey: Constant.Key.familyMembers.rawValue) {
            do {
                let unarchiver = try NSKeyedUnarchiver(forReadingFrom: dataFamilyMembers)
                unarchiver.requiresSecureCoding = false
                if let familyMembers = unarchiver.decodeObject(of: [NSArray.self, FamilyMember.self], forKey: NSKeyedArchiveRootObjectKey) as? [FamilyMember] {
                    FamilyInformation.familyMembers = familyMembers
                }
                else {
                    HoundLogger.DataStore.Account.family.error("FamilyInformation.retrieve: Failed to decode familyMembers with unarchiver")
                }
            }
            catch {
                HoundLogger.DataStore.Account.family.error("FamilyInformation.retrieve: Failed to unarchive familyMembers: \(error)")
            }
        }
        else {
            HoundLogger.DataStore.Account.family.error("FamilyInformation.retrieve: No data found for familyMembers in UserDefaults")
        }

        if let dataFamilyActiveSubscription: Data = UserDefaults.standard.data(forKey: Constant.Key.familyActiveSubscription.rawValue) {
            do {
                let unarchiver = try NSKeyedUnarchiver(forReadingFrom: dataFamilyActiveSubscription)
                unarchiver.requiresSecureCoding = false
                if let familyActiveSubscription = unarchiver.decodeObject(of: Subscription.self, forKey: NSKeyedArchiveRootObjectKey) {
                    // The familyActiveSubscription should always have isActive true. However, decodeBool might decode it as false if no key exists for that value.
                    familyActiveSubscription.isActive = true
                    FamilyInformation.addFamilySubscription(subscription: familyActiveSubscription)
                }
                else {
                    HoundLogger.DataStore.Account.family.error("FamilyInformation.retrieve: Failed to decode familyActiveSubscription with unarchiver")
                }
            }
            catch {
                HoundLogger.DataStore.Account.family.error("FamilyInformation.retrieve: Failed to unarchive familyActiveSubscription: \(error)")
            }
        }
        else {
            HoundLogger.DataStore.Account.family.error("FamilyInformation.retrieve: No data found for familyActiveSubscription in UserDefaults")
        }
    }
    
    static func reset() {
        HoundLogger.DataStore.Account.family.debug("FamilyInformation.reset: Resetting")
        familyId = nil
        familyHeadUserId = nil
        familyCode = nil
        previousFamilyMembers.removeAll()
        familyMembers.removeAll()
        familySubscriptions.removeAll()
        
        UserDefaults.standard.removeObject(forKey: Constant.Key.familyId.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.familyHeadUserId.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.familyCode.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.previousFamilyMembers.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.familyMembers.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.familyActiveSubscription.rawValue)
    }
    
    // MARK: - Properties
    
    private(set) static var familyId: String?
    private(set) static var familyHeadUserId: String?
    private(set) static var familyCode: String? {
        didSet {
            guard let familyCode else { return }
            let clampedFamilyCode = familyCode.clamped(toLength: Constant.Length.Family.code)
            guard clampedFamilyCode != familyCode else { return }
            FamilyInformation.familyCode = clampedFamilyCode
        }
    }
    private(set) static var previousFamilyMembers: [FamilyMember] = []
    private(set) static var familyMembers: [FamilyMember] = []
    
    private(set) static var familySubscriptions: [Subscription] = []
    
    static var hasRequiredInformation: Bool {
        guard let familyId,
                let familyHeadUserId,
              let familyCode else {
            return false
        }
        
        guard !familyId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                !familyHeadUserId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !familyCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return false
        }
              
        guard !familyMembers.isEmpty else {
            return false
        }
        
        return true
    }
    
    // MARK: - Main
    
    /// Sets the FamilyInformation values equal to all the values found in the fromBody. The key for the each fromBody value must match the name of the FamilyInformation property exactly in order to be used. The value must also be able to be converted into the proper data type.
    static func setup(fromBody: JSONResponseBody) {
        let oldUserIds = Set(familyMembers.map { $0.userId })
        if let familyId = fromBody[Constant.Key.familyId.rawValue].decodeAsString() {
            self.familyId = familyId
        }
        if let familyHeadUserId = fromBody[Constant.Key.familyHeadUserId.rawValue].decodeAsString() {
            self.familyHeadUserId = familyHeadUserId
        }
        if let familyCode = fromBody[Constant.Key.familyCode.rawValue].decodeAsString() {
            self.familyCode = familyCode.clamped(toLength: Constant.Length.Family.code)
        }
        if let familyMembersBody = fromBody[Constant.Key.familyMembers.rawValue] as? [JSONResponseBody] {
            familyMembers.removeAll()
            // get individual bodies for members
            for familyMemberBody in familyMembersBody {
                // convert fromBody into family member
                familyMembers.append(FamilyMember(fromBody: familyMemberBody))
            }
            
            familyMembers.sort(by: { $0 <= $1 })
        }
        if let previousFamilyMembersBody = fromBody[Constant.Key.previousFamilyMembers.rawValue] as? [JSONResponseBody] {
            previousFamilyMembers.removeAll()
            
            // get individual bodies for previous family members
            for previousFamilyMemberBody in previousFamilyMembersBody {
                // convert fromBody into family member; a previousFamilyMember can't be a family head so pass nil
                previousFamilyMembers.append(FamilyMember(fromBody: previousFamilyMemberBody))
            }
            
            previousFamilyMembers.sort(by: { $0 <= $1 })
        }
        if let familyActiveSubscriptionBody = fromBody[Constant.Key.familyActiveSubscription.rawValue] as? JSONResponseBody {
            let familyActiveSubscription = Subscription(fromBody: familyActiveSubscriptionBody)
            addFamilySubscription(subscription: familyActiveSubscription)
        }
        
        let newUserIds = Set(familyMembers.map { $0.userId })
        let added = newUserIds.subtracting(oldUserIds)
        let removed = oldUserIds.subtracting(newUserIds)
        updateRemindersForFamilyMemberChanges(addedUserIds: added, removedUserIds: removed)
    }
    
    // MARK: - Computed Properties
    
    static var familyActiveSubscription: Subscription {
        let potentialSubscription = familySubscriptions.first { subscription in
            subscription.isActive
        }
        
        return potentialSubscription ?? Subscription.Default.subscription
    }
    
    // MARK: - Functions
    
    static func findFamilyMember(userId: String?) -> FamilyMember? {
        guard let userId else {
            return nil
        }
        
        let matchingFamilyMember: FamilyMember? = FamilyInformation.familyMembers.first { familyMember in
            familyMember.userId == userId
        } ?? FamilyInformation.previousFamilyMembers.first(where: { previousFamilyMember in
            previousFamilyMember.userId == userId
        })
        
        return matchingFamilyMember
    }
    
    static func addFamilySubscription(subscription: Subscription) {
        // Remove any transactions that match the transactionId
        familySubscriptions.removeAll { existingSubscription in
            existingSubscription.transactionId == subscription.transactionId
        }
        
        if subscription.isActive {
            // There can only be one active subscription, so remove tag from others
            for existingSubscription in familySubscriptions {
                existingSubscription.isActive = false
            }
            // Active subscription goes at the beginning
            familySubscriptions.insert(subscription, at: 0)
        }
        else {
            // Other subscriptions go at the end
            familySubscriptions.append(subscription)
        }
    }
    
    static func clearAllFamilySubscriptions() {
        familySubscriptions.removeAll()
    }
    
    private static func updateRemindersForFamilyMemberChanges(addedUserIds: Set<String>, removedUserIds: Set<String>) {
        guard let dogManager = LocalConfiguration.globalDogManager else { return }
        for dog in dogManager.dogs {
            for reminder in dog.reminderManager.dogReminders {
                var recipients = Set(reminder.reminderRecipientUserIds)
                recipients.formUnion(addedUserIds)
                recipients.subtract(removedUserIds)
                reminder.reminderRecipientUserIds = Array(recipients)
            }
        }
    }
}
