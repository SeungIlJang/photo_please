import 'dart:math' as math;

import 'package:flutter/foundation.dart';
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
  PersonGuidePainter(List<PersonGuide> guides, this.color, {this.selectedId})
    : guides = List<PersonGuide>.unmodifiable(guides);

  final List<PersonGuide> guides;
  final Color color;
  final String? selectedId;

  static String? guideAtPoint(
    List<PersonGuide> guides,
    Offset point,
    Size viewport,
  ) {
    final unit = math.min(viewport.width, viewport.height) / 400;
    for (final guide in guides.reversed) {
      final factor = unit * guide.scale;
      final offset =
          point - Offset(guide.x * viewport.width, guide.y * viewport.height);
      final cosA = math.cos(-guide.rotation);
      final sinA = math.sin(-guide.rotation);
      final x = (offset.dx * cosA - offset.dy * sinA) / factor;
      final y = (offset.dx * sinA + offset.dy * cosA) / factor;
      final halfHeight = guide.type == GuideType.upper ? 60.0 : 92.0;
      final padding = 16 / factor;
      if (x.abs() <= 42 + padding && y.abs() <= halfHeight + padding) {
        return guide.id;
      }
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height);
    for (var index = 0; index < guides.length; index++) {
      final guide = guides[index];
      final activeColor = guide.id == selectedId
          ? const Color(0xffffb703)
          : color;
      final halfHeight = guide.type == GuideType.upper ? 60.0 : 92.0;
      final top = -halfHeight;
      final bottom = halfHeight;

      canvas.save();
      canvas.translate(guide.x * size.width, guide.y * size.height);
      canvas.rotate(guide.rotation);
      canvas.scale(guide.scale * unit / 400);

      final area = Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(-42, top, 42, bottom),
            const Radius.circular(20),
          ),
        );
      canvas.drawPath(
        area,
        Paint()..color = activeColor.withValues(alpha: .10),
      );
      _drawDashed(
        canvas,
        area,
        Paint()
          ..color = Colors.black.withValues(alpha: .8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
      _drawDashed(
        canvas,
        area,
        Paint()
          ..color = activeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );

      final head = Offset(0, top + 30);
      canvas.drawCircle(
        head,
        11,
        Paint()..color = Colors.black.withValues(alpha: .8),
      );
      canvas.drawCircle(head, 8, Paint()..color = activeColor);
      canvas.drawLine(
        Offset(-16, bottom - 16),
        Offset(16, bottom - 16),
        Paint()
          ..color = Colors.black.withValues(alpha: .8)
          ..strokeWidth = 6,
      );
      canvas.drawLine(
        Offset(-16, bottom - 16),
        Offset(16, bottom - 16),
        Paint()
          ..color = activeColor
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3,
      );

      final badgeCenter = Offset(42, top + 4);
      canvas.drawCircle(
        badgeCenter,
        17,
        Paint()..color = Colors.black.withValues(alpha: .85),
      );
      canvas.drawCircle(badgeCenter, 14, Paint()..color = activeColor);
      final label = TextPainter(
        text: TextSpan(
          text: '${index + 1}',
          style: const TextStyle(
            color: Colors.black,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        badgeCenter - Offset(label.width / 2, label.height / 2),
      );
      canvas.restore();
    }
  }

  void _drawDashed(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      for (double distance = 0; distance < metric.length; distance += 12) {
        canvas.drawPath(
          metric.extractPath(distance, math.min(distance + 7, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant PersonGuidePainter old) =>
      !listEquals(old.guides, guides) ||
      old.color != color ||
      old.selectedId != selectedId;
}
