//
//  AuthManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

// import FBSDKCoreKit
// import FBSDKLoginKit
import Foundation
import GoogleSignIn
import KeychainSwift
import Security
import UIKit

/// Represents which sign in method is currently active for the user.
enum SignInMethod: String {
    case apple
    case google
//    case facebook
}

/// Manages authentication information such as Google idToken and Hound
/// access/refresh tokens. Tokens are persisted to the keychain/NSUserDefaults
/// and automatically refreshed when expired.
enum AuthManager: UserDefaultPersistable {
    // MARK: - Stored Properties
    
    private static let keychain = KeychainSwift()
    private static let tokenRefreshLeeway: TimeInterval = 5 * 60
    private static let offlineErrorCodes: Set<String> = {
        return Set([Constant.Error.APIGeneralRequest.noInternetConnection.code] + Constant.Error.APIGeneralResponse.NoResponse.allCases.map({ $0.code }))
    }()
    
    enum AuthResult {
        case success
        case noInternet
        case failure(type: AuthFailureResult)
    }
    
    enum AuthFailureResult {
        /// Unable to authenticate because no user exists for the provided credentials
        case noUser
        /// Failed to authenticate Apple/Google/etc sign in method
        case invalidSignInMethod
        /// Refresh token for the current Hound session doesnt exist or is revoked
        case invalidSession
        /// Hound token/refresh token is expired or Apple/Google/etc sign in method is expired
        case tokenExpired
        
        static func from(houndError: HoundError?) -> AuthFailureResult? {
            guard let code = houndError?.code else { return nil }
            if code == Constant.Error.APIPermissionResponse.noUser.error(requestId: -1).code {
                return .noUser
            }
            if code == Constant.Error.APIPermissionResponse.tokenExpired.error(requestId: -1).code {
                return .tokenExpired
            }
            if code == Constant.Error.APIPermissionResponse.invalidSession.error(requestId: -1).code {
                return .invalidSession
            }
            if code == Constant.Error.APIPermissionResponse.invalidSignInMethod.error(requestId: -1).code {
                return .invalidSignInMethod
            }
            return nil
        }
        
        var houndError: Constant.Error.APIPermissionResponse {
            switch self {
            case .noUser:
                Constant.Error.APIPermissionResponse.noUser
            case .invalidSignInMethod:
                Constant.Error.APIPermissionResponse.invalidSignInMethod
            case .invalidSession:
                Constant.Error.APIPermissionResponse.invalidSession
            case .tokenExpired:
                Constant.Error.APIPermissionResponse.tokenExpired
            }
        }
    }
    
    private(set) static var signInMethod: SignInMethod?
    private(set) static var idToken: String?
    private(set) static var accessToken: String?
    private(set) static var refreshToken: String?
    private(set) static var accessTokenExpiration: Date?
    private static weak var activeReloginAlertController: ForceReloginAlertController?
    
    /// Returns true if there is enough information stored to attempt authing with the server (doesn't mean we have a valid token currently)
    static var hasRequiredInformationToAuth: Bool {
        guard signInMethod != nil, idToken != nil else { return false }
        return true
    }
    
    // MARK: - Connectivity Helpers
    
    private static func isGoogleErrorDueToNoInternet(error: Error?) -> Bool {
        guard let error else { return false }
        let nsError = error as NSError
        guard nsError.domain == NSURLErrorDomain else { return false }
        return nsError.code == NSURLErrorNotConnectedToInternet || nsError.code == NSURLErrorNetworkConnectionLost
    }

//    private static func isFacebookErrorDueToNoInternet(error: Error?) -> Bool {
//        guard let error else { return false }
//        let nsError = error as NSError
//        guard nsError.domain == NSURLErrorDomain else { return false }
//        return nsError.code == NSURLErrorNotConnectedToInternet || nsError.code == NSURLErrorNetworkConnectionLost
//    }

    private static func isHoundErrorDueToNoInternet(status: RequestUtils.ResponseStatusType, error: HoundError?) -> Bool {
        if status == .noResponse { return true }
        if let code = error?.code, offlineErrorCodes.contains(code) { return true }
        return false
    }
    
    private static func resolveRefresh(result: AuthResult, completion: @escaping (AuthResult) -> Void) {
        let waiters: [RefreshWaiter] = refreshStateQueue.sync(flags: .barrier) {
            let capturedWaiters = refreshWaiters
            refreshWaiters.removeAll()
            refreshInProgress = false
            return capturedWaiters
        }
        waiters.forEach { waiter in
            waiter(result)
        }
        completion(result)
    }
    
