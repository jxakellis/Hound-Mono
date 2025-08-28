//
//  GlobalTypesRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/1/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum GlobalTypesRequest {
    static var baseURL: URL { RequestUtils.baseURL.appendingPathComponent("/globalTypes") }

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
        ) { (result: ResponseResult<JSONResponseData>) in
            guard result.status != .failureResponse else {
                completionHandler(result.status, result.houndError)
                return
            }

            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope,
                   let body = data.toJSONResponseBody[Constant.Key.rows.rawValue] as? JSONResponseBody {
                    GlobalTypes.shared = GlobalTypes(fromBody: body)
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in GlobalTypesRequest.get")
                }
            }

            if GlobalTypes.shared == nil {
                HoundLogger.apiResponse.error("GlobalTypesRequest.get: GlobalTypes.shared is nil. The app should not load otherwise it will crash.")
            }

            completionHandler(result.status, result.houndError)
        }
    }
}
