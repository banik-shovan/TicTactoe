//
//  AdMobManager.swift
//  ReelSaver
//
//  Created by Asif Newaz on 03.07.25.
//


import UIKit
import GoogleMobileAds

/*
 // In Package Manager, add:
 // https://github.com/googleads/swift-package-manager-google-mobile-ads.git
 
 Update Info.plist with your AdMob App ID:
 <key>GADApplicationIdentifier</key>
 <string>ca-app-pub-3447134061332358~6821487195</string>
 
 //ForAndroid: ca-app-pub-3447134061332358/2066185667
 */
// MARK: - AdMob Manager
class AdMobManager: NSObject {
    
    // MARK: - Properties
    static let shared = AdMobManager()
    
    weak var delegate: AdMobManagerDelegate?
    
    private var bannerView: BannerView?
    private var interstitialAd: InterstitialAd?
    private var rewardedAd: RewardedAd?
    
    private var isLoadingInterstitial = false
    private var isLoadingRewarded = false
    
    
    // MARK: - Initialization
    private override init() {
        super.init()
        configureGAD()
    }
    
    // MARK: - Configuration
    private func configureGAD() {
        MobileAds.shared.start(completionHandler: { [weak self] status in
            self?.preloadAds()
        })
        
        MobileAds.shared.applicationVolume = 0.5
        MobileAds.shared.isApplicationMuted = false
        
#if DEBUG
        // Simple approach that always works
        MobileAds.shared.requestConfiguration.testDeviceIdentifiers = [
            "GADSimulatorID",
            "6fd69e65f16f1efb70dc6689c403b865",
            "e11c107a1da8edb894270c22420e2f6b",
            "f88e594cb5919bc1268ffca3859a8783"
        ]
        print("🧪 AdMob configured for testing")
#endif
    }
    
    // MARK: - Preload Ads
    private func preloadAds() {
        loadInterstitialAd()
        //loadRewardedAd()
    }
    
    // MARK: - Network Check
    private func isNetworkAvailable() -> Bool {
        return ReachabilityManager.shared.isNetworkAvailable()
    }
    
    // MARK: - Banner Ad Methods
    
    /// Creates and returns a banner ad view
    /// - Parameters:
    ///   - viewController: The view controller that will present the banner
    ///   - position: Position of the banner (top or bottom)
    /// - Returns: Configured GADBannerView
    func createBannerAd(for viewController: UIViewController, position: BannerPosition = .bottom) -> BannerView? {
        guard isNetworkAvailable() else {
            delegate?.adDidFailToShow(error: AdError.noNetwork)
            return nil
        }
        
        bannerView = BannerView(adSize: AdSizeBanner)
        bannerView?.adUnitID = AdUnitIDs.banner
        bannerView?.rootViewController = viewController
        bannerView?.delegate = self
        
        let request = Request()
        bannerView?.load(request)
        
        return bannerView
    }
    
    /// Adds banner ad to a view controller
    /// - Parameters:
    ///   - viewController: Target view controller
    ///   - position: Banner position
    func showBannerAd(in viewController: UIViewController, position: BannerPosition = .bottom) {
        guard let bannerView = createBannerAd(for: viewController, position: position) else {
            return
        }
        
        addBannerToView(bannerView, in: viewController.view, position: position)
    }
    
    private func addBannerToView(_ bannerView: BannerView, in view: UIView, position: BannerPosition) {
        bannerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bannerView)
        
