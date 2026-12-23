import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show DeviceOrientation, SystemChrome, rootBundle;
import 'package:image_picker/image_picker.dart';
import 'models.dart';
import 'services.dart';
import 'camera_screen.dart';
import 'guide_editor.dart';
import 'ads.dart';
import 'app_update.dart';
import 'error_screen.dart';

String resolveLanguage(String setting) => setting == 'system'
    ? WidgetsBinding.instance.platformDispatcher.locale.languageCode
    : setting;

void main() {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    // Every unhandled error is shown on screen, in release builds too, so it
    // can be captured and reported.
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      appFailure.show(details.exception, details.stack ?? StackTrace.current);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      appFailure.show(error, stack);
      return true;
    };
    try {
      // Guides are placed in a portrait frame; rotating would misalign them.
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
      final settings = AppSettings();
      final storage = AppStorage();
      await storage.load(settings);
      try {
        await storage.cleanOldTemporary();
      } catch (error, stack) {
        // Cache maintenance must not prevent the camera app from launching.
        if (kDebugMode) appFailure.show(error, stack);
      }
      runApp(
        ErrorReportScreen(
          child: PhotoPleaseApp(settings: settings, storage: storage),
        ),
      );
      askTrackingPermissionAtLaunch();
    } catch (error, stack) {
      appFailure.show(error, stack, startup: true);
      runApp(const ErrorReportScreen(child: SizedBox.shrink()));
    }
    appFailure.appInfo =
        '${await appVersionLabel()} · '
        '${Platform.operatingSystem} ${Platform.operatingSystemVersion}';
  }, appFailure.show);
}

class PhotoPleaseApp extends StatefulWidget {
  const PhotoPleaseApp({
    super.key,
    required this.settings,
    required this.storage,
  });
  final AppSettings settings;
  final AppStorage storage;
  @override
  State<PhotoPleaseApp> createState() => _PhotoPleaseAppState();
}

class _PhotoPleaseAppState extends State<PhotoPleaseApp> {
  AppStrings? strings;
  @override
  void initState() {
    super.initState();
    widget.settings.addListener(_load);
    _load();
  }

  Future<void> _load() async {
    final value = await AppStrings.load(
      resolveLanguage(widget.settings.language),
    );
    if (mounted) setState(() => strings = value);
  }

  @override
  void dispose() {
    widget.settings.removeListener(_load);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = strings;
    if (t == null)
      return const MaterialApp(
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    return MaterialApp(
      title: t.t('appName'),
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xffff6b35),
        scaffoldBackgroundColor: const Color(0xfff8f9fa),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xffff6b35),
      ),
      home: UpdateGate(
        strings: t,
        child: HomeScreen(
          strings: t,
          settings: widget.settings,
          storage: widget.storage,
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.strings,
    required this.settings,
    required this.storage,
  });
  final AppStrings strings;
  final AppSettings settings;
  final AppStorage storage;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool busy = false;
  bool recharging = false;
  final Future<String> version = appVersionLabel();
  String t(String key) => widget.strings.t(key);

