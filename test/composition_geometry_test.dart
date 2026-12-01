import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_please/composition_geometry.dart';

void main() {
  test('composition frame uses 4:3 in both orientations', () {
    expect(compositionAspect(portrait: true), .75);
    expect(compositionAspect(portrait: false), closeTo(1.333333, .000001));
  });

  test('center crop maps a viewport edge inside a wider camera source', () {
    const viewport = Size(300, 400);
    const source = Size(400, 400);
    expect(coverPointToSource(const Offset(0, 200), viewport, source).dx, .125);
    expect(
      coverPointToSource(const Offset(150, 200), viewport, source),
      const Offset(.5, .5),
    );
    expect(
      coverPointToSource(const Offset(300, 200), viewport, source).dx,
      .875,
    );
  });

  test('center crop maps a viewport edge inside a taller camera source', () {
    const viewport = Size(400, 300);
    const source = Size(400, 400);
    expect(coverPointToSource(const Offset(200, 0), viewport, source).dy, .125);
    expect(
      coverPointToSource(const Offset(200, 300), viewport, source).dy,
      .875,
    );
  });
}
