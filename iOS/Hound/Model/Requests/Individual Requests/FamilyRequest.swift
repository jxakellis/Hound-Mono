//
//  FamilyRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/3/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum FamilyRequest {
    static var baseURL: URL { UserRequest.baseURL.appendingPathComponent("/family") }

    @discardableResult static func get(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        authFailureBehavior: AuthFailureHandlingBehavior = .automatic,
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        return RequestUtils.genericGetRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: [:],
            authFailureBehavior: authFailureBehavior
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                OfflineModeManager.shared.didGetNoResponse(type: .familyRequestGet)
            }

            guard result.status != .failureResponse else {
                completionHandler(result.status, result.houndError)
                return
            }

            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope, let row = data.toJSONResponseBody[Constant.Key.row.rawValue] as? JSONResponseBody {
                    FamilyInformation.setup(fromBody: row)
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in FamilyRequest.get")
                }
            }

            completionHandler(result.status, result.houndError)
        }
    }

    @discardableResult static func create(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: [:]
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .successResponse {
                PersistenceManager.clearStorageToRejoinFamily()
            }
            completionHandler(result.status, result.houndError)
        }
    }

    @discardableResult static func update(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        body: JSONRequestBody,
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        let attemptingToJoinFamily = body[Constant.Key.familyCode.rawValue] != nil

        return RequestUtils.genericPutRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .successResponse {
                if attemptingToJoinFamily {
                    // User successfully joined a new family
                    // Must reset for new family (it's not guaranteed clearStorageToRejoinFamily was called if they were in a family before but now aren't, e.g. they were kicked)
                    PersistenceManager.clearStorageToRejoinFamily()
                }
            }
            completionHandler(result.status, result.houndError)
        }
    }

    @discardableResult static func delete(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        body: JSONRequestBody = [:],
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        RequestUtils.genericDeleteRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .successResponse {
                PersistenceManager.clearStorageToRejoinFamily()
            }
            completionHandler(result.status, result.houndError)
        }
    }
}
