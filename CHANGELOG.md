# Changelog

Note the first digit of every adapter version corresponds to the major version of the Chartboost Mediation SDK compatible with that adapter. 
Adapters are compatible with any Chartboost Mediation SDK version within that major version.

All official releases can be found on this repository's [releases page](https://github.com/ChartBoost/chartboost-mediation-ios-adapter-unity-ads/releases).

## Table of Contents
- [Mediation 5](#mediation-5)
- [Mediation 4](#mediation-4)

## Mediation 5

### 5.4.22.0.1
- Migrated to the current Unity Ads public APIs (`UnityAds.initialize` with a configuration, `UADSInterstitialAd`, `UADSRewardedAd`, `UADSBannerAd`). The adapter no longer uses any API that Unity Ads 5.0 removes, and still depends on UnityAds 4.22.0.
- Privacy now uses `UnityAds.setUserConsent`, `setUserOptOut` and `setNonBehavioral` instead of `UADSMetaData`. The under-age signal maps to `setNonBehavioral`; `privacy.useroveragelimit` has no equivalent in the new API.
- `UnityAdsAdapterConfiguration.debugMode` now sets the Unity Ads log level at initialization, so it only takes effect if set before Unity Ads initializes.

### 5.4.22.0.0
- This version of the adapter has been certified with UnityAds 4.22.0.

### 5.4.21.0.0
- This version of the adapter has been certified with UnityAds 4.21.0.

### 5.4.20.0.0
- This version of the adapter has been certified with UnityAds 4.20.0.

### 5.4.19.0.0
- This version of the adapter has been certified with UnityAds 4.19.0.

### 5.4.18.0.0
- This version of the adapter has been certified with UnityAds 4.18.0.

### 5.4.17.0.0
- This version of the adapter has been certified with UnityAds 4.17.0.

### 5.4.16.0.0
- This version of the adapter has been certified with UnityAds 4.16.0.

### 5.4.15.0.0
- This version of the adapter has been certified with UnityAds 4.15.0.

### 5.4.14.0.0
- This version of the adapter has been certified with UnityAds 4.14.0.

### 5.4.12.0.0
- The minimum deployment target compatible with this adapter is now iOS 13.
- This version of the adapter has been certified with ChartboostMediationSDK 5.0.0.
- This version of the adapter has been certified with UnityAds 4.12.0.

## Mediation 4

### 4.4.12.0.0
- This version of the adapter has been certified with UnityAds 4.12.0.

### 4.4.11.0.0
- The minimum OS version required is now iOS 12.0.
- This version of the adapter has been certified with UnityAds 4.11.0.

### 4.4.10.0.0
- This version of the adapter has been certified with UnityAds 4.10.0. Minimum deployment target is now 11.0.

### 4.4.9.0.0
- This version of the adapter has been certified with UnityAds 4.9.0.

### 4.4.8.0.1
- Add support for Adaptive Banners.
- This version of the adapters has been certified with UnityAds 4.8.0.

### 4.4.8.0.0
- An impression is logged when `UADSBannerViewDelegate.bannerViewDidShow` is called.
- This version of the adapters has been certified with UnityAds 4.8.0.

### 4.4.7.0.0
- This version of the adapters has been certified with UnityAds 4.7.0.

### 4.4.6.0.0
- Prevent multiple fullscreen loads for the same placement from happening concurrently.
- This version of the adapters has been certified with UnityAds 4.6.0.

### 4.4.5.0.2
- Prevent multiple fullscreen loads for the same placement from happening concurrently.
- This version of the adapters has been certified with UnityAds 4.5.0.

### 4.4.5.0.1
- Fix showing of non-programmatic ads.
- This version of the adapters has been certified with UnityAds 4.5.0.

### 4.4.5.0.0
- This version of the adapters has been certified with UnityAds 4.5.0.

### 4.4.4.1.1
- Prevent multiple fullscreen loads for the same placement from happening concurrently.
- This version of the adapters has been certified with UnityAds 4.4.1.

### 4.4.4.1.0
- This version of the adapters has been certified with UnityAds 4.4.1.
