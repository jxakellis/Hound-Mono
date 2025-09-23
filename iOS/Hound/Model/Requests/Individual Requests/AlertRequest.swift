//
//  AlertRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/18/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum AlertRequest {
    static var baseURL: URL { UserRequest.baseURL.appendingPathComponent("/alert") }

    @discardableResult static func create(
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        return RequestUtils.genericPostRequest(
            url: baseURL,
            body: [:],
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior,
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            completionHandler(result.status, result.houndError)
        }
    }
}
