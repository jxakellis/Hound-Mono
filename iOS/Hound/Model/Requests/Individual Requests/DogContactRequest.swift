//
//  DogContactRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum DogContactRequest {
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
        let bodies: [JSONRequestBody] = contactUUIDs.map { contactUUID in
            var contactBody: JSONRequestBody = [:]
            contactBody[Constant.Key.dogUUID.rawValue] = .string(dogUUID.uuidString)
            contactBody[Constant.Key.contactUUID.rawValue] = .string(contactUUID.uuidString)
            return contactBody
        }
        let body: JSONRequestBody = [Constant.Key.dogContacts.rawValue: .array(bodies.map { .object($0.compactMapValues { $0 }) })]
        return body
    }
    
    @discardableResult static func get(
        dogUUID: UUID,
        contact: DogContact,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (
            DogContact?,
            RequestUtils.ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        return RequestUtils.genericGetRequest(
            url: baseURL,
            body: contact.createBody(dogUUID: dogUUID),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                OfflineModeManager.shared.didGetNoResponse(type: .dogManagerGet)
            }

            let status = result.status
            let houndError = result.houndError
            let completeOnMain: (DogContact?) -> Void = { parsedContact in
                completionHandler(parsedContact, status, houndError)
            }

            guard status != .failureResponse else {
                DispatchQueue.main.async {
                    completeOnMain(nil)
                }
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
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in DogContactRequest.get")
                }
            }

            if let contactBody = contactsBody?.first {
                DispatchQueue.global(qos: .userInitiated).async {
                    autoreleasepool {
                        let parsedContact = DogContact(fromBody: contactBody, toOverride: contact.copy() as? DogContact)
                        DispatchQueue.main.async {
                            completeOnMain(parsedContact)
                        }
                    }
                }
                return
            }

            DispatchQueue.main.async {
                completeOnMain(contact)
            }
        }
    }
    
    private static func createBatch(
        dogUUID: UUID,
        dogContacts contactsToCreate: [DogContact],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (
            [DogContact],
            RequestUtils.ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard contactsToCreate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }
        
        return RequestUtils.genericPostRequest(
            url: baseURL,
            body: createBody(dogUUID: dogUUID, dogContacts: contactsToCreate),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            for contact in contactsToCreate {
                contact.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }

            let status = result.status
            let houndError = result.houndError
            let completeOnMain: ([DogContact]) -> Void = { parsedContacts in
                completionHandler(parsedContacts, status, houndError)
            }

            guard status != .failureResponse else {
                DispatchQueue.main.async {
                    completeOnMain([])
                }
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
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in DogContactRequest.create")
                }
            }

            if let bodies {
                DispatchQueue.global(qos: .userInitiated).async {
                    autoreleasepool {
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
                                        "Created contact does not match original in DogContactRequest.create\nOriginal:\n\(HoundLogger.describe(original))\nCreated:\n\(HoundLogger.describe(createdContact))"
                                    )
                                }
                            }
                            else {
                                HoundLogger.apiResponse.warning(
                                    "Failed to find matching contact for created contact in DogContactRequest.create\nCreated:\n\(HoundLogger.describe(createdContact))"
                                )
                            }
                            createdContacts.append(createdContact)
                        }
                        DispatchQueue.main.async {
                            completeOnMain(createdContacts)
                        }
                    }
                }
                return
            }

            DispatchQueue.main.async {
                completeOnMain(contactsToCreate)
            }
        }
    }

    @discardableResult static func create(
        dogUUID: UUID,
        dogContacts contactsToCreate: [DogContact],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (
            [DogContact],
            RequestUtils.ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard contactsToCreate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestBatcher.process(
            items: contactsToCreate,
            limit: Constant.Limit.mutationObjectsPerRequest,
            send: { batch, completion in
                createBatch(
                    dogUUID: dogUUID,
                    dogContacts: batch,
                    errorAlert: errorAlert,
                    sourceFunction: sourceFunction,
                    authBehavior: authBehavior,
                    completionHandler: completion
                )
            },
            completion: completionHandler
        )
    }

    private static func updateBatch(
        dogUUID: UUID,
        dogContacts contactsToUpdate: [DogContact],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (
            [DogContact],
            RequestUtils.ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard contactsToUpdate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }
        
        return RequestUtils.genericPutRequest(
            url: baseURL,
            body: createBody(dogUUID: dogUUID, dogContacts: contactsToUpdate),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            for contact in contactsToUpdate {
                contact.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }

            let status = result.status
            let houndError = result.houndError
            let completeOnMain: ([DogContact]) -> Void = { parsedContacts in
                completionHandler(parsedContacts, status, houndError)
            }

            guard status != .failureResponse else {
                DispatchQueue.main.async {
                    completeOnMain([])
                }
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
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in DogContactRequest.update")
                }
            }

            if let bodies {
                DispatchQueue.global(qos: .userInitiated).async {
                    autoreleasepool {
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
                                        "Updated contact does not match original in DogContactRequest.update\nOriginal:\n\(HoundLogger.describe(original))\nUpdated:\n\(HoundLogger.describe(updatedContact))"
                                    )
                                }
                            }
                            else {
                                HoundLogger.apiResponse.warning(
                                    "Failed to find matching contact for updated contact in DogContactRequest.update\nUpdated:\n\(HoundLogger.describe(updatedContact))"
                                )
                            }
                            updatedContacts.append(updatedContact)
                        }
                        DispatchQueue.main.async {
                            completeOnMain(updatedContacts)
                        }
                    }
                }
                return
            }

            DispatchQueue.main.async {
                completeOnMain(contactsToUpdate)
            }
        }
    }

    @discardableResult static func update(
        dogUUID: UUID,
        dogContacts contactsToUpdate: [DogContact],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (
            [DogContact],
            RequestUtils.ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard contactsToUpdate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestBatcher.process(
            items: contactsToUpdate,
            limit: Constant.Limit.mutationObjectsPerRequest,
            send: { batch, completion in
                updateBatch(
                    dogUUID: dogUUID,
                    dogContacts: batch,
                    errorAlert: errorAlert,
                    sourceFunction: sourceFunction,
                    authBehavior: authBehavior,
                    completionHandler: completion
                )
            },
            completion: completionHandler
        )
    }

    private static func deleteBatch(
        dogUUID: UUID,
        contactUUIDs: [UUID],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (
            RequestUtils.ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard contactUUIDs.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }
        
        return RequestUtils.genericDeleteRequest(
            url: baseURL,
            body: createBody(dogUUID: dogUUID, contactUUIDs: contactUUIDs),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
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

    @discardableResult static func delete(
        dogUUID: UUID,
        contactUUIDs: [UUID],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (
            RequestUtils.ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard contactUUIDs.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }

        return RequestBatcher.processStatuses(
            items: contactUUIDs,
            limit: Constant.Limit.mutationObjectsPerRequest,
            send: { batch, completion in
                deleteBatch(
                    dogUUID: dogUUID,
                    contactUUIDs: batch,
                    errorAlert: errorAlert,
                    sourceFunction: sourceFunction,
                    authBehavior: authBehavior,
                    completionHandler: completion
                )
            },
            completion: completionHandler
        )
    }
}
