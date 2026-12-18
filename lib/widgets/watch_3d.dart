import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/watch.dart';
import 'watch_face.dart';

/// A watch rendered as a 3D object.
///
/// Built from the same procedural [WatchStyle] DNA as [WatchFace], but with
/// true perspective: the case is extruded through a stack of z-translated
/// slabs, the whole piece tilts about an arbitrary in-plane axis
/// ([tiltAxisAngle] + [tilt]), a specular highlight slides across the
/// crystal opposite the tilt, and a soft contact shadow is cast behind it.
///
/// In the AR try-on, [tilt] and [rotation] are driven live by ML Kit wrist
/// tracking so the watch sits on the wrist and turns with the forearm.
class Watch3D extends StatelessWidget {
  final WatchStyle style;

  /// Dial width in logical px (total height is `size * 1.45` with strap).
  final double size;

  /// In-plane rotation (radians). 0 = 12 o'clock pointing up.
  final double rotation;

  /// Out-of-plane tilt in radians, rotating about the in-plane axis whose
  /// screen angle is [tiltAxisAngle]. Positive values tip the top edge away.
  final double tilt;
  final double tiltAxisAngle;

  final bool showStrap;
  final bool ticking;
  final bool castShadow;

  const Watch3D({
    super.key,
    required this.style,
    this.size = 170,
    this.rotation = 0,
    this.tilt = 0,
    this.tiltAxisAngle = 0,
    this.showStrap = true,
    this.ticking = true,
    this.castShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    final t = tilt.clamp(-0.6, 0.6);
    final h = size * (showStrap ? 1.45 : 1.0);

    // Rotation about an arbitrary in-plane axis:
    //   M = Rz(axis) * Rx(tilt) * Rz(-axis)
    // then perspective, then the in-plane forearm rotation underneath.
    final m = Matrix4.identity()
      ..setEntry(3, 2, 0.0014)
      ..rotateZ(tiltAxisAngle)
      ..rotateX(t)
      ..rotateZ(-tiltAxisAngle);

    // Screen-space direction the "underside" of the case leaks out toward
    // (used for the contact shadow offset).
    final sink = Offset(math.sin(tiltAxisAngle), -math.cos(tiltAxisAngle)) *
        (math.sin(t) * size * 0.10);

    // Specular highlight drifts opposite the tilt.
    final glare = Offset(-math.sin(tiltAxisAngle), math.cos(tiltAxisAngle)) *
        (math.sin(t) * size * 0.26);

    final caseColor = style.caseColorDark;

    return SizedBox(
      width: size * 1.3,
      height: h * 1.12,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // ---- contact shadow on the wrist ----
          if (castShadow)
            Transform.translate(
              offset: Offset(0, size * 0.06) + sink,
              child: Transform.rotate(
                angle: rotation,
                child: Container(
                  width: size * 0.98,
                  height: h * 0.92,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(size * 0.49),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.42),
                        blurRadius: size * 0.16,
                        spreadRadius: -size * 0.04,
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ---- the tilted 3D body ----
          Transform(
            alignment: Alignment.center,
            transform: m,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // Case extrusion: slabs pushed back along local z.
                for (int i = 5; i >= 1; i--)
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.translationValues(
                        0, 0, i * size * 0.016),
                    child: Transform.rotate(
                      angle: rotation,
                      child: _CaseSlab(
                        width: size * 0.95,
                        color: Color.lerp(caseColor, Colors.black,
                            0.30 + i * 0.07)!,
                      ),
                    ),
                  ),

                // The dial itself (z = 0, closest to the viewer).
                Transform.rotate(
                  angle: rotation,
                  child: WatchFace(
                    style: style,
                    size: size,
                    ticking: ticking,
                    showStrap: showStrap,
                  ),
                ),

                // Crystal specular that moves with the tilt.
                IgnorePointer(
                  child: Transform.translate(
                    offset: glare,
                    child: Container(
                      width: size * 0.62,
                      height: size * 0.42,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(size),
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withValues(
                                alpha: 0.05 + 0.20 * math.sin(t).abs()),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CaseSlab extends StatelessWidget {
  final double width;
  final Color color;
  const _CaseSlab({required this.width, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: width,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, 0.10)!,
            color,
            Color.lerp(color, Colors.black, 0.25)!,
          ],
        ),
      ),
    );
  }
}
