//
//  ServerLoginIntroductionVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/3/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import AuthenticationServices
// import FBSDKCoreKit
// import FBSDKLoginKit
import GoogleSignIn
import SnapKit
import UIKit

// private typealias FacebookPermission = FBSDKLoginKit.Permission

final class ServerLoginIntroductionVC: HoundViewController,
                                       ASAuthorizationControllerDelegate,
                                       ASAuthorizationControllerPresentationContextProviding,
                                       UITextFieldDelegate {

    private enum LocalConstant {
        static let appleButtonTitle = "Continue with Apple"
        static let googleButtonTitle = "Continue with Google"
//        static let facebookButtonTitle = "Continue with Facebook"

        static let appleIconLightAssetName = "authAppleLight"
        static let appleIconDarkAssetName = "authAppleDark"
        static let googleIconLightAssetName = "authGoogle"
        static let googleIconDarkAssetName = "authGoogle"
//        static let facebookIconLightAssetName = "authFacebook"
//        static let facebookIconDarkAssetName = "authFacebook"
        static let facebookSymbolName = "f.circle.fill"

//        static let facebookGraphPath = "me"
//        static let facebookGraphFieldsKey = "fields"
//        static let facebookGraphFieldsValue = "id,email,first_name,last_name"
//        static let facebookPermissions: [FacebookPermission] = [.publicProfile, .email]

        static let buttonImagePadding = Constant.Constraint.Spacing.contentIntraHori
        static let buttonContentInsets = NSDirectionalEdgeInsets(
            top: Constant.Constraint.Spacing.contentTightIntraVert,
            leading: Constant.Constraint.Spacing.contentIntraHori,
            bottom: Constant.Constraint.Spacing.contentTightIntraVert,
            trailing: Constant.Constraint.Spacing.contentIntraHori
        )
    }

    private enum ThirdPartyIcon {
        static func apple(for traitCollection: UITraitCollection) -> UIImage? {
            if traitCollection.userInterfaceStyle == .dark {
                return UIImage(named: LocalConstant.appleIconDarkAssetName)
                    ?? UIImage(named: LocalConstant.appleIconLightAssetName)
            }
            return UIImage(named: LocalConstant.appleIconLightAssetName)
                ?? UIImage(named: LocalConstant.appleIconDarkAssetName)
        }

        static func google(for traitCollection: UITraitCollection) -> UIImage? {
            if traitCollection.userInterfaceStyle == .dark {
                return UIImage(named: LocalConstant.googleIconDarkAssetName)
                    ?? UIImage(named: LocalConstant.googleIconLightAssetName)
            }
            return UIImage(named: LocalConstant.googleIconLightAssetName)
                ?? UIImage(named: LocalConstant.googleIconDarkAssetName)
        }

//        static func facebook(for traitCollection: UITraitCollection) -> UIImage? {
//            if traitCollection.userInterfaceStyle == .dark,
//               let dark = UIImage(named: LocalConstant.facebookIconDarkAssetName) {
//                return dark
//            }
//            if let light = UIImage(named: LocalConstant.facebookIconLightAssetName) {
//                return light
//            }
//
//            let configuration = UIImage.SymbolConfiguration(scale: .medium)
//            return UIImage(
//                systemName: LocalConstant.facebookSymbolName,
//                withConfiguration: configuration
//            )
//        }
    }

//    private struct FacebookProfileInfo {
//        let email: String?
//        let firstName: String?
//        let lastName: String?
//    }

//    private static func isFacebookErrorDueToNoInternet(error: Error?) -> Bool {
//        guard let error else { return false }
//        let nsError = error as NSError
//        guard nsError.domain == NSURLErrorDomain else { return false }
//        return nsError.code == NSURLErrorNotConnectedToInternet || nsError.code == NSURLErrorNetworkConnectionLost
//    }
    
    // MARK: - ASAuthorizationControllerPresentationContextProviding

    func presentationAnchor(for _: ASAuthorizationController) -> ASPresentationAnchor {
        // Return the window into which the authorization controller should present
        return view.window ?? ASPresentationAnchor()
    }
    
    // MARK: - ASAuthorizationControllerDelegate
    
    func authorizationController(controller _: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            Constant.Error.SignInWithAppleError.other.error().alert()
            return
        }
        
        // Persist Apple ID info (only available on first sign–in) into UserInformation & UserDefaults
        UserInformation.userEmail = appleIDCredential.email ?? UserInformation.userEmail
        UserInformation.userFirstName = appleIDCredential.fullName?.givenName ?? UserInformation.userFirstName
        UserInformation.userLastName = appleIDCredential.fullName?.familyName ?? UserInformation.userLastName
        UserInformation.persist()
        
        guard let tokenData = appleIDCredential.identityToken,
              let idToken = String(data: tokenData, encoding: .utf8)
        else {
            Constant.Error.SignInWithAppleError.notSignedIn.error().alert()
            return
        }
        
        signIn(method: .apple, idToken: idToken)
    }
    
    func authorizationController(controller _: ASAuthorizationController, didCompleteWithError error: Error) {
        // Handle errors from Sign In with Apple
        guard let authError = error as? ASAuthorizationError else { return }
        switch authError.code {
        case .canceled:
            // The user cancelled Apple sign–in; no alert needed
            break
        case .unknown:
            Constant.Error.SignInWithAppleError.notSignedIn.error().alert()
        default:
            Constant.Error.SignInWithAppleError.other.error().alert()
        }
    }
    
    // MARK: - Elements
    
    private let introductionView = HoundIntroductionView()

