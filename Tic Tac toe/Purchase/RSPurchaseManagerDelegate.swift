//
//  RSPurchaseManagerDelegate.swift
//  ReelSaver
//
//  Created by Asif Newaz on 28.06.25.
//


//
//  RSPurchaseManager.swift
//  ReelSaver
//
//  Created by Assistant on 28.06.25.
//

import Foundation
import StoreKit
import UIKit

// MARK: - Purchase Manager Delegate
protocol RSPurchaseManagerDelegate: AnyObject {
    func purchaseManager(_ manager: RSPurchaseManager, didLoadProducts products: [RSPurchaseProduct])
    func purchaseManager(_ manager: RSPurchaseManager, didFailToLoadProducts error: RSPurchaseError)
    func purchaseManager(_ manager: RSPurchaseManager, didCompletePurchase productID: String)
    func purchaseManager(_ manager: RSPurchaseManager, didFailPurchase productID: String, error: RSPurchaseError)
    func purchaseManager(_ manager: RSPurchaseManager, didUpdateSubscriptionStatus isSubscribed: Bool, activeProductID: String?)
    func purchaseManager(_ manager: RSPurchaseManager, didRestorePurchases restoredCount: Int)
    func purchaseManager(_ manager: RSPurchaseManager, didFailToRestorePurchases error: RSPurchaseError)
    func purchaseManager(_ manager: RSPurchaseManager, purchaseIsPending productID: String)
    func purchaseManager(_ manager: RSPurchaseManager, purchaseWasCancelled productID: String)
}
