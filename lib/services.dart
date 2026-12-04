import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import 'models.dart';

class AppStorage {
  final _prefs = SharedPreferencesAsync();
  Future<void> load(AppSettings s) async {
    s.update(
      language: await _prefs.getString('language') ?? 'system',
      opacity: await _prefs.getDouble('opacity') ?? .4,
      grid: await _prefs.getBool('grid') ?? false,
      level: await _prefs.getBool('level') ?? false,
      tutorialDone: await _prefs.getBool('tutorialDone') ?? false,
      credits: await _prefs.getInt('credits') ?? freeCredits,
    );
  }

  Future<void> save(AppSettings s) async {
    await Future.wait([
      _prefs.setString('language', s.language),
      _prefs.setDouble('opacity', s.opacity),
      _prefs.setBool('grid', s.grid),
      _prefs.setBool('level', s.level),
      _prefs.setBool('tutorialDone', s.tutorialDone),
      _prefs.setInt('credits', s.credits),
    ]);
  }

  Future<String> keepTemporary(String source) async {
    final dir = await getTemporaryDirectory();
    final target =
        '${dir.path}/photo_please_${DateTime.now().microsecondsSinceEpoch}.${source.split('.').last}';
    await File(source).copy(target);
    return target;
  }

  Future<void> removeTemporary(String path) async {
    final dir = await getTemporaryDirectory();
    final file = File(path);
    if (file.parent.path == dir.path &&
        file.uri.pathSegments.last.startsWith('photo_please_') &&
        await file.exists()) {
      await file.delete();
    }
  }

  Future<void> cleanOldTemporary() async {
    final dir = await getTemporaryDirectory();
    final cutoff = DateTime.now().subtract(const Duration(days: 1));
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! File ||
          !entity.uri.pathSegments.last.startsWith('photo_please_')) {
        continue;
      }
      try {
        if ((await entity.lastModified()).isBefore(cutoff)) {
          await entity.delete();
        }
      } catch (_) {
        // A file may still be in use or removed by the operating system.
      }
    }
  }

  Future<void> savePhoto(String path) => Gal.putImage(path);
  Future<void> sharePhoto(String path) async =>
      SharePlus.instance.share(ShareParams(files: [XFile(path)]));
}

Future<ReferencePhoto> readReference(String path, {dynamic lens}) async {
  final bytes = await File(path).readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final result = ReferencePhoto(path, image.width, image.height, lens: lens);
  image.dispose();
  codec.dispose();
  return result;
}

class AppStrings {
  AppStrings._(this.values);
  final Map<String, dynamic> values;
  String t(String key) => values[key] as String? ?? key;

  /// [t] with the `{n}` placeholder filled in.
  String count(String key, int n) => t(key).replaceAll('{n}', '$n');
  static Future<AppStrings> load(String code) async {
    final selected = ['ko', 'en', 'ja'].contains(code) ? code : 'en';
    final raw = await rootBundle.loadString('lib/l10n/app_$selected.arb');
    return AppStrings._(jsonDecode(raw) as Map<String, dynamic>);
  }
}