//    private let facebookLoginManager = LoginManager()

    private lazy var signInWithAppleButton: HoundButton = makeThirdPartySignInButton(
        title: LocalConstant.appleButtonTitle,
        action: #selector(didTouchUpInsideSignInWithApple)
    )

    private lazy var signInWithGoogleButton: HoundButton = makeThirdPartySignInButton(
        title: LocalConstant.googleButtonTitle,
        action: #selector(didTouchUpInsideSignInWithGoogle)
    )

//    private lazy var signInWithFacebookButton: HoundButton = makeThirdPartySignInButton(
//        title: LocalConstant.facebookButtonTitle,
//        action: #selector(didTouchUpInsideSignInWithFacebook)
//    )
    
    @objc private func didTouchUpInsideSignInWithGoogle() {
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(
            clientID: Constant.Development.googleClientID,
            serverClientID: Constant.Development.googleServerClientID
        )
        GIDSignIn.sharedInstance.signIn(withPresenting: self) { result, error in
            guard error == nil, let user = result?.user, let idToken = user.idToken?.tokenString else {
                Constant.Error.APIGeneralResponse.Failure.getFailureResponse.error(requestId: -1).alert()
                return
            }
            
            UserInformation.userEmail = user.profile?.email
            UserInformation.userFirstName = user.profile?.givenName
            UserInformation.userLastName = user.profile?.familyName
            UserInformation.persist()
            
            self.signIn(method: .google, idToken: idToken)
        }
    }
    
    /// Stack view containing sign-in button and description
    private lazy var signInStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(signInWithAppleButton)
        stack.addArrangedSubview(signInWithGoogleButton)