    // MARK: - Persistence
    
    static func persist() {
        if let method = signInMethod?.rawValue {
            UserDefaults.standard.set(method, forKey: Constant.Key.signInMethod.rawValue)
        }
        else {
            HoundLogger.Features.authentication.error("AuthManager.persist: signInMethod is nil, cannot persist to UserDefaults")
        }
        
        if let idToken {
            if keychain.set(idToken, forKey: Constant.Key.idToken.rawValue) == false {
                HoundLogger.Features.authentication.error("AuthManager.persist: Failed to set idToken in keychain")
            }
        }
        else {
            HoundLogger.Features.authentication.error("AuthManager.persist: idToken is nil, cannot persist to keychain")
        }
        
        if let accessToken {
            if keychain.set(accessToken, forKey: Constant.Key.accessToken.rawValue) == false {
                HoundLogger.Features.authentication.error("AuthManager.persist: Failed to set accessToken in keychain")
            }
        }
        else {
            HoundLogger.Features.authentication.error("AuthManager.persist: accessToken is nil, cannot persist to keychain")
        }
        
        if let refreshToken {
            if keychain.set(refreshToken, forKey: Constant.Key.refreshToken.rawValue) == false {
                HoundLogger.Features.authentication.error("AuthManager.persist: Failed to set refreshToken in keychain")
            }
        }
        else {
            HoundLogger.Features.authentication.error("AuthManager.persist: refreshToken is nil, cannot persist to keychain")
        }
        
        if let accessTokenExpiration {
            UserDefaults.standard.set(accessTokenExpiration.timeIntervalSince1970, forKey: Constant.Key.accessTokenExpiration.rawValue)
        }
        else {
            HoundLogger.Features.authentication.error("AuthManager.persist: accessTokenExpiration is nil, cannot persist to UserDefaults")
        }
    }
    
    static func retrieve() {
        if let methodString = UserDefaults.standard.string(forKey: Constant.Key.signInMethod.rawValue) {
            if let method = SignInMethod(rawValue: methodString) {
                signInMethod = method
            }
            else {
                HoundLogger.Features.authentication.error("AuthManager.retrieve: Invalid signInMethod raw value \(methodString)")
            }
        }
        else {
            HoundLogger.Features.authentication.error("AuthManager.retrieve: No data found for signInMethod in UserDefaults")
        }
        
        if let token = keychain.get(Constant.Key.idToken.rawValue) {
            idToken = token
        }
        else if keychain.lastResultCode == errSecItemNotFound {
            HoundLogger.Features.authentication.error("AuthManager.retrieve: No idToken found in keychain")
        }
        else {
            HoundLogger.Features.authentication.error("AuthManager.retrieve: Failed to get idToken from keychain: \(keychain.lastResultCode)")
        }
        
        if let token = keychain.get(Constant.Key.accessToken.rawValue) {
            accessToken = token
        }
        else if keychain.lastResultCode == errSecItemNotFound {
            HoundLogger.Features.authentication.error("AuthManager.retrieve: No accessToken found in keychain")
        }
        else {
            HoundLogger.Features.authentication.error("AuthManager.retrieve: Failed to get accessToken from keychain: \(keychain.lastResultCode)")
        }
        
        if let token = keychain.get(Constant.Key.refreshToken.rawValue) {
            refreshToken = token
        }
        else if keychain.lastResultCode == errSecItemNotFound {
            HoundLogger.Features.authentication.error("AuthManager.retrieve: No refreshToken found in keychain")
        }
        else {
            HoundLogger.Features.authentication.error("AuthManager.retrieve: Failed to get refreshToken from keychain: \(keychain.lastResultCode)")
        }
        
        if let expIntervalAny = UserDefaults.standard.object(forKey: Constant.Key.accessTokenExpiration.rawValue) {
            if let expInterval = expIntervalAny as? TimeInterval {
                accessTokenExpiration = Date(timeIntervalSince1970: expInterval)
            }
            else {
                HoundLogger.Features.authentication.error("AuthManager.retrieve: Failed to decode accessTokenExpiration as TimeInterval")
            }
        }
        else {
            HoundLogger.Features.authentication.error("AuthManager.retrieve: No data found for accessTokenExpiration in UserDefaults")
        }
    }
    
