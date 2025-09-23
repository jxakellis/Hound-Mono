//
//  ServerLoginIntroductionVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/3/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import AuthenticationServices
import GoogleSignIn
import SnapKit
import UIKit

final class ServerLoginIntroductionVC: HoundViewController,
                                       ASAuthorizationControllerDelegate,
                                       ASAuthorizationControllerPresentationContextProviding,
                                       UITextFieldDelegate {

    private enum LocalConstant {
        static let appleButtonTitle = "Continue with Apple"
        static let googleButtonTitle = "Continue with Google"

        static let appleIconLightAssetName = "authAppleLight"
        static let appleIconDarkAssetName = "authAppleDark"
        static let googleIconLightAssetName = "authGoogle"
        static let googleIconDarkAssetName = "authGoogle"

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
    }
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
    
    private lazy var signInWithAppleButton: HoundButton = {
        let button = HoundButton()
        var configuration = UIButton.Configuration.plain()
        configuration.imagePlacement = .leading
        configuration.imagePadding = LocalConstant.buttonImagePadding
        configuration.titleAlignment = .center
        configuration.contentInsets = LocalConstant.buttonContentInsets
        button.configuration = configuration

        button.setTitle(LocalConstant.appleButtonTitle, for: .normal)
        button.applyStyle(.buttonCancel)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.setImage(ThirdPartyIcon.apple(for: traitCollection), for: .normal)
        button.imageView?.contentMode = .scaleAspectFit
        button.addTarget(self, action: #selector(didTouchUpInsideSignInWithApple), for: .touchUpInside)
        return button
    }()

    private lazy var signInWithGoogleButton: HoundButton = {
        let button = HoundButton()
        var configuration = UIButton.Configuration.plain()
        configuration.imagePlacement = .leading
        configuration.imagePadding = LocalConstant.buttonImagePadding
        configuration.titleAlignment = .center
        configuration.contentInsets = LocalConstant.buttonContentInsets
        button.configuration = configuration

        button.setTitle(LocalConstant.googleButtonTitle, for: .normal)
        button.applyStyle(.buttonCancel)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.setImage(ThirdPartyIcon.google(for: traitCollection), for: .normal)
        button.imageView?.contentMode = .scaleAspectFit
        button.addTarget(self, action: #selector(didTouchUpInsideSignInWithGoogle), for: .touchUpInside)
        return button
    }()
    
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
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("NIB/Storyboard is not supported")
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
                    additionalBody: [Constant.Key.idToken.rawValue: .string(idToken)],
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
    }
}
