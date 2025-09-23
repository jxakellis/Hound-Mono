//
//  SurveyFeedbackRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 1/31/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import Foundation
import UIKit

enum SurveyFeedbackRequest {
    static var baseURL: URL { FamilyRequest.baseURL.appendingPathComponent("/surveyFeedback") }

    @discardableResult static func create(
        userCancellationReason: SubscriptionCancellationReason?,
        userCancellationFeedback: String,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        var body: JSONRequestBody = [:]
        body[Constant.Key.surveyFeedbackType.rawValue] = .string(SurveyFeedbackType.cancelSubscription.rawValue)
        body[Constant.Key.surveyFeedbackUserCancellationReason.rawValue] = .string(userCancellationReason?.internalValue)
        body[Constant.Key.surveyFeedbackUserCancellationFeedback.rawValue] = .string(
            userCancellationFeedback.clamped(toLength: Constant.Length.Survey.userCancellationFeedback)
        )

        return create(
            body: body,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior,
            completionHandler: completionHandler
        )
    }

    @discardableResult static func create(
        numberOfStars: Int,
        appExperienceFeedback: String,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        let body: JSONRequestBody = [
            Constant.Key.surveyFeedbackType.rawValue: .string(SurveyFeedbackType.appExperience.rawValue),
            Constant.Key.surveyFeedbackAppExperienceNumberOfStars.rawValue: .int(numberOfStars),
            Constant.Key.surveyFeedbackAppExperienceFeedback.rawValue: .string(
                appExperienceFeedback.clamped(toLength: Constant.Length.Survey.appExperienceFeedback)
            )
        ]

        return create(
            body: body,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { responseStatus, houndError in
            guard responseStatus != .failureResponse else {
                completionHandler(responseStatus, houndError)
                return
            }

            // We successfully submitted the survey for app experience, so track that
            if responseStatus == .successResponse {
                LocalConfiguration.localPreviousDatesUserSurveyFeedbackAppExperienceSubmitted.append(Date())
            }

            completionHandler(responseStatus, houndError)
        }
    }

    @discardableResult private static func create(
        body: JSONRequestBody,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        var bodyWithDeviceMetrics = body
        let device = UIDevice.current
        bodyWithDeviceMetrics[Constant.Key.surveyFeedbackDeviceMetricModel.rawValue] = .string(
            device.model.clamped(toLength: Constant.Length.Survey.deviceModel)
        )
        bodyWithDeviceMetrics[Constant.Key.surveyFeedbackDeviceMetricSystemVersion.rawValue] = .string(
            device.systemVersion.clamped(toLength: Constant.Length.Survey.deviceSystemVersion)
        )
        bodyWithDeviceMetrics[Constant.Key.surveyFeedbackDeviceMetricAppVersion.rawValue] = .string(
            AppVersion.current.rawValue.clamped(toLength: Constant.Length.Survey.deviceAppVersion)
        )
        bodyWithDeviceMetrics[Constant.Key.surveyFeedbackDeviceMetricLocale.rawValue] = .string(
            Locale.current.identifier.clamped(toLength: Constant.Length.Survey.deviceLocale)
        )

        // All of the previous body should be encapsulated inside a surveyFeedback body
        var body: JSONRequestBody = [:]
        body[Constant.Key.surveyFeedback.rawValue] = .object(bodyWithDeviceMetrics)

        return RequestUtils.genericPostRequest(
            url: baseURL,
            body: body,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            completionHandler(result.status, result.houndError)
        }
    }
}
