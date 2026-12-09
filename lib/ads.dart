import 'dart:async';
import 'dart:io';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

// Production rewarded ad unit IDs from AdMob (ca-app-pub-XXXX/YYYY). While one
// is empty that platform shows no ad at all and a recharge is granted at once.
// For launch, set them together with the AdMob app ID in AndroidManifest.xml /
// Info.plist. iOS is set; Android still holds Google's test app ID.
const _productionRewardedAndroid = '';
const _productionRewardedIos = 'ca-app-pub-9017259597860535/6865001563';

// Google's official test rewarded IDs, used by non-release builds once the
// production IDs are set.
const _testRewardedAndroid = 'ca-app-pub-3940256099942544/5224354917';
const _testRewardedIos = 'ca-app-pub-3940256099942544/1712485313';

/// The rewarded unit for this build, or null while ads are switched off.
String? rewardedAdUnitId({
  required bool release,
  required bool android,
  String? production,
}) {
  production ??= android ? _productionRewardedAndroid : _productionRewardedIos;
  if (production.isEmpty) return null;
  if (release) return production;
  return android ? _testRewardedAndroid : _testRewardedIos;
}

bool get _mobile => Platform.isAndroid || Platform.isIOS;

String? get _unitId => _mobile
    ? rewardedAdUnitId(release: kReleaseMode, android: Platform.isAndroid)
    : null;

/// Whether a recharge shows an ad first.
bool get adsEnabled => _unitId != null;

/// Lets widget tests, which run off-device, show the save limit.
@visibleForTesting
bool? photoLimitOverride;

/// Saves are counted on phones, with or without ads.
bool get photoLimitEnabled => photoLimitOverride ?? _mobile;

enum RewardResult { earned, skipped, unavailable }

bool _askingTracking = false;
AppLifecycleListener? _trackingListener;

/// iOS asks once whether ads may use the advertising identifier. Ads are
/// still shown when the answer is no.
Future<void> _askTrackingPermission() async {
  if (!Platform.isIOS || _askingTracking) return;
  _askingTracking = true;
  try {
    var status = await AppTrackingTransparency.trackingAuthorizationStatus;
    if (status == TrackingStatus.notDetermined) {
      status = await AppTrackingTransparency.requestTrackingAuthorization();
    }
    if (status != TrackingStatus.notDetermined) {
      _trackingListener?.dispose();
      _trackingListener = null;
    }
  } catch (_) {
    // The ad can run without the identifier.
  } finally {
    _askingTracking = false;
  }
}

/// Asks at launch, before anything is sent to the ad network. iOS shows the
/// dialog only while the app is active, and drops the request silently when
/// another system dialog (the camera permission) is up, so it is asked again
/// each time the app becomes active until the user has answered.
void askTrackingPermissionAtLaunch() {
  if (!Platform.isIOS || !adsEnabled) return;
  _trackingListener ??= AppLifecycleListener(onResume: _askTrackingPermission);
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    // The app is not yet active on the very first frame.
    await Future<void>.delayed(const Duration(seconds: 1));
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      await _askTrackingPermission();
    }
  });
}

/// Loads and shows one rewarded ad. Completes once the ad is closed, or with
/// [RewardResult.unavailable] when none could be loaded or shown. While ads
/// are switched off the reward is granted without one.
Future<RewardResult> showRewardedAd() async {
  final unitId = _unitId;
  if (unitId == null) return RewardResult.earned;
  final done = Completer<RewardResult>();
  void finish(RewardResult result) {
    if (!done.isCompleted) done.complete(result);
  }

  // The permission dialog waits for the user, so it is asked before the
  // load timer starts.
  await _askTrackingPermission();
  // Covers loading only; watching the ad has no time limit.
  final loadTimeout = Timer(
    const Duration(seconds: 15),
    () => finish(RewardResult.unavailable),
  );
  try {
    await MobileAds.instance.initialize();
    await RewardedAd.load(
      adUnitId: unitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          loadTimeout.cancel();
          if (done.isCompleted) {
            ad.dispose();
            return;
          }
          var earned = false;
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              finish(earned ? RewardResult.earned : RewardResult.skipped);
            },
            onAdFailedToShowFullScreenContent: (ad, _) {
              ad.dispose();
              finish(RewardResult.unavailable);
            },
          );
          ad.show(onUserEarnedReward: (_, _) => earned = true);
        },
        onAdFailedToLoad: (_) => finish(RewardResult.unavailable),
      ),
    );
  } catch (_) {
    finish(RewardResult.unavailable);
  }
  final result = await done.future;
  loadTimeout.cancel();
  return result;
}
