// Copyright 2022-2026 Chartboost, Inc.
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file.

import ChartboostMediationSDK
import Foundation
import UnityAds

/// The Chartboost Mediation Unity Ads adapter.
final class UnityAdsAdapter: NSObject, PartnerAdapter {
    /// The adapter configuration type that contains adapter and partner info.
    /// It may also be used to expose custom partner SDK options to the publisher.
    var configuration: PartnerAdapterConfiguration.Type { UnityAdsAdapterConfiguration.self }

    /// Ad storage managed by Chartboost Mediation SDK.
    let storage: PartnerAdapterStorage

    /// The setUp completion received on setUp(), to be executed when Unity Ads reports back its initialization status.
    private var setUpCompletion: ((Result<PartnerDetails, Error>) -> Void)?

    /// The designated initializer for the adapter.
    /// Chartboost Mediation SDK will use this constructor to create instances of conforming types.
    /// - parameter storage: An object that exposes storage managed by the Chartboost Mediation SDK to the adapter.
    /// It includes a list of created `PartnerAd` instances. You may ignore this parameter if you don't need it.
    init(storage: PartnerAdapterStorage) {
        self.storage = storage
    }

    /// Does any setup needed before beginning to load ads.
    /// - parameter configuration: Configuration data for the adapter to set up.
    /// - parameter completion: Closure to be performed by the adapter when it's done setting up. It should include an error indicating
    /// the cause for failure or `nil` if the operation finished successfully.
    func setUp(with configuration: PartnerConfiguration, completion: @escaping (Result<PartnerDetails, Error>) -> Void) {
        log(.setUpStarted)

        // Get credentials, fail early if they are unavailable
        guard let gameID = configuration.gameID else {
            let error = error(.initializationFailureInvalidCredentials, description: "Missing \(String.gameIDKey)")
            log(.setUpFailed(error))
            completion(.failure(error))
            return
        }

        // Apply initial consents
        setConsents(configuration.consents, modifiedKeys: Set(configuration.consents.keys))
        setIsUserUnderage(configuration.isUserUnderage)

        // Initialize Unity Ads
        setUpCompletion = completion
        var builder = UADSInitializationConfigurationBuilder(gameId: gameID)
            .with(testMode: false)
            .with(mediationInfo: Self.mediationInfo)
        if UnityAdsAdapterConfiguration.debugMode {
            builder = builder.with(logLevel: .debug)
        }
        UnityAds.initialize(builder.build()) { [weak self] error in
            self?.handleInitializationResult(error)
        }
    }

    /// Fetches bidding tokens needed for the partner to participate in an auction.
    /// - parameter request: Information about the ad load request.
    /// - parameter completion: Closure to be performed with the fetched info.
    func fetchBidderInformation(request: PartnerAdPreBidRequest, completion: @escaping (Result<[String: String], Error>) -> Void) {
        // Unity Ads does not currently provide any bidding token
        log(.fetchBidderInfoNotSupported)
        completion(.success([:]))
    }

    /// Indicates that the user consent has changed.
    /// - parameter consents: The new consents value, including both modified and unmodified consents.
    /// - parameter modifiedKeys: A set containing all the keys that changed.
    func setConsents(_ consents: [ConsentKey: ConsentValue], modifiedKeys: Set<ConsentKey>) {
        guard modifiedKeys.contains(configuration.partnerID)
            || modifiedKeys.contains(ConsentKeys.gdprConsentGiven)
            || modifiedKeys.contains(ConsentKeys.ccpaOptIn)
        else {
            return
        }
        // See https://docs.unity.com/ads/en/manual/GDPRCompliance
        // Ignore if the consent status has been directly set by publisher via the configuration class.
        var updates: [String: Bool] = [:]
        if !UnityAdsAdapterConfiguration.isGDPRConsentOverridden {
            switch consents[configuration.partnerID] ?? consents[ConsentKeys.gdprConsentGiven] {
            case ConsentValues.granted:
                UnityAds.setUserConsent(true)
                updates["userConsent"] = true
            case ConsentValues.denied:
                UnityAds.setUserConsent(false)
                updates["userConsent"] = false
            default:
                break   // do nothing
            }
        }

        // See https://docs.unity.com/ads/en/manual/CCPACompliance
        // Ignore if the consent status has been directly set by publisher via the configuration class.
        if !UnityAdsAdapterConfiguration.isPrivacyConsentOverridden {
            switch consents[ConsentKeys.ccpaOptIn] {
            case ConsentValues.granted:
                UnityAds.setUserOptOut(false)
                updates["userOptOut"] = false
            case ConsentValues.denied:
                UnityAds.setUserOptOut(true)
                updates["userOptOut"] = true
            default:
                break   // do nothing
            }
        }

        log(.privacyUpdated(setting: "UnityAds", value: updates))
    }

