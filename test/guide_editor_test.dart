import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_please/guide_editor.dart';
import 'package:photo_please/models.dart';
import 'package:photo_please/services.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a guide can be deleted and reset clears all guides', (
    tester,
  ) async {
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

    await tester.tap(find.text('1인 전신'));
    await tester.pump();
    expect(find.byType(InputChip), findsOneWidget);
    expect(find.text('제자리'), findsOneWidget);

    await tester.tap(find.byTooltip('삭제'));
    await tester.pump();
    expect(find.byType(InputChip), findsNothing);

    await tester.tap(find.text('커플'));
    await tester.pump();
    expect(find.byType(InputChip), findsOneWidget);
    await tester.tap(find.text('초기화'));
    await tester.pump();
    expect(find.byType(InputChip), findsNothing);
  });
}
