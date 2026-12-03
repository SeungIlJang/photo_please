import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_please/error_screen.dart';

void main() {
  testWidgets('an error covers the app and closing restores it', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ErrorReportScreen(child: MaterialApp(home: Text('home'))),
    );
    expect(find.textContaining('Error'), findsNothing);

    appFailure.show(StateError('camera broke'), StackTrace.current);
    // A later error must not replace the first one.
    appFailure.show(StateError('second'), StackTrace.current);
    await tester.pumpAndSettle();
    expect(find.textContaining('camera broke'), findsOneWidget);
    expect(find.textContaining('second'), findsNothing);

    await tester.tap(find.text('닫기 / Close'));
    await tester.pumpAndSettle();
    expect(find.textContaining('camera broke'), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a startup error cannot be dismissed', (tester) async {
    await tester.pumpWidget(const ErrorReportScreen(child: SizedBox.shrink()));
    appFailure.show(StateError('no prefs'), StackTrace.current, startup: true);
    await tester.pumpAndSettle();
    expect(find.text('시작 오류 / Startup error'), findsOneWidget);
    expect(find.text('닫기 / Close'), findsNothing);
    appFailure.value = null;
  });
}
