import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_please/guide_painter.dart';
import 'package:photo_please/models.dart';

void main() {
  test('each person can be hit independently', () {
    const guides = [
      PersonGuide(id: 'left', type: GuideType.full, x: .3, y: .55),
      PersonGuide(id: 'right', type: GuideType.full, x: .7, y: .55),
    ];
    const viewport = Size(400, 500);
    expect(
      PersonGuidePainter.guideAtPoint(guides, const Offset(120, 275), viewport),
      'left',
    );
    expect(
      PersonGuidePainter.guideAtPoint(guides, const Offset(280, 275), viewport),
      'right',
    );
  });

  test('painter sees a moved guide even when the source list is reused', () {
    final guides = [const PersonGuide(id: 'one', type: GuideType.full, x: .3)];
    final before = PersonGuidePainter(guides, Colors.white);
    guides[0] = guides[0].copyWith(x: .7);
    final after = PersonGuidePainter(guides, Colors.white);
    expect(after.shouldRepaint(before), isTrue);
  });
}
