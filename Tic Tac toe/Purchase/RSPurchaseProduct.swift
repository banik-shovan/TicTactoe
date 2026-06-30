//
//  RSPurchaseProduct.swift
//  ReelSaver
//
//  Created by Asif Newaz on 01.07.25.
//

import Foundation
import StoreKit
import SwiftUI

// MARK: - Purchase Product Model
struct RSPurchaseProduct: Identifiable {
    let id: String
    let displayName: String
    let description: String
    let price: Decimal
    let displayPrice: String
    let isEligibleForFreeTrial: Bool
    let introductoryOffer: Product.SubscriptionOffer?
    let subscriptionPeriod: Product.SubscriptionPeriod?
    let product: Product
    
    init(from product: Product, isEligibleForFreeTrial: Bool) {
        self.id = product.id
        self.displayName = product.displayName
        self.description = product.description
        self.price = product.price
        self.displayPrice = product.displayPrice
        self.isEligibleForFreeTrial = isEligibleForFreeTrial
        self.introductoryOffer = product.subscription?.introductoryOffer
        self.subscriptionPeriod = product.subscription?.subscriptionPeriod
        self.product = product
    }
}
