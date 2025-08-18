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
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        RequestUtils.genericGetRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURLWithoutParams,
            body: [:]
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope,
                   let resultArr = data.toJSONResponseBody[Constant.Key.rows.rawValue] as? [JSONResponseBody] {
                    FamilyInformation.clearAllFamilySubscriptions()
                    for subscription in resultArr {
                        FamilyInformation.addFamilySubscription(subscription: Subscription(fromBody: subscription))
                    }
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in TransactionsRequest.get")
                }
            }

            completionHandler(result.status, result.houndError)
        }
    }

    @discardableResult static func create(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        // Get the receipt if it's available. If the receipt isn't available, we sent through an invalid base64EncodedString, then the server will return us an error
        let base64EncodedReceiptString: String? = {
            guard let appStoreReceiptURL = Bundle.main.appStoreReceiptURL, FileManager.default.fileExists(atPath: appStoreReceiptURL.path), let receiptData = try? Data(contentsOf: appStoreReceiptURL, options: .alwaysMapped) else {
                // Experienced an error, so no base64 encoded string
                return nil
            }

            return receiptData.base64EncodedString(options: [])
        }()

        guard let base64EncodedReceiptString = base64EncodedReceiptString else {
            completionHandler(.failureResponse, nil)
            return nil
        }

        let body: JSONRequestBody = [Constant.Key.appStoreReceiptURL.rawValue: .string(base64EncodedReceiptString)]

        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURLWithoutParams,
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope,
                   let row = data.toJSONResponseBody[Constant.Key.row.rawValue] as? JSONResponseBody {
                    let familyActiveSubscription = Subscription(fromBody: row)
                    FamilyInformation.addFamilySubscription(subscription: familyActiveSubscription)
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in TransactionsRequest.create")
                }
            }

            completionHandler(result.status, result.houndError)
        }
    }
}
