import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:photo_please/photo_filters.dart';

void main() {
  final image = img.Image(width: 40, height: 30);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      image.setPixelRgb(x, y, 105 + x, 115 + y, 125);
    }
  }
  final source = Uint8List.fromList(img.encodeJpg(image, quality: 95));

  test('zero strength matches original and input bytes stay unchanged', () {
    final copy = Uint8List.fromList(source);
    final original = renderFilterBytes(source, PhotoFilterPreset.original, 0);
    final zero = renderFilterBytes(source, PhotoFilterPreset.bright, 0);
    expect(zero, orderedEquals(original));
    expect(source, orderedEquals(copy));
  });

  test('bright preset changes pixels without changing export dimensions', () {
    final original = img.decodeJpg(
      renderFilterBytes(source, PhotoFilterPreset.original, 0),
    )!;
    final bright = img.decodeJpg(
      renderFilterBytes(source, PhotoFilterPreset.bright, 1),
    )!;
    expect(bright.width, original.width);
    expect(bright.height, original.height);
    expect(bright.getPixel(20, 15).r, greaterThan(original.getPixel(20, 15).r));
  });

  test('preview limits size while keeping the same aspect ratio', () {
    final preview = img.decodeJpg(
      renderFilterBytes(
        source,
        PhotoFilterPreset.film,
        .7,
        maxDimension: 20,
        quality: 90,
      ),
    )!;
    expect(preview.width, 20);
    expect(preview.height, 15);
  });

  test('every named preset produces a distinct image at full strength', () {
    final original = renderFilterBytes(source, PhotoFilterPreset.original, 0);
    for (final preset in PhotoFilterPreset.values.where(
      (value) => value != PhotoFilterPreset.original,
    )) {
      final filtered = renderFilterBytes(source, preset, 1);
      expect(filtered, isNot(orderedEquals(original)), reason: preset.name);
    }
  });
}
