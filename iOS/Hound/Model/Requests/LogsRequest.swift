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
        let logBodies = dogLogs.map { $0.createBody(dogUUID: dogUUID) }

        let body: JSONRequestBody = [Constant.Key.dogLogs.rawValue: .array(
            logBodies.map { .object($0.compactMapValues { $0 }) }
        )]
        return body
    }

    @discardableResult static func get(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        log: Log,
        completionHandler: @escaping (Log?, ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        let body: JSONRequestBody = log.createBody(dogUUID: dogUUID)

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

            var logsBody: [JSONResponseBody]?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let json = data.toJSONResponseBody
                    if let array = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] {
                        logsBody = array
                    }
                    else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody {
                        logsBody = [single]
                    }
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in LogsRequest.get")
                }
            }

            if let logBody = logsBody?.first {
                completionHandler(Log(fromBody: logBody, logToOverride: log.copy() as? Log), result.status, result.houndError)
                return
            }

            completionHandler(log, result.status, result.houndError)
        }
    }

    @discardableResult static func create(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        dogLogs: [Log],
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard !dogLogs.isEmpty else {
            completionHandler(.successResponse, nil)
            return nil
        }

        let body = createBody(dogUUID: dogUUID, dogLogs: dogLogs)

        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
            for log in dogLogs {
                log.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }

            guard result.status != .failureResponse else {
                completionHandler(result.status, result.houndError)
                return
            }

            var dogsBody: [JSONResponseBody]?
            if result.status == .successResponse {
                if case let .success(_, data)? = result.envelope {
                    let json = data.toJSONResponseBody
                    if let array = json[Constant.Key.rows.rawValue] as? [JSONResponseBody] {
                        dogsBody = array
                    }
                    else if let single = json[Constant.Key.row.rawValue] as? JSONResponseBody {
                        dogsBody = [single]
                    }
                }
                else {
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in LogsRequest.create")
                }
            }

            if let bodies = dogsBody {
                for body in bodies {
                    guard let id = body[Constant.Key.logId.rawValue] as? Int,
                          let uuidString = body[Constant.Key.logUUID.rawValue] as? String,
                          let uuid = UUID.fromString(UUIDString: uuidString) else { continue }
                    dogLogs.first(where: { $0.logUUID == uuid })?.logId = id
                }
            }

            completionHandler(result.status, result.houndError)
        }
    }

    @discardableResult static func update(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        dogLogs: [Log],
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard dogLogs.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }

        let body = createBody(dogUUID: dogUUID, dogLogs: dogLogs)

        return RequestUtils.genericPutRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
            for log in dogLogs {
                log.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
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
        logUUIDs: [UUID],
        completionHandler: @escaping (ResponseStatusType, HoundError?) -> Void
    ) -> Progress? {
        guard logUUIDs.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }

        let body: JSONRequestBody = {
            var logBodies: [JSONRequestBody] = []
            for UUID in logUUIDs {
                var entry: JSONRequestBody = [:]
                entry[Constant.Key.dogUUID.rawValue] = .string(dogUUID.uuidString)
                entry[Constant.Key.logUUID.rawValue] = .string(UUID.uuidString)
                logBodies.append(entry)
            }
            return [Constant.Key.dogLogs.rawValue: .array(
                logBodies.map { .object($0.compactMapValues { $0 }) }
            )]
        }()

        return RequestUtils.genericDeleteRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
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
}
