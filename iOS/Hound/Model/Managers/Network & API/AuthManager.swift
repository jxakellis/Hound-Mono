//
//  AuthManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
import GoogleSignIn
import KeychainSwift
import Security

/// Represents which sign in method is currently active for the user.
enum SignInMethod: String {
    case apple
    case google
}

/// Manages authentication information such as Google idToken and Hound
/// access/refresh tokens. Tokens are persisted to the keychain/NSUserDefaults
/// and automatically refreshed when expired.
enum AuthManager: UserDefaultPersistable {
    // MARK: - Stored Properties
    
    private static let keychain = KeychainSwift()
    
    private(set) static var signInMethod: SignInMethod?
    private(set) static var idToken: String?
    private(set) static var accessToken: String?
    private(set) static var refreshToken: String?
    private(set) static var accessTokenExpiration: Date?
    
    /// Returns true if there is enough information stored to attempt authing with the server (doesn't mean we have a valid token currently)
    static var hasRequiredInformationToAuth: Bool {
        guard signInMethod != nil, idToken != nil else { return false }
        return true
    }
    
    // MARK: - Persistence
    
    static func persist() {
        if let method = signInMethod?.rawValue {
            UserDefaults.standard.set(method, forKey: Constant.Key.signInMethod.rawValue)
        }
        else {
            HoundLogger.general.error("AuthManager.persist: signInMethod is nil, cannot persist to UserDefaults")
        }

        if let idToken = idToken {
            if keychain.set(idToken, forKey: Constant.Key.idToken.rawValue) == false {
                HoundLogger.general.error("AuthManager.persist: Failed to set idToken in keychain")
            }
        }
        else {
            HoundLogger.general.error("AuthManager.persist: idToken is nil, cannot persist to keychain")
        }

        if let accessToken = accessToken {
            if keychain.set(accessToken, forKey: Constant.Key.accessToken.rawValue) == false {
                HoundLogger.general.error("AuthManager.persist: Failed to set accessToken in keychain")
            }
        }
        else {
            HoundLogger.general.error("AuthManager.persist: accessToken is nil, cannot persist to keychain")
        }

        if let refreshToken = refreshToken {
            if keychain.set(refreshToken, forKey: Constant.Key.refreshToken.rawValue) == false {
                HoundLogger.general.error("AuthManager.persist: Failed to set refreshToken in keychain")
            }
        }
        else {
            HoundLogger.general.error("AuthManager.persist: refreshToken is nil, cannot persist to keychain")
        }

        if let accessTokenExpiration = accessTokenExpiration {
            UserDefaults.standard.set(accessTokenExpiration.timeIntervalSince1970, forKey: Constant.Key.accessTokenExpiration.rawValue)
        }
        else {
            HoundLogger.general.error("AuthManager.persist: accessTokenExpiration is nil, cannot persist to UserDefaults")
        }
    }
    
