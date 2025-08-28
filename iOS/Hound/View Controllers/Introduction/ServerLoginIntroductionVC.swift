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
    // MARK: - ASAuthorizationControllerPresentationContextProviding

    func presentationAnchor(for _: ASAuthorizationController) -> ASPresentationAnchor {
        // Return the window into which the authorization controller should present
        return view.window ?? ASPresentationAnchor()
    }

    // MARK: - ASAuthorizationControllerDelegate

    func authorizationController(controller _: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            Constant.Error.SignInWithAppleError.other().alert()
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
            Constant.Error.SignInWithAppleError.notSignedIn().alert()
            return
        }

        signInWithApple(idToken: idToken)
    }

    func authorizationController(controller _: ASAuthorizationController, didCompleteWithError error: Error) {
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

    private lazy var signInWithAppleButton: ASAuthorizationAppleIDButton = {
        let buttonType: ASAuthorizationAppleIDButton.ButtonType = .continue
        let button = ASAuthorizationAppleIDButton(type: buttonType, style: .whiteOutline)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.layer.cornerRadius = CGFloat.greatestFiniteMagnitude
        button.cornerRadius = CGFloat.greatestFiniteMagnitude
        button.addTarget(self, action: #selector(didTouchUpInsideSignInWithApple), for: .touchUpInside)
        button.layer.borderWidth = HoundBorderStyle.labelBorder.borderWidth
        button.layer.borderColor = HoundBorderStyle.labelBorder.borderColor.cgColor
        return button
    }()

    let continueWithGoogleLight = UIImage(named: "continueWithGoogleLight")
    let continueWithGoogleDark = UIImage(named: "continueWithGoogleDark")
    private lazy var signInWithGoogleButton: HoundButton = {
        let button = HoundButton()
        button.shouldRoundCorners = true

        button.setBackgroundImage(UITraitCollection.current.userInterfaceStyle == .dark ? continueWithGoogleDark : continueWithGoogleLight, for: .normal)
        button.imageView?.contentMode = .scaleAspectFit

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
            UserInformation.persist()

            self.signInWithGoogle(idToken: idToken)
        }
    }

    /// Stack view containing sign-in button and description
    private lazy var signInStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(signInWithAppleButton)
        stack.addArrangedSubview(signInWithGoogleButton)
        stack.axis = .vertical
        stack.alignment = .center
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
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            signInWithGoogleButton.setBackgroundImage(UITraitCollection.current.userInterfaceStyle == .dark ? continueWithGoogleDark : continueWithGoogleLight, for: .normal)
            signInWithGoogleButton.imageView?.contentMode = .scaleAspectFit
        }
    }

    // MARK: - Functions
    
    static func forceLoginFlow() {
        if let currentPresentedViewController = PresentationManager.currentPresentedViewController, !(currentPresentedViewController is ServerLoginIntroductionVC) {
            currentPresentedViewController.dismissToViewController(ofClass: ServerSyncVC.self, completionHandler: nil)
        }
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

    private func signInWithApple(idToken: String) {
        PresentationManager.beginFetchingInformationIndicator()
        AuthManager.loginWithApple(idToken: idToken) { loginResult in
            switch loginResult {
            case .success:
                self.finishLogin()
            case .noUser:
                UserRequest.create(errorAlert: .automaticallyAlertOnlyForFailure, additionalBody: [Constant.Key.idToken.rawValue: .string(idToken)]) { responseStatus, houndError in
                    guard responseStatus == .successResponse else {
                        PresentationManager.endFetchingInformationIndicator {
                            if houndError == nil {
                                Constant.Error.GeneralResponseError.postFailureResponse(requestId: -1).alert()
                            }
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
                UserRequest.create(errorAlert: .automaticallyAlertOnlyForFailure, additionalBody: [Constant.Key.idToken.rawValue: .string(idToken)]) { responseStatus, houndError in
                    guard responseStatus == .successResponse else {
                        PresentationManager.endFetchingInformationIndicator {
                            if houndError == nil {
                                Constant.Error.GeneralResponseError.postFailureResponse(requestId: -1).alert()
                            }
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

        let ratioOfGoogleButtonImage: CGFloat = {
            guard let image = continueWithGoogleLight else {
                // 1x/2x/3x should all be this ratio
                return 398.0 / 88.0
            }
            // manually calculate incase something changes (it shouldnt)
            return image.size.width / image.size.height
        }()

        signInWithAppleButton.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.wideHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.wideMaxHeight)

            make.width.equalTo(signInWithAppleButton.snp.height).multipliedBy(ratioOfGoogleButtonImage)
        }
        signInWithGoogleButton.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.wideHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.wideMaxHeight)

            make.width.equalTo(signInWithGoogleButton.snp.height).multipliedBy(ratioOfGoogleButtonImage)
        }
    }
}
