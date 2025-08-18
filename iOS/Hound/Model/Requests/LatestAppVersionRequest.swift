//
//  LatestAppVersionRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

/// Static wrapper for retrieving the latest app version from the server.
enum LatestAppVersionRequest {
    static var baseURL: URL { RequestUtils.baseURL.appendingPathComponent("/latestVersion") }

    @discardableResult static func get(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        RequestUtils.genericGetRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: [:],
            requiresAuth: false
        ) { responseBody, responseStatus, error in
            guard responseStatus != .failureResponse else {
                completionHandler(responseStatus, error)
                return
            }

            if let result = responseBody?[Constant.Key.result.rawValue] as? JSONResponseBody,
               let version = result[Constant.Key.latestAppVersion.rawValue] as? String {
                LocalConfiguration.latestAppVersion = version
                UserDefaults.standard.set(version, forKey: Constant.Key.latestAppVersion.rawValue)
            }

            completionHandler(responseStatus, error)
        }
    }
}
