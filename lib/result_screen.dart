import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'ads.dart';
import 'models.dart';
import 'photo_filters.dart';
import 'services.dart';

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
  PhotoFilterPreset preset = PhotoFilterPreset.original;
  double strength = .7;
  Uint8List? previewBytes;
  Future<Uint8List>? basePreview;
  Timer? previewTimer;
  int previewRevision = 0;
  bool comparing = false;
  bool showingOriginal = false;
  bool previewLoading = false;
  bool working = false;

  String t(String key) => widget.strings.t(key);
  bool get hasFilter => preset != PhotoFilterPreset.original && strength > 0;

  @override
  void dispose() {
    previewTimer?.cancel();
    previewRevision++;
    super.dispose();
  }

  void _select(PhotoFilterPreset value) {
    if (preset == value) return;
    setState(() => preset = value);
    _schedulePreview(clearPrevious: true);
  }

  void _schedulePreview({bool clearPrevious = false}) {
    previewTimer?.cancel();
    final revision = ++previewRevision;
    final chosenPreset = preset;
    final chosenStrength = strength;
    setState(() {
      if (clearPrevious || !hasFilter) previewBytes = null;
      previewLoading = hasFilter;
    });
    if (!hasFilter) return;

    previewTimer = Timer(const Duration(milliseconds: 180), () async {
      try {
        final base = await (basePreview ??= PhotoFilterProcessor.preparePreview(
          widget.path,
        ));
        final rendered = await PhotoFilterProcessor.preview(
          base,
          chosenPreset,
          chosenStrength,
        );
        if (!mounted || revision != previewRevision) return;
        setState(() {
          previewBytes = rendered;
          previewLoading = false;
        });
      } catch (e) {
        if (!mounted || revision != previewRevision) return;
        basePreview = null;
        setState(() {
          previewLoading = false;
          preset = PhotoFilterPreset.original;
        });
        _notice('${t('filterError')}: $e');
      }
    });
  }

  Future<void> _deliver({required bool save}) async {
    if (working) return;
    final chosenPreset = preset;
    final chosenStrength = strength;
    final filtered =
        chosenPreset != PhotoFilterPreset.original && chosenStrength > 0;
    String? processedPath;
    var shared = false;
    setState(() => working = true);
    try {
      if (filtered) {
        processedPath = await PhotoFilterProcessor.export(
          widget.path,
          chosenPreset,
          chosenStrength,
        );
      } else if (!save) {
        // Sharing can outlive the chooser result on Android. Keep a separate
        // cache copy so closing this result screen cannot delete its source.
        processedPath = await widget.storage.keepTemporary(widget.path);
      }
      final path = processedPath ?? widget.path;
      if (save) {
        await widget.storage.savePhoto(path);
        final settings = widget.settings;
        // A shoot that has started is never blocked, so this stops at zero.
        if (photoLimitEnabled && settings.credits > 0) {
          settings.update(credits: settings.credits - 1);
          await widget.storage.save(settings);
        }
        if (mounted) {
          final left = widget.strings.count('creditsLeft', settings.credits);
          _notice(photoLimitEnabled ? '${t('saved')} · $left' : t('saved'));
        }
      } else {
        await widget.storage.sharePhoto(path);
        shared = true;
      }
    } catch (e) {
      if (mounted) _notice('${t(save ? 'saveError' : 'shareError')}: $e');
    } finally {
      if (processedPath != null && !shared) {
        await widget.storage.removeTemporary(processedPath);
      }
      if (mounted) setState(() => working = false);
    }
  }

  void _notice(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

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

  Widget _currentImage() {
    if (hasFilter && !showingOriginal && previewBytes != null) {
      return Container(
        color: Colors.black,
        width: double.infinity,
        height: double.infinity,
        child: Image.memory(previewBytes!, fit: BoxFit.contain),
      );
    }
    return _image(widget.path);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !working,
    child: Scaffold(
      appBar: AppBar(
        title: Text(t('result')),
        actions: [
          IconButton(
            onPressed: working
                ? null
                : () => Navigator.popUntil(context, (route) => route.isFirst),
            icon: const Icon(Icons.home_outlined),
            tooltip: t('home'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  comparing
                      ? Row(
                          children: [
                            Expanded(child: _image(widget.reference.path)),
                            Expanded(child: _currentImage()),
                          ],
                        )
                      : InteractiveViewer(
                          minScale: 1,
                          maxScale: 5,
                          child: _currentImage(),
                        ),
                  if (previewLoading || working)
                    const Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: LinearProgressIndicator(),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 56,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final option in PhotoFilterPreset.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(t('filter_${option.name}')),
                        selected: preset == option,
                        onSelected: (_) => _select(option),
                      ),
                    ),
                ],
              ),
            ),
            if (preset != PhotoFilterPreset.original)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Text(t('filterStrength')),
                    Expanded(
                      child: Slider(
                        value: strength,
                        divisions: 100,
                        label: '${(strength * 100).round()}%',
                        onChanged: (value) {
                          setState(() => strength = value);
                          _schedulePreview();
                        },
                      ),
                    ),
                    Text('${(strength * 100).round()}%'),
                  ],
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: SwitchListTile(
                    title: Text(t('compare')),
                    value: comparing,
                    onChanged: (value) => setState(() => comparing = value),
                  ),
                ),
                if (hasFilter)
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Semantics(
                      button: true,
                      label: t('holdOriginal'),
                      child: GestureDetector(
                        onTapDown: (_) =>
                            setState(() => showingOriginal = true),
                        onTapUp: (_) => setState(() => showingOriginal = false),
                        onTapCancel: () =>
                            setState(() => showingOriginal = false),
                        child: Chip(label: Text(t('holdOriginal'))),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: working ? null : () => Navigator.pop(context),
                      child: Text(t('retake')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: working ? null : () => _deliver(save: false),
                      child: Text(t('share')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: working ? null : () => _deliver(save: true),
                      child: Text(t('save')),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
