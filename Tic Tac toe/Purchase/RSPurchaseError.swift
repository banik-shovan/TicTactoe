//
//  RSPurchaseError.swift
//  ReelSaver
//
//  Created by Asif Newaz on 01.07.25.
//

import Foundation
import StoreKit
import UIKit

// MARK: - Purchase Error Types
enum RSPurchaseError: Error, LocalizedError {
    case noNetworkConnection
    case productNotFound
    case purchaseFailed(String)
    case verificationFailed
    case restorationFailed(String)
    case invalidProductID
    case userNotAllowedToMakePayments
    case unknown(String)
    
    var errorDescription: String? {
        switch self {
        case .noNetworkConnection:
            return "ERROR_MESSAGE_NO_INTERNET"
        case .productNotFound:
            return "PURCHASE_ERROR_MESSAGE_PRODUCT_NOT_FOUND"
        case .purchaseFailed(let message):
            return "\(message)"
        case .verificationFailed:
            return "PURCHASE_ERROR_MESSAGE_VERIFICATION_FAILED"
        case .restorationFailed(let message):
            return " \(message)"
        case .invalidProductID:
            return "PURCHASE_ERROR_MESSAGE_INVALID_PID"
        case .userNotAllowedToMakePayments:
            return "PURCHASE_ERROR_MESSAGE_PAYMENT_NOT_ALLOWED"
        case .unknown(let message):
            return " \(message)"
        }
    }
}
