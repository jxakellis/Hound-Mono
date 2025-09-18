//
//  InAppPurchaseManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/13/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation
import KeychainSwift
import Security
import StoreKit
import UIKit

final class InAppPurchaseManager: HoundManagerProtocol {
    
    // MARK: - HoundManagerProtocol
    
    /// Initialized InternalInAppPurchaseManager.shared. This creates the InternalInAppPurchaseManager() object, and this in turn sets that object as a observer for the PaymentQueue and as a observer for the price increase consent
    func initialize() {
        _ = InternalInAppPurchaseManager.shared

        InternalInAppPurchaseManager.shared.fetchProducts { _ in
        }
    }
    
    static let shared = InAppPurchaseManager()

    private init() {}
    
    /// When you increase the price of a subscription, the system asks your delegate’s function paymentQueueShouldShowPriceConsent() whether to immediately display the price consent sheet, or to delay displaying the sheet until later. For example, you may want to delay showing the sheet if it would interrupt a multistep user interaction, such as setting up a user account. Return false in paymentQueueShouldShowPriceConsent() to prevent the dialog from displaying immediately. To show the price consent sheet after a delay, call showPriceConsentIfNeeded(), which shows the sheet only if the user hasn’t responded to the price increase notifications.
    func showPriceConsentIfNeeded() {
        InternalInAppPurchaseManager.shared.showPriceConsentIfNeeded()
    }

    /// Attempts to show the App Store manage subscriptions page. If an error occurs with that, then opens the apple.com manage subscritpions page
    func showManageSubscriptions() {
        // iOS gets picky and throws errors if this isn't on the main thread so ensure that it is
        DispatchQueue.main.async {
            guard let windowScene = UIApplication.keyWindow?.windowScene else {
                guard let url = URL(string: "https://apps.apple.com/account/subscriptions") else {
                    return
                }
                UIApplication.shared.open(url)
                return
            }

            Task {
                do {
                    try await AppStore.showManageSubscriptions(in: windowScene)
                }
                catch {
                    guard let url = URL(string: "https://apps.apple.com/account/subscriptions") else {
                        return
                    }
                    _ = await UIApplication.shared.open(url)
                }
            }
        }
    }

    var subscriptionProducts: [SKProduct] {
        return InternalInAppPurchaseManager.shared.subscriptionProducts ?? []
    }

    /// Query apple servers to purchase a certain product. If successful, then queries Hound servers to have transaction verified and applied. If there is an error, ErrorManager is automatically invoked and nil is returned.
    func purchaseProduct(
        product: SKProduct,
        completionHandler: @escaping (String?) -> Void
    ) {
        InternalInAppPurchaseManager.shared.purchase(product: product) { productIdentifier in
            completionHandler(productIdentifier)
        }
    }

    /// Asks the payment queue to restore previously completed purchases. Once they are restored, the receipt is communicated to the Hound server and any missing record is added.
    func restorePurchases(completionHandler: @escaping (Bool) -> Void) {
        InternalInAppPurchaseManager.shared.restorePurchases { Bool in
            completionHandler(Bool)
        }
    }

    /// Displays a sheet that enables users to redeem subscription offer codes that you configure in App Store Connect.
    func presentCodeRedemptionSheet() {
        // Make sure the user has the Hound permissions to perform such a request
        guard UserInformation.isUserFamilyHead else {
            Constant.Error.InAppPurchaseError.purchasePermission.error().alert()
            return
        }

        SKPaymentQueue.default().presentCodeRedemptionSheet()
    }
}

// Handles the important code of InAppPurchases with Apple server communication. Segmented from main class to reduce clutter
private final class InternalInAppPurchaseManager: NSObject, SKProductsRequestDelegate, SKPaymentTransactionObserver, SKPaymentQueueDelegate {
    // MARK: - Properties

    static let shared = InternalInAppPurchaseManager()

    /// Keeps track of if the system is asyncronously, in the background, updating the transaction records on the hound server. This can occur if there is a subscription renewal which gets added to the paymentQueue.
    var backgroundPurchaseInProgress: Bool = false

    override init() {
        super.init()
        // Observe Price Increase Consent
        SKPaymentQueue.default().delegate = self
        // Observe Pending Transactions
        SKPaymentQueue.default().add(self)
    }

    // MARK: - Consent To Subscription Price Increase

