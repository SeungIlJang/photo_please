import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_please/app_update.dart';
import 'package:photo_please/services.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

class _FakeUpdater implements ShorebirdUpdater {
  _FakeUpdater(this.status, {this.available = true});
  final UpdateStatus status;
  final bool available;
  final download = Completer<void>();

  @override
  bool get isAvailable => available;
  @override
  Future<UpdateStatus> checkForUpdate({UpdateTrack? track}) async => status;
  @override
  Future<void> update({UpdateTrack? track}) => download.future;
  @override
  Future<Patch?> readCurrentPatch() async => null;
  @override
  Future<Patch?> readNextPatch() async => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppStrings strings;
  setUpAll(() async => strings = await AppStrings.load('ko'));

  Future<void> pump(WidgetTester tester, _FakeUpdater updater) async {
    await tester.pumpWidget(
      MaterialApp(
        home: UpdateGate(
          strings: strings,
          updater: updater,
          child: const Text('home'),
        ),
      ),
    );
  }

  testWidgets('a patch shows the updating screen until it is downloaded', (
    tester,
  ) async {
    final updater = _FakeUpdater(UpdateStatus.outdated);
    await pump(tester, updater);
    expect(find.text('업데이트 확인 중…'), findsOneWidget);
    await tester.pump();
    expect(find.text('업데이트 중…'), findsOneWidget);
    expect(find.text('home'), findsNothing);

    updater.download.complete();
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('다시 열면 적용됩니다'), findsOneWidget);
    await tester.tap(find.text('계속 사용'));
    await tester.pump();
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a failed download opens the app', (tester) async {
    final updater = _FakeUpdater(UpdateStatus.outdated);
    await pump(tester, updater);
    await tester.pump();
    updater.download.completeError(StateError('offline'));
    await tester.pump();
    await tester.pump();
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('no patch or no updater opens the app', (tester) async {
    await pump(tester, _FakeUpdater(UpdateStatus.upToDate));
    await tester.pump();
    await tester.pump();
    expect(find.text('home'), findsOneWidget);

    await pump(
      tester,
      _FakeUpdater(UpdateStatus.unavailable, available: false),
    );
    expect(find.text('home'), findsOneWidget);
  });
}
