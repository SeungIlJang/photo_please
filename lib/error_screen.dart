import 'dart:async';

import 'package:flutter/material.dart';

class AppFailure {
  const AppFailure(this.error, this.stack, {this.startup = false});

  final Object error;
  final StackTrace stack;
  final bool startup;
}

/// Holds the first unhandled error so it can be shown on screen and captured,
/// in every build mode.
class AppFailureNotifier extends ValueNotifier<AppFailure?> {
  AppFailureNotifier() : super(null);

  /// App version and device details printed above the error.
  String appInfo = '';

  void show(Object error, StackTrace stack, {bool startup = false}) {
    debugPrint('$error\n$stack');
    // Framework errors can arrive while a widget is building.
    scheduleMicrotask(() {
      // Keep the first error; later ones are usually its consequences.
      value ??= AppFailure(error, stack, startup: startup);
    });
  }
}

final appFailure = AppFailureNotifier();

/// Covers [child] with a full-screen report while a failure is pending. The
/// app stays mounted underneath, so closing returns to the same screen.
class ErrorReportScreen extends StatelessWidget {
  const ErrorReportScreen({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppFailure?>(
      valueListenable: appFailure,
      builder: (context, failure, _) {
        return Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            fit: StackFit.expand,
            children: [child, if (failure != null) _report(failure)],
          ),
        );
      },
    );
  }

  Widget _report(AppFailure failure) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xff2a0000),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  failure.startup ? '시작 오류 / Startup error' : '오류 발생 / Error',
                  style: const TextStyle(
                    color: Colors.orangeAccent,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '이 화면을 캡처해 전달해 주세요. / Please capture this screen.',
                  style: TextStyle(color: Colors.white),
                ),
                if (appFailure.appInfo.isNotEmpty)
                  Text(
                    appFailure.appInfo,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SelectableText(
                          '${failure.error}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SelectableText(
                          '${failure.stack}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!failure.startup)
                  FilledButton(
                    onPressed: () => appFailure.value = null,
                    child: const Text('닫기 / Close'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
