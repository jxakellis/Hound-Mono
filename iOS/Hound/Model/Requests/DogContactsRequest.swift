//
//  DogContactsRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum DogContactsRequest {
    static var baseURL: URL { DogsRequest.baseURL.appendingPathComponent("/contacts") }
    
    private static func createBody(
        dogUUID: UUID,
        dogContacts: [DogContact]
    ) -> JSONRequestBody {
        let contactBodies = dogContacts.map { $0.createBody(dogUUID: dogUUID) }
        let body: JSONRequestBody = [Constant.Key.dogContacts.rawValue: .array(
            contactBodies.map { .object($0.compactMapValues { $0 }) }
        )]
        return body
    }
    
    private static func createBody(dogUUID: UUID, contactUUIDs: [UUID]) -> JSONRequestBody {
        var bodies: [JSONRequestBody] = []
        for contactUUID in contactUUIDs {
            var contactBody: JSONRequestBody = [:]
            contactBody[Constant.Key.dogUUID.rawValue] = .string(dogUUID.uuidString)
            contactBody[Constant.Key.contactUUID.rawValue] = .string(contactUUID.uuidString)
            bodies.append(contactBody)
        }
        let body: JSONRequestBody = [Constant.Key.dogContacts.rawValue: .array(bodies.map { .object($0.compactMapValues { $0 }) })]
        return body
    }
    
    @discardableResult static func get(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        contact: DogContact,
        completionHandler: @escaping (
            DogContact?,
            ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        return RequestUtils.genericGetRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: contact.createBody(dogUUID: dogUUID)
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                OfflineModeManager.shared.didGetNoResponse(type: .dogManagerGet)
            }
            
            guard result.status != .failureResponse else {
                completionHandler(nil, result.status, result.houndError)
                return
            }
            
            var contactsBody: [JSONResponseBody]?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let json = data.toJSONResponseBody
                    if let array = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] {
                        contactsBody = array
                    }
                    else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody {
                        contactsBody = [single]
                    }
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in DogContactsRequest.get")
                }
            }
            
            if let contactBody = contactsBody?.first {
                completionHandler(
                    DogContact(fromBody: contactBody, toOverride: contact.copy() as? DogContact),
                    result.status,
                    result.houndError
                )
                return
            }
            
            completionHandler(contact, result.status, result.houndError)
        }
    }
    
    @discardableResult static func create(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        dogContacts contactsToCreate: [DogContact],
        completionHandler: @escaping (
            [DogContact],
            ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard contactsToCreate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }
        
        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: createBody(dogUUID: dogUUID, dogContacts: contactsToCreate)
        ) { (result: ResponseResult<JSONResponseData>) in
            for contact in contactsToCreate {
                contact.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }
            
            guard result.status != .failureResponse else {
                completionHandler([], result.status, result.houndError)
                return
            }
            
            var bodies: [JSONResponseBody]?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let json = data.toJSONResponseBody
                    if let array = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] {
                        bodies = array
                    }
                    else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody {
                        bodies = [single]
                    }
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in DogContactsRequest.create")
                }
            }
            
            if let bodies = bodies {
                var createdContacts: [DogContact] = []
                for body in bodies {
                    guard let createdContact = DogContact(fromBody: body, toOverride: nil) else { continue }
                    if let original = contactsToCreate.first(where: { $0.contactUUID == createdContact.contactUUID }) {
                        original.overrideWithServerMeta(
                            contactId: createdContact.contactId,
                            contactCreated: createdContact.contactCreated,
                            contactCreatedBy: createdContact.contactCreatedBy,
                            contactLastModified: createdContact.contactLastModified,
                            contactLastModifiedBy: createdContact.contactLastModifiedBy,
                            offlineModeComponents: createdContact.offlineModeComponents
                        )
                        if original != createdContact {
                            HoundLogger.apiResponse.warning(
                                "Created contact does not match original in DogContactsRequest.create\nOriginal:\n\(HoundLogger.describe(original))\nCreated:\n\(HoundLogger.describe(createdContact))"
                            )
                        }
                    }
                    else {
                        HoundLogger.apiResponse.warning(
                            "Failed to find matching contact for created contact in DogContactsRequest.create\nCreated:\n\(HoundLogger.describe(createdContact))"
                        )
                    }
                    createdContacts.append(createdContact)
                }
                completionHandler(
                    createdContacts,
                    result.status,
                    result.houndError
                )
                return
            }
            
            completionHandler(contactsToCreate, result.status, result.houndError)
        }
    }
    
    @discardableResult static func update(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        dogContacts contactsToUpdate: [DogContact],
        completionHandler: @escaping (
            [DogContact],
            ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard contactsToUpdate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }
        
        return RequestUtils.genericPutRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: createBody(dogUUID: dogUUID, dogContacts: contactsToUpdate)
        ) { (result: ResponseResult<JSONResponseData>) in
            for contact in contactsToUpdate {
                contact.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }
            
            guard result.status != .failureResponse else {
                completionHandler([], result.status, result.houndError)
                return
            }
            
            var bodies: [JSONResponseBody]?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let json = data.toJSONResponseBody
                    if let array = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] {
                        bodies = array
                    }
                    else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody {
                        bodies = [single]
                    }
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in DogContactsRequest.update")
                }
            }
            
            if let bodies = bodies {
                var updatedContacts: [DogContact] = []
                for body in bodies {
                    guard let updatedContact = DogContact(fromBody: body, toOverride: nil) else { continue }
                    if let original = contactsToUpdate.first(where: { $0.contactUUID == updatedContact.contactUUID }) {
                        original.overrideWithServerMeta(
                            contactId: updatedContact.contactId,
                            contactCreated: updatedContact.contactCreated,
                            contactCreatedBy: updatedContact.contactCreatedBy,
                            contactLastModified: updatedContact.contactLastModified,
                            contactLastModifiedBy: updatedContact.contactLastModifiedBy,
                            offlineModeComponents: updatedContact.offlineModeComponents
                        )
                        if original != updatedContact {
                            HoundLogger.apiResponse.warning(
                                "Updated contact does not match original in DogContactsRequest.update\nOriginal:\n\(HoundLogger.describe(original))\nUpdated:\n\(HoundLogger.describe(updatedContact))"
                            )
                        }
                    }
                    else {
                        HoundLogger.apiResponse.warning(
                            "Failed to find matching contact for updated contact in DogContactsRequest.update\nUpdated:\n\(HoundLogger.describe(updatedContact))"
                        )
                    }
                    updatedContacts.append(updatedContact)
                }
                completionHandler(
                    updatedContacts,
                    result.status,
                    result.houndError
                )
                return
            }
            
            completionHandler(contactsToUpdate, result.status, result.houndError)
        }
    }
    
    @discardableResult static func delete(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        contactUUIDs: [UUID],
        completionHandler: @escaping (
            ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard contactUUIDs.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }
        
        return RequestUtils.genericDeleteRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: createBody(dogUUID: dogUUID, contactUUIDs: contactUUIDs)
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                for uuid in contactUUIDs {
                    OfflineModeManager.shared.addDeletedObjectToQueue(
                        object: OfflineModeDeletedDogContact(dogUUID: dogUUID, contactUUID: uuid, deletedDate: Date())
                    )
                }
            }
            
            guard result.status != .failureResponse else {
                completionHandler(result.status, result.houndError)
                return
            }
            
            completionHandler(result.status, result.houndError)
        }
    }
}
