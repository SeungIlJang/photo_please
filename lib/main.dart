import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show DeviceOrientation, SystemChrome, rootBundle;
import 'package:image_picker/image_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'models.dart';
import 'services.dart';
import 'camera_screen.dart';
import 'guide_editor.dart';
import 'ads.dart';
import 'debug_error_screen.dart';

// DIAGNOSTIC BUILD: surface any startup error on screen instead of crashing.
void _showStartupError(Object error, StackTrace stack) {
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xff2a0000),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'STARTUP ERROR (진단용 빌드)',
                  style: TextStyle(
                    color: Colors.orangeAccent,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                SelectableText(
                  '$error',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
                const SizedBox(height: 12),
                SelectableText(
                  '$stack',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

String resolveLanguage(String setting) => setting == 'system'
    ? WidgetsBinding.instance.platformDispatcher.locale.languageCode
    : setting;

void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      if (kDebugMode) {
        FlutterError.onError = (details) {
          FlutterError.presentError(details);
          debugFailure.show(
            details.exception,
            details.stack ?? StackTrace.current,
          );
        };
      } else {
        FlutterError.onError = (details) {
          _showStartupError(
            details.exception,
            details.stack ?? StackTrace.current,
          );
        };
      }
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
          if (kDebugMode) debugFailure.show(error, stack);
        }
        runApp(
          DebugErrorScreen(
            child: PhotoPleaseApp(settings: settings, storage: storage),
          ),
        );
      } catch (e, s) {
        _showStartupError(e, s);
      }
    },
    (e, s) {
      if (kDebugMode) {
        debugPrint('$e\n$s');
        debugFailure.show(e, s);
      } else {
        _showStartupError(e, s);
      }
    },
  );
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
      home: HomeScreen(
        strings: t,
        settings: widget.settings,
        storage: widget.storage,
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

  Future<void> _gallery() async {
    if (busy) return;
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
          const BannerAdWidget(),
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
  final Future<PackageInfo> packageInfo = PackageInfo.fromPlatform();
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
        FutureBuilder<PackageInfo>(
          future: packageInfo,
          builder: (_, snapshot) =>
              ListTile(title: Text(snapshot.data?.version ?? '')),
        ),
      ],
    ),
  );
}

class TutorialScreen extends StatelessWidget {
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(strings.t('tutorial'))),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: 5,
              itemBuilder: (_, i) => ListTile(
                leading: CircleAvatar(child: Text('${i + 1}')),
                title: Text(strings.t('step${i + 1}')),
              ),
            ),
          ),
          FilledButton(
            onPressed: () {
              settings.update(tutorialDone: true);
              storage.save(settings);
              Navigator.pop(context);
            },
            child: Text(strings.t('done')),
          ),
        ],
      ),
    ),
  );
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