  @override
  void initState() {
    super.initState();
    if (!widget.settings.tutorialDone) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TutorialScreen(
                strings: widget.strings,
                settings: widget.settings,
                storage: widget.storage,
              ),
            ),
          ).then((_) {
            // Leaving with the back gesture also counts as seen.
            if (widget.settings.tutorialDone) return;
            widget.settings.update(tutorialDone: true);
            widget.storage.save(widget.settings);
          });
        }
      });
    }
  }

  void error(Object e) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text('${t('error')}: $e')));

  void notice(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _recharge() async {
    if (recharging) return;
    setState(() => recharging = true);
    final result = await showRewardedAd();
    final settings = widget.settings;
    // Without an ad, only someone who would otherwise be stuck gets saves.
    final added = switch (result) {
      RewardResult.earned => rewardCredits,
      RewardResult.unavailable when settings.credits <= 0 => fallbackCredits,
      _ => 0,
    };
    if (added > 0) {
      settings.update(credits: settings.credits + added);
      await widget.storage.save(settings);
    }
    if (!mounted) return;
    setState(() => recharging = false);
    if (added > 0) {
      final key = result == RewardResult.earned ? 'recharged' : 'adFallback';
      notice(widget.strings.count(key, added));
    } else {
      notice(
        t(result == RewardResult.skipped ? 'adIncomplete' : 'adUnavailable'),
      );
    }
  }

  /// Asks for a recharge when no saves are left. Checked only before a shoot
  /// starts, so the person holding the phone is never interrupted.
  Future<bool> _hasCredit() async {
    if (!photoLimitEnabled || widget.settings.credits > 0) return true;
    final watch = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(
          widget.strings.count(
            adsEnabled ? 'creditsEmpty' : 'creditsEmptyFree',
            rewardCredits,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              adsEnabled
                  ? t('watchAd')
                  : widget.strings.count('rechargeFree', rewardCredits),
            ),
          ),
        ],
      ),
    );
    if (watch != true) return false;
    await _recharge();
    return mounted && widget.settings.credits > 0;
  }

  Future<void> _gallery() async {
    if (busy || !await _hasCredit() || busy) return;
    setState(() => busy = true);
    String? temporaryPath;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (picked == null) return;
      temporaryPath = await widget.storage.keepTemporary(picked.path);
      final reference = await readReference(temporaryPath);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CameraScreen(
            reference: reference,
            strings: widget.strings,
            settings: widget.settings,
            storage: widget.storage,
          ),
        ),
      );
    } catch (e) {
      if (mounted) error(e);
    } finally {
      if (temporaryPath != null) {
        await widget.storage.removeTemporary(temporaryPath);
      }
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _referenceCamera() async {
    if (!await _hasCredit() || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CameraScreen(
          strings: widget.strings,
          settings: widget.settings,
          storage: widget.storage,
          onCapture: (path, lens) async {
            try {
              final reference = await readReference(path, lens: lens);
              if (!mounted) return;
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => GuideEditorScreen(
                    reference: reference,
                    strings: widget.strings,
                    settings: widget.settings,
                    storage: widget.storage,
                  ),
                ),
              );
            } finally {
              await widget.storage.removeTemporary(path);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(t('appName')),
      actions: [
        IconButton(
          tooltip: t('settings'),
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SettingsScreen(
                strings: widget.strings,
                settings: widget.settings,
                storage: widget.storage,
              ),
            ),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.camera_outlined,
                        size: 72,
                        color: Color(0xffff6b35),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        t('headline'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 36),
                      _ActionCard(
                        icon: Icons.camera_alt_outlined,
                        title: t('newReference'),
                        subtitle: t('newReferenceHint'),
                        onTap: _referenceCamera,
                      ),
                      const SizedBox(height: 16),
                      _ActionCard(
                        icon: Icons.photo_library_outlined,
                        title: t('matchPhoto'),
                        subtitle: t('matchPhotoHint'),
                        onTap: busy ? null : _gallery,
                      ),
                      if (photoLimitEnabled) ...[
                        const SizedBox(height: 24),
                        Text(
                          widget.strings.count(
                            'creditsLeft',
                            widget.settings.credits,
                          ),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: recharging ? null : _recharge,
                          icon: recharging
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Icon(
                                  adsEnabled
                                      ? Icons.play_circle_outline
                                      : Icons.add_circle_outline,
                                ),
                          label: Text(
                            widget.strings.count(
                              adsEnabled ? 'recharge' : 'rechargeFree',
                              rewardCredits,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TutorialScreen(
                  strings: widget.strings,
                  settings: widget.settings,
                  storage: widget.storage,
                ),
              ),
            ),
            child: Text(t('tutorial')),
          ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PrivacyScreen(strings: widget.strings),
              ),
            ),
            child: Text(t('privacy')),
          ),
          FutureBuilder<String>(
            future: version,
            builder: (context, snapshot) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                snapshot.data ?? '',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Icon(icon, size: 40),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(subtitle),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.strings,
    required this.settings,
    required this.storage,
  });
  final AppStrings strings;
  final AppSettings settings;
  final AppStorage storage;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AppStrings strings = widget.strings;
  final Future<String> version = appVersionLabel();
  String t(String key) => strings.t(key);
  void save() {
    widget.storage.save(widget.settings);
    setState(() {});
  }

  // This route keeps the strings it was opened with, so reload them here.
  Future<void> _reloadStrings() async {
    final next = await AppStrings.load(
      resolveLanguage(widget.settings.language),
    );
    if (mounted) setState(() => strings = next);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(t('settings'))),
    body: ListView(
      children: [
        ListTile(
          title: Text(t('language')),
          trailing: DropdownButton<String>(
            value: widget.settings.language,
            items: ['system', 'ko', 'en', 'ja']
                .map(
                  (v) => DropdownMenuItem(
                    value: v,
                    child: Text(
                      v == 'system'
                          ? t('system')
                          : {'ko': '한국어', 'en': 'English', 'ja': '日本語'}[v]!,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) {
                widget.settings.update(language: v);
                save();
                _reloadStrings();
              }
            },
          ),
        ),
        ListTile(
          title: Text(t('defaultOpacity')),
          subtitle: Slider(
            value: widget.settings.opacity,
            onChanged: (v) {
              widget.settings.update(opacity: v);
              save();
            },
          ),
        ),
        SwitchListTile(
          title: Text(t('grid')),
          value: widget.settings.grid,
          onChanged: (v) {
            widget.settings.update(grid: v);
            save();
          },
        ),
        ListTile(
          title: Text(t('tutorial')),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TutorialScreen(
                strings: strings,
                settings: widget.settings,
                storage: widget.storage,
              ),
            ),
          ),
        ),
        ListTile(
          title: Text(t('privacy')),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => PrivacyScreen(strings: strings)),
          ),
        ),
        FutureBuilder<String>(
          future: version,
          builder: (_, snapshot) => ListTile(title: Text(snapshot.data ?? '')),
        ),
      ],
    ),
  );
}

