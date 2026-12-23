import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_please/main.dart';
import 'package:photo_please/models.dart';
import 'package:photo_please/services.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final strings = <String, AppStrings>{};
  setUpAll(() async {
    for (final code in ['ko', 'en', 'ja']) {
      strings[code] = await AppStrings.load(code);
    }
  });

  test('every page has a picture and texts in every language', () async {
    for (final image in tutorialImages) {
      await rootBundle.load('assets/tutorial/$image.jpg');
    }
    for (final t in strings.values) {
      for (var i = 1; i <= tutorialImages.length; i++) {
        expect(t.values, contains('tut${i}Title'));
        expect(t.t('tut${i}Body').split('\n').length, greaterThanOrEqualTo(3));
      }
    }
  });

  testWidgets('the tutorial pages through to the start button', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final t = strings['ko']!;
    final settings = AppSettings();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TutorialScreen(
                  strings: t,
                  settings: settings,
                  storage: AppStorage(),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text(t.t('tut1Title')), findsOneWidget);
    expect(find.text(t.t('previous')), findsNothing);

    for (var i = 2; i <= tutorialImages.length; i++) {
      await tester.tap(find.text(t.t('next')));
      await tester.pumpAndSettle();
      expect(find.text(t.t('tut${i}Title')), findsOneWidget);
    }
    expect(find.text(t.t('skip')), findsNothing);
    await tester.tap(find.text(t.t('start')));
    await tester.pumpAndSettle();
    expect(settings.tutorialDone, isTrue);
    expect(find.text('open'), findsOneWidget);
  });
}
