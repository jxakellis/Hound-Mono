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
            let status = result.status
            let houndError = result.houndError
            let completeOnMain: () -> Void = {
                if GlobalTypes.shared == nil {
                    HoundLogger.apiResponse.error("GlobalTypesRequest.get: GlobalTypes.shared is nil. The app should not load otherwise it will crash")
                }
                completionHandler(status, houndError)
            }

            guard status != .failureResponse else {
                DispatchQueue.main.async {
                    completeOnMain()
                }
                return
            }

            if status == .successResponse {
                if case let .success(_, data)? = result.envelope,
                   let body = data.toJSONResponseBody[Constant.Key.rows.rawValue] as? JSONResponseBody {
                    DispatchQueue.global(qos: .userInitiated).async {
                        autoreleasepool {
                            let parsedGlobalTypes = GlobalTypes(fromBody: body)
                            DispatchQueue.main.async {
                                GlobalTypes.shared = parsedGlobalTypes
                                completeOnMain()
                            }
                        }
                    }
                    return
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in GlobalTypesRequest.get")
                }
            }

            DispatchQueue.main.async {
                completeOnMain()
            }
        }
    }
}
