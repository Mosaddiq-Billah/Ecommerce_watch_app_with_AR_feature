import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:google_mlkit_selfie_segmentation/google_mlkit_selfie_segmentation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/watch_3d.dart';
import '../widgets/watch_face.dart';
import '../widgets/watch_model_3d.dart';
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
  late final SelfieSegmenter _segmenter;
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
  int _flipVotes = 0;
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
    _segmenter = SelfieSegmenter(
      mode: SegmenterMode.stream,
      enableRawSizeMask: true,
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

      // Full-body pose first (best quality); close-up forearms rarely
      // register with the body model, so fall back to selfie segmentation,
      // which cleanly separates the arm from the background.
      var ok = _applyPoses(poses, up);
      if (!ok) {
        final mask = await _segmenter.processImage(input);
        if (mask != null && mounted) ok = _applyMask(mask, up);
      }
      if (!ok) _maybeUnlock();
    } catch (e) {
      debugPrint('pose frame error: $e');
    } finally {
      _busy = false;
    }
  }

  void _maybeUnlock() {
    if (_locked &&
        DateTime.now().difference(_lastHit) >
            const Duration(milliseconds: 900)) {
      setState(() => _locked = false);
    }
  }

  /// Shared sink for both trackers: smooths and commits one measurement.
  void _applyMeasurement(
      Offset anchor, Offset dir, double sizeTarget, double tiltTarget) {
    _lastHit = DateTime.now();

    // Both trackers hand in a signed hand-ward direction, but a single
    // frame can get it backwards. Keep continuity, yet accept a flip the
    // trackers insist on for several consecutive frames.
    var u = dir;
    if (u.dx * _angVec.dx + u.dy * _angVec.dy < 0) {
      _flipVotes++;
      if (_flipVotes >= 4) {
        _flipVotes = 0;
        _angVec = u; // snap to the corrected orientation
      } else {
        u = -u;
      }
    } else {
      _flipVotes = 0;
    }

    const a = 0.35;
    final newVec = _angVec + (u - _angVec) * 0.30;
    final wasLocked = _locked;
    setState(() {
      _anchor = _locked ? _anchor + (anchor - _anchor) * a : anchor;
      _angVec = newVec.distance == 0 ? _angVec : newVec / newVec.distance;
      _wSize = _locked ? _wSize + (sizeTarget - _wSize) * a : sizeTarget;
      _tilt = _tilt + (tiltTarget - _tilt) * 0.3;
      _tiltAxis = math.atan2(_angVec.dy, _angVec.dx);
      _locked = true;
    });
    if (!wasLocked) HapticFeedback.mediumImpact();
  }

  /// Close-up fallback: selfie segmentation separates the arm from the
  /// background (plain skin-tone filters confuse wood and beige walls
  /// with skin). The mask is reduced to sample points in upright image
  /// space and handed to the arm-fitting geometry.
  bool _applyMask(SegmentationMask mask, Size up) {
    if (_viewSize == Size.zero) return false;
    final wm = mask.width, hm = mask.height;
    final conf = mask.confidences;
    final stepX = math.max(1, wm ~/ 80);
    final stepY = math.max(1, hm ~/ 80);
    final pts = <Offset>[];
    int total = 0;
    for (int y = 0; y < hm; y += stepY) {
      final row = y * wm;
      for (int x = 0; x < wm; x += stepX) {
        total++;
        if (conf[row + x] < 0.7) continue;
        pts.add(Offset(
          (x + 0.5) * up.width / wm,
          (y + 0.5) * up.height / hm,
        ));
      }
    }
    return _fitArm(pts, total, up);
  }

  /// Fits a forearm to foreground sample points (upright image pixels):
  /// PCA gives the limb axis, a width profile along that axis finds the
  /// hand end (the end not touching the frame border) and the wrist (the
  /// narrowest slice between palm and forearm). Anchors the watch there.
  bool _fitArm(List<Offset> pts, int total, Size up) {
    final n = pts.length;
    // A real arm: not speckle noise, not the whole frame.
    if (n < total * 0.04 || n > total * 0.90) return false;

    double mx = 0, my = 0;
    for (final p in pts) {
      mx += p.dx;
      my += p.dy;
    }
    mx /= n;
    my /= n;
    double cxx = 0, cyy = 0, cxy = 0;
    for (final p in pts) {
      final ex = p.dx - mx, ey = p.dy - my;
      cxx += ex * ex;
      cyy += ey * ey;
      cxy += ex * ey;
    }
    cxx /= n;
    cyy /= n;
    cxy /= n;
    final theta = 0.5 * math.atan2(2 * cxy, cxx - cyy);
    final tr = cxx + cyy, det = cxx * cyy - cxy * cxy;
    final disc = math.sqrt(math.max(0, tr * tr / 4 - det));
    final l1 = tr / 2 + disc, l2 = math.max(tr / 2 - disc, 1e-9);

    // If the mask is not elongated (fist pointed at the camera), keep the
    // current direction rather than trusting a degenerate axis.
    var u = (l1 / l2) > 1.25
        ? Offset(math.cos(theta), math.sin(theta))
        : _angVec;
    final v = Offset(-u.dy, u.dx);

    // Width profile in slices along the limb axis.
    const ns = 26;
    double tMin = double.infinity, tMax = double.negativeInfinity;
    for (final p in pts) {
      final t = (p.dx - mx) * u.dx + (p.dy - my) * u.dy;
      if (t < tMin) tMin = t;
      if (t > tMax) tMax = t;
    }
    final span = tMax - tMin;
    if (span < up.longestSide * 0.12) return false;

    final cnt = List<int>.filled(ns, 0);
    final pMin = List<double>.filled(ns, double.infinity);
    final pMax = List<double>.filled(ns, double.negativeInfinity);
    final pSum = List<double>.filled(ns, 0);
    final border = List<int>.filled(ns, 0);
    final margin = up.longestSide * 0.035;
    for (final p in pts) {
      final t = (p.dx - mx) * u.dx + (p.dy - my) * u.dy;
      final w = (p.dx - mx) * v.dx + (p.dy - my) * v.dy;
      var i = ((t - tMin) / span * ns).floor();
      if (i < 0) i = 0;
      if (i >= ns) i = ns - 1;
      cnt[i]++;
      pSum[i] += w;
      if (w < pMin[i]) pMin[i] = w;
      if (w > pMax[i]) pMax[i] = w;
      if (p.dx < margin ||
          p.dy < margin ||
          p.dx > up.width - margin ||
          p.dy > up.height - margin) {
        border[i]++;
      }
    }

    // Trim noise tails off the profile.
    final maxCnt = cnt.reduce(math.max);
    int iLo = 0, iHi = ns - 1;
    while (iLo < ns && cnt[iLo] < maxCnt * 0.15) {
      iLo++;
    }
    while (iHi >= 0 && cnt[iHi] < maxCnt * 0.15) {
      iHi--;
    }
    if (iHi - iLo < 6) return false;

    // The forearm enters from a frame edge, so the end with the least
    // border contact is the hand.
    double borderFrac(int from, int to) {
      int c = 0, b = 0;
      for (int i = from; i <= to; i++) {
        c += cnt[i];
        b += border[i];
      }
      return c == 0 ? 1.0 : b / c;
    }

    final handAtHi =
        borderFrac(iHi - 2, iHi) < borderFrac(iLo, iLo + 2);

    // Wrist: the narrowest slice 15%-60% of the limb inward from the
    // hand end (skips the fingers and palm).
    final limb = iHi - iLo;
    int wi = -1;
    double wristW = double.infinity;
    for (int k = (limb * 0.15).round(); k <= (limb * 0.60).round(); k++) {
      final i = handAtHi ? iHi - k : iLo + k;
      if (i < iLo || i > iHi || cnt[i] == 0) continue;
      final wWidth = pMax[i] - pMin[i];
      if (wWidth < wristW) {
        wristW = wWidth;
        wi = i;
      }
    }
    if (wi < 0 || !wristW.isFinite) return false;

    // Wrist center: point on the axis plus the lateral offset of that
    // slice (the axis line can run off-center on a bent arm).
    final tW = tMin + (wi + 0.5) / ns * span;
    final lat = pSum[wi] / cnt[wi];
    final wristUp = Offset(
      mx + u.dx * tW + v.dx * lat,
      my + u.dy * tW + v.dy * lat,
    );
    final dir = handAtHi ? u : -u;

    // Cover-fit mapping to screen.
    final s = math.max(
        _viewSize.width / up.width, _viewSize.height / up.height);
    final wristScreen = Offset(
      (wristUp.dx - up.width / 2) * s + _viewSize.width / 2,
      (wristUp.dy - up.height / 2) * s + _viewSize.height / 2,
    );
    final wristWScreen = wristW * s;
    // The watch head sits a touch up the forearm from the wrist crease,
    // and its case diameter is a bit under the wrist width.
    final anchor = wristScreen - dir * (wristWScreen * 0.26);
    final size = (wristWScreen * 0.60).clamp(96.0, 330.0);

    _applyMeasurement(anchor, dir, size, 0.16);
    return true;
  }

  bool _applyPoses(List<Pose> poses, Size img) {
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

    if (wrist == null || elbow == null || _viewSize == Size.zero) {
      return false;
    }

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
    if (len < 24) return false;

    final u = fore / len;
    // The watch head sits a touch up the forearm from the wrist crease.
    final anchor = wS - u * (len * 0.12);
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

    _applyMeasurement(anchor, u, target, tilt);
    return true;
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
    _segmenter.close();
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
                                  return _watchWidget(
                                    selected,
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
    // A watch wraps the wrist like a bracelet: strap ACROSS the forearm
    // (it disappears around the wrist's sides) and crown (+X of the
    // model) pointing along the forearm toward the hand.
    final rot = _tiltAxis;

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
                child: _watchWidget(
                  selected,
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

    final box = _is3d(selected)
        ? WatchModel3D.boxFor(size)
        : Size(size * 1.3, h * 1.12);
    return [
      Positioned(
        left: _anchor.dx - box.width / 2,
        top: _anchor.dy - box.height / 2,
        width: box.width,
        height: box.height,
        child: IgnorePointer(
          child: _watchWidget(
            selected,
            size: size,
            rotation: rot,
            tilt: _tilt,
            // Pitch about the axis across the forearm, so the dial tips
            // toward the camera as the arm points into the frame.
            tiltAxisAngle: _tiltAxis + math.pi / 2,
          ),
        ),
      ),
    ];
  }

  /// The flagship gets the full polygon-mesh 3D model; the rest of the
  /// catalog uses the lighter perspective renderer.
  bool _is3d(dynamic selected) => selected.id == 'cv-001';

  Widget _watchWidget(
    dynamic selected, {
    required double size,
    double rotation = 0,
    double tilt = 0,
    double tiltAxisAngle = 0,
    bool castShadow = true,
  }) {
    if (_is3d(selected)) {
      return WatchModel3D(
        style: selected.style,
        size: size,
        rotation: rotation,
        tilt: tilt,
        tiltAxisAngle: tiltAxisAngle,
        castShadow: castShadow,
      );
    }
    return Watch3D(
      style: selected.style,
      size: size,
      rotation: rotation,
      tilt: tilt,
      tiltAxisAngle: tiltAxisAngle,
      castShadow: castShadow,
    );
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
