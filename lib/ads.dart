import 'package:flutter/material.dart';

// Ads temporarily disabled. The google_mobile_ads SDK initialized natively at app
// startup (via the AdMob APPLICATION_ID in AndroidManifest) and crashed release
// builds before Dart could run. Ads were already off in release (kReleaseMode),
// so this stub removes the native startup path with no functional loss. Restore
// the plugin and a real App ID when shipping ads with a consent flow.
class BannerAdWidget extends StatelessWidget {
  const BannerAdWidget({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