    static func retrieve() {
        if let methodString = UserDefaults.standard.string(forKey: Constant.Key.signInMethod.rawValue) {
            if let method = SignInMethod(rawValue: methodString) {
                signInMethod = method
            }
            else {
                HoundLogger.general.error("AuthManager.retrieve: Invalid signInMethod raw value \(methodString)")
            }
        }
        else {
            HoundLogger.general.error("AuthManager.retrieve: No data found for signInMethod in UserDefaults")
        }

        if let token = keychain.get(Constant.Key.idToken.rawValue) {
            idToken = token
        }
        else if keychain.lastResultCode == errSecItemNotFound {
            HoundLogger.general.error("AuthManager.retrieve: No idToken found in keychain")
        }
        else {
            HoundLogger.general.error("AuthManager.retrieve: Failed to get idToken from keychain: \(keychain.lastResultCode)")
        }

        if let token = keychain.get(Constant.Key.accessToken.rawValue) {
            accessToken = token
        }
        else if keychain.lastResultCode == errSecItemNotFound {
            HoundLogger.general.error("AuthManager.retrieve: No accessToken found in keychain")
        }
        else {
            HoundLogger.general.error("AuthManager.retrieve: Failed to get accessToken from keychain: \(keychain.lastResultCode)")
        }

        if let token = keychain.get(Constant.Key.refreshToken.rawValue) {
            refreshToken = token
        }
        else if keychain.lastResultCode == errSecItemNotFound {
            HoundLogger.general.error("AuthManager.retrieve: No refreshToken found in keychain")
        }
        else {
            HoundLogger.general.error("AuthManager.retrieve: Failed to get refreshToken from keychain: \(keychain.lastResultCode)")
        }

        if let expIntervalAny = UserDefaults.standard.object(forKey: Constant.Key.accessTokenExpiration.rawValue) {
            if let expInterval = expIntervalAny as? TimeInterval {
                accessTokenExpiration = Date(timeIntervalSince1970: expInterval)
            }
            else {
                HoundLogger.general.error("AuthManager.retrieve: Failed to decode accessTokenExpiration as TimeInterval")
            }
        }
        else {
            HoundLogger.general.error("AuthManager.retrieve: No data found for accessTokenExpiration in UserDefaults")
        }
    }
    
    static func reset() {
        HoundLogger.general.debug("AuthManager.reset: Resetting")
        signInMethod = nil
        idToken = nil
        accessToken = nil
        refreshToken = nil
        accessTokenExpiration = nil
        
        UserDefaults.standard.removeObject(forKey: Constant.Key.signInMethod.rawValue)
        keychain.delete(Constant.Key.idToken.rawValue)
        keychain.delete(Constant.Key.accessToken.rawValue)
        keychain.delete(Constant.Key.refreshToken.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.accessTokenExpiration.rawValue)
    }
    
    // MARK: - Login & Refresh
    
    enum LoginResult {
        case success
        case noUser
        case invalidSignIn
        case tokenExpired
        case failure
    }
    
    static func loginWithGoogle(idToken: String, completion: @escaping (LoginResult) -> Void) {
        login(idToken: idToken, method: .google, request: AuthRequest.postGoogle, completion: completion)
    }
    
    static func loginWithApple(idToken: String, completion: @escaping (LoginResult) -> Void) {
        login(idToken: idToken, method: .apple, request: AuthRequest.postApple, completion: completion)
    }
    
    private typealias LoginRequestFunction = (String, ResponseAutomaticErrorAlertType, RequestSourceFunctionType, @escaping (String?, String?, ResponseStatusType, HoundError?) -> Void) -> Progress?
    
    private static func login(
        idToken: String,
        method: SignInMethod,
        request: @escaping (String, ResponseAutomaticErrorAlertType, RequestSourceFunctionType, @escaping (String?, String?, ResponseStatusType, HoundError?) -> Void) -> Progress?,
        completion: @escaping (LoginResult) -> Void,
        accountCreationAttempted: Bool = false
    ) {
        AuthManager.signInMethod = method
        _ = request(idToken, .automaticallyAlertForNone, .normal) { access, refresh, status, error in
            guard status == .successResponse, let access = access, let refresh = refresh else {
                handleLoginFailure(
                    idToken: idToken,
                    method: method,
                    request: request,
                    error: error,
                    completion: completion,
                    accountCreationAttempted: accountCreationAttempted
                )
                return
            }
            AuthManager.signInMethod = method
            AuthManager.idToken = idToken
            AuthManager.accessToken = access
            AuthManager.refreshToken = refresh
            if let exp = decodeExpiration(fromJWT: access) {
                AuthManager.accessTokenExpiration = Date(timeIntervalSince1970: TimeInterval(exp))
            }
            // Persist newly received authentication details immediately so
            // subsequent launches use the latest tokens and don't attempt to
            // refresh with a revoked token.
            AuthManager.persist()
            completion(.success)
        }
    }
    
