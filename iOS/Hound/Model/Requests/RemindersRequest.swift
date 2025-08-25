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
        let bodies = dogReminders.map { $0.createBody(dogUUID: dogUUID) }

        let body: JSONRequestBody = [Constant.Key.dogReminders.rawValue: .array(
            bodies.map { .object($0.compactMapValues { $0 }) }
        )]
        return body
    }
    
    private static func createBody(dogUUID: UUID, reminderUUIDs: [UUID]) -> JSONRequestBody {
        var bodies: [JSONRequestBody] = []

        for reminderUUID in reminderUUIDs {
            var reminderBody: JSONRequestBody = [:]
            reminderBody[Constant.Key.dogUUID.rawValue] = .string(dogUUID.uuidString)
            reminderBody[Constant.Key.reminderUUID.rawValue] = .string(reminderUUID.uuidString)
            bodies.append(reminderBody)
        }

        let body: JSONRequestBody = [Constant.Key.dogReminders.rawValue: .array(bodies.map { .object($0.compactMapValues { $0 }) })]
        return body
    }

    @discardableResult static func get(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        reminder: Reminder,
        completionHandler: @escaping (Reminder?, ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        return RequestUtils.genericGetRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: reminder.createBody(dogUUID: dogUUID)
        ) { (result: ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                OfflineModeManager.shared.didGetNoResponse(type: .dogManagerGet)
            }

            guard result.status != .failureResponse else {
                completionHandler(nil, result.status, result.houndError)
                return
            }

            var bodies: [JSONResponseBody]?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let json = data.toJSONResponseBody
                    if let arr = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] { bodies = arr }
 else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody { bodies = [single] }
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in RemindersRequest.get")
                }
            }

            if let body = bodies?.first {
                completionHandler(Reminder(fromBody: body, toOverride: reminder.copy() as? Reminder), result.status, result.houndError)
                return
            }

            // we have a success or no response, so possibly in offline mode. return original object so caller can still proceed. offline manager will solve things later
            completionHandler(reminder, result.status, result.houndError)
        }
    }

    @discardableResult static func create(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        dogReminders remindersToCreate: [Reminder],
        completionHandler: @escaping ([Reminder], ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard remindersToCreate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: createBody(dogUUID: dogUUID, dogReminders: remindersToCreate)
        ) { (result: ResponseResult<JSONResponseData>) in
            for reminderToCreate in remindersToCreate {
                reminderToCreate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }

            guard result.status != .failureResponse else {
                completionHandler([], result.status, result.houndError)
                return
            }

            var bodies: [JSONResponseBody]?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let json = data.toJSONResponseBody
                    if let arr = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] { bodies = arr }
 else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody { bodies = [single] }
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in RemindersRequest.create")
                }
            }

            if let bodies = bodies {
                // TODO API assign id generated by server, then check if original object equals the object created by the server (note some values like createdDate/modifiedDate will be set custom by the server, so we need to override those locally as well)
                let createdReminders = bodies.compactMap { body in return Reminder(fromBody: body, toOverride: nil)}
                completionHandler(
                    createdReminders,
                    result.status,
                    result.houndError
                )
                return
            }

            completionHandler([], result.status, result.houndError)
        }
    }

    @discardableResult static func update(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        dogReminders remindersToUpdate: [Reminder],
        completionHandler: @escaping ([Reminder], ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard remindersToUpdate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestUtils.genericPutRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: createBody(dogUUID: dogUUID, dogReminders: remindersToUpdate)
        ) { (result: ResponseResult<JSONResponseData>) in
            for reminderToUpdate in remindersToUpdate {
                reminderToUpdate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }

            var bodies: [JSONResponseBody]?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let json = data.toJSONResponseBody
                    if let arr = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] { bodies = arr }
 else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody { bodies = [single] }
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in RemindersRequest.update")
                }
            }

            if let bodies = bodies {
                // TODO API check if original object equals the object created by the server (note some values like createdDate/modifiedDate will be set custom by the server, so we need to override those locally as well)
                let updatedReminders = bodies.compactMap { body in return Reminder(fromBody: body, toOverride: nil)}
                completionHandler(
                    updatedReminders,
                    result.status,
                    result.houndError
                )
                return
            }

            completionHandler([], result.status, result.houndError)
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

        return RequestUtils.genericDeleteRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: createBody(dogUUID: dogUUID, reminderUUIDs: reminderUUIDs)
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
