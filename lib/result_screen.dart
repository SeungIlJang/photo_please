import 'dart:io';
import 'package:flutter/material.dart';
import 'models.dart';
import 'services.dart';
import 'ads.dart';

class PhotoResultScreen extends StatefulWidget {
  const PhotoResultScreen({
    super.key,
    required this.path,
    required this.reference,
    required this.guides,
    required this.strings,
    required this.settings,
    required this.storage,
  });
  final String path;
  final ReferencePhoto reference;
  final List<PersonGuide> guides;
  final AppStrings strings;
  final AppSettings settings;
  final AppStorage storage;
  @override
  State<PhotoResultScreen> createState() => _PhotoResultScreenState();
}

class _PhotoResultScreenState extends State<PhotoResultScreen> {
  bool comparing = false, saving = false, saved = false;
  String t(String key) => widget.strings.t(key);
  Future<void> save() async {
    if (saving || saved) return;
    setState(() => saving = true);
    try {
      await widget.storage.savePhoto(widget.path);
      if (mounted) {
        setState(() => saved = true);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t('saved'))));
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${t('saveError')}: $e')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> share() async {
    try {
      await widget.storage.sharePhoto(widget.path);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${t('shareError')}: $e')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(t('result')),
      actions: [
        IconButton(
          onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
          icon: const Icon(Icons.home_outlined),
          tooltip: t('home'),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: comparing
                ? Row(
                    children: [
                      Expanded(child: _image(widget.reference.path)),
                      Expanded(child: _image(widget.path)),
                    ],
                  )
                : InteractiveViewer(
                    minScale: 1,
                    maxScale: 5,
                    child: _image(widget.path),
                  ),
          ),
          SwitchListTile(
            title: Text(t('compare')),
            value: comparing,
            onChanged: (v) => setState(() => comparing = v),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(t('retake')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: share,
                    child: Text(t('share')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: saving || saved ? null : save,
                    child: Text(saved ? t('saved') : t('save')),
                  ),
                ),
              ],
            ),
          ),
          const BannerAdWidget(),
        ],
      ),
    ),
  );
  Widget _image(String path) => Container(
    color: Colors.black,
    width: double.infinity,
    height: double.infinity,
    child: Image.file(
      File(path),
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => Center(
        child: Text(
          t('imageError'),
          style: const TextStyle(color: Colors.white),
        ),
      ),
    ),
  );
}
