//
//  AuthManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
import KeychainSwift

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

    private(set) static var signInMethod: SignInMethod? = nil
    private(set) static var idToken: String? = nil
    private(set) static var accessToken: String? = nil
    private(set) static var refreshToken: String? = nil
    private(set) static var accessTokenExpiration: Date? = nil
    
    // MARK: - Persistence
    
    static func persist(toUserDefaults: UserDefaults) {
        if let methodString = toUserDefaults.string(forKey: Constant.Key.signInMethod.rawValue) {
            signInMethod = SignInMethod(rawValue: methodString)
        }
        idToken = keychain.get(Constant.Key.idToken.rawValue)
        accessToken = keychain.get(Constant.Key.accessToken.rawValue)
        refreshToken = keychain.get(Constant.Key.refreshToken.rawValue)
        if let expInterval = toUserDefaults.object(forKey: Constant.Key.accessTokenExpiration.rawValue) as? TimeInterval {
            accessTokenExpiration = Date(timeIntervalSince1970: expInterval)
        }
    }
    
    static func load(fromUserDefaults: UserDefaults) {
        fromUserDefaults.set(signInMethod?.rawValue, forKey: Constant.Key.signInMethod.rawValue)
        if let idToken = idToken {
            keychain.set(idToken, forKey: Constant.Key.idToken.rawValue)
        }
        if let accessToken = accessToken {
            keychain.set(accessToken, forKey: Constant.Key.accessToken.rawValue)
        }
        if let refreshToken = refreshToken {
            keychain.set(refreshToken, forKey: Constant.Key.refreshToken.rawValue)
        }
        if let accessTokenExpiration = accessTokenExpiration {
            fromUserDefaults.set(accessTokenExpiration.timeIntervalSince1970, forKey: Constant.Key.accessTokenExpiration.rawValue)
        }
    }
    
    static func clear() {
        signInMethod = nil
        idToken = nil
        accessToken = nil
        refreshToken = nil
        accessTokenExpiration = nil
        keychain.delete(Constant.Key.idToken.rawValue)
        keychain.delete(Constant.Key.accessToken.rawValue)
        keychain.delete(Constant.Key.refreshToken.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.signInMethod.rawValue)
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
        AuthRequest.postGoogle(idToken: idToken, errorAlert: .automaticallyAlertForNone) { access, refresh, status, error in
            guard status == .successResponse, let access = access, let refresh = refresh else {
                let name = error?.name
                if name == Constant.Error.PermissionResponseError.noUser(requestId: -1).name {
                    completion(.noUser)
                } else if name == Constant.Error.PermissionResponseError.invalidSignInMethod(requestId: -1).name {
                    completion(.invalidSignIn)
                } else if name == Constant.Error.PermissionResponseError.tokenExpired(requestId: -1).name {
                    completion(.tokenExpired)
                } else {
                    completion(.failure)
                }
                return
            }
            AuthManager.signInMethod = .google
            AuthManager.idToken = idToken
            AuthManager.accessToken = access
            AuthManager.refreshToken = refresh
            if let exp = decodeExpiration(fromJWT: access) {
                AuthManager.accessTokenExpiration = Date(timeIntervalSince1970: TimeInterval(exp))
            }
            completion(.success)
        }
    }

    static func loginWithApple(idToken: String, completion: @escaping (LoginResult) -> Void) {
        AuthRequest.postApple(idToken: idToken, errorAlert: .automaticallyAlertForNone) { access, refresh, status, error in
            guard status == .successResponse, let access = access, let refresh = refresh else {
                let name = error?.name
                if name == Constant.Error.PermissionResponseError.noUser(requestId: -1).name {
                    completion(.noUser)
                } else if name == Constant.Error.PermissionResponseError.invalidSignInMethod(requestId: -1).name {
                    completion(.invalidSignIn)
                } else if name == Constant.Error.PermissionResponseError.tokenExpired(requestId: -1).name {
                    completion(.tokenExpired)
                } else {
                    completion(.failure)
                }
                return
            }
            AuthManager.signInMethod = .apple
            AuthManager.idToken = idToken
            AuthManager.accessToken = access
            AuthManager.refreshToken = refresh
            if let exp = decodeExpiration(fromJWT: access) {
                AuthManager.accessTokenExpiration = Date(timeIntervalSince1970: TimeInterval(exp))
            }
            completion(.success)
        }
    }

    private static func refreshTokens(completion: @escaping (Bool) -> Void) {
        guard let refresh = AuthManager.refreshToken else {
            completion(false)
            return
        }
        AuthRequest.postRefresh(refreshToken: refresh, errorAlert: .automaticallyAlertForNone) { access, newRefresh, status, _ in
            guard status == .successResponse, let access = access, let newRefresh = newRefresh else {
                completion(false)
                return
            }
            AuthManager.accessToken = access
            AuthManager.refreshToken = newRefresh
            if let exp = decodeExpiration(fromJWT: access) {
                AuthManager.accessTokenExpiration = Date(timeIntervalSince1970: TimeInterval(exp))
            }
            completion(true)
        }
    }

    /// Ensures that the current access token exists and is not expired. Returns
    /// true in the completion handler if a valid token is available.
    static func ensureAccessTokenValid(completion: @escaping (Bool) -> Void) {
        if let token = AuthManager.accessToken,
           let exp = AuthManager.accessTokenExpiration,
           exp > Date() {
            completion(true)
            return
        }
        refreshTokens(completion: completion)
    }

    /// Called when server indicates token is invalid. Attempts to reauthenticate
    /// using stored credentials. Returns true on success.
    static func reauthenticate(completion: @escaping (Bool) -> Void) {
        switch AuthManager.signInMethod {
        case .google:
            guard let idToken = AuthManager.idToken else {
                completion(false)
                return
            }
            loginWithGoogle(idToken: idToken) { result in
                completion(result == .success)
            }
        case .apple:
            guard let idToken = AuthManager.idToken else {
                completion(false)
                return
            }
            loginWithApple(idToken: idToken) { result in
                completion(result == .success)
            }
        case .none:
            completion(false)
        }
    }

    // MARK: - Request Helpers
    /// Adds the appropriate authentication headers to a request. Completion
    /// handler returns the updated request and success state.
    static func applyAuthentication(to request: URLRequest, completion: @escaping (URLRequest?, Bool) -> Void) {
        switch AuthManager.signInMethod {
        case .google, .apple:
            ensureAccessTokenValid { valid in
                guard valid, let token = AuthManager.accessToken else {
                    completion(nil, false)
                    return
                }
                var req = request
                req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                completion(req, true)
            }
        case .none:
            completion(nil, false)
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
        if name == Constant.Error.PermissionResponseError.tokenExpired(requestId: -1).name {
            return .tokenExpired
        }
        if name == Constant.Error.PermissionResponseError.invalidSession(requestId: -1).name {
            return .invalidSession
        }
        if name == Constant.Error.PermissionResponseError.invalidSignInMethod(requestId: -1).name {
            return .invalidSignInMethod
        }
        return .none
    }

    // MARK: - Helpers
    private static func update(accessToken: String) {
        self.accessToken = accessToken
        if let exp = decodeExpiration(fromJWT: accessToken) {
            self.accessTokenExpiration = Date(timeIntervalSince1970: TimeInterval(exp))
        } else {
            self.accessTokenExpiration = nil
        }
    }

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
              let exp = json["exp"] as? Int else { return nil }
        return exp
    }
}
