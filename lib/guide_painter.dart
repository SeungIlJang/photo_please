import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'models.dart';

class GridPainter extends CustomPainter {
  const GridPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: .65)
      ..strokeWidth = 1;
    for (var i = 1; i < 3; i++) {
      canvas.drawLine(
        Offset(size.width * i / 3, 0),
        Offset(size.width * i / 3, size.height),
        paint,
      );
      canvas.drawLine(
        Offset(0, size.height * i / 3),
        Offset(size.width, size.height * i / 3),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PersonGuidePainter extends CustomPainter {
  PersonGuidePainter(this.guides, this.color);
  final List<PersonGuide> guides;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height);
    final outline = Paint()
      ..color = Colors.black.withValues(alpha: .65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final guide in guides) {
      canvas.save();
      canvas.translate(guide.x * size.width, guide.y * size.height);
      canvas.rotate(guide.rotation);
      canvas.scale(guide.scale * unit / 400);
      final count = switch (guide.type) {
        GuideType.couple => 2,
        GuideType.group3 => 3,
        GuideType.group4 => 4,
        _ => 1,
      };
      final upper = guide.type == GuideType.upper;
      for (var i = 0; i < count; i++) {
        final dx = (i - (count - 1) / 2) * (count > 2 ? 78 : 100);
        final path = Path();
        path.addOval(
          Rect.fromCircle(center: Offset(dx, upper ? -37 : -72), radius: 19),
        );
        path.moveTo(dx - 21, upper ? -14 : -48);
        path.quadraticBezierTo(dx - 35, 7, dx - 29, upper ? 50 : 47);
        path.moveTo(dx + 21, upper ? -14 : -48);
        path.quadraticBezierTo(dx + 35, 7, dx + 29, upper ? 50 : 47);
        path.moveTo(dx - 21, upper ? -14 : -48);
        path.lineTo(dx + 21, upper ? -14 : -48);
        path.moveTo(dx - 21, upper ? 48 : 35);
        path.lineTo(dx + 21, upper ? 48 : 35);
        if (!upper) {
          path.moveTo(dx - 18, 36);
          path.lineTo(dx - 16, 92);
          path.moveTo(dx + 18, 36);
          path.lineTo(dx + 16, 92);
        }
        canvas.drawPath(path, outline);
        canvas.drawPath(path, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant PersonGuidePainter old) =>
      old.guides != guides || old.color != color;
}
