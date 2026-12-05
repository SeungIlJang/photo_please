// Entry point for App Store screenshots on the iOS Simulator, which has no
// camera. It swaps the camera plugin for a fake that paints a sample scene and
// opens the real screens directly. Never ship a build made from this file.
//
// Build:  flutter build ios --simulator --debug -t tool/screenshot_main.dart \
//           --dart-define=SHOT_FILE=/path/to/shot.txt
// Before each launch, write home, overlay, editor or result into that file.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

// ignore: depend_on_referenced_packages
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_please/camera_screen.dart';
import 'package:photo_please/guide_editor.dart';
import 'package:photo_please/main.dart';
import 'package:photo_please/models.dart';
import 'package:photo_please/result_screen.dart';
import 'package:photo_please/services.dart';

/// A beach at sunset with people standing at [people] (0..1 across the frame).
class ScenePainter extends CustomPainter {
  const ScenePainter({this.people = const [], this.shift = 0});
  final List<double> people;
  final double shift;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final dx = shift * w;
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * .56),
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h * .56), const [
          Color(0xff3f6fb5),
          Color(0xff8fa8d6),
          Color(0xfff6b98a),
          Color(0xffffd9a0),
        ], const [0, .45, .85, 1]),
    );
    final sun = Offset(w * .72 + dx, h * .47);
    canvas.drawCircle(
      sun,
      w * .34,
      Paint()
        ..shader = ui.Gradient.radial(sun, w * .34, const [
          Color(0xaaffe9b8),
          Color(0x00ffe9b8),
        ]),
    );
    canvas.drawCircle(sun, w * .06, Paint()..color = const Color(0xfffff3d6));
    for (final (x, y, r) in [(.2, .14, .09), (.34, .17, .07), (.82, .1, .08)]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * x + dx * .5, h * y),
          width: w * r * 3,
          height: w * r * .7,
        ),
        Paint()..color = const Color(0x66ffffff),
      );
    }
    Path hill(double x0, double peak, double x1, double top) => Path()
      ..moveTo(w * x0 + dx, h * .56)
      ..quadraticBezierTo(w * peak + dx, h * top, w * x1 + dx, h * .56)
      ..close();
    canvas.drawPath(
      hill(-.3, .12, .6, .36),
      Paint()..color = const Color(0xff6f86b0),
    );
    canvas.drawPath(
      hill(.25, .5, .8, .44),
      Paint()..color = const Color(0xff8799bd),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * .56, w, h * .12),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, h * .56),
          Offset(0, h * .68),
          const [Color(0xffe9b88f), Color(0xff4e86b4)],
        ),
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(sun.dx, h * .6),
        width: w * .1,
        height: h * .08,
      ),
      Paint()
        ..color = const Color(0x55fff3d6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * .67, w, h * .33),
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, h * .67), Offset(0, h), const [
          Color(0xfff0d3a8),
          Color(0xffd9b382),
        ]),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, h * .665)
        ..quadraticBezierTo(w * .3, h * .685, w * .55, h * .668)
        ..quadraticBezierTo(w * .8, h * .655, w, h * .675)
        ..lineTo(w, h * .69)
        ..quadraticBezierTo(w * .8, h * .672, w * .55, h * .684)
        ..quadraticBezierTo(w * .3, h * .7, 0, h * .682)
        ..close(),
      Paint()..color = const Color(0xccffffff),
    );
    const shirts = [Color(0xffff6b35), Color(0xff2f6f73), Color(0xffe7c14b)];
    for (var i = 0; i < people.length; i++) {
      _person(canvas, Offset(w * people[i] + dx, h * .56), w, shirts[i % 3]);
    }
  }

  void _person(Canvas canvas, Offset center, double w, Color shirt) {
    final u = w / 400; // Same unit as the app's person guide.
    final skin = Paint()..color = const Color(0xffe8b594);
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(18 * u, 92 * u),
        width: 120 * u,
        height: 16 * u,
      ),
      Paint()
        ..color = const Color(0x33000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    final legs = Paint()
      ..color = const Color(0xff2c3345)
      ..strokeWidth = 17 * u
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      center + Offset(-11 * u, 14 * u),
      center + Offset(-13 * u, 84 * u),
      legs,
    );
    canvas.drawLine(
      center + Offset(11 * u, 14 * u),
      center + Offset(14 * u, 84 * u),
      legs,
    );
    final arms = Paint()
      ..color = skin.color
      ..strokeWidth = 11 * u
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      center + Offset(-27 * u, -48 * u),
      center + Offset(-36 * u, 6 * u),
      arms,
    );
    canvas.drawLine(
      center + Offset(27 * u, -48 * u),
      center + Offset(36 * u, 6 * u),
      arms,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          center.dx - 27 * u,
          center.dy - 58 * u,
          center.dx + 27 * u,
          center.dy + 22 * u,
        ),
        Radius.circular(16 * u),
      ),
      Paint()..color = shirt,
    );
    canvas.drawCircle(center + Offset(0, -74 * u), 17 * u, skin);
    canvas.drawArc(
      Rect.fromCircle(center: center + Offset(0, -76 * u), radius: 18 * u),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xff3b2a25),
    );
  }

  @override
  bool shouldRepaint(ScenePainter old) =>
      old.people != people || old.shift != shift;
}

