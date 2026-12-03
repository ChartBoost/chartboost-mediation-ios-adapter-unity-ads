// Copyright 2022-2026 Chartboost, Inc.
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file.

import ChartboostMediationSDK
import UIKit
import UnityAds

/// The Chartboost Mediation Unity Ads adapter banner ad.
final class UnityAdsAdapterBannerAd: UnityAdsAdapterAd, PartnerBannerAd {
    /// The partner banner ad view to display.
    var view: UIView?

    /// The loaded partner ad banner size.
    var size: PartnerBannerSize?

    /// The loaded Unity Ads banner ad. Kept so that Unity Ads callbacks keep reaching this ad.
    private var bannerAd: UADSBannerAd?

    /// Loads an ad.
    /// - parameter viewController: The view controller on which the ad will be presented on. Needed on load for some banners.
    /// - parameter completion: Closure to be performed once the ad has been loaded.
    func load(with viewController: UIViewController?, completion: @escaping (Error?) -> Void) {
        log(.loadStarted)

        // Fail if we cannot fit a fixed size banner in the requested size.
        guard let requestedSize = request.bannerSize,
              let loadedSize = BannerSize.largestStandardFixedSizeThatFits(in: requestedSize)?.size else {
            let error = error(.loadFailureInvalidBannerSize)
            log(.loadFailed(error))
            completion(error)
            return
        }
        size = PartnerBannerSize(size: loadedSize, type: .fixed)

        // Save completion for later
        loadCompletion = completion

        // Create the banner configuration
        var builder = UADSBannerLoadConfigurationBuilder(
            placementId: request.partnerPlacement,
            bannerSize: loadedSize,
            delegate: self
        )
        .with(mediationInfo: UnityAdsAdapter.mediationInfo)
        if let adm = request.adm {
            builder = builder.with(adMarkup: adm)
        }

        // Load it
        UADSBannerAd.load(builder.build()) { [weak self] banner, unityError in
            guard let self else { return }
            if let banner {
                self.bannerAd = banner
                self.view = banner.view
            }
            if let unityError {
                // Report load failure
                let error = self.partnerError(unityError.code, description: unityError.message)
                self.log(.loadFailed(error))
                self.loadCompletion?(error) ?? self.log(.loadResultIgnored)
            } else {
                // Report load success
                self.log(.loadSucceeded)
                self.loadCompletion?(nil) ?? self.log(.loadResultIgnored)
            }
            self.loadCompletion = nil
        }
    }
}

extension UnityAdsAdapterBannerAd: UADSBannerAdDelegate {
    func bannerImpression(_ banner: UADSBannerAd) {
        // Report show success
        log(.showSucceeded)
        delegate?.didTrackImpression(self) ?? log(.delegateUnavailable)
    }

    func bannerDidClick(_ banner: UADSBannerAd) {
        // Report click
        log(.didClick(error: nil))
        delegate?.didClick(self) ?? log(.delegateUnavailable)
    }

    func bannerDidFailShow(_ banner: UADSBannerAd, error: UnityAdsError) {
        // There is no matching Chartboost Mediation callback for a banner show failure after load.
        log(.showFailed(partnerError(error.code, description: error.message)))
    }
}
