//
//  BannerAdView.swift
//  Digital dice
//
//  Created by Asif Newaz on 26.04.26.
//
// Implementation 1: https://github.com/googleads/googleads-mobile-ios-examples/issues/306
// Implementation 2: https://medium.com/@jakir/admob-banner-ad-in-swiftui-application-4c66654dcb86
// Implementation 3: https://www.youtube.com/@NoahDoesCoding97

    

import SwiftUI
import GoogleMobileAds


struct BannerAdView: UIViewControllerRepresentable {
    @State private var viewWidth: CGFloat = .zero
    private let bannerView = BannerView()
    private let adUnitID = AdUnitIDs.banner
    
    func makeUIViewController(context: Context) -> some UIViewController {
        let bannerViewController = BannerViewController()
        bannerView.adUnitID = adUnitID
        bannerView.rootViewController = bannerViewController
        bannerView.delegate = context.coordinator
        bannerViewController.view.addSubview(bannerView)
        bannerViewController.delegate = context.coordinator
        
        return bannerViewController
    }
    
    func updateUIViewController(_ uiViewController: UIViewControllerType, context: Context) {
        guard viewWidth != .zero else { return }
        
        bannerView.adSize = currentOrientationAnchoredAdaptiveBanner(width: viewWidth)
        bannerView.load(Request())
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, BannerViewControllerWidthDelegate, BannerViewDelegate {
        let parent: BannerAdView
        
        init(_ parent: BannerAdView) {
            self.parent = parent
        }
        
        // MARK: - BannerViewControllerWidthDelegate methods
        
        func bannerViewController(
            _ bannerViewController: BannerViewController, didUpdate width: CGFloat
        ) {
            parent.viewWidth = width
        }
        
        // MARK: - GADBannerViewDelegate methods
        
        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            print("DID RECEIVE AD")
            
            NotificationCenter.default.post(name: NSNotification.Name(rawValue: "BannerHeight"), object: nil, userInfo: ["BannerHeight" : bannerView.adSize.size.height])
        }
        
        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            print("DID NOT RECEIVE AD: \(error.localizedDescription)")
        }
    }
}

protocol BannerViewControllerWidthDelegate: AnyObject {
    func bannerViewController(_ bannerViewController: BannerViewController, didUpdate width: CGFloat)
}

class BannerViewController: UIViewController {
    
    weak var delegate: BannerViewControllerWidthDelegate?
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        delegate?.bannerViewController(
            self, didUpdate: view.frame.inset(by: view.safeAreaInsets).size.width)
    }
    
    override func viewWillTransition(
        to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator
    ) {
        coordinator.animate { _ in
            // do nothing
        } completion: { _ in
            self.delegate?.bannerViewController(
                self, didUpdate: self.view.frame.inset(by: self.view.safeAreaInsets).size.width)
        }
    }
}

//Implementation 2
//struct BannerAdView: UIViewControllerRepresentable {
//    let width: CGFloat
//    let bannerView = BannerView(adSize: AdSizeBanner)
//    
//    func makeUIViewController(context: Context) -> UIViewController {
//        
//        let viewController = UIViewController()
//        bannerView.adUnitID = AdUnitIDs.banner
//        bannerView.rootViewController = viewController
//        viewController.view.addSubview(bannerView)
//        
//        return viewController
//    }
//    
//    func updateUIViewController(_ uiViewController: UIViewControllerType, context: Context) {
//        
//        bannerView.load(Request())
//    }
//}


//Implementation 3
//struct BannerAdView: UIViewRepresentable {
//    // Google provides official test ad unit IDs. Use these in development to avoid policy violations
//    // and to ensure predictable behavior. Replace with your real unit ID only for production builds.
//    let adUnitID: String = AdUnitIDs.banner
//    
//    // The available width drives the adaptive banner size. Adaptive banners choose a height automatically
//    // that fits the current device and orientation for the given width, maximizing performance and fill.
//    let width: CGFloat
//
//    func makeUIView(context: Context) -> BannerView {
//        // Create an anchored adaptive banner size that matches the current width. This tells the SDK to pick
//        // an optimal height for this width and orientation.
//        let adSize = currentOrientationAnchoredAdaptiveBanner(width: width)
//        let banner = BannerView(adSize: adSize) // Instantiate the GMA banner with the computed adaptive size
//        banner.adUnitID = adUnitID // Assign your banner ad unit ID (test during development)
//        banner.delegate = context.coordinator // Receive load success/failure callbacks via Coordinator
//        banner.rootViewController = UIApplication.shared.firstKeyWindowRootViewController() // Required by the SDK to present in-app content (e.g., clickthroughs) from a view controller
//        banner.load(Request()) // Start loading the banner with default request parameters
//        return banner
//    }
//
//    func updateUIView(_ uiView: BannerView, context: Context) {
//        // If the container width changes (rotation, split view, etc.), recompute the adaptive size
//        // so the banner height and layout remain valid.
//        let newSize = currentOrientationAnchoredAdaptiveBanner(width: width)
//        if !CGSizeEqualToSize(newSize.size, uiView.adSize.size) { // Only update and reload if the size actually changed to avoid redundant requests
//            uiView.adSize = newSize // Apply the new adaptive size
//            uiView.load(Request()) // Reload the banner for the new size
//        }
//    }
//
//    // SwiftUI bridge: Coordinator lets UIKit delegates communicate back to SwiftUI
//    func makeCoordinator() -> Coordinator { Coordinator() }
//
//    // Implement the banner delegate to observe ad load results. Useful for logging, analytics,
//    // or triggering UI changes when an ad loads or fails.
//    final class Coordinator: NSObject, BannerViewDelegate {
//        func bannerViewDidReceiveAd(_ bannerView: BannerView) { print("Banner loaded") } // Called when an ad successfully loads
//        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
//            print("Banner failed: \(error.localizedDescription)")
//        } // Called when an ad fails to load (inspect error for details)
//    }
//}
//
//// Helper to find a root view controller for presenting from UIKit APIs. Google Mobile Ads requires
//// a valid UIViewController to present clickthroughs and other full-screen content.
//private extension UIApplication {
//    func firstKeyWindowRootViewController() -> UIViewController? {
//        connectedScenes // Support multi-scene apps (iPadOS/macOS Catalyst); find the active key window
//            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
//            .first?
//            .rootViewController
//    }
//}
//
//// Convenience to get the current key window from a scene
//private extension UIWindowScene {
//    var keyWindow: UIWindow? { windows.first(where: { $0.isKeyWindow }) }
//}
