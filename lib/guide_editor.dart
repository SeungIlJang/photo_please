import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'camera_screen.dart';
import 'composition_geometry.dart';
import 'guide_painter.dart';
import 'models.dart';
import 'services.dart';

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
  final Map<String, PersonGuide> startingPositions = {};
  int nextId = 0;
  String? selectedId;
  Offset dragOffset = Offset.zero;
  double startScale = 1;
  double startRotation = 0;

  String t(String key) => widget.strings.t(key);
  int get selectedIndex => guides.indexWhere((g) => g.id == selectedId);

  PersonGuide _newGuide(double x, {double scale = 1}) {
    final guide = PersonGuide(
      id: '${DateTime.now().microsecondsSinceEpoch}_${nextId++}',
      type: GuideType.full,
      x: x,
      y: .56,
      scale: scale,
    );
    startingPositions[guide.id] = guide;
    return guide;
  }

  void _addPerson() => setState(() {
    const candidates = [.5, .3, .7, .18, .82, .4, .6];
    var best = candidates.first;
    var bestDistance = -1.0;
    for (final candidate in candidates) {
      final distance = guides.isEmpty
          ? 1.0
          : guides
                .map((guide) => (guide.x - candidate).abs())
                .reduce((a, b) => a < b ? a : b);
      if (distance > bestDistance) {
        best = candidate;
        bestDistance = distance;
      }
    }
    final guide = _newGuide(best);
    guides.add(guide);
    selectedId = guide.id;
  });

  void _quickLayout(int count) => setState(() {
    final positions = switch (count) {
      1 => [.5],
      2 => [.35, .65],
      3 => [.22, .5, .78],
      _ => [.17, .39, .61, .83],
    };
    guides.clear();
    startingPositions.clear();
    for (final x in positions) {
      guides.add(_newGuide(x, scale: count == 4 ? .85 : 1));
    }
    selectedId = guides.first.id;
  });

  void _remove(String id) => setState(() {
    guides.removeWhere((guide) => guide.id == id);
    startingPositions.remove(id);
    if (selectedId == id) {
      selectedId = guides.isEmpty ? null : guides.last.id;
    }
  });

  void _clear() => setState(() {
    guides.clear();
    startingPositions.clear();
    selectedId = null;
  });

  void _recenter() => setState(() {
    final index = selectedIndex;
    if (index < 0) return;
    final initial = startingPositions[guides[index].id];
    if (initial != null)
      guides[index] = initial.copyWith(type: guides[index].type);
  });

  void _changeType(GuideType type) => setState(() {
    final index = selectedIndex;
    if (index >= 0) guides[index] = guides[index].copyWith(type: type);
  });

  @override
  Widget build(BuildContext context) {
    final selected = selectedIndex >= 0 ? guides[selectedIndex] : null;
    return Scaffold(
      appBar: AppBar(title: Text(t('setComposition'))),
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
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final viewport = Size(box.maxWidth, box.maxHeight);
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onScaleStart: (details) {
                          final hit = PersonGuidePainter.guideAtPoint(
                            guides,
                            details.localFocalPoint,
                            viewport,
                          );
                          final id =
                              hit ??
                              (details.pointerCount > 1 ? selectedId : null);
                          setState(() => selectedId = id);
                          final index = selectedIndex;
                          if (index < 0) return;
                          final guide = guides[index];
                          dragOffset =
                              Offset(
                                guide.x * viewport.width,
                                guide.y * viewport.height,
                              ) -
                              details.localFocalPoint;
                          startScale = guide.scale;
                          startRotation = guide.rotation;
                        },
                        onScaleUpdate: (details) {
                          final index = selectedIndex;
                          if (index < 0) return;
                          final center = details.localFocalPoint + dragOffset;
                          setState(() {
                            guides[index] = guides[index].copyWith(
                              x: (center.dx / viewport.width).clamp(0.0, 1.0),
                              y: (center.dy / viewport.height).clamp(0.0, 1.0),
                              scale: (startScale * details.scale).clamp(
                                .5,
                                2.0,
                              ),
                              rotation: startRotation + details.rotation,
                            );
                          });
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
                                  selectedId: selectedId,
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
            Material(
              color: Theme.of(context).colorScheme.surface,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: math.min(
                        210,
                        MediaQuery.sizeOf(context).height * .25,
                      ),
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  t('personPositions'),
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                              ),
                              if (guides.isNotEmpty)
                                TextButton(
                                  onPressed: _clear,
                                  child: Text(t('reset')),
                                ),
                              TextButton.icon(
                                onPressed: _addPerson,
                                icon: const Icon(Icons.add),
                                label: Text(t('addPerson')),
                              ),
                            ],
                          ),
                          if (guides.isEmpty) ...[
                            Text(
                              t('guideHint'),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                for (var count = 1; count <= 4; count++)
                                  ActionChip(
                                    label: Text(t('people$count')),
                                    onPressed: () => _quickLayout(count),
                                  ),
                              ],
                            ),
                          ] else ...[
                            SizedBox(
                              height: 48,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  for (
                                    var index = 0;
                                    index < guides.length;
                                    index++
                                  )
                                    Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: InputChip(
                                        label: Text('${index + 1}'),
                                        selected:
                                            selectedId == guides[index].id,
                                        onPressed: () => setState(
                                          () => selectedId = guides[index].id,
                                        ),
                                        onDeleted: () =>
                                            _remove(guides[index].id),
                                        deleteButtonTooltipMessage: t('delete'),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              t('dragHint'),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (selected != null) ...[
                              Row(
                                children: [
                                  ChoiceChip(
                                    label: Text(t('fullBody')),
                                    selected: selected.type == GuideType.full,
                                    onSelected: (_) =>
                                        _changeType(GuideType.full),
                                  ),
                                  const SizedBox(width: 8),
                                  ChoiceChip(
                                    label: Text(t('upperBody')),
                                    selected: selected.type == GuideType.upper,
                                    onSelected: (_) =>
                                        _changeType(GuideType.upper),
                                  ),
                                ],
                              ),
                              OverflowBar(
                                alignment: MainAxisAlignment.end,
                                spacing: 8,
                                children: [
                                  TextButton.icon(
                                    onPressed: _recenter,
                                    icon: const Icon(Icons.my_location),
                                    label: Text(t('recenter')),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _remove(selected.id),
                                    icon: const Icon(Icons.delete_outline),
                                    label: Text(t('delete')),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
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