//        stack.addArrangedSubview(signInWithFacebookButton)
        stack.axis = .vertical
        stack.alignment = .fill
        stack.distribution = .fill
        stack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        return stack
    }()
    
    // MARK: - Main
    
    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .fullScreen
    }
    
    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        
        introductionView.backgroundImageView.image = UIImage(named: "darkTealMeadowsMenWalkingDogs")

        introductionView.pageHeaderLabel.text = "Welcome to Hound"
        introductionView.pageDescriptionLabel.text = "Create or sign in to your Hound account below..."

        updateThirdPartyButtonImages()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            updateThirdPartyButtonImages()
        }
    }

    // MARK: - Functions

    private func updateThirdPartyButtonImages() {
        signInWithAppleButton.setImage(ThirdPartyIcon.apple(for: traitCollection), for: .normal)
        signInWithAppleButton.imageView?.contentMode = .scaleAspectFit

        signInWithGoogleButton.setImage(ThirdPartyIcon.google(for: traitCollection), for: .normal)
        signInWithGoogleButton.imageView?.contentMode = .scaleAspectFit

//        signInWithFacebookButton.setImage(ThirdPartyIcon.facebook(for: traitCollection), for: .normal)
//        signInWithFacebookButton.imageView?.contentMode = .scaleAspectFit
    }

    private func makeThirdPartySignInButton(title: String, action: Selector) -> HoundButton {
        let button = HoundButton()

        var configuration = UIButton.Configuration.plain()
        configuration.imagePlacement = .leading
        configuration.imagePadding = LocalConstant.buttonImagePadding
        configuration.titleAlignment = .center
        configuration.contentInsets = LocalConstant.buttonContentInsets
        configuration.title = title
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var attributes = incoming
            attributes.font = Constant.Visual.Font.smallButton
            return attributes
        }
        if let foregroundColor = HoundButtonStyle.buttonCancel.titleColor {
            configuration.baseForegroundColor = foregroundColor
        }
        button.configuration = configuration

        button.applyStyle(.buttonCancel)
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    @objc private func didTouchUpInsideSignInWithApple() {
        let appleIDProvider = ASAuthorizationAppleIDProvider()
        let request = appleIDProvider.createRequest()
        request.requestedScopes = [.fullName, .email]
        
        let authorizationController = ASAuthorizationController(authorizationRequests: [request])
        authorizationController.delegate = self
        authorizationController.presentationContextProvider = self
        authorizationController.performRequests()
    }
    
    private func signIn(method: SignInMethod, idToken: String) {
        PresentationManager.beginFetchingInformationIndicator()

        let reloginCompletion: (AuthManager.AuthResult) -> Void = { relogin in
            switch relogin {
            case .success:
                self.finishLogin()
            case .noInternet:
                PresentationManager.endFetchingInformationIndicator {
                    Constant.Error.APIGeneralRequest.noInternetConnection.error().alert()
                }
            case .failure:
                PresentationManager.endFetchingInformationIndicator {
                    Constant.Error.APIGeneralResponse.Failure.postFailureResponse.error(requestId: -1).alert()
                }
            }
        }
        
        let loginCompletion: (AuthManager.AuthResult) -> Void = { loginResult in
            switch loginResult {
            case .success:
                self.finishLogin()
            case .failure(type: .noUser):
                UserRequest.create(
                    additionalBody: [
                        Constant.Key.idToken.rawValue: .string(idToken),
                        Constant.Key.signInMethod.rawValue: .string(method.rawValue)
                    ],
                    errorAlert: .automaticallyAlertOnlyForFailure,
                    authBehavior: .ignore
                ) { responseStatus, houndError in
                    guard responseStatus == .successResponse else {
                        PresentationManager.endFetchingInformationIndicator {
                            if houndError == nil {
                                Constant.Error.APIGeneralResponse.Failure.postFailureResponse.error(requestId: -1).alert()
                            }
                        }
                        return
                    }
                    
                    switch method {
                    case .apple:
                        AuthManager.loginWithApple(idToken: idToken, completion: reloginCompletion)
                    case .google:
                        AuthManager.loginWithGoogle(idToken: idToken, completion: reloginCompletion)
//                    case .facebook:
//                        AuthManager.loginWithFacebook(accessToken: idToken, completion: reloginCompletion)
                    }
                }
            case .noInternet:
                PresentationManager.endFetchingInformationIndicator {
                    Constant.Error.APIGeneralRequest.noInternetConnection.error().alert()
                }
            default:
                PresentationManager.endFetchingInformationIndicator {
                    Constant.Error.APIGeneralResponse.Failure.postFailureResponse.error(requestId: -1).alert()
                }
            }
        }
        
        switch method {
        case .apple:
            AuthManager.loginWithApple(idToken: idToken, completion: loginCompletion)
        case .google:
            AuthManager.loginWithGoogle(idToken: idToken, completion: loginCompletion)
//        case .facebook:
//            AuthManager.loginWithFacebook(accessToken: idToken, completion: loginCompletion)
        }
    }

    private func finishLogin() {
        // don't show the force resign in alert if fails
        let handler = RequestUtils.RequestAuthFailureCustomHandler(perform: { _, _ in
            return
        })
        
        UserRequest.get(
            errorAlert: .automaticallyAlertOnlyForFailure,
            authBehavior: .require(customFailureHandler: handler)
        ) { responseStatus, houndError in
            PresentationManager.endFetchingInformationIndicator {
                guard responseStatus == .successResponse else {
                    (houndError ?? Constant.Error.APIGeneralResponse.Failure.getFailureResponse.error(requestId: -1)).alert()
                    return
                }
                self.dismiss(animated: true, completion: nil)
            }
        }
    }
    
    // MARK: - Setup Elements
    
    override func addSubViews() {
        super.addSubViews()
        
        view.addSubview(introductionView)
        
        introductionView.contentView.addSubview(signInStack)
    }
    
    override func setupConstraints() {
        super.setupConstraints()

        introductionView.snp.makeConstraints { make in
            make.edges.equalTo(view.snp.edges)
        }
        
        signInStack.snp.makeConstraints { make in
            make.center.equalTo(introductionView.contentView.snp.center)
            make.width.equalTo(introductionView.contentView.snp.width)
        }

        signInWithAppleButton.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }
        signInWithGoogleButton.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }
