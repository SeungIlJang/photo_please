import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_please/main.dart';
import 'package:photo_please/services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('privacy screen loads the full bundled policy', (tester) async {
    final strings = await AppStrings.load('ko');
    await tester.pumpWidget(MaterialApp(home: PrivacyScreen(strings: strings)));
    await tester.pumpAndSettle();

    final policy = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(policy.data, contains('남친 카메라 개인정보처리방침'));
    expect(policy.data, contains('Shorebird'));
    expect(policy.data, contains('개인정보 관련 문의'));
  });
}
