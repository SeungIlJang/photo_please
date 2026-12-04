import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

import 'services.dart';

// Created once: the constructor probes for the Shorebird engine and logs when
// it is missing, as in debug builds.
final ShorebirdUpdater _shorebird = ShorebirdUpdater();

/// "0.2.9+11", followed by the code push patch number when one is running.
/// Empty when the platform cannot report a version.
Future<String> appVersionLabel() async {
  try {
    final info = await PackageInfo.fromPlatform();
    final label = '${info.version}+${info.buildNumber}';
    try {
      final patch = await _shorebird.readCurrentPatch();
      return patch == null ? label : '$label · patch ${patch.number}';
    } catch (_) {
      return label;
    }
  } catch (_) {
    return '';
  }
}

enum _Phase { checking, downloading, ready, done }

/// Checks for a code push patch before showing [child], so the user sees that
/// an update is being downloaded. A slow or failed check never blocks the app.
class UpdateGate extends StatefulWidget {
  const UpdateGate({
    super.key,
    required this.strings,
    required this.child,
    this.updater,
  });
  final AppStrings strings;
  final Widget child;
  final ShorebirdUpdater? updater;
  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> {
  late final ShorebirdUpdater updater = widget.updater ?? _shorebird;
  late _Phase phase = updater.isAvailable ? _Phase.checking : _Phase.done;

  @override
  void initState() {
    super.initState();
    if (phase == _Phase.checking) _run();
  }

  Future<void> _run() async {
    var next = _Phase.done;
    try {
      final status = await updater.checkForUpdate().timeout(
        const Duration(seconds: 5),
      );
      if (status == UpdateStatus.outdated) {
        if (mounted) setState(() => phase = _Phase.downloading);
        await updater.update().timeout(const Duration(seconds: 60));
        next = _Phase.ready;
      } else if (status == UpdateStatus.restartRequired) {
        // Shorebird's own background update already downloaded the patch.
        next = _Phase.ready;
      }
    } catch (_) {
      // Offline or a failed download: open the app with the current code.
    }
    if (mounted) setState(() => phase = next);
  }

  @override
  Widget build(BuildContext context) {
    if (phase == _Phase.done) return widget.child;
    final t = widget.strings.t;
    final ready = phase == _Phase.ready;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (ready)
                  const Icon(Icons.check_circle_outline, size: 48)
                else
                  const CircularProgressIndicator(),
                const SizedBox(height: 24),
                Text(
                  t(
                    ready
                        ? 'updateReady'
                        : phase == _Phase.downloading
                        ? 'updating'
                        : 'updateChecking',
                  ),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (ready) ...[
                  const SizedBox(height: 24),
                  // iOS apps must not quit themselves.
                  if (Platform.isAndroid)
                    FilledButton(
                      // A patch is loaded at process start, so the process
                      // has to end.
                      onPressed: () => exit(0),
                      child: Text(t('closeApp')),
                    ),
                  TextButton(
                    onPressed: () => setState(() => phase = _Phase.done),
                    child: Text(t('continueUse')),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