        switch position {
        case .top:
            NSLayoutConstraint.activate([
                bannerView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
                bannerView.centerXAnchor.constraint(equalTo: view.centerXAnchor)
            ])
        case .bottom:
            NSLayoutConstraint.activate([
                bannerView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
                bannerView.centerXAnchor.constraint(equalTo: view.centerXAnchor)
            ])
        }
    }
    
    /// Removes banner ad from view
    func removeBannerAd() {
        bannerView?.removeFromSuperview()
        bannerView = nil
    }
    
    // MARK: - Interstitial Ad Methods
    
    private func loadInterstitialAd() {
        guard !isLoadingInterstitial && isNetworkAvailable() else { return }
        
        isLoadingInterstitial = true
        let request = Request()
        
        InterstitialAd.load(with: AdUnitIDs.interstitial, request: request) { [weak self] ad, error in
            self?.isLoadingInterstitial = false
            if let error = error {
                print("Failed to load interstitial ad: \(error.localizedDescription)")
                return
            }
            self?.interstitialAd = ad
            self?.interstitialAd?.fullScreenContentDelegate = self
        }
    }
    
    /// Shows interstitial ad
    /// - Parameter viewController: Presenting view controller
    func showInterstitialAd(from viewController: UIViewController) {
        guard isNetworkAvailable() else {
            delegate?.adDidFailToShow(error: AdError.noNetwork)
            return
        }
        
        if let interstitialAd = interstitialAd {
            delegate?.adDidStartShowing()
            interstitialAd.present(from: viewController)
        } else {
            delegate?.adDidFailToShow(error: AdError.adNotReady)
            loadInterstitialAd() // Reload for next time
        }
    }
    
    // MARK: - Rewarded Ad Methods
    
    private func loadRewardedAd() {
        guard !isLoadingRewarded && isNetworkAvailable() else { return }
        
        isLoadingRewarded = true
        let request = Request()
        
        RewardedAd.load(with: AdUnitIDs.rewarded, request: request) { [weak self] ad, error in
            self?.isLoadingRewarded = false
            if let error = error {
                print("Failed to load rewarded ad: \(error.localizedDescription)")
                return
            }
            self?.rewardedAd = ad
            self?.rewardedAd?.fullScreenContentDelegate = self
        }
    }
    
    /// Shows rewarded ad
    /// - Parameter viewController: Presenting view controller
    func showRewardedAd(from viewController: UIViewController) {
        guard isNetworkAvailable() else {
            delegate?.adDidFailToShow(error: AdError.noNetwork)
            return
        }
        
        if let rewardedAd = rewardedAd {
            delegate?.adDidStartShowing()
            rewardedAd.present(from: viewController) { [weak self] in
                // User earned reward
                self?.delegate?.adDidEarnReward()
            }
        } else {
            delegate?.adDidFailToShow(error: AdError.adNotReady)
            loadRewardedAd() // Reload for next time
        }
    }
    
    // MARK: - Utility Methods
    
    /// Checks if interstitial ad is ready to show
    var isInterstitialReady: Bool {
        return interstitialAd != nil
    }
    
    /// Checks if rewarded ad is ready to show
    var isRewardedAdReady: Bool {
        return rewardedAd != nil
    }
    
    /// Manually reload ads (useful after network connectivity is restored)
    func reloadAds() {
        guard isNetworkAvailable() else { return }
        preloadAds()
    }
    
    /// Clean up resources
    func cleanup() {
        bannerView?.removeFromSuperview()
        bannerView = nil
        interstitialAd = nil
        rewardedAd = nil
        delegate = nil
    }
}

// MARK: - GADBannerViewDelegate
extension AdMobManager: BannerViewDelegate {
    func bannerViewDidReceiveAd(_ bannerView: BannerView) {
        print("Banner ad loaded successfully")
        delegate?.adDidStartShowing()
    }
    
    func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
        print("Banner ad failed to load: \(error.localizedDescription)")
        delegate?.adDidFailToShow(error: error)
    }
    
    func bannerViewDidRecordImpression(_ bannerView: BannerView) {
        print("Banner ad recorded impression")
    }
    
    func bannerViewWillPresentScreen(_ bannerView: BannerView) {
        delegate?.adWillPresentFullScreenContent()
    }
    
    func bannerViewDidDismissScreen(_ bannerView: BannerView) {
        delegate?.adDidDismissFullScreenContent()
    }
}

// MARK: - GADFullScreenContentDelegate
extension AdMobManager: FullScreenContentDelegate {
    func adWillPresentFullScreenContent(_ ad: FullScreenPresentingAd) {
        print("Ad will present full screen content")
        delegate?.adWillPresentFullScreenContent()
    }
    
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        print("Ad did dismiss full screen content")
        delegate?.adDidDismissFullScreenContent()
        delegate?.adDidFinishShowing()
        
        // Reload the dismissed ad
        if ad is InterstitialAd {
            loadInterstitialAd()
        } else if ad is RewardedAd {
            loadRewardedAd()
        }
    }
    
    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        print("Ad failed to present: \(error.localizedDescription)")
        delegate?.adDidFailToShow(error: error)
        
        // Reload the failed ad
        if ad is InterstitialAd {
            loadInterstitialAd()
        } else if ad is RewardedAd {
            loadRewardedAd()
        }
    }
}