    /// Handles login failures by attempting account creation when needed and
    /// mapping server errors to `LoginResult`.
    private static func handleLoginFailure(
        idToken: String,
        method: SignInMethod,
        request: @escaping (String, ResponseAutomaticErrorAlertType, RequestSourceFunctionType, @escaping (String?, String?, ResponseStatusType, HoundError?) -> Void) -> Progress?,
        error: HoundError?,
        completion: @escaping (LoginResult) -> Void,
        accountCreationAttempted: Bool
    ) {
        let name = error?.name
        if name == Constant.Error.PermissionResponseError.noUser.error(requestId: -1).name {
            guard accountCreationAttempted == false else {
                AuthManager.signInMethod = nil
                completion(.noUser)
                return
            }
            
            let body: JSONRequestBody = [Constant.Key.idToken.rawValue: .string(idToken)]
            UserRequest.create(errorAlert: .automaticallyAlertForNone, additionalBody: body) { createStatus, _ in
                guard createStatus == .successResponse else {
                    AuthManager.signInMethod = nil
                    completion(.noUser)
                    return
                }
                login(
                    idToken: idToken,
                    method: method,
                    request: request,
                    completion: completion,
                    accountCreationAttempted: true
                )
            }
        }
        else if name == Constant.Error.PermissionResponseError.invalidSignInMethod.error(requestId: -1).name {
            AuthManager.signInMethod = nil
            forceUserToReLogin()
            completion(.invalidSignIn)
        }
        else if name == Constant.Error.PermissionResponseError.tokenExpired.error(requestId: -1).name {
            AuthManager.signInMethod = nil
            forceUserToReLogin()
            completion(.tokenExpired)
        }
        else {
            AuthManager.signInMethod = nil
            forceUserToReLogin()
            completion(.failure)
        }
    }
    
    private static func refreshTokens(completion: @escaping (Bool) -> Void) {
        guard let refresh = AuthManager.refreshToken else {
            completion(false)
            return
        }
        AuthRequest.postRefresh(
            refreshToken: refresh,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .normal
        ) { access, newRefresh, status, _ in
            guard status == .successResponse,
                  let access = access,
                  let newRefresh = newRefresh
            else {
                completion(false)
                return
            }
            AuthManager.accessToken = access
            AuthManager.refreshToken = newRefresh
            if let exp = decodeExpiration(fromJWT: access) {
                AuthManager.accessTokenExpiration = Date(timeIntervalSince1970: TimeInterval(exp))
            }
            // Save refreshed tokens right away to avoid using outdated values
            // if the app terminates before a later persistence cycle.
            AuthManager.persist()
            completion(true)
        }
    }
    
    private static var refreshInProgress = false
    private static var refreshWaiters: [(Bool) -> Void] = []
    
    /// Ensures that the current access token exists and is not expired. This
    /// check subtracts 30 seconds from the server-provided expiration to
    /// account for potential clock skew and proactively refresh the token.
    /// Returns true in the completion handler if a valid token is available.
    static func ensureAccessTokenValid(completion: @escaping (Bool) -> Void) {
        if AuthManager.accessToken != nil,
           let exp = AuthManager.accessTokenExpiration,
           exp > Date().addingTimeInterval(30) {
            completion(true)
            return
        }
        if refreshInProgress {
            refreshWaiters.append(completion)
            return
        }
        refreshInProgress = true
        refreshTokens { refreshed in
            if refreshed == false {
                reauthenticate { success in
                    if success == false { PersistenceManager.clearStorageToReloginToAccount() }
                    // release waiters
                    let waiters = refreshWaiters
                    refreshWaiters.removeAll()
                    refreshInProgress = false
                    waiters.forEach { $0(success) }
                    completion(success)
                }
                return
            }
            let waiters = refreshWaiters
            refreshWaiters.removeAll()
            refreshInProgress = false
            waiters.forEach { $0(true) }
            completion(true)
        }
    }
    
