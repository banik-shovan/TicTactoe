//
//  RSAdType.swift
//  ReelSaver
//
//  Created by Asif Newaz on 03.07.25.
//

import UIKit

// MARK: - Ad Types
enum RSAdType {
    case banner
    case interstitial
    case rewarded
}

// MARK: - Supporting Types

enum BannerPosition {
    case top
    case bottom
}

enum AdError: LocalizedError {
    case noNetwork
    case adNotReady
    case unknown
    
    var errorDescription: String? {
        switch self {
        case .noNetwork:
            return "ERROR_MESSAGE_NO_INTERNET"
        case .adNotReady:
            return "AD_ERROR_MESSAGE_NOT_READY"
        case .unknown:
            return "AD_ERROR_MESSAGE_UNKNOWN"
        }
    }
}
