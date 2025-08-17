//
//  ServerLoginIntroductionVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/3/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import AuthenticationServices
import GoogleSignIn
import UIKit

final class ServerLoginIntroductionVC: HoundViewController,
                                       ASAuthorizationControllerDelegate,
                                       ASAuthorizationControllerPresentationContextProviding,
                                       UITextFieldDelegate {
    
    // MARK: - ASAuthorizationControllerPresentationContextProviding
    
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        // Return the window into which the authorization controller should present
        return self.view.window ?? ASPresentationAnchor()
    }
    
    // MARK: - ASAuthorizationControllerDelegate
    
    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            Constant.Error.SignInWithAppleError.other().alert()
            return
        }
        
        // Persist Apple ID info (only available on first sign–in) into UserInformation & UserDefaults
        UserInformation.userIdentifier = appleIDCredential.user
        UserInformation.userEmail = appleIDCredential.email ?? UserInformation.userEmail
        UserInformation.userFirstName = appleIDCredential.fullName?.givenName ?? UserInformation.userFirstName
        UserInformation.userLastName = appleIDCredential.fullName?.familyName ?? UserInformation.userLastName
        UserInformation.persist(toUserDefaults: UserDefaults.standard)

        guard let tokenData = appleIDCredential.identityToken,
              let idToken = String(data: tokenData, encoding: .utf8) else {
            Constant.Error.SignInWithAppleError.notSignedIn().alert()
            return
        }

        signInWithApple(idToken: idToken)
    }
    
    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        // Handle errors from Sign In with Apple
        guard let authError = error as? ASAuthorizationError else { return }
        switch authError.code {
        case .canceled:
            // The user cancelled Apple sign–in; no alert needed
            break
        case .unknown:
            Constant.Error.SignInWithAppleError.notSignedIn().alert()
        default:
            Constant.Error.SignInWithAppleError.other().alert()
        }
    }
    
    // MARK: - Elements
    
    private let introductionView = HoundIntroductionView()
    
    /// "Sign In/Up with Apple" button; its type depends on whether userIdentifier exists
    private lazy var signInWithAppleButton: ASAuthorizationAppleIDButton = {
        let buttonType: ASAuthorizationAppleIDButton.ButtonType = (UserInformation.userIdentifier != nil) ? .signIn : .signUp
        let button = ASAuthorizationAppleIDButton(type: buttonType, style: .whiteOutline)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.layer.cornerRadius = CGFloat.greatestFiniteMagnitude
        button.cornerRadius = CGFloat.greatestFiniteMagnitude
        button.addTarget(self, action: #selector(didTouchUpInsideSignInWithApple), for: .touchUpInside)
        button.layer.borderWidth = HoundBorderStyle.labelBorder.borderWidth
        button.layer.borderColor = HoundBorderStyle.labelBorder.borderColor.cgColor
        return button
    }()
    
    private lazy var signInWithGoogleButton: GIDSignInButton = {
        let button = GIDSignInButton()
        button.addTarget(self, action: #selector(didTouchUpInsideSignInWithGoogle), for: .touchUpInside)
        return button
    }()
    
    @objc private func didTouchUpInsideSignInWithGoogle() {
        GIDSignIn.sharedInstance.signIn(withPresenting: self) { result, error in
            guard error == nil, let user = result?.user, let idToken = user.idToken?.tokenString else {
                Constant.Error.GeneralResponseError.getNoResponse().alert()
                return
            }
            
            UserInformation.userEmail = user.profile?.email
            UserInformation.userFirstName = user.profile?.givenName
            UserInformation.userLastName = user.profile?.familyName
            UserInformation.persist(toUserDefaults: UserDefaults.standard)
            
            self.signInWithGoogle(idToken: idToken)
        }
    }
    
    
    /// Stack view containing sign-in button and description
    private var signInStack: UIStackView!
    
    // MARK: - Main
    
    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        self.modalPresentationStyle = .fullScreen
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("NIB/Storyboard is not supported")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.eligibleForGlobalPresenter = true
        
        introductionView.backgroundImageView.image = UIImage(named: "darkTealMeadowsMenWalkingDogs")
        
        introductionView.pageHeaderLabel.text = "Welcome to Hound"
        
        if UserInformation.userIdentifier != nil {
            introductionView.pageDescriptionLabel.text = """
                Sign in to your existing Hound account below. If you don't have one, \
                creating or joining a family will come soon...
                """
        }
        else {
            introductionView.pageDescriptionLabel.text = """
                Create your Hound account below. Creating or joining a family will come soon...
                """
        }
    }
    
    // MARK: - Functions
    
    @objc private func didTouchUpInsideSignInWithApple() {
        let appleIDProvider = ASAuthorizationAppleIDProvider()
        let request = appleIDProvider.createRequest()
        request.requestedScopes = [.fullName, .email]
        
        let authorizationController = ASAuthorizationController(authorizationRequests: [request])
        authorizationController.delegate = self
        authorizationController.presentationContextProvider = self
        authorizationController.performRequests()
    }
    
    private func signInWithApple(idToken: String) {
        PresentationManager.beginFetchingInformationIndicator()
        AuthManager.loginWithApple(idToken: idToken) { loginResult in
            switch loginResult {
            case .success:
                self.finishLogin()
            case .noUser:
                UserRequest.create(errorAlert: .automaticallyAlertForNone, additionalBody: [Constant.Key.idToken.rawValue: .string(idToken)]) { responseStatus, _ in
                    guard responseStatus == .successResponse else {
                        PresentationManager.endFetchingInformationIndicator {
                            Constant.Error.GeneralResponseError.postFailureResponse(requestId: -1).alert()
                        }
                        return
                    }
                    AuthManager.loginWithApple(idToken: idToken) { relogin in
                        guard relogin == .success else {
                            PresentationManager.endFetchingInformationIndicator {
                                Constant.Error.GeneralResponseError.postFailureResponse(requestId: -1).alert()
                            }
                            return
                        }
                        self.finishLogin()
                    }
                }
            case .failure, .invalidSignIn, .tokenExpired:
                PresentationManager.endFetchingInformationIndicator {
                    Constant.Error.GeneralResponseError.postFailureResponse(requestId: -1).alert()
                }
            }
        }
    }
    
    private func signInWithGoogle(idToken: String) {
        PresentationManager.beginFetchingInformationIndicator()
        AuthManager.loginWithGoogle(idToken: idToken) { loginResult in
            switch loginResult {
            case .success:
                self.finishLogin()
            case .noUser:
                UserRequest.create(errorAlert: .automaticallyAlertForNone, additionalBody: [Constant.Key.idToken.rawValue: .string(idToken)]) { responseStatus, _ in
                    guard responseStatus == .successResponse else {
                        PresentationManager.endFetchingInformationIndicator {
                            Constant.Error.GeneralResponseError.postFailureResponse(requestId: -1).alert()
                        }
                        return
                    }
                    AuthManager.loginWithGoogle(idToken: idToken) { relogin in
                        guard relogin == .success else {
                            PresentationManager.endFetchingInformationIndicator {
                                Constant.Error.GeneralResponseError.postFailureResponse(requestId: -1).alert()
                            }
                            return
                        }
                        self.finishLogin()
                    }
                }
            case .failure, .invalidSignIn, .tokenExpired:
                PresentationManager.endFetchingInformationIndicator {
                    Constant.Error.GeneralResponseError.postFailureResponse(requestId: -1).alert()
                }
            }
        }
    }
    
    private func finishLogin() {
        UserRequest.get(errorAlert: .automaticallyAlertOnlyForFailure) { responseStatus, houndError in
            PresentationManager.endFetchingInformationIndicator {
                guard responseStatus == .successResponse else {
                    (houndError ?? Constant.Error.GeneralResponseError.getFailureResponse(requestId: -1)).alert()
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
        
        signInStack = UIStackView(arrangedSubviews: [signInWithAppleButton, signInWithGoogleButton])
        signInStack.axis = .vertical
        signInStack.alignment = .center
        signInStack.distribution = .fill
        signInStack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        signInStack.translatesAutoresizingMaskIntoConstraints = false
        introductionView.contentView.addSubview(signInStack)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        // introductionView
        NSLayoutConstraint.activate([
            introductionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            introductionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            introductionView.topAnchor.constraint(equalTo: view.topAnchor),
            introductionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        
        // signInStack
        NSLayoutConstraint.activate([
            signInStack.centerXAnchor.constraint(equalTo: introductionView.contentView.centerXAnchor),
            signInStack.centerYAnchor.constraint(equalTo: introductionView.contentView.centerYAnchor),
            signInStack.widthAnchor.constraint(equalTo: introductionView.contentView.widthAnchor)
        ])
        
        // signInWithAppleButton
        NSLayoutConstraint.activate([
            signInWithAppleButton.widthAnchor.constraint(equalTo: introductionView.contentView.widthAnchor),
            signInWithAppleButton.createHeightMultiplier(Constant.Constraint.Button.wideHeightMultiplier, relativeToWidthOf: view),
            signInWithAppleButton.createMaxHeight(Constant.Constraint.Button.wideMaxHeight)
        ])
        
        // signInWithAppleDescriptionLabel
        NSLayoutConstraint.activate([
            signInWithGoogleButton.widthAnchor.constraint(equalTo: introductionView.contentView.widthAnchor),
            signInWithGoogleButton.createHeightMultiplier(Constant.Constraint.Button.wideHeightMultiplier, relativeToWidthOf: view),
            signInWithGoogleButton.createMaxHeight(Constant.Constraint.Button.wideMaxHeight)
        ])
    }
    
}
