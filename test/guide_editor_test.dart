import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_please/guide_editor.dart';
import 'package:photo_please/models.dart';
import 'package:photo_please/services.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'quick layout creates independent positions that can be deleted',
    (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final strings = await AppStrings.load('ko');
      await tester.pumpWidget(
        MaterialApp(
          home: GuideEditorScreen(
            reference: const ReferencePhoto('missing-image.jpg', 1200, 1600),
            strings: strings,
            settings: AppSettings(),
            storage: AppStorage(),
          ),
        ),
      );

      await tester.tap(find.text('2명'));
      await tester.pump();
      expect(find.byType(InputChip), findsNWidgets(2));
      expect(find.text('제자리'), findsOneWidget);

      await tester.tap(find.byTooltip('삭제').first);
      await tester.pump();
      expect(find.byType(InputChip), findsOneWidget);

      await tester.ensureVisible(find.text('초기화'));
      await tester.tap(find.text('초기화'));
      await tester.pump();
      expect(find.byType(InputChip), findsNothing);
      expect(find.text('4명'), findsOneWidget);
      await tester.tap(find.text('4명'));
      await tester.pump();
      expect(find.byType(InputChip), findsNWidgets(4));
      expect(find.byType(Slider), findsNothing);
      final ready = find.text('촬영 준비 완료');
      expect(ready, findsOneWidget);
      expect(
        tester.getRect(ready).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.byType(GuideEditorScreen)).bottom,
        ),
      );
    },
  );
}
