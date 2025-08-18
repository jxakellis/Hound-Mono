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

        if let previousDogManagerSynchronization = LocalConfiguration.previousDogManagerSynchronization {
            components.queryItems = components.queryItems ?? []
            // if we have a previousDogManagerSynchronization that isn't equal to 1970 (the default value), then provide it as that means we have a custom value.
            components.queryItems?.append(
                URLQueryItem(
                    name: Constant.Key.previousDogManagerSynchronization.rawValue,
                    value: previousDogManagerSynchronization.ISO8601FormatWithFractionalSeconds()
                ))
        }

        guard let url = components.url else {
            completionHandler(nil, .failureResponse, nil)
            return nil
        }

        let body: JSONRequestBody = [Constant.Key.dogUUID.rawValue: .string(dog.dogUUID.uuidString)]

        return RequestUtils.genericGetRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: url,
            body: body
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
                    completionHandler(Dog(fromBody: newDogBody, dogToOverride: dog.copy() as? Dog), result.status, result.houndError)
                    return
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in DogsRequest.get(dog:)")
                }
            }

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

        if let previousDogManagerSynchronization = LocalConfiguration.previousDogManagerSynchronization {
            components.queryItems = components.queryItems ?? []
            // if we have a previousDogManagerSynchronization that isn't equal to 1970 (the default value), then provide it as that means we have a custom value.
            components.queryItems?.append(
                URLQueryItem(
                    name: Constant.Key.previousDogManagerSynchronization.rawValue,
                    value: previousDogManagerSynchronization.ISO8601FormatWithFractionalSeconds()
                ))
        }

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
                        DogManager(fromDogBodies: newDogBodies, dogManagerToOverride: dogManager.copy() as? DogManager),
                        result.status,
                        result.houndError
                    )
                    return
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in DogsRequest.get(dogManager:)")
                }
            }

            completionHandler(dogManager, result.status, result.houndError)
        }
    }

    /**
     If query is successful, automatically assigns dogId to the dog and manages local storage of dogIcon and returns (true, .successResponse)
     If query isn't successful, returns (false, .failureResponse) or (false, .noResponse)
     */
    @discardableResult static func create(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dog: Dog,
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        let body = dog.createBody()

        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
            dog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)

            guard result.status != .failureResponse else {
                completionHandler(result.status, result.houndError)
                return
            }

            if let dogIcon = dog.dogIcon {
                DogIconManager.addIcon(dogUUID: dog.dogUUID, dogIcon: dogIcon)
            }

            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope,
                   let dogId = data.toJSONResponseBody[Constant.Key.id.rawValue] as? Int {
                    dog.dogId = dogId
                    return
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in DogsRequest.create")
                }
            }

            completionHandler(result.status, result.houndError)
        }
    }

    /**
     If query is successful, automatically manages local storage of dogIcon and returns (true, .successResponse)
     If query isn't successful, returns (false, .failureResponse) or (false, .noResponse)
     */
    @discardableResult static func update(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dog: Dog,
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        let body = dog.createBody()

        return RequestUtils.genericPutRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
            dog.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)

            guard result.status != .failureResponse else {
                completionHandler(result.status, result.houndError)
                return
            }

            if let dogIcon = dog.dogIcon {
                DogIconManager.addIcon(dogUUID: dog.dogUUID, dogIcon: dogIcon)
            }

            completionHandler(result.status, result.houndError)
        }
    }

    /**
     If query is successful, automatically manages local storage of dogIcon and returns (true, .successResponse)
     If query isn't successful, returns (false, .failureResponse) or (false, .noResponse)
     */
    @discardableResult static func delete(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        let body: JSONRequestBody = [Constant.Key.dogUUID.rawValue: .string(dogUUID.uuidString)]

        return RequestUtils.genericDeleteRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body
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
