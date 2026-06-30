//
//  AdMobManagerDelegate.swift
//  ReelSaver
//
//  Created by Asif Newaz on 03.07.25.
//
import UIKit

// MARK: - AdMob Manager Delegate Protocol
protocol AdMobManagerDelegate: AnyObject {
    func adDidStartShowing()
    func adDidFinishShowing()
    func adDidFailToShow(error: Error?)
    func adDidEarnReward()
    func adWillPresentFullScreenContent()
    func adDidDismissFullScreenContent()
}
