import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'models.dart';
import 'services.dart';
import 'guide_painter.dart';
import 'result_screen.dart';
import 'composition_geometry.dart';
import 'photo_filters.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({
    super.key,
    required this.strings,
    required this.settings,
    required this.storage,
    this.reference,
    this.guides = const [],
    this.onCapture,
  });
  final AppStrings strings;
  final AppSettings settings;
  final AppStorage storage;
  final ReferencePhoto? reference;
  final List<PersonGuide> guides;
  final Future<void> Function(String path, CameraLensDirection lens)? onCapture;
  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? controller;
  List<CameraDescription> cameras = [];
  CameraDescription? selected;
  int generation = 0;
  Future<void> _cameraOperation = Future<void>.value();
  bool busy = false, showReference = true, showGuides = true, comparing = false;
  bool grid = false, covered = false;
  FlashMode flash = FlashMode.off;
  double opacity = .4, zoom = 1, minZoom = 1, maxZoom = 1;
  String? error;
  String t(String key) => widget.strings.t(key);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    grid = widget.settings.grid;
    opacity = widget.settings.opacity;
    _initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // While another screen covers this one, _capture reopens the camera.
      if (!covered) _initialize();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _close();
    }
  }

  Future<void> _close() {
    generation++;
    final operation = _cameraOperation.then((_) => _closeNow());
    _cameraOperation = operation.catchError((Object _) {});
    return operation;
  }

  Future<void> _closeNow() async {
    final old = controller;
    controller = null;
    if (mounted) setState(() {});
    await old?.dispose();
  }

  Future<void> _initialize([CameraLensDirection? direction]) {
    final token = ++generation;
    final operation = _cameraOperation.then(
      (_) => _initializeNow(token, direction),
    );
    _cameraOperation = operation.catchError((Object _) {});
    return operation;
  }

  Future<void> _initializeNow(int token, CameraLensDirection? direction) async {
    if (token != generation || !mounted) return;
    final old = controller;
    controller = null;
    if (mounted)
      setState(() {
        error = null;
      });
    await old?.dispose();
    try {
      cameras = await availableCameras();
      if (token != generation || !mounted) return;
      if (cameras.isEmpty) throw StateError(t('noCamera'));
      final desired =
          direction ??
          selected?.lensDirection ??
          widget.reference?.lens ??
          CameraLensDirection.back;
      selected = cameras.firstWhere(
        (c) => c.lensDirection == desired,
        orElse: () => cameras.first,
      );
      final next = CameraController(
        selected!,
        // 4K where available; the plugin falls back to the closest size.
        ResolutionPreset.ultraHigh,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await next.initialize();
      if (token != generation || !mounted) {
        await next.dispose();
        return;
      }
      controller = next;
      minZoom = await next.getMinZoomLevel();
      maxZoom = await next.getMaxZoomLevel();
      zoom = 1.0.clamp(minZoom, maxZoom);
      await next.setZoomLevel(zoom);
      try {
        // A new controller starts in its own default mode; keep the shown one.
        await next.setFlashMode(flash);
      } catch (_) {
        flash = FlashMode.off;
      }
      if (mounted && token == generation) setState(() {});
    } on CameraException catch (e) {
      if (mounted && token == generation)
        setState(
          () => error = '${t('cameraError')}: ${e.description ?? e.code}',
        );
    } catch (e) {
      if (mounted && token == generation)
        setState(() => error = '${t('cameraError')}: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    generation++;
    final old = controller;
    controller = null;
    _cameraOperation.then((_) => old?.dispose());
    super.dispose();
  }

  Future<void> _capture() async {
    final current = controller;
    if (busy ||
        current == null ||
        !current.value.isInitialized ||
        current.value.isTakingPicture)
      return;
    setState(() => busy = true);
    try {
      final shot = await current.takePicture();
      final path = await widget.storage.keepTemporary(shot.path);
      try {
        await File(shot.path).delete();
      } catch (_) {}
      if (!mounted) return;
      final lens = selected?.lensDirection ?? CameraLensDirection.back;
      await _close();
      if (!mounted) return;
      covered = true;
      try {
        try {
          // Front captures are flipped to match the mirrored preview.
          await PhotoFilterProcessor.cropToComposition(
            path,
            mirror: lens == CameraLensDirection.front,
          );
        } catch (_) {
          // Keep the uncropped capture rather than losing the photo.
        }
        if (!mounted) return;
        if (widget.reference == null) {
          await widget.onCapture?.call(path, lens);
        } else {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PhotoResultScreen(
                path: path,
                reference: widget.reference!,
                strings: widget.strings,
                settings: widget.settings,
                storage: widget.storage,
                guides: widget.guides,
              ),
            ),
          );
        }
      } finally {
        covered = false;
        await widget.storage.removeTemporary(path);
      }
      if (mounted) await _initialize(lens);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${t('captureError')}: $e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _switchCamera() async {
    final target = selected?.lensDirection == CameraLensDirection.back
        ? CameraLensDirection.front
        : CameraLensDirection.back;
    if (cameras.any((c) => c.lensDirection == target))
      await _initialize(target);
  }

  Future<void> _flash() async {
    final current = controller;
    if (current == null) return;
    final next = flash == FlashMode.off
        ? FlashMode.auto
        : flash == FlashMode.auto
        ? FlashMode.always
        : FlashMode.off;
    try {
      await current.setFlashMode(next);
      if (mounted) setState(() => flash = next);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${t('flashUnavailable')}: $e')));
    }
  }

  double _startZoom = 1;
  @override
  Widget build(BuildContext context) {
    final current = controller;
    final guided = widget.reference != null;
    return Scaffold(
      backgroundColor: const Color(0xff111111),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: compositionAspect(
                    portrait:
                        MediaQuery.orientationOf(context) ==
                        Orientation.portrait,
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (current != null && current.value.isInitialized)
                        LayoutBuilder(
                          builder: (context, box) {
                            final size = current.value.previewSize!;
                            final portrait =
                                MediaQuery.orientationOf(context) ==
                                Orientation.portrait;
                            final width = portrait ? size.height : size.width;
                            final height = portrait ? size.width : size.height;
                            return GestureDetector(
                              onScaleStart: (_) => _startZoom = zoom,
                              onScaleUpdate: (d) {
                                if (d.pointerCount > 1) {
                                  zoom = (_startZoom * d.scale).clamp(
                                    minZoom,
                                    maxZoom,
                                  );
                                  current.setZoomLevel(zoom);
                                }
                              },
                              onTapUp: (d) async {
                                try {
                                  await current.setFocusPoint(
                                    coverPointToSource(
                                      d.localPosition,
                                      Size(box.maxWidth, box.maxHeight),
                                      Size(width, height),
                                    ),
                                  );
                                } catch (_) {}
                              },
                              child: ClipRect(
                                child: FittedBox(
                                  fit: BoxFit.cover,
                                  child: SizedBox(
                                    width: width,
                                    height: height,
                                    child: CameraPreview(current),
                                  ),
                                ),
                              ),
                            );
                          },
                        )
                      else
                        Center(
                          child: error == null
                              ? const CircularProgressIndicator()
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      error!,
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    TextButton(
                                      onPressed: _initialize,
                                      child: Text(t('retry')),
                                    ),
                                  ],
                                ),
                        ),
                      if (guided && showReference && !comparing)
                        IgnorePointer(
                          child: Opacity(
                            opacity: opacity,
                            child: Image.file(
                              File(widget.reference!.path),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  Center(child: Text(t('imageError'))),
                            ),
                          ),
                        ),
                      if (guided && showGuides)
                        IgnorePointer(
                          child: CustomPaint(
                            painter: PersonGuidePainter(
                              widget.guides,
                              widget.settings.guideColor,
                            ),
                          ),
                        ),
                      if (grid)
                        const IgnorePointer(
                          child: CustomPaint(painter: GridPainter()),
                        ),
                      Positioned(
                        left: 8,
                        right: 8,
                        top: 4,
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.arrow_back),
                              color: Colors.white,
                              tooltip: t('back'),
                            ),
                            const Spacer(),
                            if (widget.guides.isNotEmpty)
                              IconButton(
                                onPressed: () =>
                                    setState(() => showGuides = !showGuides),
                                icon: Icon(
                                  showGuides
                                      ? Icons.people
                                      : Icons.people_outline,
                                ),
                                color: Colors.white,
                                tooltip: t('guide'),
                              ),
                            IconButton(
                              onPressed: () => setState(() => grid = !grid),
                              icon: const Icon(Icons.grid_3x3),
                              color: Colors.white,
                              tooltip: t('grid'),
                            ),
                            IconButton(
                              onPressed: _flash,
                              icon: Icon(switch (flash) {
                                FlashMode.off => Icons.flash_off,
                                FlashMode.auto => Icons.flash_auto,
                                _ => Icons.flash_on,
                              }),
                              color: Colors.white,
                              tooltip: t('flash'),
                            ),
                          ],
                        ),
                      ),
                      if (guided)
                        Positioned(
                          top: 62,
                          left: 16,
                          right: 16,
                          child: Text(
                            t('alignHint'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              shadows: [
                                Shadow(blurRadius: 8, color: Colors.black),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (guided)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () =>
                          setState(() => showReference = !showReference),
                      icon: Icon(
                        showReference ? Icons.visibility : Icons.visibility_off,
                      ),
                      color: Colors.white,
                      tooltip: t('reference'),
                    ),
                    Expanded(
                      child: Slider(
                        value: opacity,
                        min: 0,
                        max: 1,
                        divisions: 100,
                        label: '${(opacity * 100).round()}%',
                        onChanged: (v) => setState(() => opacity = v),
                        onChangeEnd: (v) {
                          widget.settings.update(opacity: v);
                          widget.storage.save(widget.settings);
                        },
                      ),
                    ),
                    Text(
                      '${(opacity * 100).round()}%',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (guided)
                    GestureDetector(
                      onTapDown: (_) => setState(() => comparing = true),
                      onTapUp: (_) => setState(() => comparing = false),
                      onTapCancel: () => setState(() => comparing = false),
                      child: _control(Icons.compare, t('compare')),
                    )
                  else
                    const SizedBox(width: 64),
                  Semantics(
                    button: true,
                    label: t('shutter'),
                    child: InkWell(
                      onTap: busy ? null : _capture,
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: busy ? Colors.grey : Colors.white,
                          border: Border.all(
                            color: const Color(0xffff6b35),
                            width: 5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: _switchCamera,
                    child: _control(Icons.cameraswitch, t('switchCamera')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _control(IconData icon, String label) => SizedBox(
    width: 64,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white),
        Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 10),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
