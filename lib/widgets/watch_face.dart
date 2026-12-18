import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/watch.dart';

/// Procedurally rendered timepiece. Every product in ChronoVault is drawn
/// live — case, bezel, dial, indices and real ticking hands — from its
/// [WatchStyle] DNA. No stock photos, works offline, scales to any size.
class WatchFace extends StatefulWidget {
  final WatchStyle style;
  final double size;
  final bool ticking;
  final bool showStrap;

  const WatchFace({
    super.key,
    required this.style,
    this.size = 160,
    this.ticking = true,
    this.showStrap = true,
  });

  @override
  State<WatchFace> createState() => _WatchFaceState();
}

class _WatchFaceState extends State<WatchFace> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.ticking) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _now = DateTime.now());
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size(widget.size, widget.size * (widget.showStrap ? 1.45 : 1)),
        painter: _WatchPainter(
          style: widget.style,
          time: widget.ticking ? _now : DateTime(2026, 1, 1, 10, 9, 36),
          showStrap: widget.showStrap,
        ),
      ),
    );
  }
}

class _WatchPainter extends CustomPainter {
  final WatchStyle style;
  final DateTime time;
  final bool showStrap;

  _WatchPainter({
    required this.style,
    required this.time,
    required this.showStrap,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.46;
    final center = Offset(cx, cy);

    if (showStrap) _drawStrap(canvas, size, center, r);
    _drawLugsAndCrown(canvas, center, r);
    _drawCase(canvas, center, r);
    _drawBezel(canvas, center, r);
    _drawDial(canvas, center, r);
    _drawIndices(canvas, center, r);
    if (style.hasSubdials) _drawSubdials(canvas, center, r);
    if (style.hasDate) _drawDateWindow(canvas, center, r);
    _drawHands(canvas, center, r);
    _drawCrystalGlare(canvas, center, r);
  }

  // ---------- strap ----------
  void _drawStrap(Canvas canvas, Size size, Offset c, double r) {
    final w = r * 0.62;
    final darker =
        Color.lerp(style.strapColor, Colors.black, 0.35) ?? style.strapColor;

    RRect band(double top, double bottom) => RRect.fromRectAndRadius(
          Rect.fromLTRB(c.dx - w / 2, top, c.dx + w / 2, bottom),
          Radius.circular(w * 0.22),
        );

    final topBand = band(0, c.dy - r * 0.78);
    final bottomBand = band(c.dy + r * 0.78, size.height);

    if (style.strapType == StrapType.metal) {
      // Bracelet: stacked links above and below the case.
      final linkH = r * 0.2;
      final light = Color.lerp(style.strapColor, Colors.white, 0.35)!;
      void link(double centerY) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(c.dx, centerY), width: w, height: linkH * 0.86),
          Radius.circular(linkH * 0.25),
        );
        canvas.drawRRect(
          rect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [light, style.strapColor, darker],
            ).createShader(rect.outerRect),
        );
      }

      for (double y = c.dy - r * 0.9; y > -linkH; y -= linkH) {
        link(y);
      }
      for (double y = c.dy + r * 0.9; y < size.height + linkH; y += linkH) {
        link(y);
      }
      return;
    }

    for (final band in [topBand, bottomBand]) {
      canvas.drawRRect(
        band,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [darker, style.strapColor, darker],
          ).createShader(band.outerRect),
      );
      // Stitching / texture
      if (style.strapType == StrapType.leather) {
        final stitch = Paint()
          ..color = Colors.white.withValues(alpha: 0.35)
          ..strokeWidth = 1
          ..style = PaintingStyle.stroke;
        final inset = w * 0.12;
        canvas.drawLine(
          Offset(c.dx - w / 2 + inset, band.top + 4),
          Offset(c.dx - w / 2 + inset, band.bottom - 4),
          stitch,
        );
        canvas.drawLine(
          Offset(c.dx + w / 2 - inset, band.top + 4),
          Offset(c.dx + w / 2 - inset, band.bottom - 4),
          stitch,
        );
      } else if (style.strapType == StrapType.nato) {
        final stripe = Paint()..color = Colors.white.withValues(alpha: 0.18);
        canvas.drawRect(
          Rect.fromLTRB(c.dx - w * 0.14, band.top, c.dx + w * 0.14,
              band.bottom),
          stripe,
        );
      } else if (style.strapType == StrapType.rubber) {
        final groove = Paint()
          ..color = Colors.black.withValues(alpha: 0.3)
          ..strokeWidth = 1.2;
        final count = ((band.bottom - band.top) / 7).floor();
        for (int i = 1; i < count; i++) {
          final y = band.top + i * 7.0;
          canvas.drawLine(Offset(c.dx - w / 2 + 3, y),
              Offset(c.dx + w / 2 - 3, y), groove);
        }
      }
    }
  }

  void _drawLugsAndCrown(Canvas canvas, Offset c, double r) {
    final metal = Paint()
      ..shader = LinearGradient(
        colors: [style.caseColorLight, style.caseColorDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: c, radius: r));

    // Crown at 3 o'clock.
    final crownRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: Offset(c.dx + r * 1.02, c.dy),
          width: r * 0.16,
          height: r * 0.22),
      Radius.circular(r * 0.05),
    );
    canvas.drawRRect(crownRect, metal);
    final knurl = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    for (int i = -2; i <= 2; i++) {
      final y = c.dy + i * r * 0.045;
      canvas.drawLine(Offset(c.dx + r * 0.96, y), Offset(c.dx + r * 1.08, y),
          knurl);
    }

    // Lugs for round cases (cushion/tonneau integrate them).
    if (style.caseShape == CaseShape.round) {
      for (final sy in [-1, 1]) {
        for (final sx in [-1, 1]) {
          final lug = RRect.fromRectAndRadius(
            Rect.fromCenter(
              center:
                  Offset(c.dx + sx * r * 0.52, c.dy + sy * r * 0.92),
              width: r * 0.22,
              height: r * 0.42,
            ),
            Radius.circular(r * 0.08),
          );
          canvas.drawRRect(lug, metal);
        }
      }
    }
  }

  Path _casePath(Offset c, double r) {
    switch (style.caseShape) {
      case CaseShape.round:
        return Path()..addOval(Rect.fromCircle(center: c, radius: r));
      case CaseShape.cushion:
        return Path()
          ..addRRect(RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: r * 2, height: r * 2),
            Radius.circular(r * 0.55),
          ));
      case CaseShape.tonneau:
        return Path()
          ..addRRect(RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: r * 1.72, height: r * 2.1),
            Radius.circular(r * 0.62),
          ));
    }
  }

  void _drawCase(Canvas canvas, Offset c, double r) {
    final path = _casePath(c, r);
    canvas.drawShadow(path, Colors.black, 10, false);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            style.caseColorLight,
            style.caseColorDark,
            style.caseColorLight.withValues(alpha: 0.85),
          ],
          stops: const [0, 0.6, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  void _drawBezel(Canvas canvas, Offset c, double r) {
    final br = r * 0.9;
    final rect = Rect.fromCircle(center: c, radius: br);
    final bezelPaint = Paint()
      ..shader = SweepGradient(
        colors: [
          style.bezelColor,
          Color.lerp(style.bezelColor, Colors.white, 0.25)!,
          style.bezelColor,
          Color.lerp(style.bezelColor, Colors.black, 0.3)!,
          style.bezelColor,
        ],
      ).createShader(rect);
    canvas.drawCircle(c, br, bezelPaint);

    switch (style.bezelType) {
      case BezelType.fluted:
        final fl = Paint()
          ..color = Colors.black.withValues(alpha: 0.25)
          ..strokeWidth = 2;
        for (int i = 0; i < 60; i++) {
          final a = i * math.pi / 30;
          canvas.drawLine(
            c + Offset(math.cos(a), math.sin(a)) * br * 0.93,
            c + Offset(math.cos(a), math.sin(a)) * br,
            fl,
          );
        }
      case BezelType.dive:
        // Minute markers + lume pip at 12.
        final tick = Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..strokeWidth = 1.5;
        for (int i = 0; i < 60; i++) {
          final a = -math.pi / 2 + i * math.pi / 30;
          final isMajor = i % 5 == 0;
          final inner = br * (isMajor ? 0.84 : 0.9);
          canvas.drawLine(
            c + Offset(math.cos(a), math.sin(a)) * inner,
            c + Offset(math.cos(a), math.sin(a)) * br * 0.97,
            tick..strokeWidth = isMajor ? 2.4 : 1.2,
          );
        }
        canvas.drawCircle(
          c + Offset(0, -br * 0.9),
          br * 0.045,
          Paint()..color = style.accentColor,
        );
      case BezelType.tachymeter:
        final tick = Paint()
          ..color = Colors.white.withValues(alpha: 0.7)
          ..strokeWidth = 1;
        for (int i = 0; i < 90; i++) {
          final a = i * math.pi / 45;
          canvas.drawLine(
            c + Offset(math.cos(a), math.sin(a)) * br * 0.92,
            c + Offset(math.cos(a), math.sin(a)) * br * 0.98,
            tick,
          );
        }
      case BezelType.smooth:
        break;
    }
  }

  void _drawDial(Canvas canvas, Offset c, double r) {
    final dr = r * (style.bezelType == BezelType.smooth ? 0.82 : 0.76);
    canvas.drawCircle(
      c,
      dr,
      Paint()
        ..shader = RadialGradient(
          colors: [style.dialColorCenter, style.dialColorEdge],
        ).createShader(Rect.fromCircle(center: c, radius: dr)),
    );
    if (style.guillocheDial) {
      final g = Paint()
        ..color = Colors.white.withValues(alpha: 0.06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8;
      for (double rr = dr * 0.12; rr < dr * 0.95; rr += dr * 0.07) {
        canvas.drawCircle(c, rr, g);
      }
    }
    // Inner rehaut ring.
    canvas.drawCircle(
      c,
      dr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.12),
    );
  }

  double get _dialRadiusFactor =>
      style.bezelType == BezelType.smooth ? 0.82 : 0.76;

  void _drawIndices(Canvas canvas, Offset c, double r) {
    final dr = r * _dialRadiusFactor;
    final ip = Paint()..color = style.indexColor;

    for (int h = 1; h <= 12; h++) {
      final a = -math.pi / 2 + h * math.pi / 6;
      final pos = c + Offset(math.cos(a), math.sin(a)) * dr * 0.82;
      // Skip 3 o'clock if a date window sits there.
      if (style.hasDate && h == 3) continue;
      if (style.hasSubdials && (h == 6 || h == 9 || h == 12)) continue;

      switch (style.indexStyle) {
        case IndexStyle.baton:
          canvas.save();
          canvas.translate(pos.dx, pos.dy);
          canvas.rotate(a + math.pi / 2);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset.zero, width: dr * 0.045, height: dr * 0.16),
              const Radius.circular(1.5),
            ),
            ip,
          );
          canvas.restore();
        case IndexStyle.dots:
          canvas.drawCircle(pos, dr * (h % 3 == 0 ? 0.055 : 0.04), ip);
        case IndexStyle.roman:
          _drawLabel(canvas, pos, _roman(h), style.indexColor, dr * 0.14,
              serif: true);
        case IndexStyle.arabic:
          _drawLabel(canvas, pos, '$h', style.indexColor, dr * 0.16);
      }
    }

    // Minute track.
    final mt = Paint()
      ..color = style.indexColor.withValues(alpha: 0.4)
      ..strokeWidth = 1;
    for (int m = 0; m < 60; m++) {
      if (m % 5 == 0) continue;
      final a = m * math.pi / 30;
      canvas.drawLine(
        c + Offset(math.cos(a), math.sin(a)) * dr * 0.93,
        c + Offset(math.cos(a), math.sin(a)) * dr * 0.97,
        mt,
      );
    }
  }

  String _roman(int h) => const [
        'I', 'II', 'III', 'IIII', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI',
        'XII'
      ][h - 1];

  void _drawLabel(Canvas canvas, Offset pos, String text, Color color,
      double size,
      {bool serif = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.w600,
          fontFamily: serif ? 'serif' : null,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  void _drawSubdials(Canvas canvas, Offset c, double r) {
    final dr = r * _dialRadiusFactor;
    final sub = Paint()
      ..color = Color.lerp(style.dialColorEdge, Colors.black, 0.2)!;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = style.indexColor.withValues(alpha: 0.5);
    final positions = [
      c + Offset(0, -dr * 0.42),
      c + Offset(-dr * 0.42, dr * 0.18),
      c + Offset(dr * 0.42, dr * 0.18),
    ];
    for (final p in positions) {
      canvas.drawCircle(p, dr * 0.2, sub);
      canvas.drawCircle(p, dr * 0.2, ring);
      // Tiny needle.
      canvas.drawLine(
        p,
        p + Offset(0, -dr * 0.14),
        Paint()
          ..color = style.accentColor
          ..strokeWidth = 1.4,
      );
    }
  }

  void _drawDateWindow(Canvas canvas, Offset c, double r) {
    final dr = r * _dialRadiusFactor;
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c + Offset(dr * 0.72, 0),
        width: dr * 0.24,
        height: dr * 0.18,
      ),
      const Radius.circular(2),
    );
    canvas.drawRRect(rect, Paint()..color = const Color(0xFFF2EFE6));
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = Colors.black.withValues(alpha: 0.4),
    );
    _drawLabel(canvas, rect.center, '${time.day}', const Color(0xFF17181C),
        dr * 0.12);
  }

  void _drawHands(Canvas canvas, Offset c, double r) {
    final dr = r * _dialRadiusFactor;
    final sec = time.second / 60;
    final min = (time.minute + sec) / 60;
    final hour = ((time.hour % 12) + min) / 12;

    void hand(double turns, double length, double width, Color color,
        {bool dauphineShape = false}) {
      final a = -math.pi / 2 + turns * 2 * math.pi;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(a + math.pi / 2);
      final paint = Paint()..color = color;
      if (dauphineShape) {
        final p = Path()
          ..moveTo(0, width * 1.2)
          ..lineTo(-width / 2, 0)
          ..lineTo(0, -length)
          ..lineTo(width / 2, 0)
          ..close();
        canvas.drawShadow(p, Colors.black, 2, false);
        canvas.drawPath(p, paint);
      } else {
        final p = Path()
          ..addRRect(RRect.fromRectAndRadius(
            Rect.fromLTRB(-width / 2, -length, width / 2, width),
            Radius.circular(width / 2),
          ));
        canvas.drawShadow(p, Colors.black, 2, false);
        canvas.drawPath(p, paint);
      }
      canvas.restore();
    }

    final dauphine = style.handStyle == HandStyle.dauphine;
    final wMul = style.handStyle == HandStyle.sword ? 1.5 : 1.0;

    hand(hour, dr * 0.5, dr * 0.07 * wMul, style.handColor,
        dauphineShape: dauphine);
    hand(min, dr * 0.78, dr * 0.055 * wMul, style.handColor,
        dauphineShape: dauphine);
    // Seconds hand — slim, accent colored, with counterweight.
    final sa = -math.pi / 2 + sec * 2 * math.pi;
    final sp = Paint()
      ..color = style.accentColor
      ..strokeWidth = math.max(1.2, dr * 0.018)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      c - Offset(math.cos(sa), math.sin(sa)) * dr * 0.2,
      c + Offset(math.cos(sa), math.sin(sa)) * dr * 0.88,
      sp,
    );
    canvas.drawCircle(c, dr * 0.05, Paint()..color = style.accentColor);
    canvas.drawCircle(
        c, dr * 0.022, Paint()..color = const Color(0xFF17181C));
  }

  void _drawCrystalGlare(Canvas canvas, Offset c, double r) {
    final dr = r * _dialRadiusFactor;
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: dr)));
    final glare = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.14),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0, 0.55],
      ).createShader(Rect.fromCircle(center: c, radius: dr));
    canvas.drawCircle(c, dr, glare);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WatchPainter old) =>
      old.time.second != time.second ||
      old.time.minute != time.minute ||
      old.style != style ||
      old.showStrap != showStrap;
}