    /// Called when server indicates token is invalid. Attempts to reauthenticate
    /// using stored credentials, refreshing provider tokens if needed. Returns
    /// true on success.
    static func reauthenticate(completion: @escaping (Bool) -> Void) {
        switch AuthManager.signInMethod {
        case .google:
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(
                clientID: Constant.Development.googleClientID,
                serverClientID: Constant.Development.googleServerClientID
            )
            GIDSignIn.sharedInstance.restorePreviousSignIn { user, error in
                guard error == nil, let user = user else {
                    completion(false)
                    return
                }
                user.refreshTokensIfNeeded { refreshedUser, refreshError in
                    guard refreshError == nil,
                          let refreshedUser = refreshedUser,
                          let idToken = refreshedUser.idToken?.tokenString
                    else {
                        forceUserToReLogin()
                        completion(false)
                        return
                    }
                    AuthManager.accessToken = nil
                    AuthManager.refreshToken = nil
                    AuthManager.accessTokenExpiration = nil
                    loginWithGoogle(idToken: idToken) { result in
                        completion(result == .success)
                    }
                }
            }
        case .apple:
            guard let idToken = AuthManager.idToken else {
                forceUserToReLogin()
                completion(false)
                return
            }
            AuthManager.accessToken = nil
            AuthManager.refreshToken = nil
            AuthManager.accessTokenExpiration = nil
            loginWithApple(idToken: idToken) { result in
                completion(result == .success)
            }
        case .none:
            forceUserToReLogin()
            completion(false)
        }
    }
    
    // MARK: - Request Helpers
    
    /// Adds the appropriate authentication headers to a request. Completion
    /// handler returns the updated request or an authentication error.
    static func applyAuthentication(to request: URLRequest, completion: @escaping (URLRequest?, HoundError?) -> Void) {
        switch AuthManager.signInMethod {
        case .google, .apple:
            ensureAccessTokenValid { valid in
                guard valid, let token = AuthManager.accessToken else {
                    let error = Constant.Error.PermissionResponseError.invalidSession.error(requestId: -1)
                    completion(nil, error)
                    return
                }
                var req = request
                req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                completion(req, nil)
            }
        case .none:
            let error = Constant.Error.PermissionResponseError.noUser.error(requestId: -1)
            completion(nil, error)
        }
    }
    
    // Determines the type of auth-related error returned by the server.
    enum AuthErrorType {
        case tokenExpired
        case invalidSession
        case invalidSignInMethod
        case none
    }
    
    static func authErrorType(for error: HoundError?) -> AuthErrorType {
        guard let name = error?.name else { return .none }
        if name == Constant.Error.PermissionResponseError.tokenExpired.error(requestId: -1).name {
            return .tokenExpired
        }
        if name == Constant.Error.PermissionResponseError.invalidSession.error(requestId: -1).name {
            return .invalidSession
        }
        if name == Constant.Error.PermissionResponseError.invalidSignInMethod.error(requestId: -1).name {
            return .invalidSignInMethod
        }
        return .none
    }
    
    // MARK: - Helpers
    
    private static func decodeExpiration(fromJWT token: String) -> Int? {
        let segments = token.split(separator: ".")
        guard segments.count > 1 else { return nil }
        var base64 = String(segments[1])
        // Base64URL decode
        base64 = base64.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        let paddedLength = base64.count + (4 - base64.count % 4) % 4
        base64 = base64.padding(toLength: paddedLength, withPad: "=", startingAt: 0)
        guard let data = Data(base64Encoded: base64),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let exp = json["exp"].decodeAsInt() else { return nil }
        return exp
    }
    
    private static func forceUserToReLogin() {
        PersistenceManager.clearStorageToReloginToAccount()
        PresentationManager.dismissToViewControllerIfNotPresentingOrQueued(target: ServerSyncVC.self, barrier: ServerLoginIntroductionVC.self)
    }
}
