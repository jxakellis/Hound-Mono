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
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        RequestUtils.genericGetRequest(
            url: baseURL,
            body: [:],
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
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
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in UserRequest.get")
                }
            }

            completionHandler(result.status, result.houndError)
        }
    }

    @discardableResult static func create(
        additionalBody: JSONRequestBody? = nil,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .ignore,
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        let body = UserConfiguration.createBody(addingOntoBody: UserInformation.createBody(addingOntoBody: additionalBody))

        return RequestUtils.genericPostRequest(
            url: baseURL,
            body: body,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope, let id = data.toJSONResponseBody[Constant.Key.id.rawValue].decodeAsString() {
                    UserInformation.userId = id
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in UserRequest.create")
                }
            }

            completionHandler(result.status, result.houndError)
        }
    }

    @discardableResult static func update(
        body: JSONRequestBody,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        RequestUtils.genericPutRequest(
            url: baseURL,
            body: body,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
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

    @discardableResult static func updateProfile(
        firstName: String?,
        lastName: String?,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, String?, String?, HoundError?) -> Void
    ) -> Progress? {
        var body: JSONRequestBody = [:]
        if let firstName {
            body[Constant.Key.userFirstName.rawValue] = .string(firstName)
        }
        if let lastName {
            body[Constant.Key.userLastName.rawValue] = .string(lastName)
        }

        return RequestUtils.genericPutRequest(
            url: baseURL.appendingPathComponent("profile"),
            body: body,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            var resolvedFirstName = firstName
            var resolvedLastName = lastName

            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let responseBody = data.toJSONResponseBody
                    if let responseFirstName = responseBody[Constant.Key.userFirstName.rawValue].decodeAsString() {
                        resolvedFirstName = responseFirstName
                    }
                    if let responseLastName = responseBody[Constant.Key.userLastName.rawValue].decodeAsString() {
                        resolvedLastName = responseLastName
                    }
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in UserRequest.updateProfile")
                }

                if let updatedFirstName = resolvedFirstName {
                    UserInformation.userFirstName = updatedFirstName
                }
                if let updatedLastName = resolvedLastName {
                    UserInformation.userLastName = updatedLastName
                }
                if resolvedFirstName != nil || resolvedLastName != nil {
                    UserInformation.persistNames()
                }
            }

            completionHandler(result.status, resolvedFirstName, resolvedLastName, result.houndError)
        }
    }

    @discardableResult static func delete(
        body: JSONRequestBody = [:],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        RequestUtils.genericDeleteRequest(
            url: baseURL,
            body: body,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            if result.status == .successResponse {
                PersistenceManager.clearStorageToReloginToAccount()
            }

            completionHandler(result.status, result.houndError)
        }
    }
}
