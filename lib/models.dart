import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

enum GuideType { full, upper }

class PersonGuide {
  const PersonGuide({
    required this.id,
    required this.type,
    this.x = .5,
    this.y = .5,
    this.scale = 1,
    this.rotation = 0,
  });
  final String id;
  final GuideType type;
  final double x, y, scale, rotation;

  PersonGuide copyWith({
    GuideType? type,
    double? x,
    double? y,
    double? scale,
    double? rotation,
  }) => PersonGuide(
    id: id,
    type: type ?? this.type,
    x: x ?? this.x,
    y: y ?? this.y,
    scale: scale ?? this.scale,
    rotation: rotation ?? this.rotation,
  );
}

class ReferencePhoto {
  const ReferencePhoto(this.path, this.width, this.height, {this.lens});
  final String path;
  final int width, height;
  final CameraLensDirection? lens;
  double get aspect => width / height;
}

/// Photo saves: given on first launch, per rewarded ad, and when no ad could
/// be loaded while none are left.
const freeCredits = 10;
const rewardCredits = 10;
const fallbackCredits = 3;

class AppSettings extends ChangeNotifier {
  String language = 'system';
  double opacity = .4;
  bool grid = false;
  bool level = false;
  bool tutorialDone = false;
  int credits = freeCredits;
  Color guideColor = Colors.white;

  void update({
    String? language,
    double? opacity,
    bool? grid,
    bool? level,
    bool? tutorialDone,
    int? credits,
    Color? guideColor,
  }) {
    this.language = language ?? this.language;
    this.opacity = opacity ?? this.opacity;
    this.grid = grid ?? this.grid;
    this.level = level ?? this.level;
    this.tutorialDone = tutorialDone ?? this.tutorialDone;
    this.credits = credits ?? this.credits;
    this.guideColor = guideColor ?? this.guideColor;
    notifyListeners();
  }
}
