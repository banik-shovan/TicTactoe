//
//  InterstitialAdManager.swift
//  Digital dice
//
//  Created by Asif Newaz on 26.04.26.
//


//
    // Project: GoogleAdMobExample
    //  File: InterstitialAdManager.swift
    //  Created by Noah Carpenter
    //  🐱 Follow me on YouTube! 🎥
    //  https://www.youtube.com/@NoahDoesCoding97
    //  Like and Subscribe for coding tutorials and fun! 💻✨
    //  Fun Fact: Cats have five toes on their front paws, but only four on their back paws! 🐾
    //  Dream Big, Code Bigger
    


import SwiftUI
import GoogleMobileAds
import Combine
import Foundation

// Manages the lifecycle of a Google Mobile Ads interstitial: loading, presenting, and handling callbacks.
// Exposed as an ObservableObject so SwiftUI views can hold and trigger it.
final class InterstitialAdManager: NSObject, ObservableObject, FullScreenContentDelegate {
    private let adUnitID = AdUnitIDs.interstitial
    private var interstitial: InterstitialAd?
    private var onDismiss: (() -> Void)?

    func load() {
        let request = Request()
        InterstitialAd.load(with: adUnitID, request: request) { [weak self] ad, error in
            if let error { print("Interstitial failed to load: \(error)"); return }
            self?.interstitial = ad
            self?.interstitial?.fullScreenContentDelegate = self
            print("Interstitial loaded")
        }
    }

    /// Show the ad if one is ready; call `then` when the ad is dismissed.
    /// If no ad is available the closure is called immediately so the game starts without delay.
    func present(then completion: @escaping () -> Void) {
        guard let root = UIApplication.shared.firstKeyWindowRootViewController() else {
            completion(); return
        }
        guard let interstitial else {
            load()
            completion()   // no ad ready — proceed immediately
            return
        }
        onDismiss = completion
        interstitial.present(from: root)
    }

    // MARK: - FullScreenContentDelegate
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        interstitial = nil
        load()
        DispatchQueue.main.async {
            let cb = self.onDismiss; self.onDismiss = nil; cb?()
        }
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        print("Interstitial failed to present: \(error)")
        interstitial = nil
        load()
        DispatchQueue.main.async {
            let cb = self.onDismiss; self.onDismiss = nil; cb?()
        }
    }
}

// Helper to locate a root view controller for presentation in multi-scene apps.
extension UIApplication {
    func firstKeyWindowRootViewController() -> UIViewController? {
        connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow } // Iterate active scenes and find the key window
            .first?
            .rootViewController
    }
}

// Convenience to fetch the key window for a scene
private extension UIWindowScene {
    var keyWindow: UIWindow? { windows.first(where: { $0.isKeyWindow }) }
}
