import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models/watch.dart';

/// A true 3D watch, rendered in software.
///
/// The watch is a polygon mesh in local space (dial radius = 1, +Z toward
/// the viewer): a cylindrical case with a chamfered bezel, four lugs, a
/// crown, and a leather strap that bends around the wrist. Every frame the
/// mesh is rotated by the tracking pose, perspective-projected, backface
/// culled, depth-sorted and lit (Lambert + specular), then the dial artwork
/// — guilloché, minute track, roman numerals, live dauphine hands — is
/// painted onto the dial plane through the same projection.
///
/// Tilt the wrist and the metal flank, crown and strap edges come around:
/// it is geometry, not a sprite.
class WatchModel3D extends StatefulWidget {
  final WatchStyle style;

  /// Dial diameter in logical pixels.
  final double size;

  /// In-plane rotation (forearm direction), radians.
  final double rotation;

  /// Out-of-plane tilt about the in-plane axis [tiltAxisAngle].
  final double tilt;
  final double tiltAxisAngle;

  final bool castShadow;

  const WatchModel3D({
    super.key,
    required this.style,
    this.size = 170,
    this.rotation = 0,
    this.tilt = 0,
    this.tiltAxisAngle = 0,
    this.castShadow = true,
  });

  /// Canvas box needed to fit the strap at a given dial [size],
  /// whatever the in-plane rotation.
  static Size boxFor(double size) => Size(size * 2.4, size * 2.4);

  @override
  State<WatchModel3D> createState() => _WatchModel3DState();
}

class _WatchModel3DState extends State<WatchModel3D> {
  late final List<_Face> _mesh = _buildMesh(widget.style);