//        signInWithFacebookButton.snp.makeConstraints { make in
//            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier).priority(.high)
//            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
//        }
    }

//    @objc private func didTouchUpInsideSignInWithFacebook() {
//        facebookLoginManager.logOut()
//        facebookLoginManager.logIn(permissions: LocalConstant.facebookPermissions.map({ $0.name }), from: self) { result, error in
//            if Self.isFacebookErrorDueToNoInternet(error: error) {
//                Constant.Error.APIGeneralRequest.noInternetConnection.error().alert()
//                return
//            }
//
//            if let error {
//                Constant.Error.SignInWithFacebookError.other.error().alert()
//                HoundLogger.Features.authentication.error("ServerLoginIntroductionVC.didTouchUpInsideSignInWithFacebook: Failed to sign in with Facebook: \(error.localizedDescription)")
//                return
//            }
//
//            guard let result else {
//                Constant.Error.SignInWithFacebookError.other.error().alert()
//                return
//            }
//
//            guard result.isCancelled == false else {
//                return
//            }
//
//            AccessToken.current = result.token
//
//            guard let tokenStringRaw = result.token?.tokenString else {
//                Constant.Error.SignInWithFacebookError.tokenMissing.error().alert()
//                return
//            }
//
//            let tokenString = tokenStringRaw.trimmingCharacters(in: .whitespacesAndNewlines)
//            guard tokenString.isEmpty == false else {
//                Constant.Error.SignInWithFacebookError.tokenMissing.error().alert()
//                HoundLogger.Features.authentication.error("ServerLoginIntroductionVC.didTouchUpInsideSignInWithFacebook: Received empty Facebook token string")
//                return
//            }
//
//            self.fetchFacebookProfile(accessToken: tokenString) { profile in
//                if let profile {
//                    self.applyFacebookProfile(profile: profile)
//                }
//                self.signIn(method: .facebook, idToken: tokenString)
//            }
//        }
//    }

//    private func fetchFacebookProfile(accessToken: String, completion: @escaping (FacebookProfileInfo?) -> Void) {
//        let request = GraphRequest(
//            graphPath: LocalConstant.facebookGraphPath,
//            parameters: [LocalConstant.facebookGraphFieldsKey: LocalConstant.facebookGraphFieldsValue],
//            tokenString: accessToken,
//            version: nil,
//            httpMethod: .get
//        )
//
//        request.start { _, result, error in
//            guard error == nil else {
//                HoundLogger.Features.authentication.error("ServerLoginIntroductionVC.fetchFacebookProfile: Graph request failed with error: \(error?.localizedDescription ?? Constant.Visual.Text.unknownText)")
//                DispatchQueue.main.async {
//                    completion(nil)
//                }
//                return
//            }
//
//            guard let dictionary = result as? [String: Any] else {
//                HoundLogger.Features.authentication.error("ServerLoginIntroductionVC.fetchFacebookProfile: Unable to decode graph request payload as [String: Any]")
//                DispatchQueue.main.async {
//                    completion(nil)
//                }
//                return
//            }
//
//            let email = (dictionary["email"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
//            let firstName = (dictionary["first_name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
//            let lastName = (dictionary["last_name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
//
//            let profile = FacebookProfileInfo(
//                email: email?.isEmpty == false ? email : nil,
//                firstName: firstName?.isEmpty == false ? firstName : nil,
//                lastName: lastName?.isEmpty == false ? lastName : nil
//            )
//
//            DispatchQueue.main.async {
//                completion(profile)
//            }
//        }
//    }
//
//    private func applyFacebookProfile(profile: FacebookProfileInfo) {
//        UserInformation.userEmail = profile.email ?? UserInformation.userEmail
//        UserInformation.userFirstName = profile.firstName ?? UserInformation.userFirstName
//        UserInformation.userLastName = profile.lastName ?? UserInformation.userLastName
//        UserInformation.persist()
//    }
}

// MARK: - PresentationQueueExclusive

extension ServerLoginIntroductionVC: PresentationQueueExclusive {}
