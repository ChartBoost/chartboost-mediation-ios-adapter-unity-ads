// Copyright 2022-2026 Chartboost, Inc.
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file.

import ChartboostMediationSDK
import UIKit
import UnityAds

/// The Chartboost Mediation Unity Ads adapter fullscreen ad.
final class UnityAdsAdapterFullscreenAd: UnityAdsAdapterAd, PartnerFullscreenAd {
    /// The loaded Unity Ads interstitial ad, if this ad is an interstitial.
    private var interstitialAd: UADSInterstitialAd?

    /// The loaded Unity Ads rewarded ad, if this ad is a rewarded ad.
    private var rewardedAd: UADSRewardedAd?

    /// The delegates receiving Unity Ads show callbacks. Created on show and kept for the lifetime of the ad.
    private var interstitialShowDelegate: InterstitialShowForwarder?
    private var rewardedShowDelegate: RewardedShowForwarder?

    /// Loads an ad.
    /// - parameter viewController: The view controller on which the ad will be presented on. Needed on load for some banners.
    /// - parameter completion: Closure to be performed once the ad has been loaded.
    func load(with viewController: UIViewController?, completion: @escaping (Error?) -> Void) {
        log(.loadStarted)

        // Generate the Unity Ads load configuration with the adm
        var builder = UADSLoadConfigurationBuilder(placementId: request.partnerPlacement)
            .with(mediationInfo: UnityAdsAdapter.mediationInfo)
        if let adm = request.adm {
            builder = builder.with(adMarkup: adm)
        }
        let configuration = builder.build()

        // Load
        loadCompletion = completion
        switch request.format {
        case PartnerAdFormats.rewarded:
            UADSRewardedAd.load(configuration) { [weak self] ad, unityError in
                self?.rewardedAd = ad
                self?.handleLoadResult(unityError)
            }
        default:
            UADSInterstitialAd.load(configuration) { [weak self] ad, unityError in
                self?.interstitialAd = ad
                self?.handleLoadResult(unityError)
            }
        }
    }

    /// Shows a loaded ad.
    /// Chartboost Mediation SDK will always call this method from the main thread.
    /// - parameter viewController: The view controller on which the ad will be presented on.
    /// - parameter completion: Closure to be performed once the ad has been shown.
    func show(with viewController: UIViewController, completion: @escaping (Error?) -> Void) {
        log(.showStarted)

        let configuration = UADSShowConfigurationBuilder()
            .with(viewController: viewController)
            .build()

        // Show
        showCompletion = completion
        if request.format == PartnerAdFormats.rewarded, let rewardedAd {
            let delegate = RewardedShowForwarder(ad: self)
            rewardedShowDelegate = delegate
            rewardedAd.show(configuration, delegate: delegate)
        } else if let interstitialAd {
            let delegate = InterstitialShowForwarder(ad: self)
            interstitialShowDelegate = delegate
            interstitialAd.show(configuration, delegate: delegate)
        } else {
            let error = error(.showFailureAdNotReady)
            log(.showFailed(error))
            showCompletion = nil
            completion(error)
        }
    }

    private func handleLoadResult(_ unityError: UnityAdsError?) {
        if let unityError {
            // Report load failure
            let error = partnerError(unityError.code, description: unityError.message)
            log(.loadFailed(error))
            loadCompletion?(error) ?? log(.loadResultIgnored)
        } else {
            // Report load success
            log(.loadSucceeded)
            loadCompletion?(nil) ?? log(.loadResultIgnored)
        }
        loadCompletion = nil
    }

    fileprivate func handleShowStart() {
        // Report show success
        log(.showSucceeded)
        showCompletion?(nil) ?? log(.showResultIgnored)
        showCompletion = nil
    }

    fileprivate func handleShowFailure(_ unityError: UnityAdsError) {
        // Report show failure
        let error = partnerError(unityError.code, description: unityError.message)
        log(.showFailed(error))
        showCompletion?(error) ?? log(.showResultIgnored)
        showCompletion = nil
    }

    fileprivate func handleShowClick() {
        // Report click
        log(.didClick(error: nil))
        delegate?.didClick(self) ?? log(.delegateUnavailable)
    }

    fileprivate func handleReward() {
        // Report reward
        log(.didReward)
        delegate?.didReward(self) ?? log(.delegateUnavailable)
    }

    fileprivate func handleShowComplete() {
        // Report dismiss
        log(.didDismiss(error: nil))
        delegate?.didDismiss(self, error: nil) ?? log(.delegateUnavailable)
    }
}

/// Forwards Unity Ads interstitial show callbacks to the adapter ad.
/// Interstitial and rewarded delegates need separate objects because their Objective-C selectors are identical.
private final class InterstitialShowForwarder: NSObject, UADSInterstitialShowDelegate {
    private weak var ad: UnityAdsAdapterFullscreenAd?

    init(ad: UnityAdsAdapterFullscreenAd) {
        self.ad = ad
    }

    func showDidStart(_ unityAd: UADSInterstitialAd) {
        ad?.handleShowStart()
    }

    func showDidClick(_ unityAd: UADSInterstitialAd) {
        ad?.handleShowClick()
    }

    func showDidComplete(_ unityAd: UADSInterstitialAd, with finishState: UADSShowFinishState) {
        ad?.handleShowComplete()
    }

    func showDidFail(_ unityAd: UADSInterstitialAd, error: UnityAdsError) {
        ad?.handleShowFailure(error)
    }
}

/// Forwards Unity Ads rewarded show callbacks to the adapter ad.
private final class RewardedShowForwarder: NSObject, UADSRewardedShowDelegate {
    private weak var ad: UnityAdsAdapterFullscreenAd?

    init(ad: UnityAdsAdapterFullscreenAd) {
        self.ad = ad
    }

    func showDidStart(_ unityAd: UADSRewardedAd) {
        ad?.handleShowStart()
    }

    func showDidClick(_ unityAd: UADSRewardedAd) {
        ad?.handleShowClick()
    }

    func showDidReceiveReward(_ unityAd: UADSRewardedAd) {
        ad?.handleReward()
    }

    func showDidComplete(_ unityAd: UADSRewardedAd, with finishState: UADSShowFinishState) {
        ad?.handleShowComplete()
    }

    func showDidFail(_ unityAd: UADSRewardedAd, error: UnityAdsError) {
        ad?.handleShowFailure(error)
    }
}