    static func reset() {
        HoundLogger.Features.authentication.debug("AuthManager.reset: Resetting")
        signInMethod = nil
        idToken = nil
        accessToken = nil
        refreshToken = nil
        accessTokenExpiration = nil

//        LoginManager().logOut()

        UserDefaults.standard.removeObject(forKey: Constant.Key.signInMethod.rawValue)
        keychain.delete(Constant.Key.idToken.rawValue)
        keychain.delete(Constant.Key.accessToken.rawValue)
        keychain.delete(Constant.Key.refreshToken.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.accessTokenExpiration.rawValue)
    }
    
    // MARK: - Login
    
    static func loginWithGoogle(idToken: String, completion: @escaping (AuthResult) -> Void) {
        login(idToken: idToken, method: .google, request: AuthRequest.postGoogle, completion: completion)
    }
    
    static func loginWithApple(idToken: String, completion: @escaping (AuthResult) -> Void) {
        login(idToken: idToken, method: .apple, request: AuthRequest.postApple, completion: completion)
    }

//    static func loginWithFacebook(accessToken: String, completion: @escaping (AuthResult) -> Void) {
//        login(idToken: accessToken, method: .facebook, request: AuthRequest.postFacebook, completion: completion)
//    }
    
    private typealias LoginRequestFunction = (
        String,
        RequestUtils.ResponseAutomaticErrorAlertType,
        RequestUtils.RequestSourceFunctionType,
        RequestUtils.RequestAuthType,
        @escaping (String?, String?, RequestUtils.ResponseStatusType, HoundError?) -> Void
    ) -> Progress?
    
