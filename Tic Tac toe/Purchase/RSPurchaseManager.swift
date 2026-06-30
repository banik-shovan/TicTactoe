//
//  RSPurchaseManager.swift
//  ReelSaver
//
//  Created by Asif Newaz on 01.07.25.
//
import Foundation
import StoreKit
import UIKit
import Combine

// MARK: - Purchase Manager
@MainActor
final class RSPurchaseManager: ObservableObject {
    
    // MARK: - Singleton
    static let shared = RSPurchaseManager()
    
    // MARK: - Properties
    weak var delegate: RSPurchaseManagerDelegate?
    
    private var productIDs: Set<String> = []
    private var loadedProducts: [String: Product] = [:]
    private var purchaseProducts: [RSPurchaseProduct] = []
    private var currentSubscriptions: Set<String> = []
    private var transactionListener: Task<Void, Never>?
    
    // MARK: - Published Properties
    @Published private(set) var isLoading = false
    @Published private(set) var isSubscribed = false
    @Published private(set) var activeSubscriptionID: String?
    
    // MARK: - Initialization
    private init() {
        startTransactionListener()
    }
    
    deinit {
        transactionListener?.cancel()
    }
    
    // MARK: - Public Methods
    
    /// Configure the purchase manager with product IDs
    func configure(with productIDs: [String]) {
        self.productIDs = Set(productIDs)
    }
    
    /// Load products from App Store
    func loadProducts() async {
        guard !productIDs.isEmpty else {
            delegate?.purchaseManager(self, didFailToLoadProducts: .invalidProductID)
            return
        }
        
        guard ReachabilityManager.shared.isNetworkAvailable() else {
            delegate?.purchaseManager(self, didFailToLoadProducts: .noNetworkConnection)
            return
        }
        
        isLoading = true
        
        do {
            let products = try await Product.products(for: productIDs)
            await processLoadedProducts(products)
        } catch {
            isLoading = false
            delegate?.purchaseManager(self, didFailToLoadProducts: .purchaseFailed(error.localizedDescription))
        }
    }
    
    /// Purchase a product
    func purchase(_ productID: String) async {
        guard ReachabilityManager.shared.isNetworkAvailable() else {
            delegate?.purchaseManager(self, didFailPurchase: productID, error: .noNetworkConnection)
            return
        }
        
        guard SKPaymentQueue.canMakePayments() else {
            delegate?.purchaseManager(self, didFailPurchase: productID, error: .userNotAllowedToMakePayments)
            return
        }
        
        guard let product = loadedProducts[productID] else {
            delegate?.purchaseManager(self, didFailPurchase: productID, error: .productNotFound)
            return
        }
        
        do {
            let result = try await product.purchase()
            await handlePurchaseResult(result, for: productID)
        } catch {
            delegate?.purchaseManager(self, didFailPurchase: productID, error: .purchaseFailed(error.localizedDescription))
        }
    }
    
    /// Restore purchases
    func restorePurchases() async {
        guard ReachabilityManager.shared.isNetworkAvailable() else {
            delegate?.purchaseManager(self, didFailToRestorePurchases: .noNetworkConnection)
            return
        }
        
        do {
            try await AppStore.sync()
            await updateCurrentSubscriptionStatus()
            let restoredCount = currentSubscriptions.count
            delegate?.purchaseManager(self, didRestorePurchases: restoredCount)
        } catch {
            delegate?.purchaseManager(self, didFailToRestorePurchases: .restorationFailed(error.localizedDescription))
        }
    }
    
    /// Check if user is subscribed to any product
    func checkSubscriptionStatus() async {
        await updateCurrentSubscriptionStatus()
    }
    
    /// Check if user is subscribed to specific product
    func isSubscribed(to productID: String) -> Bool {
        return currentSubscriptions.contains(productID)
    }
    
    /// Get subscription info for product
    func getSubscriptionInfo(for productID: String) -> RSPurchaseProduct? {
        return purchaseProducts.first { $0.id == productID }
    }
    
    /// Open subscription management in App Store
    func openSubscriptionManagement() async {
        guard let url = URL(string: "https://apps.apple.com/account/subscriptions") else {
            return
        }
        await UIApplication.shared.open(url)
    }
    
    // MARK: - Private Methods
    
