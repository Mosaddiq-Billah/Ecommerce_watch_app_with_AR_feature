import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The LAMHA mark: a golden infinity loop whose right eye carries a tiny
/// clock — timeless moments. Drawn procedurally so it stays crisp at any
/// size and matches the shifting antique-to-champagne gold of the brand.
class LamhaLogo extends StatelessWidget {
  final double width;
  const LamhaLogo({super.key, this.width = 220});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, width * 0.5),
      painter: _LamhaLogoPainter(),
    );
  }
}

class _LamhaLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final a = size.width * 0.46; // lemniscate half-span
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.030
      ..strokeCap = StrokeCap.round
      ..shader = CvColors.goldSweep.createShader(Offset.zero & size);

    // Infinity: lemniscate of Bernoulli, sampled smooth.
    final path = Path();
    const n = 160;
    for (int i = 0; i <= n; i++) {
      final t = 2 * math.pi * i / n;
      final s2 = 1 + math.sin(t) * math.sin(t);
      final x = a * math.cos(t) / s2;
      final y = a * math.sin(t) * math.cos(t) / s2 * 1.25;
      final p = Offset(c.dx + x, c.dy + y);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, stroke);

    // The clock in the right eye.
    final pivot = Offset(c.dx + a * 0.60, c.dy);
    final hub = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.022
      ..shader = stroke.shader;
    canvas.drawCircle(pivot, size.width * 0.035, hub);

    final hand = Paint()
      ..strokeWidth = size.width * 0.022
      ..strokeCap = StrokeCap.round
      ..shader = stroke.shader;
    // Minute hand toward 1 o'clock, with a small arrowhead.
    final mAng = -math.pi / 3.2;
    final mLen = size.width * 0.17;
    final hubR = size.width * 0.035;
    final mStart = pivot + Offset(math.cos(mAng), math.sin(mAng)) * hubR;
    final mEnd = pivot + Offset(math.cos(mAng), math.sin(mAng)) * mLen;
    canvas.drawLine(mStart, mEnd, hand);
    for (final side in [0.72, -0.72]) {
      final barb = mEnd -
          Offset(math.cos(mAng + side), math.sin(mAng + side)) *
              (size.width * 0.045);
      canvas.drawLine(mEnd, barb, hand);
    }
    // Hour hand toward 8 o'clock.
    const hAng = math.pi * 0.86;
    final hStart = pivot + Offset(math.cos(hAng), math.sin(hAng)) * hubR;
    final hEnd = pivot +
        Offset(math.cos(hAng), math.sin(hAng)) * (size.width * 0.105);
    canvas.drawLine(hStart, hEnd, hand);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
