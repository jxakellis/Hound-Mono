//
//  RemindersRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/1/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum RemindersRequest {
    static var baseURL: URL { DogsRequest.baseURL.appendingPathComponent("/reminders") }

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
        dogUUID: UUID,
        reminder: Reminder,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (Reminder?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        return RequestUtils.genericGetRequest(
            url: baseURL,
            body: reminder.createBody(dogUUID: dogUUID),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                OfflineModeManager.shared.didGetNoResponse(type: .dogManagerGet)
            }

            let status = result.status
            let houndError = result.houndError
            let completeOnMain: (Reminder?) -> Void = { parsedReminder in
                completionHandler(parsedReminder, status, houndError)
            }

            guard status != .failureResponse else {
                DispatchQueue.main.async {
                    completeOnMain(nil)
                }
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
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in RemindersRequest.get")
                }
            }

            if let body = bodies?.first {
                DispatchQueue.global(qos: .userInitiated).async {
                    autoreleasepool {
                        let parsedReminder = Reminder(fromBody: body, toOverride: reminder.copy() as? Reminder)
                        DispatchQueue.main.async {
                            completeOnMain(parsedReminder)
                        }
                    }
                }
                return
            }

            // we have a success or no response, so possibly in offline mode. return original object so caller can still proceed. offline manager will solve things later
            DispatchQueue.main.async {
                completeOnMain(reminder)
            }
        }
    }

    private static func createBatch(
        dogUUID: UUID,
        dogReminders remindersToCreate: [Reminder],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping ([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard remindersToCreate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestUtils.genericPostRequest(
            url: baseURL,
            body: createBody(dogUUID: dogUUID, dogReminders: remindersToCreate),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            for reminderToCreate in remindersToCreate {
                reminderToCreate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }

            let status = result.status
            let houndError = result.houndError
            let completeOnMain: ([Reminder]) -> Void = { parsedReminders in
                completionHandler(parsedReminders, status, houndError)
            }

            guard status != .failureResponse else {
                DispatchQueue.main.async {
                    completeOnMain([])
                }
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
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in RemindersRequest.create")
                }
            }

            if let bodies {
                DispatchQueue.global(qos: .userInitiated).async {
                    autoreleasepool {
                        var createdReminders: [Reminder] = []
                        for body in bodies {
                            guard let createdReminder = Reminder(fromBody: body, toOverride: nil) else { continue }
                            if let original = remindersToCreate.first(where: { $0.reminderUUID == createdReminder.reminderUUID }) {
                                original.overrideWithServerMeta(
                                    reminderId: createdReminder.reminderId,
                                    reminderCreated: createdReminder.reminderCreated,
                                    reminderCreatedBy: createdReminder.reminderCreatedBy,
                                    reminderLastModified: createdReminder.reminderLastModified,
                                    reminderLastModifiedBy: createdReminder.reminderLastModifiedBy,
                                    offlineModeComponents: createdReminder.offlineModeComponents
                                )
                                if original != createdReminder {
                                    HoundLogger.apiResponse.warning(
                                        "Created reminder does not match original in RemindersRequest.create\nOriginal:\n\(HoundLogger.describe(original))\nCreated:\n\(HoundLogger.describe(createdReminder))"
                                    )
                                }
                            }
                            else {
                                HoundLogger.apiResponse.warning(
                                    "Failed to find matching reminder for created reminder in RemindersRequest.create\nCreated:\n\(HoundLogger.describe(createdReminder))"
                                )
                            }
                            createdReminders.append(createdReminder)
                        }
                        DispatchQueue.main.async {
                            completeOnMain(createdReminders)
                        }
                    }
                }
                return
            }

            // pass back for offline mode
            DispatchQueue.main.async {
                completeOnMain(remindersToCreate)
            }
        }
    }

    @discardableResult static func create(
        dogUUID: UUID,
        dogReminders remindersToCreate: [Reminder],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping ([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard remindersToCreate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestBatcher.process(
            items: remindersToCreate,
            limit: Constant.Limit.mutationObjectsPerRequest,
            send: { batch, completion in
                createBatch(
                    dogUUID: dogUUID,
                    dogReminders: batch,
                    errorAlert: errorAlert,
                    sourceFunction: sourceFunction,
                    authBehavior: authBehavior,
                    completionHandler: completion
                )
            },
            completion: completionHandler
        )
    }

    private static func updateBatch(
        dogUUID: UUID,
        dogReminders remindersToUpdate: [Reminder],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping ([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard remindersToUpdate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestUtils.genericPutRequest(
            url: baseURL,
            body: createBody(dogUUID: dogUUID, dogReminders: remindersToUpdate),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            for reminderToUpdate in remindersToUpdate {
                reminderToUpdate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }

            let status = result.status
            let houndError = result.houndError
            let completeOnMain: ([Reminder]) -> Void = { parsedReminders in
                completionHandler(parsedReminders, status, houndError)
            }

            guard status != .failureResponse else {
                DispatchQueue.main.async {
                    completeOnMain([])
                }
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
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in RemindersRequest.update")
                }
            }

            if let bodies {
                DispatchQueue.global(qos: .userInitiated).async {
                    autoreleasepool {
                        var updatedReminders: [Reminder] = []
                        for body in bodies {
                            guard let updatedReminder = Reminder(fromBody: body, toOverride: nil) else { continue }
                            if let original = remindersToUpdate.first(where: { $0.reminderUUID == updatedReminder.reminderUUID }) {
                                original.overrideWithServerMeta(
                                    reminderId: updatedReminder.reminderId,
                                    reminderCreated: updatedReminder.reminderCreated,
                                    reminderCreatedBy: updatedReminder.reminderCreatedBy,
                                    reminderLastModified: updatedReminder.reminderLastModified,
                                    reminderLastModifiedBy: updatedReminder.reminderLastModifiedBy,
                                    offlineModeComponents: updatedReminder.offlineModeComponents
                                )
                                if original != updatedReminder {
                                    HoundLogger.apiResponse.warning(
                                        "Updated reminder does not match original in RemindersRequest.update\nOriginal:\n\(HoundLogger.describe(original))\nUpdated:\n\(HoundLogger.describe(updatedReminder))"
                                    )
                                }
                            }
                            else {
                                HoundLogger.apiResponse.warning(
                                    "Failed to find matching reminder for updated reminder in RemindersRequest.update\nUpdated:\n\(HoundLogger.describe(updatedReminder))"
                                )
                            }
                            updatedReminders.append(updatedReminder)
                        }
                        DispatchQueue.main.async {
                            completeOnMain(updatedReminders)
                        }
                    }
                }
                return
            }

            // pass back for offline mode
            DispatchQueue.main.async {
                completeOnMain(remindersToUpdate)
            }
        }
    }

    @discardableResult static func update(
        dogUUID: UUID,
        dogReminders remindersToUpdate: [Reminder],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping ([Reminder], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard remindersToUpdate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestBatcher.process(
            items: remindersToUpdate,
            limit: Constant.Limit.mutationObjectsPerRequest,
            send: { batch, completion in
                updateBatch(
                    dogUUID: dogUUID,
                    dogReminders: batch,
                    errorAlert: errorAlert,
                    sourceFunction: sourceFunction,
                    authBehavior: authBehavior,
                    completionHandler: completion
                )
            },
            completion: completionHandler
        )
    }

    private static func deleteBatch(
        dogUUID: UUID,
        reminderUUIDs: [UUID],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard reminderUUIDs.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }

        return RequestUtils.genericDeleteRequest(
            url: baseURL,
            body: createBody(dogUUID: dogUUID, reminderUUIDs: reminderUUIDs),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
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

    @discardableResult static func delete(
        dogUUID: UUID,
        reminderUUIDs: [UUID],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard reminderUUIDs.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }

        return RequestBatcher.processStatuses(
            items: reminderUUIDs,
            limit: Constant.Limit.mutationObjectsPerRequest,
            send: { batch, completion in
                deleteBatch(
                    dogUUID: dogUUID,
                    reminderUUIDs: batch,
                    errorAlert: errorAlert,
                    sourceFunction: sourceFunction,
                    authBehavior: authBehavior,
                    completionHandler: completion
                )
            },
            completion: completionHandler
        )
    }
}
