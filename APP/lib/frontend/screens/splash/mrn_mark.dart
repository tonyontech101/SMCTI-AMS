import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

// MRN artwork and brush route shared with WEB/admin/src/components/Logo.tsx.
class MrnMarkPainter extends CustomPainter {
  MrnMarkPainter(this.intro) : super(repaint: intro);

  final Animation<double> intro;
  static final _lobes = [
    Path()
      ..moveTo(130, 825)
      ..cubicTo(150, 730, 190, 570, 230, 480)
      ..cubicTo(300, 360, 700, 120, 900, 92)
      ..cubicTo(960, 85, 975, 120, 968, 160)
      ..cubicTo(960, 210, 935, 270, 917, 326)
      ..lineTo(865, 345)
      ..cubicTo(600, 430, 350, 640, 130, 825)
      ..close(),
    Path()
      ..moveTo(917, 326)
      ..cubicTo(1000, 280, 1150, 220, 1240, 217)
      ..cubicTo(1280, 220, 1280, 250, 1268, 290)
      ..cubicTo(1255, 340, 1230, 395, 1214, 438)
      ..lineTo(1145, 460)
      ..cubicTo(950, 515, 780, 640, 660, 722)
      ..cubicTo(625, 745, 600, 735, 600, 695)
      ..cubicTo(610, 600, 650, 520, 700, 470)
      ..cubicTo(770, 400, 840, 370, 865, 345)
      ..close(),
    Path()
      ..moveTo(1214, 438)
      ..cubicTo(1350, 385, 1550, 360, 1693, 366)
      ..cubicTo(1500, 410, 1320, 500, 1180, 600)
      ..cubicTo(1100, 655, 1040, 715, 1000, 735)
      ..cubicTo(960, 745, 955, 710, 960, 685)
      ..cubicTo(975, 640, 1000, 580, 1030, 545)
      ..cubicTo(1070, 500, 1110, 480, 1145, 460)
      ..close(),
  ];
  static final List<PathMetric> _brush = <Path>[
    Path()
      ..moveTo(130, 830)
      ..cubicTo(220, 560, 540, 230, 935, 135),
    Path()
      ..moveTo(935, 135)
      ..cubicTo(975, 160, 930, 250, 880, 345)
      ..cubicTo(820, 480, 660, 560, 620, 715),
    Path()
      ..moveTo(620, 715)
      ..cubicTo(690, 580, 900, 350, 1240, 260),
    Path()
      ..moveTo(1240, 260)
      ..cubicTo(1285, 270, 1250, 350, 1195, 445)
      ..cubicTo(1120, 580, 990, 640, 975, 745),
    Path()
      ..moveTo(975, 745)
      ..cubicTo(1010, 580, 1200, 390, 1700, 362),
  ].map((leg) => leg.computeMetrics().first).toList();
  static final _length = _brush.fold<double>(0, (sum, leg) => sum + leg.length);
  // A separate clip for each lobe keeps the wide brush off the next stroke.
  static const _masks = [
    [(0, 370.0), (1, 370.0)],
    [(1, 200.0), (2, 370.0), (3, 370.0)],
    [(3, 200.0), (4, 230.0)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = intro.value;
    final write = (t * 3900 / 2100).clamp(0.0, 1.0);
    if (write == 0) return;
    canvas.save();
    final zoom = .9 + .1 * Curves.easeOut.transform(write);
    canvas.translate(size.width * (1 - zoom) / 2, size.height * (1 - zoom) / 2);
    canvas.scale(size.width / 1610 * zoom, size.height / 780 * zoom);
    canvas.translate(-110, -70);
    final paint = Paint()..color = Colors.white;
    if (write < 1) {
      var remaining = _length * (.5 - math.cos(math.pi * write) / 2);
      final painted = <Path?>[];
      for (final leg in _brush) {
        painted.add(
          remaining <= 0
              ? null
              : leg.extractPath(0, math.min(remaining, leg.length)),
        );
        remaining -= leg.length;
      }
      paint.style = PaintingStyle.stroke;
      paint.strokeCap = StrokeCap.round;
      for (var i = 0; i < _lobes.length; i++) {
        canvas.save();
        canvas.clipPath(_lobes[i]);
        for (final (leg, width) in _masks[i]) {
          final segment = painted[leg];
          if (segment != null) {
            canvas.drawPath(segment, paint..strokeWidth = width);
          }
        }
        canvas.restore();
      }
    } else {
      final glint = (t * 3900 - 2200) / 1000;
      if (glint > 0 && glint < 1) {
        final x = -420 + 2400 * glint;
        paint.shader = const LinearGradient(
          colors: [Colors.white, Color(0xffc9dcff), Colors.white],
        ).createShader(Rect.fromLTWH(x, 70, 400, 780));
      }
      for (final lobe in _lobes) {
        canvas.drawPath(lobe, paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(MrnMarkPainter oldDelegate) => oldDelegate.intro != intro;
}