    /// Indicates that the user is underage signal has changed.
    /// - parameter isUserUnderage: `true` if the user is underage as determined by the publisher, `false` otherwise.
    func setIsUserUnderage(_ isUserUnderage: Bool) {
        // See https://docs.unity.com/ads/en/manual/COPPACompliance
        UnityAds.setNonBehavioral(isUserUnderage)
        log(.privacyUpdated(setting: "UnityAds", value: ["nonBehavioral": isUserUnderage]))
    }

    /// Creates a new banner ad object in charge of communicating with a single partner SDK ad instance.
    /// Chartboost Mediation SDK calls this method to create a new ad for each new load request. Ad instances are never reused.
    /// Chartboost Mediation SDK takes care of storing and disposing of ad instances so you don't need to.
    /// ``PartnerAd/invalidate()`` is called on ads before disposing of them in case partners need to perform any custom logic before the
    /// object gets destroyed.
    /// If, for some reason, a new ad cannot be provided, an error should be thrown.
    /// Chartboost Mediation SDK will always call this method from the main thread.
    /// - parameter request: Information about the ad load request.
    /// - parameter delegate: The delegate that will receive ad life-cycle notifications.
    func makeBannerAd(request: PartnerAdLoadRequest, delegate: PartnerAdDelegate) throws -> PartnerBannerAd {
        // Multiple banner loads are allowed so a banner prefetch can happen during auto-refresh.
        // ChartboostMediationSDK 5.x does not support loading more than 2 banners with the same placement, and the partner may or may not 
        // support it.
        try UnityAdsAdapterBannerAd(adapter: self, request: request, delegate: delegate)
    }

    /// Creates a new ad object in charge of communicating with a single partner SDK ad instance.
    /// Chartboost Mediation SDK calls this method to create a new ad for each new load request. Ad instances are never reused.
    /// Chartboost Mediation SDK takes care of storing and disposing of ad instances so you don't need to.
    /// ``PartnerAd/invalidate()`` is called on ads before disposing of them in case partners need to perform any custom logic before the
    /// object gets destroyed.
    /// If, for some reason, a new ad cannot be provided, an error should be thrown.
    /// - parameter request: Information about the ad load request.
    /// - parameter delegate: The delegate that will receive ad life-cycle notifications.
    func makeFullscreenAd(request: PartnerAdLoadRequest, delegate: PartnerAdDelegate) throws -> PartnerFullscreenAd {
        guard !request.partnerPlacement.isEmpty else {
            throw error(.loadFailureInvalidPartnerPlacement)
        }

        // Prevent multiple loads for the same partner placement, since the partner SDK cannot handle them.
        guard !storage.ads.contains(where: { $0.request.partnerPlacement == request.partnerPlacement }) else {
            log(.skippedLoadForAlreadyLoadingPlacement(request))
            throw error(.loadFailureLoadInProgress)
        }

        switch request.format {
        case PartnerAdFormats.interstitial, PartnerAdFormats.rewarded:
            return try UnityAdsAdapterFullscreenAd(adapter: self, request: request, delegate: delegate)
        default:
            throw error(.loadFailureUnsupportedAdFormat)
        }
    }

    /// Maps a partner setup error to a Chartboost Mediation error code.
    /// Chartboost Mediation SDK calls this method when a setup completion is called with a partner error.
    ///
    /// A default implementation is provided that returns `nil`.
    /// Only implement if the partner SDK provides its own list of error codes that can be mapped to Chartboost Mediation's.
    /// If some case cannot be mapped return `nil` to let Chartboost Mediation choose a default error code.
    func mapSetUpError(_ error: Error) -> ChartboostMediationError.Code? {
        switch (error as NSError).code {
        case UnityAdsErrorCode.initUnknown, UnityAdsErrorCode.initProto, UnityAdsErrorCode.initInternalSystem:
            return .initializationFailureUnknown
        case UnityAdsErrorCode.initNotFound, UnityAdsErrorCode.initMismatchedPlatform:
            return .initializationFailureInvalidCredentials
        default:
            return nil
        }
    }