    private func startTransactionListener() {
        transactionListener = Task.detached(priority: .background) { [weak self] in
            for await verificationResult in Transaction.updates {
                guard let self else { return }
                await self.handleTransaction(verificationResult)
            }
        }
    }
    
    private func handleTransaction(_ verificationResult: VerificationResult<Transaction>) async {
        do {
            let transaction = try checkVerified(verificationResult)
            await updateSubscriptionStatus(for: transaction)
            await transaction.finish()
        } catch {
            print("Transaction verification failed: \(error)")
        }
    }
    
    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let safe):
            return safe
        case .unverified(_, let error):
            throw RSPurchaseError.verificationFailed
        }
    }
    
    private func processLoadedProducts(_ products: [Product]) async {
        loadedProducts.removeAll()
        purchaseProducts.removeAll()
        
        for product in products {
            loadedProducts[product.id] = product
            
            // Check free trial eligibility
            let isEligibleForFreeTrial = await checkFreeTrialEligibility(for: product)
            let purchaseProduct = RSPurchaseProduct(from: product, isEligibleForFreeTrial: isEligibleForFreeTrial)
            purchaseProducts.append(purchaseProduct)
        }
        
        await updateCurrentSubscriptionStatus()
        
        isLoading = false
        delegate?.purchaseManager(self, didLoadProducts: purchaseProducts)
    }
    
    private func checkFreeTrialEligibility(for product: Product) async -> Bool {
        guard let subscription = product.subscription else { return false }
        return await subscription.isEligibleForIntroOffer
    }
    
    private func handlePurchaseResult(_ result: Product.PurchaseResult, for productID: String) async {
        switch result {
        case .success(let verification):
            do {
                let transaction = try checkVerified(verification)
                await updateSubscriptionStatus(for: transaction)
                await transaction.finish()
                delegate?.purchaseManager(self, didCompletePurchase: productID)
            } catch {
                delegate?.purchaseManager(self, didFailPurchase: productID, error: .verificationFailed)
            }
            
        case .pending:
            delegate?.purchaseManager(self, purchaseIsPending: productID)
            
        case .userCancelled:
            delegate?.purchaseManager(self, purchaseWasCancelled: productID)
            
        @unknown default:
            delegate?.purchaseManager(self, didFailPurchase: productID, error: .unknown("PURCHASE_ERROR_MESSAGE_UNKNOWN"))
        }
    }
    
    private func updateSubscriptionStatus(for transaction: Transaction) async {
        guard !transaction.isUpgraded else { return }
        
        if transaction.revocationDate == nil {
            currentSubscriptions.insert(transaction.productID)
        } else {
            currentSubscriptions.remove(transaction.productID)
        }
        
        await updateSubscriptionStatusProperties()
    }
    
    private func updateCurrentSubscriptionStatus() async {
        currentSubscriptions.removeAll()
        
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            
            // Only consider active, non-revoked transactions
            if transaction.revocationDate == nil {
                currentSubscriptions.insert(transaction.productID)
            }
        }
        
        await updateSubscriptionStatusProperties()
    }
    
    private func updateSubscriptionStatusProperties() async {
        let wasSubscribed = isSubscribed
        let previousActiveID = activeSubscriptionID
        
        isSubscribed = !currentSubscriptions.isEmpty
        activeSubscriptionID = currentSubscriptions.first
        
        // Notify delegate if status changed
        if wasSubscribed != isSubscribed || previousActiveID != activeSubscriptionID {
            delegate?.purchaseManager(self, didUpdateSubscriptionStatus: isSubscribed, activeProductID: activeSubscriptionID)
        }
    }
}

// MARK: - Convenience Extensions
extension RSPurchaseManager {
    
    /// Get product by ID
    func getProduct(by id: String) -> RSPurchaseProduct? {
        return purchaseProducts.first { $0.id == id }
    }
    
    /// Get all loaded products
    func getAllProducts() -> [RSPurchaseProduct] {
        return purchaseProducts
    }
    
    /// Check if any subscription is active
    var hasActiveSubscription: Bool {
        return isSubscribed
    }
    
    /// Get active subscription product
    var activeSubscriptionProduct: RSPurchaseProduct? {
        guard let activeID = activeSubscriptionID else { return nil }
        return getProduct(by: activeID)
    }
}
