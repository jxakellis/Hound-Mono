//
//  AuthRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum AuthRequest {
    static var baseURL: URL { RequestUtils.baseURL.appendingPathComponent("/auth") }

    @discardableResult static func postGoogle(
        idToken: String,
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        completionHandler: @escaping (String?, String?, ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        let body: JSONRequestBody = [Constant.Key.idToken.rawValue: .string(idToken)]
        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL.appendingPathComponent("/google"),
            body: body,
            requiresAuth: false
        ) { (result: ResponseResult<JSONResponseData>) in
            var access: String?
            var refresh: String?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let body = data.toJSONResponseBody
                    access = body[Constant.Key.accessToken.rawValue].decodeAsString()
                    refresh = body[Constant.Key.refreshToken.rawValue].decodeAsString()
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in AuthRequest.postGoogle")
                }
            }
            completionHandler(access, refresh, result.status, result.houndError)
        }
    }

    @discardableResult static func postApple(
        idToken: String,
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        completionHandler: @escaping (String?, String?, ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        // TODO API check that userIdentifier and sub (from apple) are the same. if theyre different then accounts wont link
        // TODO API need backwards compatibility from old hashed userIdentifier to new sub
        let body: JSONRequestBody = [Constant.Key.idToken.rawValue: .string(idToken)]
        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL.appendingPathComponent("apple"),
            body: body,
            requiresAuth: false
        ) { (result: ResponseResult<JSONResponseData>) in
            var access: String?
            var refresh: String?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let body = data.toJSONResponseBody
                    access = body[Constant.Key.accessToken.rawValue].decodeAsString()
                    refresh = body[Constant.Key.refreshToken.rawValue].decodeAsString()
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in AuthRequest.postApple")
                }
            }
            completionHandler(access, refresh, result.status, result.houndError)
        }
    }

    @discardableResult static func postRefresh(
        refreshToken: String,
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        completionHandler: @escaping (String?, String?, ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        let body: JSONRequestBody = [Constant.Key.refreshToken.rawValue: .string(refreshToken)]
        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL.appendingPathComponent("/refresh"),
            body: body,
            requiresAuth: false
        ) { (result: ResponseResult<JSONResponseData>) in
            var access: String?
            var refresh: String?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let body = data.toJSONResponseBody
                    access = body[Constant.Key.accessToken.rawValue].decodeAsString()
                    refresh = body[Constant.Key.refreshToken.rawValue].decodeAsString()
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in AuthRequest.postRefresh")
                }
            }
            completionHandler(access, refresh, result.status, result.houndError)
        }
    }

    @discardableResult static func postLogout(
        refreshToken: String?,
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        var body: JSONRequestBody = [:]
        if let refreshToken { body[Constant.Key.refreshToken.rawValue] = .string(refreshToken) }
        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL.appendingPathComponent("/logout"),
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
            completionHandler(result.status, result.houndError)
        }
    }

    @discardableResult static func getUserId(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        completionHandler: @escaping (String?, ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        return RequestUtils.genericGetRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL.appendingPathComponent("/userId"),
            body: [:]
        ) { (result: ResponseResult<JSONResponseData>) in
            var userId: String?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    userId = data.toJSONResponseBody[Constant.Key.id.rawValue].decodeAsString()
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in AuthRequest.getUserId")
                }
            }
            completionHandler(userId, result.status, result.houndError)
        }
    }
}
