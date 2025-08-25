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
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dog: Dog,
        completionHandler: @escaping (Dog?, ResponseStatusType, HoundError?) -> Void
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
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: url,
            body: [Constant.Key.dogUUID.rawValue: .string(dog.dogUUID.uuidString)]
        ) { (result: ResponseResult<JSONResponseData>) in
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
                    completionHandler(Dog(fromBody: newDogBody, toOverride: dog.copy() as? Dog), result.status, result.houndError)
                    return
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in DogsRequest.get(dog:)")
                }
            }

            // we have a success or no response, so possibly in offline mode. return original object so caller can still proceed. offline manager will solve things later
            completionHandler(dog, result.status, result.houndError)
        }
    }

    @discardableResult static func get(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogManager: DogManager,
        completionHandler: @escaping (DogManager?, ResponseStatusType, HoundError?) -> Void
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
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: url,
            body: [:]
        ) { (result: ResponseResult<JSONResponseData>) in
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
                    completionHandler(
                        DogManager(fromBody: newDogBodies, toOverride: dogManager.copy() as? DogManager),
                        result.status,
                        result.houndError
                    )
                    return
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in DogsRequest.get(dogManager:)")
                }
            }

            // we have a success or no response, so possibly in offline mode. return original object so caller can still proceed. offline manager will solve things later
            completionHandler(dogManager, result.status, result.houndError)
        }
    }

    @discardableResult static func create(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dog dogToCreate: Dog,
        completionHandler: @escaping (Dog?, ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: dogToCreate.createBody()
        ) { (result: ResponseResult<JSONResponseData>) in
            dogToCreate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)

            guard result.status != .failureResponse else {
                completionHandler(nil, result.status, result.houndError)
                return
            }

            if let dogIcon = dogToCreate.dogIcon {
                DogIconManager.addIcon(dogUUID: dogToCreate.dogUUID, dogIcon: dogIcon)
            }
            
            var bodies: [JSONResponseBody]?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let json = data.toJSONResponseBody
                    if let arr = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] { bodies = arr }
 else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody { bodies = [single] }
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in DogsRequest.create")
                }
            }

            if let body = bodies?.first {
                // TODO API assign id generated by server, then check if original object equals the object created by the server (note some values like createdDate/modifiedDate will be set custom by the server, so we need to override those locally as well)
                let createdDog = Dog(fromBody: body, toOverride: dogToCreate.copy() as? Dog)
                createdDog?.dogIcon = dogToCreate.dogIcon
                
                if createdDog == nil {
                    HoundLogger.apiResponse.warning("Failed to create dog from body in DogsRequest.create")
                }
                completionHandler(
                    createdDog,
                    result.status,
                    result.houndError
                )
                return
            }

            completionHandler(nil, result.status, result.houndError)
        }
    }

    @discardableResult static func update(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dog dogToUpdate: Dog,
        completionHandler: @escaping (Dog?, ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        return RequestUtils.genericPutRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: dogToUpdate.createBody()
        ) { (result: ResponseResult<JSONResponseData>) in
            dogToUpdate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)

            guard result.status != .failureResponse else {
                completionHandler(nil, result.status, result.houndError)
                return
            }

            if let dogIcon = dogToUpdate.dogIcon {
                DogIconManager.addIcon(dogUUID: dogToUpdate.dogUUID, dogIcon: dogIcon)
            }
            
            var bodies: [JSONResponseBody]?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let json = data.toJSONResponseBody
                    if let arr = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] { bodies = arr }
 else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody { bodies = [single] }
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in DogsRequest.update")
                }
            }
            
            if let body = bodies?.first {
                // TODO API check if original object equals the object created by the server (note some values like createdDate/modifiedDate will be set custom by the server, so we need to override those locally as well)
                let updatedDog = Dog(fromBody: body, toOverride: dogToUpdate.copy() as? Dog)
                updatedDog?.dogIcon = dogToUpdate.dogIcon
                if updatedDog == nil {
                    HoundLogger.apiResponse.warning("Failed to create dog from body in DogsRequest.update")
                }
                completionHandler(
                    updatedDog,
                    result.status,
                    result.houndError
                )
                return
            }

            completionHandler(nil, result.status, result.houndError)
        }
    }

    @discardableResult static func delete(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        return RequestUtils.genericDeleteRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: [Constant.Key.dogUUID.rawValue: .string(dogUUID.uuidString)]
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                OfflineModeManager.shared.addDeletedObjectToQueue(object: OfflineModeDeletedDog(dogUUID: dogUUID, deletedDate: Date()))
            }

            guard result.status != .failureResponse else {
                completionHandler(result.status, result.houndError)
                return
            }

            DogIconManager.removeIcon(dogUUID: dogUUID)

            completionHandler(result.status, result.houndError)
        }
    }
}
