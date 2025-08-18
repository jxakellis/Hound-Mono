//
//  RemindersRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/1/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum RemindersRequest {
    static var baseURL: URL { DogsRequest.baseURL.appendingPathComponent("/dogReminders") }

    private static func createBody(dogUUID: UUID, dogReminders: [Reminder]) -> JSONRequestBody {
        let reminderBodies = dogReminders.map { $0.createBody(dogUUID: dogUUID) }

        let body: JSONRequestBody = [Constant.Key.dogReminders.rawValue: .array(
            reminderBodies.map { .object($0.compactMapValues { $0 }) }
        )]
        return body
    }

    @discardableResult static func get(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        reminder: Reminder,
        completionHandler: @escaping (Reminder?, ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        let body: JSONRequestBody = reminder.createBody(dogUUID: dogUUID)

        return RequestUtils.genericGetRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                OfflineModeManager.shared.didGetNoResponse(type: .dogManagerGet)
            }

            guard result.status != .failureResponse else {
                completionHandler(nil, result.status, result.houndError)
                return
            }

            var remindersBody: [JSONResponseBody]?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let json = data.toJSONResponseBody
                    if let arr = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] { remindersBody = arr }
 else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody { remindersBody = [single] }
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in RemindersRequest.get")
                }
            }

            if let reminderBody = remindersBody?.first {
                completionHandler(Reminder(fromBody: reminderBody, reminderToOverride: reminder.copy() as? Reminder), result.status, result.houndError)
                return
            }

            completionHandler(reminder, result.status, result.houndError)
        }
    }

    @discardableResult static func create(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        dogReminders: [Reminder],
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard dogReminders.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }

        let body = createBody(dogUUID: dogUUID, dogReminders: dogReminders)

        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
            for reminder in dogReminders {
                reminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }

            guard result.status != .failureResponse else {
                completionHandler(result.status, result.houndError)
                return
            }

            var remindersBody: [JSONResponseBody]?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let json = data.toJSONResponseBody
                    if let arr = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] { remindersBody = arr }
 else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody { remindersBody = [single] }
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in RemindersRequest.create")
                }
            }

            if let remindersBody = remindersBody {
                for reminderBody in remindersBody {
                    guard let reminderId = reminderBody[Constant.Key.reminderId.rawValue] as? Int,
                          let reminderUUID = UUID.fromString(UUIDString: reminderBody[Constant.Key.reminderUUID.rawValue] as? String) else { continue }
                    let reminder = dogReminders.first { $0.reminderUUID == reminderUUID }
                    reminder?.reminderId = reminderId
                }
            }

            completionHandler(result.status, result.houndError)
        }
    }

    @discardableResult static func update(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        dogReminders: [Reminder],
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard dogReminders.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }

        let body = createBody(dogUUID: dogUUID, dogReminders: dogReminders)

        return RequestUtils.genericPutRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
            for reminder in dogReminders {
                reminder.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }

            guard result.status != .failureResponse else {
                completionHandler(result.status, result.houndError)
                return
            }

            completionHandler(result.status, result.houndError)
        }
    }

    @discardableResult static func delete(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        reminderUUIDs: [UUID],
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard reminderUUIDs.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }

        let body: JSONRequestBody = {
            var reminderBodies: [JSONRequestBody] = []

            for reminderUUID in reminderUUIDs {
                var reminderBody: JSONRequestBody = [:]
                reminderBody[Constant.Key.dogUUID.rawValue] = .string(dogUUID.uuidString)
                reminderBody[Constant.Key.reminderUUID.rawValue] = .string(reminderUUID.uuidString)
                reminderBodies.append(reminderBody)
            }

            return [Constant.Key.dogReminders.rawValue: .array(reminderBodies.map { .object($0.compactMapValues { $0 }) })]
        }()

        return RequestUtils.genericDeleteRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                for reminderUUID in reminderUUIDs {
                    OfflineModeManager.shared.addDeletedObjectToQueue(
                        object: OfflineModeDeletedReminder(dogUUID: dogUUID, reminderUUID: reminderUUID, deletedDate: Date())
                    )
                }
            }

            guard result.status != .failureResponse else {
                completionHandler(result.status, result.houndError)
                return
            }

            completionHandler(result.status, result.houndError)
        }
    }
}
