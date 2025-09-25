//
//  LogsRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/1/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum LogsRequest {
    static var baseURL: URL { DogsRequest.baseURL.appendingPathComponent("/logs") }
    static var baseURLForLike: URL { baseURL.appendingPathComponent("/like") }

    private static func createBody(dogUUID: UUID, dogLogs: [Log]) -> JSONRequestBody {
        let bodies = dogLogs.map { $0.createBody(dogUUID: dogUUID) }

        let body: JSONRequestBody = [Constant.Key.dogLogs.rawValue: .array(
            bodies.map { .object($0.compactMapValues { $0 }) }
        )]
        return body
    }
    
    private static func createBody(dogUUID: UUID, logUUIDs: [UUID]) -> JSONRequestBody {
        var bodies: [JSONRequestBody] = []

        for logUUID in logUUIDs {
            var logBody: JSONRequestBody = [:]
            logBody[Constant.Key.dogUUID.rawValue] = .string(dogUUID.uuidString)
            logBody[Constant.Key.logUUID.rawValue] = .string(logUUID.uuidString)
            bodies.append(logBody)
        }

        let body: JSONRequestBody = [Constant.Key.dogLogs.rawValue: .array(bodies.map { .object($0.compactMapValues { $0 }) })]
        return body
    }

    @discardableResult static func get(
        dogUUID: UUID,
        log: Log,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (Log?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        return RequestUtils.genericGetRequest(
            url: baseURL,
            body: log.createBody(dogUUID: dogUUID),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                OfflineModeManager.shared.didGetNoResponse(type: .dogManagerGet)
            }

            let status = result.status
            let houndError = result.houndError
            let completeOnMain: (Log?) -> Void = { parsedLog in
                completionHandler(parsedLog, status, houndError)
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
                    if let array = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] {
                        bodies = array
                    }
                    else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody {
                        bodies = [single]
                    }
                }
                else {
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in LogsRequest.get")
                }
            }

            if let body = bodies?.first {
                DispatchQueue.global(qos: .userInitiated).async {
                    autoreleasepool {
                        let parsedLog = Log(fromBody: body, toOverride: log.copy() as? Log)
                        DispatchQueue.main.async {
                            completeOnMain(parsedLog)
                        }
                    }
                }
                return
            }

            // we have a success or no response, so possibly in offline mode. return original object so caller can still proceed. offline manager will solve things later
            DispatchQueue.main.async {
                completeOnMain(log)
            }
        }
    }

    private static func createBatch(
        dogUUID: UUID,
        dogLogs logsToCreate: [Log],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping ([Log], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard !logsToCreate.isEmpty else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestUtils.genericPostRequest(
            url: baseURL,
            body: createBody(dogUUID: dogUUID, dogLogs: logsToCreate),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            for logToCreate in logsToCreate {
                logToCreate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }

            let status = result.status
            let houndError = result.houndError
            let completeOnMain: ([Log]) -> Void = { parsedLogs in
                completionHandler(parsedLogs, status, houndError)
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
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in LogsRequest.create")
                }
            }

            if let bodies {
                DispatchQueue.global(qos: .userInitiated).async {
                    autoreleasepool {
                        var createdLogs: [Log] = []
                        for body in bodies {
                            guard let createdLog = Log(fromBody: body, toOverride: nil) else { continue }
                            if let original = logsToCreate.first(where: { $0.logUUID == createdLog.logUUID }) {
                                original.overrideWithServerMeta(
                                    logId: createdLog.logId,
                                    logCreated: createdLog.logCreated,
                                    logCreatedBy: createdLog.logCreatedBy,
                                    logLastModified: createdLog.logLastModified,
                                    logLastModifiedBy: createdLog.logLastModifiedBy,
                                    attributeValues: createdLog.attributeValues,
                                    offlineModeComponents: createdLog.offlineModeComponents
                                )
                                if original != createdLog {
                                    HoundLogger.apiResponse.warning(
                                        "Created log does not match original in LogsRequest.create\nOriginal:\n\(HoundLogger.describe(original))\nCreated:\n\(HoundLogger.describe(createdLog))"
                                    )
                                }
                            }
                            else {
                                HoundLogger.apiResponse.warning(
                                    "Failed to find matching log for created log in LogsRequest.create\nCreated:\n\(HoundLogger.describe(createdLog))"
                                )
                            }
                            createdLogs.append(createdLog)
                        }
                        DispatchQueue.main.async {
                            completeOnMain(createdLogs)
                        }
                    }
                }
                return
            }

            // pass back for offline mode
            DispatchQueue.main.async {
                completeOnMain(logsToCreate)
            }
        }
    }

    @discardableResult static func create(
        dogUUID: UUID,
        dogLogs logsToCreate: [Log],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping ([Log], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard !logsToCreate.isEmpty else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestBatcher.process(
            items: logsToCreate,
            limit: Constant.Limit.mutationObjectsPerRequest,
            send: { batch, completion in
                createBatch(
                    dogUUID: dogUUID,
                    dogLogs: batch,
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
        dogLogs logsToUpdate: [Log],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping ([Log], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard logsToUpdate.count >= 1 else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestUtils.genericPutRequest(
            url: baseURL,
            body: createBody(dogUUID: dogUUID, dogLogs: logsToUpdate),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            for logToUpdate in logsToUpdate {
                logToUpdate.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }

            let status = result.status
            let houndError = result.houndError
            let completeOnMain: ([Log]) -> Void = { parsedLogs in
                completionHandler(parsedLogs, status, houndError)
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
                    HoundLogger.apiResponseDecoding.warning("Failed to decode success envelope in LogsRequest.update")
                }
            }

            if let bodies {
                DispatchQueue.global(qos: .userInitiated).async {
                    autoreleasepool {
                        var updatedLogs: [Log] = []
                        for body in bodies {
                            guard let updatedLog = Log(fromBody: body, toOverride: nil) else { continue }
                            if let original = logsToUpdate.first(where: { $0.logUUID == updatedLog.logUUID }) {
                                original.overrideWithServerMeta(
                                    logId: updatedLog.logId,
                                    logCreated: updatedLog.logCreated,
                                    logCreatedBy: updatedLog.logCreatedBy,
                                    logLastModified: updatedLog.logLastModified,
                                    logLastModifiedBy: updatedLog.logLastModifiedBy,
                                    attributeValues: updatedLog.attributeValues,
                                    offlineModeComponents: updatedLog.offlineModeComponents
                                )
                                if original != updatedLog {
                                    HoundLogger.apiResponse.warning(
                                        "Updated log does not match original in LogsRequest.update\nOriginal:\n\(HoundLogger.describe(original))\nUpdated:\n\(HoundLogger.describe(updatedLog))"
                                    )
                                }
                            }
                            else {
                                HoundLogger.apiResponse.warning(
                                    "Failed to find matching log for updated log in LogsRequest.update\nUpdated:\n\(HoundLogger.describe(updatedLog))"
                                )
                            }
                            updatedLogs.append(updatedLog)
                        }
                        DispatchQueue.main.async {
                            completeOnMain(updatedLogs)
                        }
                    }
                }
                return
            }

            // pass back for offline mode
            DispatchQueue.main.async {
                completeOnMain(logsToUpdate)
            }
        }
    }

    @discardableResult static func update(
        dogUUID: UUID,
        dogLogs logsToUpdate: [Log],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping ([Log], RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard !logsToUpdate.isEmpty else {
            completionHandler([], .successResponse, nil)
            return nil
        }

        return RequestBatcher.process(
            items: logsToUpdate,
            limit: Constant.Limit.mutationObjectsPerRequest,
            send: { batch, completion in
                updateBatch(
                    dogUUID: dogUUID,
                    dogLogs: batch,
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
        logUUIDs: [UUID],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard logUUIDs.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }

        return RequestUtils.genericDeleteRequest(
            url: baseURL,
            body: createBody(dogUUID: dogUUID, logUUIDs: logUUIDs),
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior
        ) { (result: RequestUtils.ResponseResult<JSONResponseData>) in
            if result.status == .noResponse {
                for uuid in logUUIDs {
                    OfflineModeManager.shared.addDeletedObjectToQueue(
                        object: OfflineModeDeletedLog(dogUUID: dogUUID, logUUID: uuid, deletedDate: Date())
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
        logUUIDs: [UUID],
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType = .normal,
        authBehavior: RequestUtils.RequestAuthType = .require(customFailureHandler: nil),
        completionHandler: @escaping (RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard logUUIDs.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }

        return RequestBatcher.processStatuses(
            items: logUUIDs,
            limit: Constant.Limit.mutationObjectsPerRequest,
            send: { batch, completion in
                deleteBatch(
                    dogUUID: dogUUID,
                    logUUIDs: batch,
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
