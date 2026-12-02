import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum PhotoFilterPreset { original, bright, natural, film, cool }

/// These subtle presets are global color adjustments. They do not detect or
/// change faces, and never alter the camera's original capture file.
img.Image applyPhotoFilter(
  img.Image source,
  PhotoFilterPreset preset,
  double strength,
) {
  final amount = strength.clamp(0.0, 1.0);
  if (preset == PhotoFilterPreset.original || amount == 0) return source;

  switch (preset) {
    case PhotoFilterPreset.original:
      return source;
    case PhotoFilterPreset.bright:
      img.adjustColor(
        source,
        brightness: 1 + .08 * amount,
        contrast: 1 - .02 * amount,
        saturation: 1 + .03 * amount,
        gamma: 1 - .04 * amount,
      );
      img.colorOffset(source, red: 4 * amount, blue: -2 * amount);
    case PhotoFilterPreset.natural:
      img.adjustColor(
        source,
        brightness: 1 + .02 * amount,
        contrast: 1 + .03 * amount,
        saturation: 1 + .02 * amount,
      );
    case PhotoFilterPreset.film:
      img.adjustColor(
        source,
        brightness: 1 + .02 * amount,
        contrast: 1 - .08 * amount,
        saturation: 1 - .08 * amount,
        gamma: 1 - .02 * amount,
      );
      img.colorOffset(
        source,
        red: 8 * amount,
        green: 2 * amount,
        blue: -5 * amount,
      );
    case PhotoFilterPreset.cool:
      img.adjustColor(
        source,
        brightness: 1 + .03 * amount,
        contrast: 1 + .05 * amount,
        saturation: 1 + .06 * amount,
      );
      img.colorOffset(source, red: -3 * amount, blue: 6 * amount);
  }
  return source;
}

img.Image _decodeOrThrow(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('Unsupported image format');
  return img.bakeOrientation(decoded);
}

/// Center-crops an upright capture to the composition frame shown in the
/// camera (3:4 portrait, 4:3 landscape), matching the preview's cover crop.
img.Image cropToCompositionFrame(img.Image source) {
  final target = source.height >= source.width ? 3 / 4 : 4 / 3;
  var width = source.width;
  var height = source.height;
  if (width / height > target) {
    width = (height * target).round();
  } else {
    height = (width / target).round();
  }
  if (width == source.width && height == source.height) return source;
  return img.copyCrop(
    source,
    x: (source.width - width) ~/ 2,
    y: (source.height - height) ~/ 2,
    width: width,
    height: height,
  );
}

/// All rendered previews and exports use [applyPhotoFilter]. Only the JPEG
/// encoding quality and preview resolution differ.
Uint8List renderFilterBytes(
  Uint8List source,
  PhotoFilterPreset preset,
  double strength, {
  int? maxDimension,
  int quality = 95,
}) {
  var image = _decodeOrThrow(source);
  if (maxDimension != null) {
    final longest = math.max(image.width, image.height);
    if (longest > maxDimension) {
      final ratio = maxDimension / longest;
      image = img.copyResize(
        image,
        width: (image.width * ratio).round(),
        height: (image.height * ratio).round(),
      );
    }
  }
  applyPhotoFilter(image, preset, strength);
  return img.encodeJpg(image, quality: quality);
}

class PhotoFilterProcessor {
  /// Rewrites the capture at [path] so it contains only the composition
  /// frame, optionally flipped left-to-right. Files that need neither change
  /// are left untouched.
  static Future<void> cropToComposition(String path, {bool mirror = false}) =>
      Isolate.run(() async {
        final file = File(path);
        final image = _decodeOrThrow(await file.readAsBytes());
        var result = cropToCompositionFrame(image);
        if (!mirror && identical(result, image)) return;
        if (mirror) result = img.flipHorizontal(result);
        await file.writeAsBytes(
          img.encodeJpg(result, quality: 95),
          flush: true,
        );
      });

  static Future<Uint8List> preparePreview(String path) => Isolate.run(() async {
    final source = await File(path).readAsBytes();
    return renderFilterBytes(
      source,
      PhotoFilterPreset.original,
      0,
      maxDimension: 1600,
      quality: 90,
    );
  });

  static Future<Uint8List> preview(
    Uint8List base,
    PhotoFilterPreset preset,
    double strength,
  ) =>
      Isolate.run(() => renderFilterBytes(base, preset, strength, quality: 90));

  static Future<String> export(
    String sourcePath,
    PhotoFilterPreset preset,
    double strength,
  ) async {
    final dir = await getTemporaryDirectory();
    final outputPath =
        '${dir.path}/photo_please_filter_${DateTime.now().microsecondsSinceEpoch}.jpg';
    try {
      await Isolate.run(() async {
        final source = await File(sourcePath).readAsBytes();
        final result = renderFilterBytes(source, preset, strength);
        await File(outputPath).writeAsBytes(result, flush: true);
      });
    } catch (_) {
      final output = File(outputPath);
      if (await output.exists()) await output.delete();
      rethrow;
    }
    return outputPath;
  }
}
