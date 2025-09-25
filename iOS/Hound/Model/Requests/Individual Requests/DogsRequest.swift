//
//  DogsRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/28/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum DogsRequest {
    static var baseURL: URL { FamilyRequest.baseURL.appendingPathComponent("/dogs") }
    
    private static func appendPreviousSyncIfNeeded(to components: inout URLComponents) {
        guard let previousDogManagerSynchronization = LocalConfiguration.previousDogManagerSynchronization else {
            return
        }
        
        components.queryItems = components.queryItems ?? []
        // if we have a previousDogManagerSynchronization that isn't equal to 1970 (the default value), then provide it as that means we have a custom value.
        components.queryItems?.append(
            URLQueryItem(
                name: Constant.Key.previousDogManagerSynchronization.rawValue,
                value: previousDogManagerSynchronization.ISO8601FormatWithFractionalSeconds()
            ))
    }

    @discardableResult static func get(
        dog: Dog,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (Dog?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            completionHandler(nil, .failureResponse, nil)
            return nil
        }

        appendPreviousSyncIfNeeded(to: &components)

        guard let url = components.url else {
            completionHandler(nil, .failureResponse, nil)
            return nil
        }

        return RequestUtils.genericGetRequest(
            url: url,
            body: [Constant.Key.dogUUID.rawValue: .string(dog.dogUUID.uuidString)],
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                OfflineModeManager.shared.didGetNoResponse(type: .dogManagerGet)
            }

            guard result.status != .failureResponse else {
                completionHandler(nil, result.status, result.houndError)
                return
            }

            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope,
                   let newDogBody = data.toJSONResponseBody[Constant.Key.row.rawValue] as? JSONResponseBody {

                    // DONT OVERRIDE PREVIOUSDOGMANAGER SYNC BC THIS IS JUST ONE DOG (NOT WHOLE DOG MANAGER)

                    let status = result.status
                    let houndError = result.houndError
                    DispatchQueue.global(qos: .userInitiated).async {
                        autoreleasepool {
                            let parsedDog = Dog(
                                fromBody: newDogBody,
                                toOverride: dog.copy() as? Dog
                            )
                            DispatchQueue.main.async {
                                guard let parsedDog else {
                                    HoundLogger.apiResponseDecoding.warning("Failed to create dog from body in DogsRequest.get(dog:)")
                                    completionHandler(dog, status, houndError)
                                    return
                                }

                                completionHandler(parsedDog, status, houndError)
                            }
                        }
                    }
                    return
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in DogsRequest.get(dog:)")
                }
            }

            // pass back for offline mode
            completionHandler(dog, result.status, result.houndError)
        }
    }

    @discardableResult static func get(
        dogManager: DogManager,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (DogManager?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            completionHandler(nil, .failureResponse, nil)
            return nil
        }

        appendPreviousSyncIfNeeded(to: &components)

        guard let url = components.url else {
            completionHandler(nil, .failureResponse, nil)
            return nil
        }

        let potentialNewDogManagerSync = Date()
        
        return RequestUtils.genericGetRequest(
            url: url,
            body: [:],
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                OfflineModeManager.shared.didGetNoResponse(type: .dogManagerGet)
            }

            guard result.status != .failureResponse else {
                completionHandler(nil, result.status, result.houndError)
                return
            }

            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope,
                   let newDogBodies = data.toJSONResponseBody[Constant.Key.rows.rawValue] as? [JSONResponseBody] {
                    LocalConfiguration.previousDogManagerSynchronization = potentialNewDogManagerSync
                    let status = result.status
                    let houndError = result.houndError
                    DispatchQueue.global(qos: .userInitiated).async {
                        autoreleasepool {
                            let parsedDogManager = DogManager(
                                fromBody: newDogBodies,
                                toOverride: dogManager.copy() as? DogManager
                            )
                            DispatchQueue.main.async {
                                guard let parsedDogManager else {
                                    HoundLogger.apiResponseDecoding.warning("Failed to create dogManager from bodies in DogsRequest.get(dogManager:)")
                                    completionHandler(dogManager, status, houndError)
                                    return
                                }

                                completionHandler(parsedDogManager, status, houndError)
                            }
                        }
                    }
                    return
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in DogsRequest.get(dogManager:)")
                }
            }

            // pass back for offline mode
            completionHandler(dogManager, result.status, result.houndError)
        }
    }

    @discardableResult static func create(
        dog dogToCreate: Dog,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (Dog?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        return RequestUtils.genericPostRequest(
            url: baseURL,
            body: dogToCreate.createBody(),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            dogToCreate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)

            guard result.status != .failureResponse else {
                completionHandler(nil, result.status, result.houndError)
                return
            }

            if let dogIcon = dogToCreate.dogIcon {
                DogIconManager.shared.addIcon(dogUUID: dogToCreate.dogUUID, dogIcon: dogIcon)
            }
            
            var bodies: [JSONResponseBody]?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let json = data.toJSONResponseBody
                    if let arr = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] { bodies = arr }
 else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody { bodies = [single] }
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in DogsRequest.create")
                }
            }

            if let body = bodies?.first {
                // normally exclude toOverride as we receieve the whole thing back from the server, however this would delete our logs/reminders/etc bc we only get the dog here
                guard let createdDog = Dog(fromBody: body, toOverride: dogToCreate) else {
                    HoundLogger.apiResponse.warning("Failed to create dog from body in DogsRequest.create")
                    completionHandler(nil, result.status, result.houndError)
                    return
                }
                dogToCreate.overrideWithServerMeta(
                    dogId: createdDog.dogId,
                    dogCreated: createdDog.dogCreated,
                    dogCreatedBy: createdDog.dogCreatedBy,
                    dogLastModified: createdDog.dogLastModified,
                    dogLastModifiedBy: createdDog.dogLastModifiedBy,
                    offlineModeComponents: createdDog.offlineModeComponents,
                    serverDogBirthday: createdDog.dogBirthday
                )
                createdDog.dogIcon = dogToCreate.dogIcon
                if dogToCreate != createdDog {
                    HoundLogger.apiResponse.warning(
                        "Created dog does not match original in DogsRequest.create\nOriginal:\n\(HoundLogger.describe(dogToCreate))\nCreated:\n\(HoundLogger.describe(createdDog))"
                    )
                }
                completionHandler(
                    createdDog,
                    result.status,
                    result.houndError
                )
                return
            }

            // pass back for offline mode
            completionHandler(dogToCreate, result.status, result.houndError)
        }
    }

    @discardableResult static func update(
        dog dogToUpdate: Dog,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (Dog?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        return RequestUtils.genericPutRequest(
            url: baseURL,
            body: dogToUpdate.createBody(),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            dogToUpdate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)

            guard result.status != .failureResponse else {
                completionHandler(nil, result.status, result.houndError)
                return
            }

            if let dogIcon = dogToUpdate.dogIcon {
                DogIconManager.shared.addIcon(dogUUID: dogToUpdate.dogUUID, dogIcon: dogIcon)
            }
            
            var bodies: [JSONResponseBody]?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let json = data.toJSONResponseBody
                    if let arr = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] { bodies = arr }
 else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody { bodies = [single] }
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in DogsRequest.update")
                }
            }
            
            if let body = bodies?.first {
                // normally exclude toOverride as we receieve the whole thing back from the server, however this would delete our logs/reminders/etc bc we only get the dog here
                guard let updatedDog = Dog(fromBody: body, toOverride: dogToUpdate) else {
                    HoundLogger.apiResponse.warning("Failed to create dog from body in DogsRequest.update")
                    completionHandler(nil, result.status, result.houndError)
                    return
                }
                dogToUpdate.overrideWithServerMeta(
                    dogId: updatedDog.dogId,
                    dogCreated: updatedDog.dogCreated,
                    dogCreatedBy: updatedDog.dogCreatedBy,
                    dogLastModified: updatedDog.dogLastModified,
                    dogLastModifiedBy: updatedDog.dogLastModifiedBy,
                    offlineModeComponents: updatedDog.offlineModeComponents,
                    serverDogBirthday: updatedDog.dogBirthday
                )
                updatedDog.dogIcon = dogToUpdate.dogIcon
                if dogToUpdate != updatedDog {
                    HoundLogger.apiResponse.warning(
                        "Updated dog does not match original in DogsRequest.update\nOriginal:\n\(HoundLogger.describe(dogToUpdate))\nUpdated:\n\(HoundLogger.describe(updatedDog))"
                    )
                }
                completionHandler(
                    updatedDog,
                    result.status,
                    result.houndError
                )
                return
            }

            // pass back for offline mode
            completionHandler(dogToUpdate, result.status, result.houndError)
        }
    }

    @discardableResult static func delete(
        dogUUID: UUID,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        return RequestUtils.genericDeleteRequest(
            url: baseURL,
            body: [Constant.Key.dogUUID.rawValue: .string(dogUUID.uuidString)],
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                OfflineModeManager.shared.addDeletedObjectToQueue(object: OfflineModeDeletedDog(dogUUID: dogUUID, deletedDate: Date()))
            }

            guard result.status != .failureResponse else {
                completionHandler(result.status, result.houndError)
                return
            }

            DogIconManager.shared.removeIcon(dogUUID: dogUUID)

            completionHandler(result.status, result.houndError)
        }
    }
}
