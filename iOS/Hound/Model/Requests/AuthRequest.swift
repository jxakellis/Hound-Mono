//
//  AuthRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

/// Wrapper for authentication related requests to the Hound server.
enum AuthRequest {
    static var baseURL: URL { RequestUtils.baseURL.appendingPathComponent("/auth") }

    @discardableResult static func postGoogle(
        idToken: String,
        errorAlert: ResponseAutomaticErrorAlertTypes,
        sourceFunction: RequestSourceFunctionTypes = .normal,
        completionHandler: @escaping (String?, String?, ResponseStatus, HoundError?) -> Void
    ) -> Progress? {
        let body: JSONRequestBody = [Constant.Key.idToken.rawValue: .string(idToken)]
        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL.appendingPathComponent("google"),
            body: body,
            requiresAuth: false
        ) { responseBody, responseStatus, error in
            var access: String?
            var refresh: String?
            if responseStatus == .successResponse,
               let result = responseBody?[Constant.Key.result.rawValue] as? JSONResponseBody {
                access = result[Constant.Key.accessToken.rawValue] as? String
                refresh = result[Constant.Key.refreshToken.rawValue] as? String
            }
            completionHandler(access, refresh, responseStatus, error)
        }
    }

    @discardableResult static func postApple(
        idToken: String,
        errorAlert: ResponseAutomaticErrorAlertTypes,
        sourceFunction: RequestSourceFunctionTypes = .normal,
        completionHandler: @escaping (String?, String?, ResponseStatus, HoundError?) -> Void
    ) -> Progress? {
        let body: JSONRequestBody = [Constant.Key.idToken.rawValue: .string(idToken)]
        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL.appendingPathComponent("apple"),
            body: body,
            requiresAuth: false
        ) { responseBody, responseStatus, error in
            var access: String?
            var refresh: String?
            if responseStatus == .successResponse,
               let result = responseBody?[Constant.Key.result.rawValue] as? JSONResponseBody {
                access = result[Constant.Key.accessToken.rawValue] as? String
                refresh = result[Constant.Key.refreshToken.rawValue] as? String
            }
            completionHandler(access, refresh, responseStatus, error)
        }
    }

    @discardableResult static func postRefresh(
        refreshToken: String,
        errorAlert: ResponseAutomaticErrorAlertTypes,
        sourceFunction: RequestSourceFunctionTypes = .normal,
        completionHandler: @escaping (String?, String?, ResponseStatus, HoundError?) -> Void
    ) -> Progress? {
        let body: JSONRequestBody = [Constant.Key.refreshToken.rawValue: .string(refreshToken)]
        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL.appendingPathComponent("refresh"),
            body: body,
            requiresAuth: false
        ) { responseBody, responseStatus, error in
            var access: String?
            var refresh: String?
            if responseStatus == .successResponse,
               let result = responseBody?[Constant.Key.result.rawValue] as? JSONResponseBody {
                access = result[Constant.Key.accessToken.rawValue] as? String
                refresh = result[Constant.Key.refreshToken.rawValue] as? String
            }
            completionHandler(access, refresh, responseStatus, error)
        }
    }

    @discardableResult static func postLogout(
        refreshToken: String?,
        errorAlert: ResponseAutomaticErrorAlertTypes,
        sourceFunction: RequestSourceFunctionTypes = .normal,
        completionHandler: @escaping (ResponseStatus, HoundError?) -> Void
    ) -> Progress? {
        var body: JSONRequestBody = [:]
        if let refreshToken { body[Constant.Key.refreshToken.rawValue] = .string(refreshToken) }
        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL.appendingPathComponent("logout"),
            body: body
        ) { _, responseStatus, error in
            completionHandler(responseStatus, error)
        }
    }

    @discardableResult static func getUserId(
        errorAlert: ResponseAutomaticErrorAlertTypes,
        sourceFunction: RequestSourceFunctionTypes = .normal,
        completionHandler: @escaping (String?, ResponseStatus, HoundError?) -> Void
    ) -> Progress? {
        return RequestUtils.genericGetRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL.appendingPathComponent("userId"),
            body: [:]
        ) { responseBody, responseStatus, error in
            var userId: String?
            if responseStatus == .successResponse,
               let result = responseBody?[Constant.Key.result.rawValue] as? JSONResponseBody {
                userId = result[Constant.Key.userId.rawValue] as? String
            }
            completionHandler(userId, responseStatus, error)
        }
    }
}
