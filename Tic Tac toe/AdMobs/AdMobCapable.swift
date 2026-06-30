//
//  AdMobCapable.swift
//  ReelSaver
//
//  Created by Asif Newaz on 22.10.25.
//

import UIKit

/*
 class RSAlbumVC: UIViewController, AdMobCapable {
     
     override func viewDidLoad() {
         super.viewDidLoad()
         setupAddMob()
     }
     
     // Handle ad finished callback
     func handleAdFinished() {
         // Your custom logic for RSAlbumVC
     }
     
     func handleAdStarted() {
         // Custom logic when ad starts (optional)
         print("RSAlbumVC: Ad started")
     }
     
     func handleAdFailed(error: Error?) {
         // Custom error handling (optional)
         print("RSAlbumVC: Ad failed")
     }
 }
 */

// MARK: - Protocol Definition
protocol AdMobCapable: AdMobManagerDelegate {
    func handleAdFinished()
    func handleAdStarted()
    func handleAdFailed(error: Error?)
}

// MARK: - Default Implementation
extension AdMobCapable where Self: UIViewController {
    
    func setupAddMob() {
        AdMobManager.shared.delegate = self
    }
    
    @MainActor func showAdd(completion: (Bool) -> Void) {
        let subscribed = RSPurchaseManager.shared.hasActiveSubscription
        let isAddReady = AdMobManager.shared.isInterstitialReady
        if !subscribed, isAddReady {
            AdMobManager.shared.showInterstitialAd(from: self)
            completion(true)
        } else {
            completion(false)
        }
    }
    
    func adDidStartShowing() {
        print("Ad started showing")
        handleAdStarted()
    }
    
    func adDidFinishShowing() {
        print("Ad finished showing")
        handleAdFinished()  // Notify the VC
    }
    
    func adDidFailToShow(error: Error?) {
        print("Ad failed to show: \(error?.localizedDescription ?? "Unknown error")")
        if let error = error as? AdError {
            switch error {
            case .adNotReady: break
            case .noNetwork: break
            case .unknown: break
            }
        }
    }
    
    func adDidEarnReward() {
        print("User earned reward!")
        giveRewardToUser()
    }
    
    func adWillPresentFullScreenContent() {
        print("Ad will present full screen")
    }
    
    func adDidDismissFullScreenContent() {
        print("Ad dismissed full screen")
    }
    
    private func giveRewardToUser() {
        print("Give Reward to User")
    }
}
