import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_please/ads.dart';
import 'package:photo_please/main.dart';
import 'package:photo_please/models.dart';
import 'package:photo_please/services.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => photoLimitOverride = null);

  testWidgets('home shows the saves left and the recharge button', (
    tester,
  ) async {
    photoLimitOverride = true;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final strings = await AppStrings.load('ko');
    final settings = AppSettings()..update(tutorialDone: true, credits: 7);
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          strings: strings,
          settings: settings,
          storage: AppStorage(),
        ),
      ),
    );
    expect(find.text('남은 저장 횟수 7장'), findsOneWidget);
    // No production ad unit is set, so the recharge is offered without an ad.
    expect(find.text('10장 충전'), findsOneWidget);
  });
}
