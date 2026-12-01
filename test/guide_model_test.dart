import 'package:flutter_test/flutter_test.dart';
import 'package:photo_please/models.dart';

void main() {
  test(
    'guide copy preserves identity and independent normalized coordinates',
    () {
      const original = PersonGuide(
        id: 'one',
        type: GuideType.full,
        x: .25,
        y: .75,
      );
      final moved = original.copyWith(x: .5, scale: 1.5);
      expect(moved.id, 'one');
      expect(moved.x, .5);
      expect(moved.y, .75);
      expect(moved.scale, 1.5);
      expect(original.x, .25);
    },
  );
}
