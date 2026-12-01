import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'models.dart';
import 'services.dart';
import 'guide_painter.dart';
import 'camera_screen.dart';
import 'composition_geometry.dart';

class GuideEditorScreen extends StatefulWidget {
  const GuideEditorScreen({
    super.key,
    required this.reference,
    required this.strings,
    required this.settings,
    required this.storage,
  });
  final ReferencePhoto reference;
  final AppStrings strings;
  final AppSettings settings;
  final AppStorage storage;
  @override
  State<GuideEditorScreen> createState() => _GuideEditorScreenState();
}

class _GuideEditorScreenState extends State<GuideEditorScreen> {
  final List<PersonGuide> guides = [];
  String? selectedId;
  Offset startCenter = Offset.zero;
  double startScale = 1, startRotation = 0;
  String t(String key) => widget.strings.t(key);
  void add(GuideType type) => setState(() {
    final guide = PersonGuide(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      type: type,
    );
    guides.add(guide);
    selectedId = guide.id;
  });
  void remove(String id) => setState(() {
    guides.removeWhere((guide) => guide.id == id);
    if (selectedId == id) selectedId = guides.isEmpty ? null : guides.last.id;
  });
  void clear() => setState(() {
    guides.clear();
    selectedId = null;
  });
  void recenter() => setState(() {
    final index = guides.indexWhere((g) => g.id == selectedId);
    if (index >= 0)
      guides[index] = PersonGuide(
        id: guides[index].id,
        type: guides[index].type,
      );
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(t('setComposition'))),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: compositionAspect(
                  portrait:
                      MediaQuery.orientationOf(context) == Orientation.portrait,
                ),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final viewport = Size(box.maxWidth, box.maxHeight);
                    // Both the reference and the guide use this same cropped viewport.
                    return GestureDetector(
                      onScaleStart: (d) {
                        final p = d.localFocalPoint;
                        final radius =
                            math.min(viewport.width, viewport.height) * .18;
                        final matches = guides
                            .where(
                              (g) =>
                                  (Offset(
                                            g.x * viewport.width,
                                            g.y * viewport.height,
                                          ) -
                                          p)
                                      .distance <
                                  radius,
                            )
                            .toList();
                        if (matches.isEmpty) {
                          setState(() => selectedId = null);
                          return;
                        }
                        final guide = matches.last;
                        selectedId = guide.id;
                        startCenter =
                            Offset(
                              guide.x * viewport.width,
                              guide.y * viewport.height,
                            ) -
                            p;
                        startScale = guide.scale;
                        startRotation = guide.rotation;
                        setState(() {});
                      },
                      onScaleUpdate: (d) {
                        final i = guides.indexWhere((g) => g.id == selectedId);
                        if (i < 0) return;
                        final p = d.localFocalPoint + startCenter;
                        setState(
                          () => guides[i] = guides[i].copyWith(
                            x: (p.dx / viewport.width).clamp(0, 1),
                            y: (p.dy / viewport.height).clamp(0, 1),
                            scale: (startScale * d.scale).clamp(.35, 2.5),
                            rotation: startRotation + d.rotation,
                          ),
                        );
                      },
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(
                            File(widget.reference.path),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                Center(child: Text(t('imageError'))),
                          ),
                          IgnorePointer(
                            child: CustomPaint(
                              painter: PersonGuidePainter(
                                guides,
                                widget.settings.guideColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                for (final type in GuideType.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ActionChip(
                      label: Text(t('guide_${type.name}')),
                      onPressed: () => add(type),
                    ),
                  ),
              ],
            ),
          ),
          if (guides.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  for (var i = 0; i < guides.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InputChip(
                        label: Text(
                          '${t('guide_${guides[i].type.name}')} ${i + 1}',
                        ),
                        selected: selectedId == guides[i].id,
                        onPressed: () =>
                            setState(() => selectedId = guides[i].id),
                        onDeleted: () => remove(guides[i].id),
                        deleteButtonTooltipMessage: t('delete'),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: OverflowBar(
              alignment: MainAxisAlignment.end,
              spacing: 8,
              overflowSpacing: 8,
              children: [
                TextButton.icon(
                  onPressed: selectedId == null ? null : recenter,
                  icon: const Icon(Icons.my_location),
                  label: Text(t('recenter')),
                ),
                TextButton.icon(
                  onPressed: guides.isEmpty ? null : clear,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  label: Text(t('reset')),
                ),
                FilledButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CameraScreen(
                        reference: widget.reference,
                        guides: List.of(guides),
                        strings: widget.strings,
                        settings: widget.settings,
                        storage: widget.storage,
                      ),
                    ),
                  ),
                  child: Text(t('ready')),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
