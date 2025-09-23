//
//  RequestUtils.swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/6/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

private enum HoundJSON {
    static let decoder = JSONDecoder()
}

/// abstractions used by other endpoint classes to make their request to the server, not used anywhere else in hound so therefore internal to endpoints and api requests.
enum RequestUtils {
    static var baseURL: URL {
        URL(string: Constant.Development.url)! // swiftlint:disable:this force_unwrapping
    }
    
    private static let session = URLSession(configuration: {
        let sessionConfig = URLSessionConfiguration.default
        sessionConfig.timeoutIntervalForRequest = 15.0
        sessionConfig.timeoutIntervalForResource = 30.0
        sessionConfig.waitsForConnectivity = false
        return sessionConfig
    }())
    
    static func genericGetRequest<T: Decodable>(
        url: URL,
        body: JSONRequestBody,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType,
        authBehavior: RequestAuthType,
        completion: @escaping (RequestUtils.ResponseResult<T>) -> Void
    ) -> Progress? {
        var req = URLRequest(url: url)
        req.httpMethod = "PATCH"
        req.addValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: body.toAnyDictionary())
        return genericRequest(
            request: req,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior,
            isRetry: false,
            completion: completion
        )
    }
    
    static func genericPostRequest<T: Decodable>(
        url: URL,
        body: JSONRequestBody,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType,
        authBehavior: RequestAuthType,
        completion: @escaping (RequestUtils.ResponseResult<T>) -> Void
    ) -> Progress? {
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.addValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: body.toAnyDictionary())
        return genericRequest(
            request: req,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior,
            isRetry: false,
            completion: completion
        )
    }
    
    static func genericPutRequest<T: Decodable>(
        url: URL,
        body: JSONRequestBody,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType,
        authBehavior: RequestAuthType,
        completion: @escaping (RequestUtils.ResponseResult<T>) -> Void
    ) -> Progress? {
        var req = URLRequest(url: url)
        req.httpMethod = "PUT"
        req.addValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: body.toAnyDictionary())
        return genericRequest(
            request: req,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior,
            isRetry: false,
            completion: completion
        )
    }
    
    static func genericDeleteRequest<T: Decodable>(
        url: URL,
        body: JSONRequestBody,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType,
        authBehavior: RequestAuthType,
        completion: @escaping (RequestUtils.ResponseResult<T>) -> Void
    ) -> Progress? {
        var req = URLRequest(url: url)
        req.httpMethod = "DELETE"
        req.addValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: body.toAnyDictionary())
        return genericRequest(
            request: req,
            errorAlert: errorAlert,
            sourceFunction: sourceFunction,
            authBehavior: authBehavior,
            isRetry: false,
            completion: completion
        )
    }
    
    private static func genericRequest<T: Decodable>(
        request originalRequest: URLRequest,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType,
        authBehavior: RequestAuthType,
        isRetry: Bool,
        completion: @escaping (RequestUtils.ResponseResult<T>) -> Void
    ) -> Progress? {
        // If NetworkConnectivityManager has determined that there is no internet connection, return noResponse and invoke OfflineModeManager to start attempting to re-sync data once a connection is restored
        guard ConnectivityManager.shared.connectivityStatus == .notDetermined || ConnectivityManager.shared.connectivityStatus == .connected else {
            DispatchQueue.main.async {
                HoundLogger.apiResponse.debug(
                    "No Internet Connection for \(originalRequest.url?.description ?? Constant.Visual.Text.unknownText); Providing .noResponse w/o Performing API Call"
                )
                let houndError = Constant.Error.APIGeneralRequest.noInternetConnection.error()
                if errorAlert == .automaticallyAlertForAll {
                    houndError.alert()
                }
                completion(ResponseResult(status: .noResponse, envelope: nil, houndError: houndError))
                // This has to be after completionHandler, otherwise there will be nothing to sync so OfflineModeManager won't monitor anything
                OfflineModeManager.shared.checkForSync(behavior: .waitForSyncCompletion)
            }
            return nil
        }
        // If sourceFunction is normal and OfflineModeManager is actively syncing, return noResponse as we want OfflineModeManager to finish syncing before trying to perform any more requests
        guard (sourceFunction == .normal && OfflineModeManager.shared.isSyncInProgress) == false else {
            DispatchQueue.main.async {
                HoundLogger.apiResponse.debug(
                    "Offline Mode Manager Sync in Progress for \(originalRequest.url?.description ?? Constant.Visual.Text.unknownText); Providing .noResponse w/o Performing API Call"
                )
                let houndError = Constant.Error.APIGeneralRequest.noInternetConnection.error()
                if errorAlert == .automaticallyAlertForAll {
                    houndError.alert()
                }
                completion(ResponseResult(status: .noResponse, envelope: nil, houndError: houndError))
                OfflineModeManager.shared.checkForSync(behavior: .waitForSyncCompletion)
            }
            return nil
        }
        
        let progress = Progress(totalUnitCount: 1)
        DispatchQueue.global(qos: .userInitiated).async {
            let startTask: (URLRequest) -> Progress = { req in
                HoundLogger.apiRequest.debug("\(req.httpMethod ?? Constant.Visual.Text.unknownText) Request for \(req.url?.description ?? Constant.Visual.Text.unknownText)")
                let task = session.dataTask(with: req) { data, resp, err in
                    handleNetworkResponse(
                        originalRequest: originalRequest,
                        request: req,
                        data: data,
                        resp: resp as? HTTPURLResponse,
                        error: err,
                        errorAlert: errorAlert,
                        sourceFunction: sourceFunction,
                        authBehavior: authBehavior,
                        isRetry: isRetry,
                        completion: completion
                    )
                }
                RateLimitQueueManager.shared.enqueue(dataTask: task)
                return task.progress
            }
            
            switch authBehavior {
            case .ignore:
                var req = originalRequest
                req.setValue(AppVersion.current.rawValue, forHTTPHeaderField: "houndheader-appversion")
                let taskProgress = startTask(req)
                progress.addChild(taskProgress, withPendingUnitCount: 1)
            case .require(let customFailureHandler):
                AuthManager.applyAuthentication(to: originalRequest) { authedRequest, authError in
                    guard var req = authedRequest else {
                        let resolvedError = authError ?? Constant.Error.APIPermissionResponse.invalidSession.error(requestId: -1)
                        if let authFailure = AuthManager.AuthFailureResult.from(houndError: resolvedError) {
                            handleAuthSideEffects(
                                for: authFailure,
                                houndError: resolvedError,
                                behavior: authBehavior
                            )
                        }
                        DispatchQueue.main.async {
                            completion(ResponseResult(status: .failureResponse, envelope: nil, houndError: resolvedError))
                        }
                        return
                    }
                    req.setValue(AppVersion.current.rawValue, forHTTPHeaderField: "houndheader-appversion")
                    let taskProgress = startTask(req)
                    progress.addChild(taskProgress, withPendingUnitCount: 1)
                }
            }
        }
        return progress
    }
    
    private static func handleNetworkResponse<T: Decodable>(
        originalRequest: URLRequest,
        request: URLRequest,
        data: Data?,
        resp: HTTPURLResponse?,
        error: Error?,
        errorAlert: RequestUtils.ResponseAutomaticErrorAlertType,
        sourceFunction: RequestUtils.RequestSourceFunctionType,
        authBehavior: RequestAuthType,
        isRetry: Bool,
        completion: @escaping (RequestUtils.ResponseResult<T>) -> Void
    ) {
        guard error == nil, let resp, let data else {
            let houndError = defaultNoResponseError(forHTTPMethod: request.httpMethod)
            HoundLogger.apiResponse.warning(
                "No \(request.httpMethod ?? Constant.Visual.Text.unknownText) Response for \(request.url?.description ?? Constant.Visual.Text.unknownText)\nData Task Error: \(error?.localizedDescription ?? Constant.Visual.Text.unknownText)"
            )
            DispatchQueue.main.async {
                if errorAlert == .automaticallyAlertForAll { houndError.alert() }
                completion(ResponseResult(status: .noResponse, envelope: nil, houndError: houndError))
                OfflineModeManager.shared.checkForSync(behavior: .waitForSyncCompletion)
            }
            return
        }
        
        guard (200 ... 299).contains(resp.statusCode) else {
            let envelope = try? HoundJSON.decoder.decode(ResponseBodyEnvelope<T>.self, from: data)
            
            let codeStr: String? = {
                if case let .failure(_, err)? = envelope { return err.code }
                return nil
            }()
            let requestId: Int = {
                if case let .failure(id, _)? = envelope { return id ?? -1 }
                return -1
            }()
            
            // Attempt to see if this isn't a retry and we are applying auth (so we can retry one more time and apply auth)
            guard !isRetry, case .require = authBehavior else {
                // either no auth required or a retry, so we just fail
                let houndError = mapFailureHoundError(httpMethod: request.httpMethod, codeStr: codeStr, requestId: requestId)
                logFailure(request: request, envelope: envelope)
                DispatchQueue.main.async {
                    // App version hard-stop
                    if houndError.code == Constant.Error.APIGeneralResponse.appVersionOutdated.error(requestId: -1).code {
                        houndError.alert()
                        completion(ResponseResult(status: .failureResponse, envelope: envelope, houndError: houndError))
                        return
                    }
                    
                    if errorAlert == .automaticallyAlertForAll || errorAlert == .automaticallyAlertOnlyForFailure {
                        houndError.alert()
                    }
                    handleNonAuthSideEffects(for: houndError)
                    completion(ResponseResult(status: .failureResponse, envelope: envelope, houndError: houndError))
                }
                return
            }
            
            // Auth handling (only once and only for requests that actually require authentication)
            let serverError = codeStr.flatMap { Constant.Error.error(errorCode: $0, requestId: requestId) }
            let authError = AuthManager.AuthFailureResult.from(houndError: serverError)
            
            if let authError {
                switch authError {
                case .tokenExpired, .invalidSession:
                    AuthManager.reauthenticate { authResult in
                        switch authResult {
                        case .success:
                            _ = genericRequest(
                                request: originalRequest,
                                errorAlert: errorAlert,
                                sourceFunction: sourceFunction,
                                authBehavior: authBehavior,
                                isRetry: true,
                                completion: completion
                            )
                        case .noInternet:
                            DispatchQueue.main.async {
                                let offlineError = Constant.Error.APIGeneralRequest.noInternetConnection.error()
                                if errorAlert == .automaticallyAlertForAll { offlineError.alert() }
                                completion(ResponseResult(status: .noResponse, envelope: nil, houndError: offlineError))
                                OfflineModeManager.shared.checkForSync(behavior: .waitForSyncCompletion)
                            }
                        case .failure:
                            let houndError = mapFailureHoundError(httpMethod: request.httpMethod, codeStr: codeStr, requestId: requestId)
                            logFailure(request: request, envelope: envelope)
                            handleAuthSideEffects(
                                for: authError,
                                houndError: houndError,
                                behavior: authBehavior
                            )
                            DispatchQueue.main.async {
                                handleNonAuthSideEffects(for: houndError)
                                if errorAlert == .automaticallyAlertForAll || errorAlert == .automaticallyAlertOnlyForFailure {
                                    houndError.alert()
                                }
                                completion(ResponseResult(status: .failureResponse, envelope: envelope, houndError: houndError))
                            }
                        }
                    }
                    return
                case .invalidSignInMethod, .noUser:
                    let houndError = mapFailureHoundError(httpMethod: request.httpMethod, codeStr: codeStr, requestId: requestId)
                    logFailure(request: request, envelope: envelope)
                    handleAuthSideEffects(
                        for: authError,
                        houndError: houndError,
                        behavior: authBehavior
                    )
                    DispatchQueue.main.async {
                        handleNonAuthSideEffects(for: houndError)
                        if errorAlert == .automaticallyAlertForAll || errorAlert == .automaticallyAlertOnlyForFailure {
                            houndError.alert()
                        }
                        completion(ResponseResult(status: .failureResponse, envelope: envelope, houndError: houndError))
                    }
                    return
                }
            }
            return
        }
        
        // If the server returns a success with no body, treat it as a valid success.
        if data.isEmpty {
            HoundLogger.apiResponse.debug("Success \(request.httpMethod ?? Constant.Visual.Text.unknownText) Response for \(request.url?.description ?? Constant.Visual.Text.unknownText) with empty body")
            DispatchQueue.main.async {
                completion(ResponseResult(status: .successResponse, envelope: nil, houndError: nil))
            }
            return
        }
        
        do {
            let envelope = try HoundJSON.decoder.decode(ResponseBodyEnvelope<T>.self, from: data)
            HoundLogger.apiResponse.debug("Success \(request.httpMethod ?? Constant.Visual.Text.unknownText) Response for \(request.url?.description ?? Constant.Visual.Text.unknownText)")
            DispatchQueue.main.async {
                completion(ResponseResult(status: .successResponse, envelope: envelope, houndError: nil))
            }
        }
        catch {
            // Malformed success body → surface as failureResponse with generic error
            let houndError = mapFailureHoundError(httpMethod: request.httpMethod, codeStr: nil, requestId: -1)
            HoundLogger.apiResponse.warning(
                "Decoding failure for \(request.httpMethod ?? Constant.Visual.Text.unknownText) \(request.url?.description ?? Constant.Visual.Text.unknownText): \(error)"
            )
            DispatchQueue.main.async {
                if errorAlert == .automaticallyAlertForAll || errorAlert == .automaticallyAlertOnlyForFailure {
                    houndError.alert()
                }
                completion(ResponseResult(status: .failureResponse, envelope: nil, houndError: houndError))
            }
        }
    }
    
    // MARK: - Helpers
    
    private static func defaultNoResponseError(forHTTPMethod method: String?) -> HoundError {
        switch method {
        case "PATCH": return Constant.Error.APIGeneralResponse.NoResponse.getNoResponse.error()
        case "POST": return Constant.Error.APIGeneralResponse.NoResponse.postNoResponse.error()
        case "PUT": return Constant.Error.APIGeneralResponse.NoResponse.putNoResponse.error()
        case "DELETE": return Constant.Error.APIGeneralResponse.NoResponse.deleteNoResponse.error()
        default: return Constant.Error.APIGeneralResponse.NoResponse.getNoResponse.error()
        }
    }
    
    private static func mapFailureHoundError(httpMethod method: String?, codeStr: String?, requestId: Int) -> HoundError {
        if let code = codeStr, let e = Constant.Error.error(errorCode: code, requestId: requestId) {
            return e
        }
        switch method {
        case "PATCH": return Constant.Error.APIGeneralResponse.Failure.getFailureResponse.error(requestId: requestId)
        case "POST": return Constant.Error.APIGeneralResponse.Failure.postFailureResponse.error(requestId: requestId)
        case "PUT": return Constant.Error.APIGeneralResponse.Failure.putFailureResponse.error(requestId: requestId)
        case "DELETE": return Constant.Error.APIGeneralResponse.Failure.deleteFailureResponse.error(requestId: requestId)
        default: return Constant.Error.APIGeneralResponse.Failure.getFailureResponse.error(requestId: requestId)
        }
    }
    
    private static func logFailure<T>(request: URLRequest, envelope: ResponseBodyEnvelope<T>?) {
        let urlStr = request.url?.description ?? Constant.Visual.Text.unknownText
        let method = request.httpMethod ?? Constant.Visual.Text.unknownText
        let msg: String = {
            if case let .failure(_, err)? = envelope {
                return " Message: \(err.message) Code: \(err.code) Type: \(err.name)"
            }
            return " Message: \(Constant.Visual.Text.unknownText) Code: \(Constant.Visual.Text.unknownText) Type: \(Constant.Visual.Text.unknownText)"
        }()
        HoundLogger.apiResponse.warning("Failure \(method) Response for \(urlStr)\n\(msg)")
    }
    
    private static func handleAuthSideEffects(
        for authError: AuthManager.AuthFailureResult,
        houndError: HoundError,
        behavior: RequestAuthType
    ) {
        switch behavior {
        case .ignore:
            break
        case .require(customFailureHandler: let customFailureHandler):
            if let customFailureHandler {
                customFailureHandler.perform(authError, houndError)
            }
            else {
                DispatchQueue.main.async {
                    AuthManager.forceUserToReLogin()
                }
            }
        }
    }
    
    private static func handleNonAuthSideEffects(for houndError: HoundError) {
        if houndError.code == Constant.Error.APIPermissionResponse.noFamily.error(requestId: -1).code {
            PersistenceManager.clearStorageToRejoinFamily()
            PresentationManager.dismissToViewControllerIfNotPresentingOrQueued(target: ServerSyncVC.self, barrier: ServerLoginIntroductionVC.self)
        }
        else if houndError.code == Constant.Error.APIFamilyReponse.deletedDog.error(requestId: -1).code ||
                    houndError.code == Constant.Error.APIFamilyReponse.deletedLog.error(requestId: -1).code ||
                    houndError.code == Constant.Error.APIFamilyReponse.deletedReminder.error(requestId: -1).code ||
                    houndError.code == Constant.Error.APIFamilyReponse.deletedTrigger.error(requestId: -1).code {
            AppRefreshManager.shared.requestDogManagerRefresh()
        }
        else if houndError.code == Constant.Error.APIGeneralResponse.rateLimitExceeded.error(requestId: -1).code {
            RateLimitQueueManager.shared.lastDateRateLimitReceived = Date()
        }
    }
}