  @override
  Widget build(BuildContext context) {
    final box = WatchModel3D.boxFor(widget.size);
    return RepaintBoundary(
      child: CustomPaint(
        size: box,
        painter: _MeshPainter(
          mesh: _mesh,
          style: widget.style,
          dialPx: widget.size,
          rotation: widget.rotation,
          tilt: widget.tilt.clamp(-0.7, 0.7),
          tiltAxisAngle: widget.tiltAxisAngle,
          castShadow: widget.castShadow,
          time: DateTime.now(),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Geometry
// ---------------------------------------------------------------------------

class _V {
  final double x, y, z;
  const _V(this.x, this.y, this.z);

  _V operator +(_V o) => _V(x + o.x, y + o.y, z + o.z);
  _V operator -(_V o) => _V(x - o.x, y - o.y, z - o.z);
  _V operator *(double s) => _V(x * s, y * s, z * s);
  double dot(_V o) => x * o.x + y * o.y + z * o.z;
  double get len => math.sqrt(x * x + y * y + z * z);
  _V get unit {
    final l = len;
    return l == 0 ? this : _V(x / l, y / l, z / l);
  }
}

enum _Mat { metal, leather }

class _Face {
  final List<_V> pts;
  final _V normal;
  final Color color;
  final _Mat mat;
  const _Face(this.pts, this.normal, this.color, this.mat);
}

const double _caseR = 1.18; // case outer radius
const double _caseTop = 0.12; // top of the case flank
const double _caseBot = -0.34; // case back
const double _bezelR = 0.99; // where the chamfer meets the dial
const double _dialZ = 0.20; // dial plane height
// Wrist cylinder the strap bends around. Kept tight so the strap curls
// over the wrist's silhouette edge and culls away, as if continuing
// around the arm underneath.
const double _wristR = 0.85;

List<_Face> _buildMesh(WatchStyle st) {
  final faces = <_Face>[];
  const seg = 48;

  final caseLight = st.caseColorLight;
  final caseDark = st.caseColorDark;
  final strapC = st.strapColor;

  // ---- case flank (cylinder wall) ----
  for (int i = 0; i < seg; i++) {
    final a0 = 2 * math.pi * i / seg;
    final a1 = 2 * math.pi * (i + 1) / seg;
    final n = _V(math.cos((a0 + a1) / 2), math.sin((a0 + a1) / 2), 0);
    faces.add(_Face([
      _V(math.cos(a0) * _caseR, math.sin(a0) * _caseR, _caseTop),
      _V(math.cos(a1) * _caseR, math.sin(a1) * _caseR, _caseTop),
      _V(math.cos(a1) * _caseR, math.sin(a1) * _caseR, _caseBot),
      _V(math.cos(a0) * _caseR, math.sin(a0) * _caseR, _caseBot),
    ], n, caseDark, _Mat.metal));
  }

  // ---- bezel chamfer (flank top -> dial rim) ----
  for (int i = 0; i < seg; i++) {
    final a0 = 2 * math.pi * i / seg;
    final a1 = 2 * math.pi * (i + 1) / seg;
    final am = (a0 + a1) / 2;
    // Slope normal: outward + up.
    final n = _V(math.cos(am) * 0.55, math.sin(am) * 0.55, 0.84).unit;
    faces.add(_Face([
      _V(math.cos(a0) * _bezelR, math.sin(a0) * _bezelR, _dialZ),
      _V(math.cos(a1) * _bezelR, math.sin(a1) * _bezelR, _dialZ),
      _V(math.cos(a1) * _caseR, math.sin(a1) * _caseR, _caseTop),
      _V(math.cos(a0) * _caseR, math.sin(a0) * _caseR, _caseTop),
    ], n, caseLight, _Mat.metal));
  }

  // ---- crown at 3 o'clock (+X), a small ridged prism ----
  const crR = 0.13, crL = 0.17, crX = _caseR + 0.02;
  const crSeg = 10;
  for (int i = 0; i < crSeg; i++) {
    final a0 = 2 * math.pi * i / crSeg;
    final a1 = 2 * math.pi * (i + 1) / crSeg;
    final n = _V(0, math.sin((a0 + a1) / 2), math.cos((a0 + a1) / 2));
    faces.add(_Face([
      _V(crX, math.sin(a0) * crR, math.cos(a0) * crR - 0.06),
      _V(crX, math.sin(a1) * crR, math.cos(a1) * crR - 0.06),
      _V(crX + crL, math.sin(a1) * crR, math.cos(a1) * crR - 0.06),
      _V(crX + crL, math.sin(a0) * crR, math.cos(a0) * crR - 0.06),
    ], _V(0, n.y, n.z), i.isEven ? caseLight : caseDark, _Mat.metal));
  }
  // Crown cap.
  faces.add(_Face([
    for (int i = 0; i < crSeg; i++)
      _V(crX + crL, math.sin(2 * math.pi * i / crSeg) * crR,
          math.cos(2 * math.pi * i / crSeg) * crR - 0.06),
  ], const _V(1, 0, 0), caseDark, _Mat.metal));

  // ---- lugs: four prongs toward the strap ----
  for (final sy in [1.0, -1.0]) {
    for (final sx in [1.0, -1.0]) {
      final x0 = sx * 0.44, x1 = sx * 0.62;
      final y0 = sy * 0.98, y1 = sy * 1.34;
      const zT = 0.04, zB = -0.24;
      // top face
      faces.add(_Face([
        _V(x0, y0, zT), _V(x1, y0, zT), _V(x1, y1, zT), _V(x0, y1, zT),
      ], const _V(0, 0, 1), caseLight, _Mat.metal));
      // outer side
      faces.add(_Face([
        _V(x1, y0, zT), _V(x1, y0, zB), _V(x1, y1, zB), _V(x1, y1, zT),
      ], _V(sx, 0, 0), caseDark, _Mat.metal));
      // end face
      faces.add(_Face([
        _V(x0, y1, zT), _V(x1, y1, zT), _V(x1, y1, zB), _V(x0, y1, zB),
      ], _V(0, sy, 0), caseDark, _Mat.metal));
    }
  }

  // ---- strap, bending around the wrist cylinder ----
  // Wraps past 90 degrees: the far side faces away and is backface-culled,
  // so the strap visibly terminates at the wrist's edge.
  const strapSeg = 10;
  const maxBend = 1.9; // radians of wrap each side
  for (final sy in [1.0, -1.0]) {
    for (int i = 0; i < strapSeg; i++) {
      final b0 = maxBend * i / strapSeg;
      final b1 = maxBend * (i + 1) / strapSeg;
      // Slight taper toward the buckle end.
      final w0 = 0.50 - 0.06 * i / strapSeg;
      final w1 = 0.50 - 0.06 * (i + 1) / strapSeg;
      _V p(double bend, double w, double sxw) => _V(
            sxw * w,
            sy * (1.30 + _wristR * math.sin(bend)),
            -0.06 - _wristR * (1 - math.cos(bend)),
          );
      final nm = _V(0, sy * math.sin((b0 + b1) / 2),
          math.cos((b0 + b1) / 2));
      final shade = Color.lerp(strapC, Colors.black, 0.08 * i)!;
      faces.add(_Face(
        [p(b0, w0, -1), p(b0, w0, 1), p(b1, w1, 1), p(b1, w1, -1)],
        nm,
        shade,
        _Mat.leather,
      ));
      // Strap edge (outer side), gives thickness when tilted.
      for (final sxw in [1.0, -1.0]) {
        faces.add(_Face(
          [
            p(b0, w0, sxw),
            p(b1, w1, sxw),
            p(b1, w1, sxw) + const _V(0, 0, -0.09),
            p(b0, w0, sxw) + const _V(0, 0, -0.09),
          ],
          _V(sxw, 0, 0),
          Color.lerp(strapC, Colors.black, 0.35)!,
          _Mat.leather,
        ));
      }
    }
  }

  return faces;
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _MeshPainter extends CustomPainter {
  final List<_Face> mesh;
  final WatchStyle style;
  final double dialPx;
  final double rotation;
  final double tilt;
  final double tiltAxisAngle;
  final bool castShadow;
  final DateTime time;

  _MeshPainter({
    required this.mesh,
    required this.style,
    required this.dialPx,
    required this.rotation,
    required this.tilt,
    required this.tiltAxisAngle,
    required this.castShadow,
    required this.time,
  });

  static const double _f = 5.2; // perspective focal length (local units)
  static final _V _light = const _V(-0.35, -0.55, 0.76).unit;
  static final _V _half = (const _V(-0.35, -0.55, 0.76).unit +
          const _V(0, 0, 1))
      .unit;

  // 3x3 rotation = Raxis(tiltAxisAngle, tilt) * Rz(rotation)
  late final List<double> _r = _rotationMatrix();

  List<double> _rotationMatrix() {
    final cz = math.cos(rotation), sz = math.sin(rotation);
    // Rz
    final rz = [cz, -sz, 0.0, sz, cz, 0.0, 0.0, 0.0, 1.0];
    // Rodrigues rotation about the in-plane axis (cos a, sin a, 0).
    final ax = math.cos(tiltAxisAngle), ay = math.sin(tiltAxisAngle);
    final c = math.cos(tilt), s = math.sin(tilt), t = 1 - c;
    final ra = [
      c + ax * ax * t, ax * ay * t, ay * s,
      ax * ay * t, c + ay * ay * t, -ax * s,
      -ay * s, ax * s, c,
    ];
    // ra * rz
    final m = List<double>.filled(9, 0);
    for (int i = 0; i < 3; i++) {
      for (int j = 0; j < 3; j++) {
        m[i * 3 + j] = ra[i * 3] * rz[j] +
            ra[i * 3 + 1] * rz[3 + j] +
            ra[i * 3 + 2] * rz[6 + j];
      }
    }
    return m;
  }

  _V _rot(_V v) => _V(
        _r[0] * v.x + _r[1] * v.y + _r[2] * v.z,
        _r[3] * v.x + _r[4] * v.y + _r[5] * v.z,
        _r[6] * v.x + _r[7] * v.y + _r[8] * v.z,
      );

  Offset _project(_V v, Offset c, double unit) {
    final s = _f / (_f - v.z.clamp(-3.5, 3.5));
    return c + Offset(v.x * s, v.y * s) * unit;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final unit = dialPx / 2;

    // ---- contact shadow under the head ----
    if (castShadow) {
      final down = _rot(const _V(0, 0, -1));
      final off = Offset(down.x, down.y) * unit * 0.35 +
          Offset(0, unit * 0.18);
      final paint = Paint()
        ..color = Colors.black.withValues(alpha: 0.38)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.22);
      canvas.save();
      canvas.translate(c.dx + off.dx, c.dy + off.dy);
      canvas.rotate(rotation);
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset.zero, width: unit * 2.5, height: unit * 3.4),
          paint);
      canvas.restore();
    }

    // ---- transform + shade + sort mesh ----
    final drawable = <(double, Path, Color)>[];
    for (final f in mesh) {
      final n = _rot(f.normal);
      if (n.z <= 0.02) continue; // backface
      final pts = [for (final p in f.pts) _rot(p)];
      double depth = 0;
      final path = Path();
      for (int i = 0; i < pts.length; i++) {
        final o = _project(pts[i], c, unit);
        depth += pts[i].z;
        if (i == 0) {
          path.moveTo(o.dx, o.dy);
        } else {
          path.lineTo(o.dx, o.dy);
        }
      }
      path.close();
      depth /= pts.length;

      final diff = math.max(0.0, n.dot(_light));
      var col = Color.lerp(
          Colors.black, f.color, 0.32 + 0.68 * diff)!;
      if (f.mat == _Mat.metal) {
        final spec = math.pow(math.max(0.0, n.dot(_half)), 26).toDouble();
        col = Color.lerp(col, Colors.white, spec * 0.75)!;
      }
      drawable.add((depth, path, col));
    }
    drawable.sort((a, b) => a.$1.compareTo(b.$1));
    final paint = Paint()..isAntiAlias = true;
    for (final d in drawable) {
      paint.color = d.$3;
      canvas.drawPath(d.$2, paint);
    }

    // ---- dial plane (painted through the same projection) ----
    final nDial = _rot(const _V(0, 0, 1));
    if (nDial.z > 0.05) {
      final u = _rot(const _V(1, 0, 0));
      final v = _rot(const _V(0, 1, 0));
      final o = _rot(const _V(0, 0, _dialZ));
      final oc = _project(o, c, unit);
      final ps = _f / (_f - o.z.clamp(-3.5, 3.5));
      final k = unit * ps;

      canvas.save();
      canvas.transform(Float64List.fromList([
        u.x * k, u.y * k, 0, 0,
        v.x * k, v.y * k, 0, 0,
        0, 0, 1, 0,
        oc.dx, oc.dy, 0, 1,
      ]));
      _paintDial(canvas, nDial.z);
      canvas.restore();
    }
  }

  // Dial artwork in unit coordinates (radius ~0.98).
  void _paintDial(Canvas canvas, double facing) {
    const r = 0.985;

    // Face
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..shader = RadialGradient(colors: [
          style.dialColorCenter,
          style.dialColorEdge,
        ]).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
    );

    // Guilloché rings
    if (style.guillocheDial) {
      final g = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.006
        ..color = Colors.white.withValues(alpha: 0.045);
      for (double rr = 0.06; rr < 0.74; rr += 0.055) {
        canvas.drawCircle(Offset.zero, rr, g);
      }
    }

    // Rehaut ring
    canvas.drawCircle(
        Offset.zero,
        r - 0.012,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.02
          ..color = Colors.black.withValues(alpha: 0.35));

    // Minute track
    final tick = Paint()..color = style.indexColor.withValues(alpha: 0.85);
    for (int m = 0; m < 60; m++) {
      final a = 2 * math.pi * m / 60 - math.pi / 2;
      final hour = m % 5 == 0;
      final r0 = hour ? 0.80 : 0.86;
      const r1 = 0.90;
      tick.strokeWidth = hour ? 0.022 : 0.008;
      canvas.drawLine(
        Offset(math.cos(a) * r0, math.sin(a) * r0),
        Offset(math.cos(a) * r1, math.sin(a) * r1),
        tick..style = PaintingStyle.stroke,
      );
    }

    // Roman numerals
    final tp = _numeralPainters(dialPx);
    for (int h = 0; h < 12; h++) {
      final a = 2 * math.pi * h / 12 - math.pi / 2;
      final p = Offset(math.cos(a) * 0.645, math.sin(a) * 0.645);
      final t = tp[h];
      canvas.save();
      // Text is laid out in px; bring it back to unit scale.
      canvas.translate(p.dx, p.dy);
      canvas.scale(2 / dialPx);
      t.paint(canvas, Offset(-t.width / 2, -t.height / 2));
      canvas.restore();
    }

    // Hands (live time)
    final hourA =
        2 * math.pi * ((time.hour % 12) + time.minute / 60) / 12 -
            math.pi / 2;
    final minA = 2 * math.pi * (time.minute + time.second / 60) / 60 -
        math.pi / 2;
    final secA = 2 * math.pi * time.second / 60 - math.pi / 2;

    void dauphine(double a, double len, double w) {
      canvas.save();
      canvas.rotate(a + math.pi / 2);
      final hand = Path()
        ..moveTo(0, 0.07)
        ..lineTo(w, -len * 0.28)
        ..lineTo(0, -len)
        ..lineTo(-w, -len * 0.28)
        ..close();
      canvas.drawPath(hand, Paint()..color = style.handColor);
      canvas.drawPath(
          hand,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.008
            ..color = Colors.black.withValues(alpha: 0.35));
      canvas.restore();
    }

    dauphine(hourA, 0.46, 0.055);
    dauphine(minA, 0.70, 0.042);

    // Seconds
    canvas.save();
    canvas.rotate(secA + math.pi / 2);
    canvas.drawLine(
        const Offset(0, 0.16),
        const Offset(0, -0.78),
        Paint()
          ..strokeWidth = 0.014
          ..color = style.accentColor);
    canvas.restore();
    canvas.drawCircle(Offset.zero, 0.035, Paint()..color = style.handColor);

    // Box-crystal specular, fading as the dial turns away.
    canvas.drawOval(
      Rect.fromCenter(
          center: const Offset(-0.28, -0.34), width: 0.9, height: 0.52),
      Paint()
        ..shader = RadialGradient(colors: [
          Colors.white.withValues(alpha: 0.10 * facing + 0.04),
          Colors.transparent,
        ]).createShader(Rect.fromCircle(
            center: const Offset(-0.28, -0.34), radius: 0.5)),
    );
  }

  // Cached numeral TextPainters, re-laid-out only when the size bucket moves.
  static List<TextPainter>? _cachedTp;
  static int _cachedPx = -1;

  List<TextPainter> _numeralPainters(double dialPx) {
    final px = (dialPx / 8).round() * 8; // bucket to avoid relayout churn
    if (_cachedTp != null && _cachedPx == px) return _cachedTp!;
    const romans = [
      'XII', 'I', 'II', 'III', 'IIII', 'V',
      'VI', 'VII', 'VIII', 'IX', 'X', 'XI',
    ];
    _cachedTp = [
      for (final s in romans)
        TextPainter(
          text: TextSpan(
            text: s,
            style: TextStyle(
              color: style.indexColor,
              fontSize: px * 0.125,
              fontWeight: FontWeight.w600,
              fontFamily: 'serif',
              letterSpacing: -0.5,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
    ];
    _cachedPx = px;
    return _cachedTp!;
  }

  @override
  bool shouldRepaint(covariant _MeshPainter old) =>
      old.rotation != rotation ||
      old.tilt != tilt ||
      old.tiltAxisAngle != tiltAxisAngle ||
      old.dialPx != dialPx ||
      old.time.second != time.second;
}