const _sceneSize = Size(1500, 2000);

Future<String> _writeScene(String name, ScenePainter painter) async {
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), _sceneSize);
  final image = await recorder.endRecording().toImage(
    _sceneSize.width.toInt(),
    _sceneSize.height.toInt(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/photo_please_shot_$name.png');
  await file.writeAsBytes(bytes!.buffer.asUint8List(), flush: true);
  return file.path;
}

/// Stands in for the device camera: one back camera whose preview is a scene.
class FakeCamera extends CameraPlatform {
  FakeCamera(this.preview, this.capturePath);
  final ScenePainter preview;
  final String capturePath;
  final _initialized = StreamController<CameraInitializedEvent>.broadcast();
  static Stream<T> _never<T>() => StreamController<T>.broadcast().stream;

  @override
  Future<List<CameraDescription>> availableCameras() async => const [
    CameraDescription(
      name: 'fake',
      lensDirection: CameraLensDirection.back,
      sensorOrientation: 90,
    ),
  ];
  @override
  Future<int> createCamera(
    CameraDescription cameraDescription,
    ResolutionPreset? resolutionPreset, {
    bool enableAudio = false,
  }) async => 1;
  @override
  Future<int> createCameraWithSettings(
    CameraDescription cameraDescription,
    MediaSettings mediaSettings,
  ) async => 1;
  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {
    _initialized.add(
      CameraInitializedEvent(
        cameraId,
        _sceneSize.height,
        _sceneSize.width,
        ExposureMode.auto,
        true,
        FocusMode.auto,
        true,
      ),
    );
  }

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      _initialized.stream;
  @override
  Stream<CameraResolutionChangedEvent> onCameraResolutionChanged(int id) =>
      _never();
  @override
  Stream<CameraClosingEvent> onCameraClosing(int cameraId) => _never();
  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) => _never();
  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      _never();
  @override
  Future<void> lockCaptureOrientation(int id, DeviceOrientation o) async {}
  @override
  Future<void> unlockCaptureOrientation(int cameraId) async {}
  @override
  Future<XFile> takePicture(int cameraId) async {
    final copy = '${capturePath}_capture.png';
    await File(capturePath).copy(copy);
    return XFile(copy);
  }

  @override
  Future<void> setFlashMode(int cameraId, FlashMode mode) async {}
  @override
  Future<void> setExposureMode(int cameraId, ExposureMode mode) async {}
  @override
  Future<void> setExposurePoint(int cameraId, math.Point<double>? p) async {}
  @override
  Future<void> setFocusMode(int cameraId, FocusMode mode) async {}
  @override
  Future<void> setFocusPoint(int cameraId, math.Point<double>? p) async {}
  @override
  Future<double> getMinExposureOffset(int cameraId) async => 0;
  @override
  Future<double> getMaxExposureOffset(int cameraId) async => 0;
  @override
  Future<double> getExposureOffsetStepSize(int cameraId) async => 0;
  @override
  Future<double> getMinZoomLevel(int cameraId) async => 1;
  @override
  Future<double> getMaxZoomLevel(int cameraId) async => 5;
  @override
  Future<void> setZoomLevel(int cameraId, double zoom) async {}
  @override
  Future<void> pausePreview(int cameraId) async {}
  @override
  Future<void> resumePreview(int cameraId) async {}
  @override
  Widget buildPreview(int cameraId) =>
      SizedBox.expand(child: CustomPaint(painter: preview));
  @override
  Future<void> dispose(int cameraId) async {}
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // The simulator shares the Mac's file system, so the screen to open is read
  // from a file: it can change between launches without a rebuild.
  const shotFile = String.fromEnvironment('SHOT_FILE');
  final shot = shotFile.isNotEmpty && File(shotFile).existsSync()
      ? File(shotFile).readAsStringSync().trim()
      : 'home';
  final settings = AppSettings()
    ..update(language: 'ko', tutorialDone: true, opacity: .45);
  final storage = AppStorage();
  final strings = await AppStrings.load('ko');

  const solo = [.5];
  const pair = [.35, .65];
  final empty = await _writeScene('empty', const ScenePainter());
  final matched = await _writeScene('solo', const ScenePainter(people: solo));
  CameraPlatform.instance = FakeCamera(
    shot == 'editor'
        ? const ScenePainter(people: pair)
        : const ScenePainter(people: [.6], shift: .035),
    shot == 'editor' ? empty : matched,
  );

  final Widget home = switch (shot) {
    'overlay' => CameraScreen(
      reference: await readReference(matched),
      strings: strings,
      settings: settings,
      storage: storage,
    ),
    'editor' => GuideEditorScreen(
      reference: await readReference(empty),
      strings: strings,
      settings: settings,
      storage: storage,
    ),
    'result' => PhotoResultScreen(
      path: matched,
      reference: await readReference(matched),
      guides: const [],
      strings: strings,
      settings: settings,
      storage: storage,
    ),
    _ => HomeScreen(strings: strings, settings: settings, storage: storage),
  };
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xffff6b35),
        scaffoldBackgroundColor: const Color(0xfff8f9fa),
      ),
      home: home,
    ),
  );
}