    func paymentQueueShouldShowPriceConsent(_: SKPaymentQueue) -> Bool {
        guard UserInformation.isUserFamilyHead else {
            return false
        }

        guard UIApplication.shared.applicationState == .active else {
            return false
        }

        guard MainTabBarController.isInViewHierarchy,
              let mainTabBarController = MainTabBarController.mainTabBarController else {
            // The main tab bar controller either doesn't exist yet or isn't visible, so defer until the UI finishes loading. AppRefreshManager.setupOnMainAppearance will call showPriceConsentIfNeeded once the controller is ready.
            return false
        }

        guard PresentationManager.shared.globalPresenter === mainTabBarController else {
            return false
        }

        return true
    }

    /// When you increase the price of a subscription, the system asks your delegate’s function paymentQueueShouldShowPriceConsent() whether to immediately display the price consent sheet, or to delay displaying the sheet until later. For example, you may want to delay showing the sheet if it would interrupt a multistep user interaction, such as setting up a user account. Return false in paymentQueueShouldShowPriceConsent() to prevent the dialog from displaying immediately. To show the price consent sheet after a delay, call showPriceConsentIfNeeded(), which shows the sheet only if the user hasn’t responded to the price increase notifications.
    func showPriceConsentIfNeeded() {
        SKPaymentQueue.default().showPriceConsentIfNeeded()
    }

    // MARK: - Fetch Products

    /// Keep track of the current request completionHandler
    private var productsRequestCompletionHandler: ((HoundError?) -> Void)?

    /// Products retrieved from SKProductsRequest that are subscription products
    private(set) var subscriptionProducts: [SKProduct]?

    func fetchProducts(completionHandler: @escaping (HoundError?) -> Void) {
        // We have subscription products, so no need to fetch more
        guard subscriptionProducts == nil else {
            completionHandler(nil)
            return
        }

        guard productsRequestCompletionHandler == nil else {
            // If another request is initated while there is currently an on going request, we want to reject that request
            completionHandler(Constant.Error.InAppPurchaseError.productRequestInProgress.error())
            return
        }

        let request = SKProductsRequest(productIdentifiers: Set(SubscriptionGroup20965379Product.allCases.compactMap { $0.rawValue }))
        request.delegate = self
        request.start()
        productsRequestCompletionHandler = completionHandler
    }

    /// Get available products from Apple Servers
    func productsRequest(_: SKProductsRequest, didReceive response: SKProductsResponse) {
        let products = response.products.sorted(by: { unknownProduct1, unknownProduct2 in
            // The product with a product identifier that is closer to index 0 of the InAppPurchase enum allCases should come first. If a product identifier is unknown, the known one comes first. If both product identiifers are known, we have the <= productIdentifer come first.

            let product1 = SubscriptionGroup20965379Product(rawValue: unknownProduct1.productIdentifier)
            let product2 = SubscriptionGroup20965379Product(rawValue: unknownProduct2.productIdentifier)

            if product1 == nil, product2 == nil {
                // the product identifiers aren't known to us. Therefore we should sort based upon the product identifier strings themselves
                return unknownProduct1.productIdentifier <= unknownProduct2.productIdentifier
            }

            // at least one of them isn't nil
            guard let product1 else {
                // since product1 isn't known and therefore product2 is known, product2 should come first
                return false
            }

            guard let product2 else {
                // since product1 is known and product2 isn't, product1 should come first
                return true
            }

            guard let indexOfProduct1: Int = SubscriptionGroup20965379Product.allCases.firstIndex(of: product1), let indexOfProduct2: Int = SubscriptionGroup20965379Product.allCases.firstIndex(of: product2) else {
                // if we can't find their indexes, compare them based off their productIdentifiers
                return unknownProduct1.productIdentifier <= unknownProduct2.productIdentifier
            }

            // the product with product identifier that has the lower index in .allCases of the InAppPurchase enum comes first
            return indexOfProduct1 <= indexOfProduct2
        })

        // Call everything on async thread. Otherwise, productsRequestCompletionHandler will be set to nil slightly before productsRequestCompletionHandler(result, result) can be called, therefore not calling the completionHandler.
        DispatchQueue.main.async { [weak self] in
            // Capture weak self to avoid retaining the manager if the request outlives it
            guard let self else { return }
            guard products.count >= 1 else {
                self.productsRequestCompletionHandler?(Constant.Error.InAppPurchaseError.productRequestNotFound.error())
                self.productsRequestCompletionHandler = nil
                return
            }

            self.subscriptionProducts = products.filter { product in
                product.subscriptionPeriod != nil
            }
            self.productsRequestCompletionHandler?(nil)
        }
    }

