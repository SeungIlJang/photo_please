# 남친 카메라

Flutter 3.50.1 / Dart 3.14 MVP. A reference photo is shown over the live camera. The shutter saves the camera plugin's original capture file; guide and reference layers are never composited into the photo.

## Run

1. Install Flutter and Android SDK or Xcode, then run `flutter pub get`.
2. Connect an Android or iOS device and run `flutter run`.
3. Permit camera access. Gallery selection uses the system picker.

**Match a Photo** opens the system gallery and then immediately shows the selected photo at the saved opacity over the live camera. **Capture Reference** continues through the person guide editor.

The Android debug APK is built with `flutter build apk --debug`. On macOS, validate iOS with `flutter build ios --debug --no-codesign`.

For Android over-the-air Dart code updates, see [OTA.md](OTA.md). The initial installation must be built with Shorebird; the ordinary debug APK cannot receive patches.

Google Play listing copy and graphics are in [PLAY_STORE_LISTING.md](PLAY_STORE_LISTING.md) and `store_assets/`. The in-app privacy screen displays the bundled [PRIVACY_POLICY.md](PRIVACY_POLICY.md).

## Design choices

- In the guide editor, choose a quick 1–4 person layout or tap **Add position**. Drag each marker to move it and pinch with two fingers to resize it. Selecting one reveals full-body/upper-body controls and a Delete button. The numbered chips also have an ×. **Recenter** restores that marker's starting position, size and rotation, and **Reset** clears all markers. The **Ready to shoot** button stays visible below the scrollable settings.
- The editor and both camera stages use the same 4:3 composition frame (3:4 in portrait). The preview, reference image and normalized person guide share that clipped frame. The reference uses `BoxFit.cover` with a centered crop. A gallery photo with a different aspect ratio is cropped in the frame; the original file remains intact. Touch focus coordinates are transformed back through the preview crop. Each capture is center-cropped to the same frame right after it is taken, so the saved photo matches what was framed.
- Reference and final captures use `ResolutionPreset.high` and the same lens direction when available. Device dependent capture/preview field of view and orientation still require physical device checks.
- Working images are copied to the app cache and removed when their workflow closes. Only the explicit Save action copies the final image to the system gallery. Share opens the system share sheet.
- The result screen starts with **Original**. Bright, Natural, Film and Cool presets can be adjusted from 0–100%. A reduced preview and the full-resolution saved/shared output use the same color adjustment function. Filtered exports never overwrite the camera original. A shared file copy remains in cache for the receiving app and old working files are cleaned on the next app launch.
- Saving a photo to the gallery uses one save. A new install has 10; the recharge button on Home adds 10, after a rewarded ad once ads are switched on. The count is checked only before a shoot starts on Home, never during one, and sharing does not use a save. With ads on, if no ad can be loaded while none are left, 3 are added for free. The count is stored on the device, so reinstalling resets it.
- There are no banner ads. Ads are switched off until launch: while the production rewarded IDs in `lib/ads.dart` are empty, no build requests an ad and the recharge is granted at once. For launch, set those IDs and the production app ID in the platform manifests (they still hold Google's test app ID); release builds then show real ads and debug builds Google's test ads. iOS has its production IDs, `SKAdNetworkItems` (Google's recommended list) and an App Tracking Transparency request before the first ad; Android ads are still off. A regional consent flow (UMP) is still missing.
- The level indicator, selectable aspect ratios, adjustable gallery crop, guide color selector and production AdMob consent are pending. A custom launcher icon and color splash are included.

## Packages

`camera ^0.12.2`, `image_picker ^1.2.4`, `shared_preferences ^2.5.5`, `path_provider ^2.1.6`, `gal ^3.0.1`, `share_plus ^13.3.1`, `google_mobile_ads ^9.2.0`, `package_info_plus ^10.2.2`, `image ^4.13.1`, plus Flutter, `flutter_lints ^6.0.0` and `flutter_launcher_icons ^0.14.4` for development. Exact resolved versions are in `pubspec.lock`.

## Release configuration

The Android application ID is `com.photoplease.app`; keep it unchanged for future releases. Configure the iOS bundle ID separately. Replace the test AdMob application IDs in the platform manifests and fill in the production rewarded IDs in `lib/ads.dart` only after adding a consent flow where required. Configure app store privacy disclosures and review `PRIVACY_POLICY.md`. Create a signing key / Apple signing profile and app icon before publishing.

## Validation

Run `dart format lib test`, `flutter analyze`, `flutter test`, and `flutter build apk --debug`. Physical Android and iPhone validation remains necessary for camera alignment, permission changes, flash, front camera mirroring, gallery save and orientation.
