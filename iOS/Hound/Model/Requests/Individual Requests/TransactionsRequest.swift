//
//  TransactionsRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/23/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum TransactionsRequest {
    static var baseURLWithoutParams: URL { FamilyRequest.baseURL.appendingPathComponent("/transactions") }

    @discardableResult static func get(
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        RequestUtils.genericGetRequest(
            url: baseURLWithoutParams,
            body: [:],
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            let status = result.status
            let houndError = result.houndError
            let completeOnMain: () -> Void = {
                completionHandler(status, houndError)
            }

            if status == .successResponse {
                if case let .success(_, data)? = result.envelope,
                   let resultArr = data.toJSONResponseBody[Constant.Key.rows.rawValue] as? [JSONResponseBody] {
                    DispatchQueue.global(qos: .userInitiated).async {
                        autoreleasepool {
                            let subscriptions = resultArr.map { Subscription(fromBody: $0) }
                            DispatchQueue.main.async {
                                FamilyInformation.clearAllFamilySubscriptions()
                                for subscription in subscriptions {
                                    FamilyInformation.addFamilySubscription(subscription: subscription)
                                }
                                completeOnMain()
                            }
                        }
                    }
                    return
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in TransactionsRequest.get")
                }
            }

            DispatchQueue.main.async {
                completeOnMain()
            }
        }
    }

    @discardableResult static func create(
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        // Get the receipt if it's available. If the receipt isn't available, we sent through an invalid base64EncodedString, then the server will return us an error
        let base64EncodedReceiptString: String? = {
            guard let appStoreReceiptURL = Bundle.main.appStoreReceiptURL, FileManager.default.fileExists(atPath: appStoreReceiptURL.path), let receiptData = try? Data(contentsOf: appStoreReceiptURL, options: .alwaysMapped) else {
                // Experienced an error, so no base64 encoded string
                return nil
            }

            return receiptData.base64EncodedString(options: [])
        }()

        guard let base64EncodedReceiptString else {
            completionHandler(.failureResponse, nil)
            return nil
        }

        let body: JSONRequestBody = [Constant.Key.appStoreReceiptURL.rawValue: .string(base64EncodedReceiptString)]

        return RequestUtils.genericPostRequest(
            url: baseURLWithoutParams,
            body: body,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            let status = result.status
            let houndError = result.houndError
            let completeOnMain: () -> Void = {
                completionHandler(status, houndError)
            }

            if status == .successResponse {
                if case let .success(_, data)? = result.envelope,
                   let row = data.toJSONResponseBody[Constant.Key.row.rawValue] as? JSONResponseBody {
                    DispatchQueue.global(qos: .userInitiated).async {
                        autoreleasepool {
                            let familyActiveSubscription = Subscription(fromBody: row)
                            DispatchQueue.main.async {
                                FamilyInformation.addFamilySubscription(subscription: familyActiveSubscription)
                                completeOnMain()
                            }
                        }
                    }
                    return
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in TransactionsRequest.create")
                }
            }

            DispatchQueue.main.async {
                completeOnMain()
            }
        }
    }
}
