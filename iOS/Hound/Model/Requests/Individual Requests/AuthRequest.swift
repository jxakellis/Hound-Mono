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
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .ignore,
        completionHandler: @escaping (String?, String?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        let body: JSONRequestBody = [Constant.Key.idToken.rawValue: .string(idToken)]
        return RequestUtils.genericPostRequest(
            url: baseURL.appendingPathComponent("/google"),
            body: body,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            var access: String?
            var refresh: String?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let body = data.toJSONResponseBody
                    access = body[Constant.Key.accessToken.rawValue].decodeAsString()
                    refresh = body[Constant.Key.refreshToken.rawValue].decodeAsString()
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in AuthRequest.postGoogle")
                }
            }
            completionHandler(access, refresh, result.status, result.houndError)
        }
    }

    @discardableResult static func postApple(
        idToken: String,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .ignore,
        completionHandler: @escaping (String?, String?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {

        let body: JSONRequestBody = [Constant.Key.idToken.rawValue: .string(idToken)]
        return RequestUtils.genericPostRequest(
            url: baseURL.appendingPathComponent("apple"),
            body: body,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            var access: String?
            var refresh: String?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let body = data.toJSONResponseBody
                    access = body[Constant.Key.accessToken.rawValue].decodeAsString()
                    refresh = body[Constant.Key.refreshToken.rawValue].decodeAsString()
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in AuthRequest.postApple")
                }
            }
            completionHandler(access, refresh, result.status, result.houndError)
        }
    }

//    @discardableResult static func postFacebook(
//        accessToken: String,
//        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
//        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
//        authBehavior: RequestUtils.RequestAuthType = .ignore,
//        completionHandler: @escaping (String?, String?, RequestUtils.ResponseStatusType, HoundError?) -> Void
//    ) -> Progress? {
//        let body: JSONRequestBody = [Constant.Key.idToken.rawValue: .string(accessToken)]
//        return RequestUtils.genericPostRequest(
//            url: baseURL.appendingPathComponent("facebook"),
//            body: body,
//            errorAlert: errorAlert,
//            sourceFunction: sourceFunction,
//            authBehavior: authBehavior
//        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
//            var access: String?
//            var refresh: String?
//            if result.status == .successResponse {
//                if case let .success(_, data)? = result.envelope {
//                    let body = data.toJSONResponseBody
//                    access = body[Constant.Key.accessToken.rawValue].decodeAsString()
//                    refresh = body[Constant.Key.refreshToken.rawValue].decodeAsString()
//                }
//                else {
//                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in AuthRequest.postFacebook")
//                }
//            }
//            completionHandler(access, refresh, result.status, result.houndError)
//        }
//    }

    @discardableResult static func postRefresh(
        refreshToken: String,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .ignore,
        completionHandler: @escaping (String?, String?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        let body: JSONRequestBody = [Constant.Key.refreshToken.rawValue: .string(refreshToken)]
        return RequestUtils.genericPostRequest(
            url: baseURL.appendingPathComponent("/refresh"),
            body: body,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            var access: String?
            var refresh: String?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let body = data.toJSONResponseBody
                    access = body[Constant.Key.accessToken.rawValue].decodeAsString()
                    refresh = body[Constant.Key.refreshToken.rawValue].decodeAsString()
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in AuthRequest.postRefresh")
                }
            }
            completionHandler(access, refresh, result.status, result.houndError)
        }
    }

    @discardableResult static func postLogout(
        refreshToken: String?,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        var body: JSONRequestBody = [:]
        if let refreshToken { body[Constant.Key.refreshToken.rawValue] = .string(refreshToken) }
        return RequestUtils.genericPostRequest(
            url: baseURL.appendingPathComponent("/logout"),
            body: body,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            completionHandler(result.status, result.houndError)
        }
    }

    @discardableResult static func getUserId(
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (String?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        return RequestUtils.genericGetRequest(
            url: baseURL.appendingPathComponent("/userId"),
            body: [:],
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            var userId: String?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    userId = data.toJSONResponseBody[Constant.Key.id.rawValue].decodeAsString()
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in AuthRequest.getUserId")
                }
            }
            completionHandler(userId, result.status, result.houndError)
        }
    }
}
