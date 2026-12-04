import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

// Production rewarded ad unit IDs from AdMob (ca-app-pub-XXXX/YYYY). Until
// launch they stay empty and release builds show Google's test ads, which earn
// nothing. Before launch, set them together with the AdMob app ID in
// AndroidManifest.xml / Info.plist, which still hold Google's test app IDs.
const _productionRewardedAndroid = '';
const _productionRewardedIos = '';

// Google's official test rewarded IDs.
const _testRewardedAndroid = 'ca-app-pub-3940256099942544/5224354917';
const _testRewardedIos = 'ca-app-pub-3940256099942544/1712485313';

/// The rewarded unit for this build: the production one in a release build
/// once it is set, otherwise Google's test unit.
String rewardedAdUnitId({
  required bool release,
  required bool android,
  String? production,
}) {
  production ??= android ? _productionRewardedAndroid : _productionRewardedIos;
  if (release && production.isNotEmpty) return production;
  return android ? _testRewardedAndroid : _testRewardedIos;
}

String? get _unitId => Platform.isAndroid || Platform.isIOS
    ? rewardedAdUnitId(release: kReleaseMode, android: Platform.isAndroid)
    : null;

/// Saves are only counted where an ad can refill them.
bool get photoLimitEnabled => _unitId != null;

enum RewardResult { earned, skipped, unavailable }

/// Loads and shows one rewarded ad. Completes once the ad is closed, or with
/// [RewardResult.unavailable] when none could be loaded or shown.
Future<RewardResult> showRewardedAd() async {
  final unitId = _unitId;
  if (unitId == null) return RewardResult.unavailable;
  final done = Completer<RewardResult>();
  void finish(RewardResult result) {
    if (!done.isCompleted) done.complete(result);
  }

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