    /// Maps a partner load error to a Chartboost Mediation error code.
    /// Chartboost Mediation SDK calls this method when a load completion is called with a partner error.
    ///
    /// A default implementation is provided that returns `nil`.
    /// Only implement if the partner SDK provides its own list of error codes that can be mapped to Chartboost Mediation's.
    /// If some case cannot be mapped return `nil` to let Chartboost Mediation choose a default error code.
    func mapLoadError(_ error: Error) -> ChartboostMediationError.Code? {
        switch (error as NSError).code {
        case UnityAdsErrorCode.loadNotInitialized:
            return .loadFailurePartnerNotInitialized
        case UnityAdsErrorCode.loadProto, UnityAdsErrorCode.loadAdviewer:
            return .loadFailureUnknown
        case UnityAdsErrorCode.loadPlacementNotFound, UnityAdsErrorCode.loadUnsupportedPlacement:
            return .loadFailureInvalidPartnerPlacement
        case UnityAdsErrorCode.loadNoFill:
            return .loadFailureNoFill
        case UnityAdsErrorCode.timeout:
            return .loadFailureTimeout
        default:
            return nil
        }
    }

    /// Maps a partner show error to a Chartboost Mediation error code.
    /// Chartboost Mediation SDK calls this method when a show completion is called with a partner error.
    ///
    /// A default implementation is provided that returns `nil`.
    /// Only implement if the partner SDK provides its own list of error codes that can be mapped to Chartboost Mediation's.
    /// If some case cannot be mapped return `nil` to let Chartboost Mediation choose a default error code.
    func mapShowError(_ error: Error) -> ChartboostMediationError.Code? {
        switch (error as NSError).code {
        case UnityAdsErrorCode.showExpired:
            return .showFailureAdNotReady
        case UnityAdsErrorCode.showAlreadyShowing:
            return .showFailureShowInProgress
        case UnityAdsErrorCode.showInternal:
            return .showFailureUnknown
        case UnityAdsErrorCode.timeout:
            return .showFailureTimeout
        default:
            return nil
        }
    }

    /// Handles the Unity Ads initialization result and reports it to the setUp completion.
    private func handleInitializationResult(_ unityError: UnityAdsError?) {
        if let unityError {
            let error = partnerError(unityError.code, description: unityError.message)
            log(.setUpFailed(error))
            setUpCompletion?(.failure(error)) ?? log(.delegateCallIgnored)
        } else {
            log(.setUpSucceded)
            setUpCompletion?(.success([:])) ?? log(.delegateCallIgnored)
        }
        setUpCompletion = nil
    }
}

extension UnityAdsAdapter {
    /// The mediation info reported to Unity Ads on initialization, bidding and ad loads.
    static var mediationInfo: UADSMediationInfo {
        UADSMediationInfo(
            name: "Chartboost",
            version: ChartboostMediation.sdkVersion,
            adapterVersion: UnityAdsAdapterConfiguration.adapterVersion
        )
    }
}

/// Unity Ads public error codes. They are plain integers on the Unity Ads public API.
enum UnityAdsErrorCode {
    static let timeout = 2
    static let initUnknown = 52_000
    static let initNotFound = 52_001
    static let initMismatchedPlatform = 52_002
    static let initProto = 52_003
    static let initInternalSystem = 52_004
    static let loadNoFill = 52_100
    static let loadNotInitialized = 52_101
    static let loadPlacementNotFound = 52_102
    static let loadProto = 52_103
    static let loadUnsupportedPlacement = 52_104
    static let loadAdviewer = 52_107
    static let showExpired = 52_200
    static let showAlreadyShowing = 52_201
    static let showInternal = 52_202
}

/// Convenience extension to access Unity Ads credentials from the configuration.
extension PartnerConfiguration {
     fileprivate var gameID: String? { credentials[.gameIDKey] as? String }
}

extension String {
    /// Unity Ads game ID credentials key.
    fileprivate static let gameIDKey = "game_id"
}
