//
//  UserRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/28/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum UserRequest {
    static var baseURL: URL { RequestUtils.baseURL.appendingPathComponent("/user") }

    @discardableResult static func get(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        authFailureBehavior: AuthFailureHandlingBehavior = .automatic,
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        RequestUtils.genericGetRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: [:],
            authFailureBehavior: authFailureBehavior
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                OfflineModeManager.shared.didGetNoResponse(type: .userRequestGet)
            }

            guard result.status != .failureResponse else {
                completionHandler(result.status, result.houndError)
                return
            }

            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope, let row = data.toJSONResponseBody[Constant.Key.row.rawValue] as? JSONResponseBody {
                    UserInformation.setup(fromBody: row)
                    UserConfiguration.setup(fromBody: row)
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in UserRequest.get")
                }
            }

            completionHandler(result.status, result.houndError)
        }
    }

    @discardableResult static func create(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        authFailureBehavior: AuthFailureHandlingBehavior = .automatic,
        additionalBody: JSONRequestBody? = nil,
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        let body = UserConfiguration.createBody(addingOntoBody: UserInformation.createBody(addingOntoBody: additionalBody))

        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body,
            requiresAuth: false,
            authFailureBehavior: authFailureBehavior
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope, let id = data.toJSONResponseBody[Constant.Key.id.rawValue].decodeAsString() {
                    UserInformation.userId = id
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in UserRequest.create")
                }
            }

            completionHandler(result.status, result.houndError)
        }
    }

    @discardableResult static func update(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        body: JSONRequestBody,
        authFailureBehavior: AuthFailureHandlingBehavior = .automatic,
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        RequestUtils.genericPutRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body,
            authFailureBehavior: authFailureBehavior
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                OfflineModeManager.shared.didGetNoResponse(type: .userRequestUpdate)
            }

            guard result.status != .failureResponse else {
                completionHandler(result.status, result.houndError)
                return
            }

            completionHandler(result.status, result.houndError)
        }
    }

    @discardableResult static func delete(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        body: JSONRequestBody = [:],
        authFailureBehavior: AuthFailureHandlingBehavior = .automatic,
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        RequestUtils.genericDeleteRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body,
            authFailureBehavior: authFailureBehavior
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .successResponse {
                PersistenceManager.clearStorageToReloginToAccount()
            }

            completionHandler(result.status, result.houndError)
        }
    }
}
