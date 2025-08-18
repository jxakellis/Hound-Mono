//
//  TriggersRequest.swift
//  Hound
//
//  Created by Jonathan Xakellis on 5/14/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum TriggersRequest {
    static var baseURL: URL { DogsRequest.baseURL.appendingPathComponent("/dogTriggers") }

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

    @discardableResult static func get(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        trigger: Trigger,
        completionHandler: @escaping (
            Trigger?,
            ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        let body: JSONRequestBody = trigger.createBody(dogUUID: dogUUID)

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
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in TriggersRequest.get")
                }
            }

            if let triggerBody = triggersBody?.first {
                completionHandler(
                    Trigger(fromBody: triggerBody, triggerToOverride: trigger.copy() as? Trigger),
                    result.status,
                    result.houndError
                )
                return
            }

            completionHandler(trigger, result.status, result.houndError)
        }
    }

    @discardableResult static func create(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        dogTriggers: [Trigger],
        completionHandler: @escaping (
            ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard dogTriggers.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }

        let body = createBody(dogUUID: dogUUID, dogTriggers: dogTriggers)

        return RequestUtils.genericPostRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
            for trigger in dogTriggers {
                trigger.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
            }

            guard result.status != .failureResponse else {
                completionHandler(result.status, result.houndError)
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
                    HoundLogger.apiResponse.warning("Failed to decode success envelope in TriggersRequest.create")
                }
            }

            if let bodies = triggersBody {
                for body in bodies {
                    guard let id = body[Constant.Key.triggerId.rawValue] as? Int,
                          let uuidString = body[Constant.Key.triggerUUID.rawValue] as? String,
                          let uuid = UUID.fromString(UUIDString: uuidString) else { continue }
                    dogTriggers.first(where: { $0.triggerUUID == uuid })?.triggerId = id
                }
            }

            completionHandler(result.status, result.houndError)
        }
    }

    @discardableResult static func update(
        errorAlert: ResponseAutomaticErrorAlertType,
        sourceFunction: RequestSourceFunctionType = .normal,
        dogUUID: UUID,
        dogTriggers: [Trigger],
        completionHandler: @escaping (
            ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard dogTriggers.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }

        let body = createBody(dogUUID: dogUUID, dogTriggers: dogTriggers)

        return RequestUtils.genericPutRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
            for trigger in dogTriggers {
                trigger.offlineModeComponents.updateInitialAttemptedSyncDate(initialAttemptedSyncDate: result.status == .noResponse ? Date() : nil)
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
        triggerUUIDs: [UUID],
        completionHandler: @escaping (
            ResponseStatusType,
            HoundError?
        ) -> Void
    ) -> Progress? {
        guard triggerUUIDs.count >= 1 else {
            completionHandler(.successResponse, nil)
            return nil
        }

        let body: JSONRequestBody = {
            var triggerBodies: [JSONRequestBody] = []
            for UUID in triggerUUIDs {
                var entry: JSONRequestBody = [:]
                entry[Constant.Key.dogUUID.rawValue] = .string(dogUUID.uuidString)
                entry[Constant.Key.triggerUUID.rawValue] = .string(UUID.uuidString)
                triggerBodies.append(entry)
            }
            return [Constant.Key.dogTriggers.rawValue: .array(
                triggerBodies.map { .object($0.compactMapValues { $0 }) }
            )]
        }()

        return RequestUtils.genericDeleteRequest(
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            url: baseURL,
            body: body
        ) { (result: ResponseResult<JSONResponseData>) in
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
}
