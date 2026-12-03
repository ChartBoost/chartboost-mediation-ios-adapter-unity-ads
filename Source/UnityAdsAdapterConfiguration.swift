// Copyright 2022-2026 Chartboost, Inc.
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file.

import ChartboostMediationSDK
import Foundation
import UnityAds

@objc public class UnityAdsAdapterConfiguration: NSObject, PartnerAdapterConfiguration {
    /// The version of the partner SDK.
    @objc public static var partnerSDKVersion: String {
        UnityAds.getVersion()
    }

    /// The version of the adapter.
    /// It should have either 5 or 6 digits separated by periods, where the first digit is Chartboost Mediation SDK's major version, the 
    /// last digit is the adapter's build version, and intermediate digits are the partner SDK's version.
    /// Format: `<Chartboost Mediation major version>.<Partner major version>.<Partner minor version>.<Partner patch version>.
    /// <Partner build version>.<Adapter build version>` where `.<Partner build version>` is optional.
    @objc public static let adapterVersion = "5.4.22.0.1"

    /// The partner's unique identifier.
    @objc public static let partnerID = "unity"

    /// The human-friendly partner name.
    @objc public static let partnerDisplayName = "Unity Ads"

    /// Flag that can optionally be set to enable the partner's debug mode.
    /// Disabled by default. Unity Ads applies it as the log level when it initializes, so it only takes effect if it is set before
    /// the adapter sets Unity Ads up.
    @objc public static var debugMode: Bool = false {
        didSet {
            log("Debug mode set to \(debugMode)")
        }
    }

    /// Use to manually set the consent status on the Unity Ads SDK.
    /// This is generally unnecessary as the Mediation SDK will set the consent status automatically based on the latest consent info.
    @objc public static func setGDPRConsentOverride(_ consent: Bool) {
        isGDPRConsentOverridden = true
        // See https://docs.unity.com/ads/en/manual/GDPRCompliance
        UnityAds.setUserConsent(consent)
        log("GDPR consent override set to \(consent)")
    }

    /// Use to manually set the consent status on the Unity Ads SDK.
    /// This is generally unnecessary as the Mediation SDK will set the consent status automatically based on the latest consent info.
    @objc public static func setPrivacyConsentOverride(_ consent: Bool) {
        isPrivacyConsentOverridden = true
        // See https://docs.unity.com/ads/en/manual/CCPACompliance
        // The override keeps the legacy meaning of `privacy.consent`: true means the user opted in, so Unity Ads gets the opposite.
        UnityAds.setUserOptOut(!consent)
        log("Privacy consent override set to \(consent)")
    }

    /// Internal flag that indicates if the GDPR consent has been overridden by the publisher.
    private(set) static var isGDPRConsentOverridden = false

    /// Internal flag that indicates if the Privacy consent has been overridden by the publisher.
    private(set) static var isPrivacyConsentOverridden = false
}
