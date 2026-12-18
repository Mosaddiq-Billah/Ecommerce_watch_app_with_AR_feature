import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/watch_3d.dart';
import '../widgets/watch_face.dart';
import 'product_detail_screen.dart';

/// AR virtual try-on.
///
/// The camera stream is run through ML Kit's on-device pose detector; the
/// wrist + elbow landmarks anchor a 3D-rendered watch to your wrist, rotate
/// it with your forearm, scale it with distance and tilt it with depth.
/// A manual mode (drag / pinch / twist) remains as a toggle, and an
/// illustrated wrist appears when no camera exists at all.
class TryOnScreen extends StatefulWidget {
  final String? initialWatchId;
  const TryOnScreen({super.key, this.initialWatchId});

  @override
  State<TryOnScreen> createState() => _TryOnScreenState();
}

class _TryOnScreenState extends State<TryOnScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  CameraController? _camera;
  bool _cameraFailed = false;

  // ---- AR tracking ----
  late final PoseDetector _detector;
  bool _arMode = true;
  bool _busy = false;
  bool _locked = false;
  DateTime _lastHit = DateTime.fromMillisecondsSinceEpoch(0);

  // Smoothed pose-driven pose of the watch (screen space).
  Offset _anchor = Offset.zero;
  Offset _angVec = const Offset(0, -1); // forearm direction as unit vector
  double _wSize = 170;
  double _tilt = 0;
  double _tiltAxis = 0;
  Size _viewSize = Size.zero;

  // ---- manual mode ----
  String? _watchId;
  Offset _position = Offset.zero;
  double _scale = 1.0;
  double _rotation = 0.0;
  double _startScale = 1.0;
  double _startRotation = 0.0;

  // User fine-tuning on top of AR tracking.
  double _userScale = 1.0;

  late final AnimationController _sway;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _watchId = widget.initialWatchId;
    _detector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
        model: PoseDetectionModel.base,
      ),
    );
    _sway = AnimationController(
        vsync: this, duration: const Duration(seconds: 6))
      ..repeat();
    _initCamera();
  }

  Future<void> _initCamera() async {
    if (mounted) {
      setState(() {
        _cameraFailed = false;
      });
    }
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) throw CameraException('none', 'No cameras');
      final back = cams.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cams.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
      });
      if (_arMode) _startStream();
    } catch (e) {
      debugPrint('camera unavailable: $e');
      if (mounted) {
        setState(() {
          _cameraFailed = true;
          _arMode = false;
        });
      }
    }
  }

  void _startStream() {
    final cam = _camera;
    if (cam == null || !cam.value.isInitialized) return;
    if (cam.value.isStreamingImages) return;
    cam.startImageStream(_onFrame);
  }

  Future<void> _stopStream() async {
    final cam = _camera;
    if (cam != null && cam.value.isStreamingImages) {
      await cam.stopImageStream();
    }
  }

  // ---------------- frame processing ----------------

  Future<void> _onFrame(CameraImage img) async {
    if (_busy || !_arMode || !mounted) return;
    _busy = true;
    try {
      final cam = _camera;
      if (cam == null) return;
      final rotation = InputImageRotationValue.fromRawValue(
              cam.description.sensorOrientation) ??
          InputImageRotation.rotation90deg;
      final input = InputImage.fromBytes(
        bytes: img.planes.first.bytes,
        metadata: InputImageMetadata(
          size: Size(img.width.toDouble(), img.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: img.planes.first.bytesPerRow,
        ),
      );
      final poses = await _detector.processImage(input);
      if (!mounted) return;

      // Upright image dimensions (ML Kit returns landmarks in the rotated,
      // upright frame).
      final swap = rotation == InputImageRotation.rotation90deg ||
          rotation == InputImageRotation.rotation270deg;
      final up = swap
          ? Size(img.height.toDouble(), img.width.toDouble())
          : Size(img.width.toDouble(), img.height.toDouble());

      _applyPoses(poses, up);
    } catch (e) {
      debugPrint('pose frame error: $e');
    } finally {
      _busy = false;
    }
  }

  void _applyPoses(List<Pose> poses, Size img) {
    PoseLandmark? wrist, elbow, index;
    double best = 0.45; // likelihood floor
    for (final pose in poses) {
      for (final side in [
        (PoseLandmarkType.leftWrist, PoseLandmarkType.leftElbow,
            PoseLandmarkType.leftIndex),
        (PoseLandmarkType.rightWrist, PoseLandmarkType.rightElbow,
            PoseLandmarkType.rightIndex),
      ]) {
        final w = pose.landmarks[side.$1];
        final e = pose.landmarks[side.$2];
        if (w == null || e == null) continue;
        final score = math.min(w.likelihood, e.likelihood);
        if (score > best) {
          best = score;
          wrist = w;
          elbow = e;
          index = pose.landmarks[side.$3];
        }
      }
    }

    final now = DateTime.now();
    if (wrist == null || elbow == null || _viewSize == Size.zero) {
      if (_locked &&
          now.difference(_lastHit) > const Duration(milliseconds: 900)) {
        setState(() => _locked = false);
      }
      return;
    }
    _lastHit = now;

    // Uniform cover-fit mapping from upright image space to the view.
    final s = math.max(_viewSize.width / img.width,
        _viewSize.height / img.height);
    Offset map(PoseLandmark l) => Offset(
          (l.x - img.width / 2) * s + _viewSize.width / 2,
          (l.y - img.height / 2) * s + _viewSize.height / 2,
        );

    final wS = map(wrist);
    final eS = map(elbow);
    final fore = wS - eS; // elbow -> wrist, points toward the hand
    final len = fore.distance;
    if (len < 24) return;

    final u = fore / len;
    // The watch head sits a touch up the forearm from the wrist crease.
    var anchor = wS - u * (len * 0.12);
    // Hand size refines the scale when the index finger is visible.
    double target = len * 0.46;
    if (index != null && index.likelihood > 0.4) {
      target = math.max(target, (map(index) - wS).distance * 1.15);
    }
    target = target.clamp(90.0, 380.0);

    // Depth tilt: how much the forearm points into the screen.
    final zRange = math.max(img.width, img.height);
    final dz = (wrist.z - elbow.z) / zRange * s * 900;
    final tilt = math.atan2(dz, len).clamp(-0.55, 0.55);

    // Exponential smoothing keeps it steady without feeling laggy.
    const a = 0.35;
    Offset lerpO(Offset o, Offset n) => o + (n - o) * a;
    final newVec = _angVec + (u - _angVec) * 0.30;

    final wasLocked = _locked;
    setState(() {
      _anchor = _locked ? lerpO(_anchor, anchor) : anchor;
      _angVec = newVec.distance == 0 ? _angVec : newVec / newVec.distance;
      _wSize = _locked ? _wSize + (target - _wSize) * a : target;
      _tilt = _tilt + (tilt - _tilt) * 0.3;
      _tiltAxis = math.atan2(_angVec.dy, _angVec.dx);
      _locked = true;
    });
    if (!wasLocked) HapticFeedback.mediumImpact();
  }

  // ---------------- lifecycle ----------------

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      final cam = _camera;
      _camera = null;
      _locked = false;
      if (mounted) setState(() {});
      if (cam != null) {
        try {
          if (cam.value.isStreamingImages) await cam.stopImageStream();
        } catch (_) {}
        await cam.dispose();
      }
    } else if (state == AppLifecycleState.resumed && _camera == null) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sway.dispose();
    _stopStream();
    _camera?.dispose();
    _detector.close();
    super.dispose();
  }

  void _toggleMode() async {
    if (_cameraFailed) return;
    if (_arMode) {
      await _stopStream();
    } else {
      _startStream();
    }
    setState(() {
      _arMode = !_arMode;
      _locked = false;
      _position = Offset.zero;
      _scale = 1.0;
      _rotation = 0.0;
      _userScale = 1.0;
    });
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final watches = app.catalog;
    final selected = app.byId(_watchId ?? '') ?? watches.first;
    final standalone = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Virtual Try-On'),
        backgroundColor: Colors.black.withValues(alpha: 0.4),
        automaticallyImplyLeading: standalone,
        actions: [
          if (!_cameraFailed)
            TextButton.icon(
              onPressed: _toggleMode,
              icon: Icon(
                _arMode ? Icons.view_in_ar_rounded : Icons.pan_tool_alt_rounded,
                size: 18,
                color: CvColors.gold,
              ),
              label: Text(_arMode ? 'AR' : 'MANUAL',
                  style: const TextStyle(
                      color: CvColors.gold,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1)),
            ),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: Column(
        children: [
          Expanded(
            child: ClipRect(
              child: LayoutBuilder(builder: (context, cons) {
                _viewSize = Size(cons.maxWidth, cons.maxHeight);
                return GestureDetector(
                  onScaleStart: (d) {
                    _startScale = _arMode ? _userScale : _scale;
                    _startRotation = _rotation;
                  },
                  onScaleUpdate: (d) => setState(() {
                    if (_arMode) {
                      _userScale =
                          (_startScale * d.scale).clamp(0.55, 1.8);
                    } else {
                      _position += d.focalPointDelta;
                      _scale = (_startScale * d.scale).clamp(0.4, 2.6);
                      _rotation = _startRotation + d.rotation;
                    }
                  }),
                  onDoubleTap: () => setState(() {
                    _userScale = 1.0;
                    _position = Offset.zero;
                    _scale = 1.0;
                    _rotation = 0.0;
                  }),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // ---------- backdrop ----------
                      if (_camera != null && _camera!.value.isInitialized)
                        _CoverPreview(camera: _camera!)
                      else if (_cameraFailed)
                        const _WristBackdrop()
                      else
                        const Center(child: CircularProgressIndicator()),

                      // ---------- the watch ----------
                      if (_arMode)
                        ..._buildArWatch(selected)
                      else
                        Center(
                          child: Transform.translate(
                            offset: _position,
                            child: Transform.scale(
                              scale: _scale,
                              child: AnimatedBuilder(
                                animation: _sway,
                                builder: (_, _) {
                                  final t = _sway.value * 2 * math.pi;
                                  return Watch3D(
                                    style: selected.style,
                                    size: 170,
                                    rotation: _rotation,
                                    tilt: 0.22 * math.sin(t),
                                    tiltAxisAngle: 0.6 * math.cos(t * 0.5),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),

                      // ---------- HUD ----------
                      _buildHud(),
                    ],
                  ),
                );
              }),
            ),
          ),

          // ---------- watch picker + CTA ----------
          Container(
            color: CvColors.obsidian,
            padding: const EdgeInsets.only(top: 12),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 84,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: watches.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, i) {
                        final w = watches[i];
                        final sel = w.id == selected.id;
                        return GestureDetector(
                          onTap: () => setState(() => _watchId = w.id),
                          child: Container(
                            width: 72,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              gradient: const RadialGradient(colors: [
                                Color(0xFF232733),
                                Color(0xFF14161C)
                              ]),
                              border: Border.all(
                                color: sel ? CvColors.gold : CvColors.line,
                                width: sel ? 2 : 1,
                              ),
                            ),
                            child: Center(
                              child: WatchFace(
                                  style: w.style,
                                  size: 50,
                                  showStrap: false,
                                  ticking: false),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${selected.brand} ${selected.name}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: CvColors.ivory,
                                    fontWeight: FontWeight.w600),
                              ),
                              Text(money.format(selected.price),
                                  style: const TextStyle(
                                      color: CvColors.gold,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => ProductDetailScreen(
                                    productId: selected.id)),
                          ),
                          child: const Text('DETAILS'),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          onPressed: () {
                            context.read<AppState>().addToCart(selected.id);
                            showCvSnack(context, 'Added to your vault bag',
                                icon: Icons.shopping_bag_rounded);
                          },
                          child: const Text('ADD'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildArWatch(dynamic selected) {
    final size = _wSize * _userScale;
    final h = size * 1.45;
    final rot = _tiltAxis + math.pi / 2; // strap along the forearm

    if (!_locked) {
      // Searching: watch hovers mid-frame with a slow 3D sway.
      return [
        Center(
          child: AnimatedBuilder(
            animation: _sway,
            builder: (_, _) {
              final t = _sway.value * 2 * math.pi;
              return Opacity(
                opacity: 0.55,
                child: Watch3D(
                  style: selected.style,
                  size: 150,
                  tilt: 0.25 * math.sin(t),
                  tiltAxisAngle: t * 0.4,
                  castShadow: false,
                ),
              );
            },
          ),
        ),
        Center(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _sway,
              builder: (_, _) => CustomPaint(
                size: const Size(280, 280),
                painter: _ReticlePainter(
                    pulse: (math.sin(_sway.value * 2 * math.pi * 3) + 1) / 2),
              ),
            ),
          ),
        ),
      ];
    }

    return [
      AnimatedPositioned(
        duration: const Duration(milliseconds: 60),
        left: _anchor.dx - size * 0.65,
        top: _anchor.dy - h * 0.56,
        width: size * 1.3,
        height: h * 1.12,
        child: IgnorePointer(
          child: Watch3D(
            style: selected.style,
            size: size,
            rotation: rot,
            tilt: _tilt,
            // Pitch about the axis perpendicular to the forearm, so the
            // dial tips toward the camera as the arm points into the frame.
            tiltAxisAngle: _tiltAxis + math.pi / 2,
          ),
        ),
      ),
    ];
  }

  Widget _buildHud() {
    final String text;
    final Color dot;
    if (!_arMode) {
      text = _cameraFailed
          ? 'Studio wrist · drag · pinch · twist'
          : 'Manual mode · drag · pinch · twist';
      dot = CvColors.fog;
    } else if (_locked) {
      text = 'Wrist locked · pinch to fit · double-tap to reset';
      dot = CvColors.emerald;
    } else {
      text = 'Show your wrist to the camera';
      dot = CvColors.gold;
    }
    return Positioned(
      bottom: 14,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(shape: BoxShape.circle, color: dot),
              ),
              const SizedBox(width: 8),
              Text(text,
                  style: const TextStyle(color: Colors.white, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Camera preview scaled with BoxFit.cover so it fills the screen and the
/// landmark mapping stays a single uniform scale + center offset.
class _CoverPreview extends StatelessWidget {
  final CameraController camera;
  const _CoverPreview({required this.camera});

  @override
  Widget build(BuildContext context) {
    final preview = camera.value.previewSize;
    if (preview == null) return const SizedBox.expand();
    // previewSize is landscape; the app is portrait.
    final w = math.min(preview.width, preview.height);
    final h = math.max(preview.width, preview.height);
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: w,
        height: h,
        child: CameraPreview(camera),
      ),
    );
  }
}

/// Pulsing gold target shown while searching for a wrist.
class _ReticlePainter extends CustomPainter {
  final double pulse;
  _ReticlePainter({required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * (0.36 + 0.03 * pulse);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = CvColors.gold.withValues(alpha: 0.35 + 0.4 * pulse);
    final rect = Rect.fromCircle(center: c, radius: r);
    for (int i = 0; i < 4; i++) {
      canvas.drawArc(
          rect, i * math.pi / 2 + 0.35, math.pi / 2 - 0.7, false, paint);
    }
    canvas.drawCircle(
        c,
        3,
        Paint()..color = CvColors.gold.withValues(alpha: 0.5 + 0.5 * pulse));
  }

  @override
  bool shouldRepaint(covariant _ReticlePainter old) => old.pulse != pulse;
}

/// Illustrated wrist shown when no camera is available.
class _WristBackdrop extends StatelessWidget {
  const _WristBackdrop();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _WristPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _WristPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Soft studio backdrop.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2E3340), Color(0xFF15171D)],
        ).createShader(Offset.zero & size),
    );

    // Forearm sweeping diagonally through the frame.
    final skin = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFC89B7B), Color(0xFF9C7054)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);

    final cx = size.width / 2;
    final path = Path()
      ..moveTo(cx - size.width * 0.26, size.height)
      ..quadraticBezierTo(
        cx - size.width * 0.30,
        size.height * 0.45,
        cx - size.width * 0.17,
        size.height * 0.12,
      )
      ..quadraticBezierTo(
          cx - size.width * 0.05, -size.height * 0.06, cx + size.width * 0.10,
          size.height * 0.02)
      ..quadraticBezierTo(
        cx + size.width * 0.22,
        size.height * 0.35,
        cx + size.width * 0.26,
        size.height,
      )
      ..close();
    canvas.drawShadow(path, Colors.black, 18, false);
    canvas.drawPath(path, skin);

    // Subtle wrist shading where the watch sits.
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx, size.height * 0.5),
          width: size.width * 0.42,
          height: size.height * 0.16),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.08)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
    );

    // Spotlight.
    canvas.drawCircle(
      Offset(cx, size.height * 0.42),
      size.width * 0.5,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.08),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(
              center: Offset(cx, size.height * 0.42),
              radius: size.width * 0.5),
        ),
    );

    // Floor reflection line for depth.
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 1;
    for (int i = 1; i <= 3; i++) {
      final y = size.height * (0.8 + i * 0.05);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
