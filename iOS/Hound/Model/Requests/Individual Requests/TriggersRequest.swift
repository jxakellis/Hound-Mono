//
//  TriggersRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 5/14/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum TriggersRequest {
    static var baseURL: URL { DogsRequest.baseURL.appendingPathComponent("/triggers") }

    private static func createBody(
        dogUUID: UUID,
        dogTriggers: [Trigger]
    ) -> JSONRequestBody {
        let triggerBodies = dogTriggers.map { $0.createBody(dogUUID: dogUUID) }

        let body: JSONRequestBody = [Constant.Key.dogTriggers.rawValue: .array(
            triggerBodies.map { .object($0.compactMapValues { $0 }) }
        )]
        return body
    }
    
    private static func createBody(dogUUID: UUID, triggerUUIDs: [UUID]) -> JSONRequestBody {
        var bodies: [JSONRequestBody] = []

        for triggerUUID in triggerUUIDs {
            var triggerBody: JSONRequestBody = [:]
            triggerBody[Constant.Key.dogUUID.rawValue] = .string(dogUUID.uuidString)
            triggerBody[Constant.Key.triggerUUID.rawValue] = .string(triggerUUID.uuidString)
            bodies.append(triggerBody)
        }

        let body: JSONRequestBody = [Constant.Key.dogTriggers.rawValue: .array(bodies.map { .object($0.compactMapValues { $0 }) })]
        return body
    }

    @discardableResult static func get(
        dogUUID: UUID,
        trigger: Trigger,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (
            Trigger?,
            RequestUtils.ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        return RequestUtils.genericGetRequest(
            url: baseURL,
            body: trigger.createBody(dogUUID: dogUUID),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                OfflineModeManager.shared.didGetNoResponse(type: .dogManagerGet)
            }

            let status = result.status
            let houndError = result.houndError
            let completeOnMain: (Trigger?) -> Void = { parsedTrigger in
                completionHandler(parsedTrigger, status, houndError)
            }

            guard status != .failureResponse else {
                DispatchQueue.main.async {
                    completeOnMain(nil)
                }
                return
            }

            var triggersBody: [JSONResponseBody]?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let json = data.toJSONResponseBody
                    if let array = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] {
                        triggersBody = array
                    }
                    else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody {
                        triggersBody = [single]
                    }
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in TriggersRequest.get")
                }
            }

            if let triggerBody = triggersBody?.first {
                DispatchQueue.global(qos: .userInitiated).async {
                    autoreleasepool {
                        let parsedTrigger = Trigger(fromBody: triggerBody, toOverride: trigger.copy() as? Trigger)
                        DispatchQueue.main.async {
                            completeOnMain(parsedTrigger)
                        }
                    }
                }
                return
            }

            // we have a success or no response, so possibly in offline mode. return original object so caller can still proceed. offline manager will solve things later
            DispatchQueue.main.async {
                completeOnMain(trigger)
            }
        }
    }

    private static func createBatch(
        dogUUID: UUID,
        dogTriggers triggersToCreate: [Trigger],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (
            [Trigger],
            RequestUtils.ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard triggersToCreate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestUtils.genericPostRequest(
            url: baseURL,
            body: createBody(dogUUID: dogUUID, dogTriggers: triggersToCreate),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            for triggerToCreate in triggersToCreate {
                triggerToCreate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }

            let status = result.status
            let houndError = result.houndError
            let completeOnMain: ([Trigger]) -> Void = { parsedTriggers in
                completionHandler(parsedTriggers, status, houndError)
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
                    if let array = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] {
                        bodies = array
                    }
                    else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody {
                        bodies = [single]
                    }
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in TriggersRequest.create")
                }
            }

            if let bodies {
                DispatchQueue.global(qos: .userInitiated).async {
                    autoreleasepool {
                        var createdTriggers: [Trigger] = []
                        for body in bodies {
                            guard let createdTrigger = Trigger(fromBody: body, toOverride: nil) else { continue }
                            if let original = triggersToCreate.first(where: { $0.triggerUUID == createdTrigger.triggerUUID }) {
                                original.overrideWithServerMeta(
                                    triggerId: createdTrigger.triggerId,
                                    triggerCreated: createdTrigger.triggerCreated,
                                    triggerCreatedBy: createdTrigger.triggerCreatedBy,
                                    triggerLastModified: createdTrigger.triggerLastModified,
                                    triggerLastModifiedBy: createdTrigger.triggerLastModifiedBy,
                                    offlineModeComponents: createdTrigger.offlineModeComponents
                                )
                                if original != createdTrigger {
                                    HoundLogger.apiResponse.warning(
                                        "Created trigger does not match original in TriggersRequest.create\nOriginal:\n\(HoundLogger.describe(original))\nCreated:\n\(HoundLogger.describe(createdTrigger))"
                                    )
                                }
                            }
                            else {
                                HoundLogger.apiResponse.warning(
                                    "Failed to find matching trigger for created trigger in TriggersRequest.create\nCreated:\n\(HoundLogger.describe(createdTrigger))"
                                )
                            }
                            createdTriggers.append(createdTrigger)
                        }
                        DispatchQueue.main.async {
                            completeOnMain(createdTriggers)
                        }
                    }
                }
                return
            }

            // pass back for offline mode
            DispatchQueue.main.async {
                completeOnMain(triggersToCreate)
            }
        }
    }

    @discardableResult static func create(
        dogUUID: UUID,
        dogTriggers triggersToCreate: [Trigger],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (
            [Trigger],
            RequestUtils.ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard triggersToCreate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestBatcher.process(
            items: triggersToCreate,
            limit: Constant.Limit.mutationObjectsPerRequest,
            send: { batch, completion in
                createBatch(
                    dogUUID: dogUUID,
                    dogTriggers: batch,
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
        dogTriggers triggersToUpdate: [Trigger],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (
            [Trigger],
            RequestUtils.ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard triggersToUpdate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestUtils.genericPutRequest(
            url: baseURL,
            body: createBody(dogUUID: dogUUID, dogTriggers: triggersToUpdate),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            for triggerToUpdate in triggersToUpdate {
                triggerToUpdate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }

            let status = result.status
            let houndError = result.houndError
            let completeOnMain: ([Trigger]) -> Void = { parsedTriggers in
                completionHandler(parsedTriggers, status, houndError)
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
                    if let array = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] {
                        bodies = array
                    }
                    else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody {
                        bodies = [single]
                    }
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in TriggersRequest.update")
                }
            }

            if let bodies {
                DispatchQueue.global(qos: .userInitiated).async {
                    autoreleasepool {
                        var updatedTriggers: [Trigger] = []
                        for body in bodies {
                            guard let updatedTrigger = Trigger(fromBody: body, toOverride: nil) else { continue }
                            if let original = triggersToUpdate.first(where: { $0.triggerUUID == updatedTrigger.triggerUUID }) {
                                original.overrideWithServerMeta(
                                    triggerId: updatedTrigger.triggerId,
                                    triggerCreated: updatedTrigger.triggerCreated,
                                    triggerCreatedBy: updatedTrigger.triggerCreatedBy,
                                    triggerLastModified: updatedTrigger.triggerLastModified,
                                    triggerLastModifiedBy: updatedTrigger.triggerLastModifiedBy,
                                    offlineModeComponents: updatedTrigger.offlineModeComponents
                                )
                                if original != updatedTrigger {
                                    HoundLogger.apiResponse.warning(
                                        "Updated trigger does not match original in TriggersRequest.update\nOriginal:\n\(HoundLogger.describe(original))\nUpdated:\n\(HoundLogger.describe(updatedTrigger))"
                                    )
                                }
                            }
                            else {
                                HoundLogger.apiResponse.warning(
                                    "Failed to find matching trigger for updated trigger in TriggersRequest.update\nUpdated:\n\(HoundLogger.describe(updatedTrigger))"
                                )
                            }
                            updatedTriggers.append(updatedTrigger)
                        }
                        DispatchQueue.main.async {
                            completeOnMain(updatedTriggers)
                        }
                    }
                }
                return
            }

            // pass back for offline mode
            DispatchQueue.main.async {
                completeOnMain(triggersToUpdate)
            }
        }
    }

    @discardableResult static func update(
        dogUUID: UUID,
        dogTriggers triggersToUpdate: [Trigger],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (
            [Trigger],
            RequestUtils.ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard triggersToUpdate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestBatcher.process(
            items: triggersToUpdate,
            limit: Constant.Limit.mutationObjectsPerRequest,
            send: { batch, completion in
                updateBatch(
                    dogUUID: dogUUID,
                    dogTriggers: batch,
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
        triggerUUIDs: [UUID],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (
            RequestUtils.ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard triggerUUIDs.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }

        return RequestUtils.genericDeleteRequest(
            url: baseURL,
            body: createBody(dogUUID: dogUUID, triggerUUIDs: triggerUUIDs),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                for uuid in triggerUUIDs {
                    OfflineModeManager.shared.addDeletedObjectToQueue(
                        object: OfflineModeDeletedTrigger(dogUUID: dogUUID, triggerUUID: uuid, deletedDate: Date())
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
        triggerUUIDs: [UUID],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (
            RequestUtils.ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard triggerUUIDs.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }

        return RequestBatcher.processStatuses(
            items: triggerUUIDs,
            limit: Constant.Limit.mutationObjectsPerRequest,
            send: { batch, completion in
                deleteBatch(
                    dogUUID: dogUUID,
                    triggerUUIDs: batch,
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