    private static func login(
        idToken: String,
        method: SignInMethod,
        request: @escaping LoginRequestFunction,
        completion: @escaping (AuthResult) -> Void
    ) {
        guard ConnectivityManager.shared.connectivityStatus == .connected else {
            completion(.noInternet)
            return
        }
        AuthManager.signInMethod = method
        _ = request(idToken, .automaticallyAlertForNone, .normal, .ignore) { access, refresh, status, error in
            guard status == .successResponse, let access, let refresh else {
                guard !isHoundErrorDueToNoInternet(status: status, error: error) else {
                    completion(.noInternet)
                    return
                }
                handleLoginFailure(
                    idToken: idToken,
                    method: method,
                    request: request,
                    status: status,
                    error: error,
                    completion: completion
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
        request: @escaping LoginRequestFunction,
        status: RequestUtils.ResponseStatusType,
        error: HoundError?,
        completion: @escaping (AuthResult) -> Void
    ) {
        guard !isHoundErrorDueToNoInternet(status: status, error: error) else {
            completion(.noInternet)
            return
        }
        
        let code = error?.code

        switch code {
        case Constant.Error.APIPermissionResponse.noUser.error(requestId: -1).code:
            // do NOT invoke forceUserToReLogin(). we need to keep this info to allow an account creation to be attempted
            completion(.failure(type: .noUser))
        case Constant.Error.APIPermissionResponse.invalidSignInMethod.error(requestId: -1).code:
            forceUserToReLogin()
            completion(.failure(type: .invalidSignInMethod))
        case Constant.Error.APIPermissionResponse.tokenExpired.error(requestId: -1).code:
            forceUserToReLogin()
            completion(.failure(type: .tokenExpired))
        case Constant.Error.APIPermissionResponse.invalidSession.error(requestId: -1).code:
            forceUserToReLogin()
            completion(.failure(type: .invalidSession))
        default:
            forceUserToReLogin()
            completion(.failure(type: .invalidSignInMethod))
        }
    }
    
    // MARK: - Refresh
    
    private static func refreshTokens(completion: @escaping (AuthResult) -> Void) {
        guard ConnectivityManager.shared.connectivityStatus == .connected else {
            completion(.noInternet)
            return
        }
        guard let refresh = AuthManager.refreshToken else {
            completion(.failure(type: .invalidSignInMethod))
            return
        }
        AuthRequest.postRefresh(
            refreshToken: refresh,
            errorAlert: .automaticallyAlertForNone,
            sourceFunction: .normal
        ) { access, newRefresh, status, houndError in
            guard status == .successResponse,
                  let access,
                  let newRefresh = newRefresh
            else {
                guard !isHoundErrorDueToNoInternet(status: status, error: houndError) else {
                    completion(.noInternet)
                    return
                }
                completion(.failure(type: .invalidSignInMethod))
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
            completion(.success)
        }
    }
    
    private typealias RefreshWaiter = (AuthResult) -> Void
    private static let refreshStateQueue = DispatchQueue(label: "com.hound.auth-manager.refresh-state", attributes: .concurrent)
    private static var refreshInProgress = false
    private static var refreshWaiters: [RefreshWaiter] = []

    private static func registerRefreshWaiterIfNeeded(_ completion: @escaping RefreshWaiter) -> Bool {
        return refreshStateQueue.sync(flags: .barrier) {
            if refreshInProgress {
                refreshWaiters.append(completion)
                return true
            }
            refreshInProgress = true
            return false
        }
    }
    
    /// Ensures that the current access token exists and is not expired. This
    /// check subtracts a small buffer from the server-provided expiration to
    /// account for potential clock skew and proactively refresh the token.
    private static func ensureAccessTokenValidOrRefresh(completion: @escaping (AuthResult) -> Void) {
        if AuthManager.accessToken != nil,
           let exp = AuthManager.accessTokenExpiration,
           exp > Date().addingTimeInterval(tokenRefreshLeeway) {
            completion(.success)
            return
        }
        if registerRefreshWaiterIfNeeded(completion) {
            return
        }
        refreshTokens { refreshResult in
            switch refreshResult {
            case .success:
                resolveRefresh(result: .success, completion: completion)
            case .noInternet:
                resolveRefresh(result: .noInternet, completion: completion)
            case .failure:
                reauthenticate { reauthResult in
                    switch reauthResult {
                    case .success:
                        resolveRefresh(result: reauthResult, completion: completion)
                    case .noInternet:
                        resolveRefresh(result: reauthResult, completion: completion)
                    case .failure:
                        PersistenceManager.clearStorageToReloginToAccount()
                        resolveRefresh(result: reauthResult, completion: completion)
                    }
                }
            }
        }
    }
    
    /// Called when server indicates token is invalid. Attempts to reauthenticate
    /// using stored credentials, refreshing provider tokens if needed.
    static func reauthenticate(completion: @escaping (AuthResult) -> Void) {
        guard ConnectivityManager.shared.connectivityStatus == .connected else {
            completion(.noInternet)
            return
        }
        switch AuthManager.signInMethod {
        case .google:
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(
                clientID: Constant.Development.googleClientID,
                serverClientID: Constant.Development.googleServerClientID
            )
            GIDSignIn.sharedInstance.restorePreviousSignIn { user, error in
                guard !isGoogleErrorDueToNoInternet(error: error) else {
                    completion(.noInternet)
                    return
                }
                guard error == nil, let user else {
                    forceUserToReLogin()
                    completion(.failure(type: .invalidSignInMethod))
                    return
                }
                guard ConnectivityManager.shared.connectivityStatus == .connected else {
                    completion(.noInternet)
                    return
                }
                user.refreshTokensIfNeeded { refreshedUser, refreshError in
                    guard !isGoogleErrorDueToNoInternet(error: refreshError) else {
                        completion(.noInternet)
                        return
                    }
                    guard refreshError == nil,
                          let refreshedUser,
                          let idToken = refreshedUser.idToken?.tokenString
                    else {
                        forceUserToReLogin()
                        completion(.failure(type: .invalidSignInMethod))
                        return
                    }
                    AuthManager.accessToken = nil
                    AuthManager.refreshToken = nil
                    AuthManager.accessTokenExpiration = nil
                    login(
                        idToken: idToken,
                        method: .google,
                        request: AuthRequest.postGoogle,
                        completion: { result in
                            switch result {
                            case .success:
                                completion(result)
                            case .noInternet:
                                completion(result)
                            case .failure:
                                forceUserToReLogin()
                                completion(result)
                            }
                        }
                    )
                }
            }
        case .apple:
            guard let idToken = AuthManager.idToken else {
                forceUserToReLogin()
                completion(.failure(type: .invalidSignInMethod))
                return
            }
            guard ConnectivityManager.shared.connectivityStatus == .connected else {
                completion(.noInternet)
                return
            }
            AuthManager.accessToken = nil
            AuthManager.refreshToken = nil
            AuthManager.accessTokenExpiration = nil
            login(
                idToken: idToken,
                method: .apple,
                request: AuthRequest.postApple,
                completion: { result in
                    switch result {
                    case .success:
                        completion(result)
                    case .noInternet:
                        completion(result)
                    case .failure:
                        forceUserToReLogin()
                        completion(result)
                    }
                }
            )
//        case .facebook:
//            guard ConnectivityManager.shared.connectivityStatus == .connected else {
//                completion(.noInternet)
//                return
//            }
//
//            let attemptLogin: (String) -> Void = { token in
//                AuthManager.accessToken = nil
//                AuthManager.refreshToken = nil
//                AuthManager.accessTokenExpiration = nil
//                login(
//                    idToken: token,
//                    method: .facebook,
//                    request: AuthRequest.postFacebook,
//                    completion: { result in
//                        switch result {
//                        case .success:
//                            completion(result)
//                        case .noInternet:
//                            completion(result)
//                        case .failure:
//                            forceUserToReLogin()
//                            completion(result)
//                        }
//                    }
//                )
//            }
//
//            if let current = AccessToken.current {
//                AccessToken.refreshCurrentAccessToken { _, _, refreshError in
//                    if let refreshError, isFacebookErrorDueToNoInternet(error: refreshError) {
//                        completion(.noInternet)
//                        return
//                    }
//                    if refreshError != nil {
//                        forceUserToReLogin()
//                        completion(.failure(type: .invalidSignInMethod))
//                        return
//                    }
//
//                    let refreshedToken = AccessToken.current?.tokenString ?? current.tokenString
//                    AuthManager.idToken = refreshedToken
//                    attemptLogin(refreshedToken)
//                }
//            }
//            else if let storedToken = AuthManager.idToken {
//                attemptLogin(storedToken)
//            }
//            else {
//                forceUserToReLogin()
//                completion(.failure(type: .invalidSignInMethod))
//            }
        case nil:
            forceUserToReLogin()
            completion(.failure(type: .invalidSignInMethod))
        }
    }
    
    // MARK: - Request
    
    /// Adds the appropriate authentication headers to a request. Completion
    /// handler returns the updated request or an authentication error.
    static func applyAuthentication(to request: URLRequest, completion: @escaping (URLRequest?, HoundError?) -> Void) {
        switch AuthManager.signInMethod {
        case .google, .apple: // .facebook:
            ensureAccessTokenValidOrRefresh { result in
                switch result {
                case .success:
                    guard let token = AuthManager.accessToken else {
                        let error = Constant.Error.APIPermissionResponse.invalidSession.error(requestId: -1)
                        completion(nil, error)
                        return
                    }
                    var req = request
                    req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                    completion(req, nil)
                case .noInternet:
                    let error = Constant.Error.APIGeneralRequest.noInternetConnection.error()
                    OfflineModeManager.shared.checkForSync(behavior: .waitForSyncCompletion)
                    completion(nil, error)
                case .failure:
                    let error = Constant.Error.APIPermissionResponse.invalidSession.error(requestId: -1)
                    completion(nil, error)
                }
            }
        case .none:
            let error = Constant.Error.APIPermissionResponse.noUser.error(requestId: -1)
            completion(nil, error)
        }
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
    
    static func forceUserToReLogin() {
        if let existingAlert = activeReloginAlertController {
            guard existingAlert.isBeingDismissed == false else { return }
            PresentationManager.enqueueCriticalAlertController(existingAlert)
            return
        }

        let alert = ForceReloginAlertController()
        alert.onDismiss = { [weak alert] in
            guard let alert else { return }
            if activeReloginAlertController === alert {
                activeReloginAlertController = nil
            }
        }

        let signInAction = HoundAlertController.Action(title: LocalConstant.reloginActionTitle, style: .default) { _ in
            activeReloginAlertController = nil
            PersistenceManager.clearStorageToReloginToAccount()
            PresentationManager.dismissToViewControllerIfNotPresentingOrQueued(target: ServerSyncVC.self, barrier: ServerLoginIntroductionVC.self)
        }
        alert.addAction(signInAction)

        activeReloginAlertController = alert
        PresentationManager.enqueueCriticalAlertController(alert)
    }

    private enum LocalConstant {
        static let reloginAlertTitle = "Sign In Required"
        static let reloginAlertMessage = "Your session is no longer valid. Please sign in again to continue"
        static let reloginActionTitle = "Sign In"
    }

    private final class ForceReloginAlertController: HoundAlertController {
        var onDismiss: (() -> Void)?

        init() {
            super.init(title: LocalConstant.reloginAlertTitle, message: LocalConstant.reloginAlertMessage)
            allowDismissOnBackgroundTapWithoutCancelAction = false
            isModalInPresentation = true
        }

        @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
        required init?(coder _: NSCoder) {
            fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
        }

        override func viewDidDisappear(_ animated: Bool) {
            super.viewDidDisappear(animated)
            if isBeingDismissed {
                onDismiss?()
            }
        }
    }
}
