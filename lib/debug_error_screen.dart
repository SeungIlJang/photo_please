import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class DebugFailure {
  const DebugFailure(this.error, this.stack, {this.startup = false});

  final Object error;
  final StackTrace stack;
  final bool startup;
}

class DebugFailureNotifier extends ValueNotifier<DebugFailure?> {
  DebugFailureNotifier() : super(null);

  void show(Object error, StackTrace stack, {bool startup = false}) {
    if (!kDebugMode) return;
    // Framework errors can arrive while a widget is building.
    scheduleMicrotask(() {
      value = DebugFailure(error, stack, startup: startup);
    });
  }
}

final debugFailure = DebugFailureNotifier();

class DebugErrorScreen extends StatelessWidget {
  const DebugErrorScreen({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return child;
    return ValueListenableBuilder<DebugFailure?>(
      valueListenable: debugFailure,
      builder: (context, failure, _) {
        // The app stays mounted underneath so closing returns to the same
        // screen instead of restarting at home.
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

  Widget _report(DebugFailure failure) {
    return Builder(
      builder: (context) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            appBar: AppBar(title: const Text('디버그 오류')),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('아래 오류와 스택을 캡처해 전달해 주세요.'),
                    const SizedBox(height: 12),
                    Expanded(
                      child: SingleChildScrollView(
                        child: SelectableText(
                          '${failure.error}\n\n${failure.stack}',
                        ),
                      ),
                    ),
                    if (!failure.startup)
                      FilledButton(
                        onPressed: () => debugFailure.value = null,
                        child: const Text('닫기'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