/*
 class AdMobManager: NSObject {
     
     public static var shared: AdMobManager =  AdMobManager()

     private var testDevices: [String] = []
     private var lastTime: TimeInterval = 0
     
     var delegate: AdMobManagerDelegate?
     
     var interstitialAdGoogle: InterstitialAd?
     
     override init() {
         testDevices = [
             "GADSimulatorID",
             "eca0bc9b00b7e78b4d53883fd1004424",
             // Add other test device IDs here...
         ]
         super.init()
         
         initAd()
     }
     
     func initAd() {
         startGADMobileAds()
         setLastTimeValue(Date().timeIntervalSince1970)
     }
     
     private func startGADMobileAds() {
         MobileAds.shared.start { _ in
             self.createAndLoadInterstitial()
         }
         MobileAds.shared.requestConfiguration.testDeviceIdentifiers = testDevices
     }
     
     private func setLastTimeValue(_ time: TimeInterval) {
         lastTime = time
     }
     
     private func createAndLoadInterstitial() {
         let request = Request()
         InterstitialAd.load(with: AdUnitIDs.interstitial, request: request) { [weak self] interstitialAd, error in
             guard let weakSelf = self else { return }
             if let error = error {
                 print("Failed to load interstitial ad with error: \(error.localizedDescription)")
                 return
             }
             weakSelf.interstitialAdGoogle = interstitialAd
             weakSelf.interstitialAdGoogle?.fullScreenContentDelegate = self
         }
     }
     
     func showFullScreenAdNow(with vc: UIViewController) -> Bool {
         
         var showed = false
         
         guard let interstitial = interstitialAdGoogle else {
             showed = false
             print("Ad wasn't ready.")
             return showed
         }
         print("Showing ad.....")
         interstitial.present(from: vc)
         showed = true
         return showed
     }

     func showFullScreenAd(for vc: UIViewController) -> Bool {
         let currentTime = Date().timeIntervalSince1970
         let time = currentTime - lastTime
         var advertisementIntervalAdjusted = 40.0
         
         advertisementIntervalAdjusted = Double(getServerPresetAdvertisementInterval(with: 40.0))
         print("Time adjusted \(advertisementIntervalAdjusted)")
         
         var showed = false
         
         if time > advertisementIntervalAdjusted {
             showed = showFullScreenAdNow(with: vc)
         }
         return showed
     }
     

     func getServerPresetAdvertisementInterval(with advertTime: Float) -> Float {
         var interval = advertTime
         
         if let adTime = UserDefaults.standard.value(forKey: "AD_TIME") as? Float {
             interval = adTime < 1 ? advertTime : adTime
         }
         
         return interval
     }

 }


 // MARK: - GADBannerViewDelegate
 extension AdMobManager: BannerViewDelegate {
     func bannerViewDidReceiveAd(_ bannerView: BannerView) {
         print("Banner ad loaded successfully")
         delegate?.adDidStartShowing()
     }
     
     func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
         print("Banner ad failed to load: \(error.localizedDescription)")
         delegate?.adDidFailToShow(error: error)
     }
     
     func bannerViewDidRecordImpression(_ bannerView: BannerView) {
         print("Banner ad recorded impression")
     }
     
     func bannerViewWillPresentScreen(_ bannerView: BannerView) {
         delegate?.adWillPresentFullScreenContent()
     }
     
     func bannerViewDidDismissScreen(_ bannerView: BannerView) {
         delegate?.adDidDismissFullScreenContent()
     }
 }

 // MARK: - GADFullScreenContentDelegate
 extension AdMobManager: FullScreenContentDelegate {
     func adWillPresentFullScreenContent(_ ad: FullScreenPresentingAd) {
         print("Ad will present full screen content")
         delegate?.adWillPresentFullScreenContent()
     }
     
     func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
         print("Ad did dismiss full screen content")
         delegate?.adDidDismissFullScreenContent()
         delegate?.adDidFinishShowing()
         
         // Reload the dismissed ad
         if ad is InterstitialAd {
             //loadInterstitialAd()
         } else if ad is RewardedAd {
             //loadRewardedAd()
         }
     }
     
     func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
         print("Ad failed to present: \(error.localizedDescription)")
         delegate?.adDidFailToShow(error: error)
         
         // Reload the failed ad
         if ad is InterstitialAd {
             //loadInterstitialAd()
         } else if ad is RewardedAd {
             //loadRewardedAd()
         }
     }
 }

 */
