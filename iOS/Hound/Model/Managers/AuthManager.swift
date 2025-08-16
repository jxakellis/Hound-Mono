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
final class AuthManager: UserDefaultPersistable {
    
    // MARK: - UserDefaultPersistable
    
    
    
    
    // MARK: - Stored Properties
    private static let keychain = KeychainSwift()
    
    private(set) static var signInMethod: SignInMethod? = nil
    private(set) static var googleIdToken: String? = nil
    private(set) static var accessToken: String? = nil
    private(set) static var refreshToken: String? = nil
    private(set) static var accessTokenExpiration: Date? = nil
    
    // MARK: - Persistence
    
    static func persist(toUserDefaults: UserDefaults) {
        if let methodString = toUserDefaults.string(forKey: Constant.Key.signInMethod.rawValue) {
            signInMethod = SignInMethod(rawValue: methodString)
        }
        googleIdToken = keychain.get(Constant.Key.idToken.rawValue)
        accessToken = keychain.get(Constant.Key.accessToken.rawValue)
        refreshToken = keychain.get(Constant.Key.refreshToken.rawValue)
        if let expInterval = toUserDefaults.object(forKey: Constant.Key.accessTokenExpiration.rawValue) as? TimeInterval {
            accessTokenExpiration = Date(timeIntervalSince1970: expInterval)
        }
    }
    
    static func load(fromUserDefaults: UserDefaults) {
        fromUserDefaults.set(signInMethod?.rawValue, forKey: Constant.Key.signInMethod.rawValue)
        if let googleIdToken = googleIdToken {
            keychain.set(googleIdToken, forKey: Constant.Key.idToken.rawValue)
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
        googleIdToken = nil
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
    enum GoogleLoginResult {
        case success
        case noUser
        case failure
    }
    
    static func loginWithGoogle(idToken: String) -> GoogleLoginResult {
       // TODO
    }
    
    private func refreshTokens() -> Bool {
        // TODO
        return true
    }
    
    /// Ensures that the current access token exists and is not expired. Returns
    /// true if a valid token is available.
    func ensureAccessTokenValid() -> Bool {
        // TODO
        return false
    }
    
    /// Called when server indicates token is invalid. Attempts to reauthenticate
    /// using stored idToken. Returns true on success.
    func reauthenticateWithIdToken() -> Bool {
        // TODO
    }
    
    // MARK: - Request Helpers
    /// Adds the appropriate authentication headers to a request. Returns false
    /// if authentication could not be applied (e.g., missing tokens).
    func applyAuthentication(to request: inout URLRequest) -> Bool {
        switch signInMethod {
        case .google:
            guard ensureAccessTokenValid(), let accessToken = accessToken else { return false }
            request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
            return true
        case .apple:
            if let userIdentifier = UserInformation.userIdentifier {
                request.setValue(userIdentifier, forHTTPHeaderField: "houndheader-useridentifier")
                return true
            }
            return false
        case .none:
            if let userIdentifier = UserInformation.userIdentifier {
                request.setValue(userIdentifier, forHTTPHeaderField: "houndheader-useridentifier")
                return true
            }
            return false
        }
    }
    
    /// Determines if a server error code indicates an invalid/expired token.
    func isTokenError(code: String?) -> Bool {
        guard let code = code else { return false }
        return code == "ER_PERMISSION_TOKEN_EXPIRED" || code == "ER_PERMISSION_SESSION_INVALID"
    }
    
    // MARK: - Helpers
    private func update(accessToken: String) {
        self.accessToken = accessToken
        if let exp = decodeExpiration(fromJWT: accessToken) {
            self.accessTokenExpiration = Date(timeIntervalSince1970: TimeInterval(exp))
        } else {
            self.accessTokenExpiration = nil
        }
    }
    
    private func decodeExpiration(fromJWT token: String) -> Int? {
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
