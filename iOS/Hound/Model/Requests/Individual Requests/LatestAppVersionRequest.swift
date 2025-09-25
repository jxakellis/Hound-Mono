//
//  LatestAppVersionRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum LatestAppVersionRequest {
    static var baseURL: URL { RequestUtils.baseURL.appendingPathComponent("/latestVersion") }

    @discardableResult static func get(
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .ignore,
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        RequestUtils.genericGetRequest(
            url: baseURL,
            body: [:],
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            guard result.status != .failureResponse else {
                completionHandler(result.status, result.houndError)
                return
            }

            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let responseBody = data.toJSONResponseBody

                    if let latest = responseBody[Constant.Key.latestAppVersion.rawValue].decodeAsString() {
                        LocalConfiguration.latestAppVersion = latest
                        LocalConfiguration.persistLatestAppVersion()
                    }
                    else {
                        HoundLogger.apiResponseDecoding.warning("Failed to decode latestAppVersion in LatestAppVersionRequest.get")
                    }

                    if let oldest = responseBody[Constant.Key.oldestCompatibleAppVersionWithAPI.rawValue].decodeAsString() {
                        LocalConfiguration.oldestCompatibleAppVersionWithAPI = oldest
                        LocalConfiguration.persistOldestCompatibleAppVersionWithAPI()
                    }
                    else {
                        HoundLogger.apiResponseDecoding.warning("Failed to decode oldestCompatibleAppVersionWithAPI in LatestAppVersionRequest.get")
                    }
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in LatestAppVersionRequest.get")
                }
            }

            completionHandler(result.status, result.houndError)
        }
    }
}