    /// Observe if there was an error when retrieving the products
    func request(_: SKRequest, didFailWithError error: Error) {
        HoundLogger.general.error("InAppPurchaseManager.request: Error retrieving in-app purchase products: \(error.localizedDescription)")
        // return to completion handler then reset for next products request
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.productsRequestCompletionHandler?(Constant.Error.InAppPurchaseError.productRequestFailed.error())
            self.productsRequestCompletionHandler = nil
        }
    }

    // MARK: - Purchase a Product

    private var productPurchaseCompletionHandler: ((String?) -> Void)?

    // Prompt a product payment transaction
    func purchase(
        product: SKProduct,
        completionHandler: @escaping (String?) -> Void
    ) {
        // Make sure the user has the Hound permissions to perform such a request
        guard UserInformation.isUserFamilyHead else {
            Constant.Error.InAppPurchaseError.purchasePermission.error().alert()
            completionHandler(nil)
            return
        }

        // Make sure that the user has the correct Apple permissions to perform such a request
        guard SKPaymentQueue.canMakePayments() else {
            Constant.Error.InAppPurchaseError.purchaseRestricted.error().alert()
            completionHandler(nil)
            return
        }

        // Make sure there isn't a purchase transaction in process
        guard productPurchaseCompletionHandler == nil else {
            Constant.Error.InAppPurchaseError.purchaseInProgress.error().alert()
            completionHandler(nil)
            return
        }

        // Make sure there isn't a restore request in process
        guard InternalInAppPurchaseManager.shared.productRestoreCompletionHandler == nil else {
            Constant.Error.InAppPurchaseError.restoreInProgress.error().alert()
            completionHandler(nil)
            return
        }

        // Make sure the system isn't doing anything async in the background
        guard backgroundPurchaseInProgress == false else {
            Constant.Error.InAppPurchaseError.backgroundPurchaseInProgress.error().alert()
            completionHandler(nil)
            return
        }

        // Don't test for SKPaymentQueue.default().transactions. This could lock the code from ever executing. E.g. the user goes to buy something (so its in the payment queue) but they stop mid way (maybe leaving the transaction as .purchasing or .deferred). Then the background async processing isn't invoked to start (or it simply can't process whats in the queue) so we are left with transactions in the queue that are stuck and are locking
        productPurchaseCompletionHandler = completionHandler
        let payment = SKMutablePayment(product: product)
        payment.applicationUsername = UserInformation.userAppAccountToken
        SKPaymentQueue.default().add(payment)
    }

    // Observe a transaction state
    func paymentQueue(_: SKPaymentQueue, updatedTransactions transactions: [SKPaymentTransaction]) {
        // Only the family head can perform in-app purchases. This guard statement is here to stop background purchases from attempting to process. They will always fail if the user isn't the family head so no reason to even attempt them.
        guard UserInformation.isUserFamilyHead else { return }

        // If either of these are nil, there is not an ongoing manual request by a user (as there is no callback to provide information to). Therefore, we are dealing with asyncronously bought transactions (e.g. renewals, phone died while purchasing, etc.) that should be processed in the background.
        guard productPurchaseCompletionHandler != nil || productRestoreCompletionHandler != nil else {
            backgroundPurchaseInProgress = true

            // These are transactions that we know have completely failed. Clear them.
            let failedTransactionsInQueue = transactions.filter { transaction in
                transaction.transactionState == .failed
            }

            for failedTransaction in failedTransactionsInQueue {
                SKPaymentQueue.default().finishTransaction(failedTransaction)
            }

            // These are transactions that we know have completely succeeded. Process and clear them.
            let completedTransactionsInQueue = transactions.filter { transaction in
                transaction.transactionState == .purchased || transaction.transactionState == .restored
            }

            // If we have succeeded transactions, silently contact the server in the background to let it know
            guard completedTransactionsInQueue.count >= 1 else {
                backgroundPurchaseInProgress = false
                return
            }

            TransactionsRequest.create(errorAlert: .automaticallyAlertForNone) { responseStatus, error in
                self.backgroundPurchaseInProgress = false
                guard responseStatus == .successResponse else {
                    if error?.code == Constant.Error.APIFamilyReponse.subscriptionDifferentAccount.error(requestId: -1).code {
                        for completedTransaction in completedTransactionsInQueue {
                            SKPaymentQueue.default().finishTransaction(completedTransaction)
                        }
                    }
                    return
                }

                // If successful, then we know ALL of the completed transactions in queue have been updated
                for completedTransaction in completedTransactionsInQueue {
                    SKPaymentQueue.default().finishTransaction(completedTransaction)
                }

                // If the subscriptions page is loaded and onscreen, then we refresh it
                SettingsSubscriptionVC.willRefreshIfNeeded()
            }
            return
        }

        // Check if the user is attempting to purchase a product
        guard let productPurchaseCompletionHandler else {
            // User is restoring a transaction
            guard let productRestoreCompletionHandler else {
                return
            }

            let restoredTransactionsInQueue = transactions.filter { transaction in
                transaction.transactionState == .restored
            }

            // If we have restored transactions, contact the server to let it know
            guard restoredTransactionsInQueue.count >= 1 else {
                productRestoreCompletionHandler(false)
                self.productRestoreCompletionHandler = nil
                return
            }

            TransactionsRequest.create(errorAlert: .automaticallyAlertForAll) { responseStatus, error in
                guard responseStatus == .successResponse else {
                    if error?.code == Constant.Error.APIFamilyReponse.subscriptionDifferentAccount.error(requestId: -1).code {
                        for restoredTransaction in restoredTransactionsInQueue {
                            SKPaymentQueue.default().finishTransaction(restoredTransaction)
                        }
                    }
                    productRestoreCompletionHandler(false)
                    self.productRestoreCompletionHandler = nil
                    return
                }

                // If successful, then we know ALL of the completed transactions in queue have been updated
                for restoredTransaction in restoredTransactionsInQueue {
                    SKPaymentQueue.default().finishTransaction(restoredTransaction)
                }

                productRestoreCompletionHandler(true)
                self.productRestoreCompletionHandler = nil
            }
            return
        }

        // User is purchasing a product

        for transaction in transactions {
            // We use the main thread so completion handler is on main thread
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                switch transaction.transactionState {
                case .purchasing:
                    // A transaction that is being processed by the App Store.

                    //  Don't finish transaction, it is still in a processing state
                    break
                case .purchased:
                    // A successfully processed transaction.
                    // Your application should provide the content the user purchased.
                    // Write to the keychain if user has made a purchase
                    let keychain = KeychainSwift()
                    if SubscriptionGroup20965379Product(rawValue: transaction.payment.productIdentifier) != nil {
                        if keychain.set(true, forKey: Constant.Key.userPurchasedProductFromSubscriptionGroup20965379.rawValue) == false {
                            HoundLogger.general.error("InAppPurchaseManager.paymentQueue: Failed to set userPurchasedProductFromSubscriptionGroup20965379 in keychain: \(keychain.lastResultCode)")
                        }
                    }
                    if keychain.set(true, forKey: Constant.Key.userPurchasedProduct.rawValue) == false {
                        HoundLogger.general.error("InAppPurchaseManager.paymentQueue: Failed to set userPurchasedProduct in keychain: \(keychain.lastResultCode)")
                    }

                    TransactionsRequest.create(errorAlert: .automaticallyAlertForAll) { [weak self] responseStatus, error in
                        guard let self else { return }
                        guard responseStatus == .successResponse else {
                            if error?.code == Constant.Error.APIFamilyReponse.subscriptionDifferentAccount.error(requestId: -1).code {
                                SKPaymentQueue.default().finishTransaction(transaction)
                            }
                            productPurchaseCompletionHandler(nil)
                            self.productPurchaseCompletionHandler = nil
                            return
                        }

                        productPurchaseCompletionHandler(transaction.payment.productIdentifier)
                        self.productPurchaseCompletionHandler = nil
                        SKPaymentQueue.default().finishTransaction(transaction)
                    }
                case .failed:
                    // A failed transaction.
                    // Check the error property to determine what happened.
                    Constant.Error.InAppPurchaseError.purchaseFailed.error().alert()
                    productPurchaseCompletionHandler(nil)
                    self.productPurchaseCompletionHandler = nil
                    SKPaymentQueue.default().finishTransaction(transaction)
                case .restored:
                    // if we have a productPurchaseCompletionHandler, then we lock the transaction queue from other things from interfering
                    // A transaction that restores content previously purchased by the user.
                    // Read the original property to obtain information about the original purchase.

                    TransactionsRequest.create(errorAlert: .automaticallyAlertForAll) { [weak self] responseStatus, error in
                        guard let self else { return }
                        guard responseStatus == .successResponse else {
                            if error?.code == Constant.Error.APIFamilyReponse.subscriptionDifferentAccount.error(requestId: -1).code {
                                SKPaymentQueue.default().finishTransaction(transaction)
                            }
                            productPurchaseCompletionHandler(nil)
                            self.productPurchaseCompletionHandler = nil
                            return
                        }

                        productPurchaseCompletionHandler(transaction.payment.productIdentifier)
                        self.productPurchaseCompletionHandler = nil
                        SKPaymentQueue.default().finishTransaction(transaction)
                    }
                case .deferred:
                    // A transaction that is in the queue, but its final status is pending external action such as Ask to Buy
                    // Update your UI to show the deferred state, and wait for another callback that indicates the final status.

                    Constant.Error.InAppPurchaseError.purchaseDeferred.error().alert()
                    productPurchaseCompletionHandler(nil)
                    self.productPurchaseCompletionHandler = nil
                //  Don't finish transaction, it is still in a processing state
                @unknown default:
                    Constant.Error.InAppPurchaseError.purchaseUnknown.error().alert()
                    productPurchaseCompletionHandler(nil)
                    self.productPurchaseCompletionHandler = nil
                    // Don't finish transaction, we can't confirm if it succeeded or failed
                }
            }
        }
    }

    /// This delegate function is called when the user starts an in-app purchase in the App Store, and the transaction continues in your app. Specifically, if your app is already installed, the function is called automatically. If your app is not yet installed when the user starts the in-app purchase in the App Store, the user gets a notification when the app installation is complete. This function is called when the user taps the notification. Otherwise, if the user opens the app manually, this function is called only if the app is opened soon after the purchase was started.
    func paymentQueue(_: SKPaymentQueue, shouldAddStorePayment payment: SKPayment, for _: SKProduct) -> Bool {
        SKPaymentQueue.default().add(payment)
        return true
    }

    // MARK: - Restore Purchases

    private var productRestoreCompletionHandler: ((Bool) -> Void)?

    /// Checks to see if the user is eligible to perform a restore transaction request. If they are, invokes  SKPaymentQueue.default().restoreCompletedTransactions() which then will invoke  paymentQueue(_ queue: SKPaymentQueue, updatedTransactions transactions: [SKPaymentTransaction]).
    func restorePurchases(completionHandler: @escaping (Bool) -> Void) {
        // Make sure the user has the permissions to perform such a request
        guard UserInformation.isUserFamilyHead else {
            Constant.Error.InAppPurchaseError.restorePermission.error().alert()
            completionHandler(false)
            return
        }

        // Don't check for SKPaymentQueue.canMakePayments(), as we are only restoring and not making any purchases

        // Make sure there isn't a restore request in process
        guard InternalInAppPurchaseManager.shared.productRestoreCompletionHandler == nil else {
            Constant.Error.InAppPurchaseError.restoreInProgress.error().alert()
            completionHandler(false)
            return
        }

        // Make sure there is no purchase request ongoing
        guard productPurchaseCompletionHandler == nil else {
            Constant.Error.InAppPurchaseError.purchaseInProgress.error().alert()
            completionHandler(false)
            return
        }

        // Make sure the system isn't doing anything async in the background
        guard backgroundPurchaseInProgress == false else {
            Constant.Error.InAppPurchaseError.backgroundPurchaseInProgress.error().alert()
            completionHandler(false)
            return
        }

        let keychain = KeychainSwift()
        if let userPurchasedProduct = keychain.getBool(Constant.Key.userPurchasedProduct.rawValue) {
            guard userPurchasedProduct == true else {
                // If the user hasn't purchased a product, as indicated by our keychain which stores the value regardless if the user's device got blown up by a nuke, then don't invoke restoreCompletedTransactions().
                // This is because if "All transactions are unfinished OR The user did not purchase anything that is restorable OR You tried to restore items that are not restorable, such as a non-renewing subscription or a consumable product", this function will simply never return anything, causing the user

                completionHandler(true)
                return
            }
        }
        else if keychain.lastResultCode == errSecItemNotFound {
            HoundLogger.general.error("InAppPurchaseManager.restorePurchases: No userPurchasedProduct found in keychain")
            completionHandler(true)
            return
        }
        else {
            HoundLogger.general.error("InAppPurchaseManager.restorePurchases: Failed to get userPurchasedProduct from keychain: \(keychain.lastResultCode)")
            completionHandler(true)
            return
        }

        // Don't test for SKPaymentQueue.default().transactions. This could lock the code from ever executing. E.g. the user goes to buy something (so its in the payment queue) but they stop mid way (maybe leaving the transaction as .purchasing or .deferred). Then the background async processing isn't invoked to start (or it simply can't process whats in the queue) so we are left with transactions in the queue that are stuck and are locking

        InternalInAppPurchaseManager.shared.productRestoreCompletionHandler = completionHandler
        SKPaymentQueue.default().restoreCompletedTransactions()
    }

    func paymentQueue(_: SKPaymentQueue, restoreCompletedTransactionsFailedWithError _: Error) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if self.productRestoreCompletionHandler != nil {
                Constant.Error.InAppPurchaseError.restoreFailed.error().alert()
            }

            self.productRestoreCompletionHandler?(false)
            self.productRestoreCompletionHandler = nil
        }
    }
}