/// Pictures for the tutorial pages, in order; the texts are `tutNTitle` and
/// `tutNBody` (one tip per line).
const tutorialImages = ['home', 'guide', 'camera', 'match', 'result'];

class TutorialScreen extends StatefulWidget {
  const TutorialScreen({
    super.key,
    required this.strings,
    required this.settings,
    required this.storage,
  });
  final AppStrings strings;
  final AppSettings settings;
  final AppStorage storage;
  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final controller = PageController();
  int page = 0;
  String t(String key) => widget.strings.t(key);
  bool get last => page == tutorialImages.length - 1;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _go(int target) => controller.animateToPage(
    target,
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  );

  void _finish() {
    widget.settings.update(tutorialDone: true);
    widget.storage.save(widget.settings);
    Navigator.pop(context);
  }

  Widget _page(BuildContext context, int index, double height) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: height * .5,
            child: Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  'assets/tutorial/${tutorialImages[index]}.jpg',
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            t('tut${index + 1}Title'),
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          for (final tip in t('tut${index + 1}Body').split('\n'))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 3, right: 8),
                    child: Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  Expanded(child: Text(tip, style: theme.textTheme.bodyLarge)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(t('tutorial')),
        actions: [
          if (!last) TextButton(onPressed: _finish, child: Text(t('skip'))),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => PageView.builder(
                  controller: controller,
                  itemCount: tutorialImages.length,
                  onPageChanged: (value) => setState(() => page = value),
                  itemBuilder: (context, index) =>
                      _page(context, index, constraints.maxHeight),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < tutorialImages.length; i++)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == page ? color.primary : color.outlineVariant,
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  if (page > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _go(page - 1),
                        child: Text(t('previous')),
                      ),
                    ),
                  if (page > 0) const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: last ? _finish : () => _go(page + 1),
                      child: Text(t(last ? 'start' : 'next')),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key, required this.strings});
  final AppStrings strings;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(strings.t('privacy'))),
    body: FutureBuilder<String>(
      future: rootBundle.loadString('PRIVACY_POLICY.md'),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Text(strings.t('privacyBody')),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final policy = snapshot.data!
            .replaceAll(RegExp(r'^#{1,3} ', multiLine: true), '')
            .replaceAllMapped(
              RegExp(r'\[([^\]]+)\]\(([^)]+)\)'),
              (match) => '${match[1]}: ${match[2]}',
            )
            .replaceAll('**', '')
            .replaceAll('`', '');
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: SelectableText(policy),
          ),
        );
      },
    ),
  );
}
