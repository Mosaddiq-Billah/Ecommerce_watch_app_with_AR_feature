import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/watch_face.dart';
import 'product_detail_screen.dart';

/// AR-style virtual try-on: live camera feed with the selected watch
/// rendered on top. Drag to position it on your wrist, pinch to resize,
/// twist to rotate. Falls back to an illustrated wrist when no camera
/// is available (desktop, emulator, permission denied).
class TryOnScreen extends StatefulWidget {
  final String? initialWatchId;
  const TryOnScreen({super.key, this.initialWatchId});

  @override
  State<TryOnScreen> createState() => _TryOnScreenState();
}

class _TryOnScreenState extends State<TryOnScreen>
    with WidgetsBindingObserver {
  CameraController? _camera;
  bool _cameraFailed = false;
  bool _initializing = true;

  String? _watchId;
  Offset _position = Offset.zero; // relative to center
  double _scale = 1.0;
  double _rotation = 0.0;

  // gesture bookkeeping
  double _startScale = 1.0;
  double _startRotation = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _watchId = widget.initialWatchId;
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) throw CameraException('none', 'No cameras');
      final back = cams.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cams.first,
      );
      final controller = CameraController(back, ResolutionPreset.high,
          enableAudio: false);
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _initializing = false;
      });
    } catch (e) {
      debugPrint('camera unavailable: $e');
      if (mounted) {
        setState(() {
          _cameraFailed = true;
          _initializing = false;
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cam = _camera;
    if (cam == null || !cam.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      cam.dispose();
      _camera = null;
    } else if (state == AppLifecycleState.resumed && _camera == null) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final watches = app.catalog;
    final selected =
        app.byId(_watchId ?? '') ?? watches.first;
    final standalone = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Virtual Try-On'),
        backgroundColor: Colors.black.withValues(alpha: 0.4),
        automaticallyImplyLeading: standalone,
        actions: [
          IconButton(
            tooltip: 'Reset position',
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () => setState(() {
              _position = Offset.zero;
              _scale = 1.0;
              _rotation = 0.0;
            }),
          ),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: Column(
        children: [
          Expanded(
            child: ClipRect(
              child: GestureDetector(
                onScaleStart: (d) {
                  _startScale = _scale;
                  _startRotation = _rotation;
                },
                onScaleUpdate: (d) => setState(() {
                  _position += d.focalPointDelta;
                  _scale = (_startScale * d.scale).clamp(0.4, 2.6);
                  _rotation = _startRotation + d.rotation;
                }),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // ---------- backdrop: camera or illustrated wrist ----------
                    if (_camera != null && _camera!.value.isInitialized)
                      CameraPreview(_camera!)
                    else if (_initializing)
                      const Center(child: CircularProgressIndicator())
                    else
                      const _WristBackdrop(),

                    // ---------- the watch ----------
                    Center(
                      child: Transform.translate(
                        offset: _position,
                        child: Transform.rotate(
                          angle: _rotation,
                          child: Transform.scale(
                            scale: _scale,
                            child: WatchFace(
                                style: selected.style,
                                size: 170,
                                showStrap: true),
                          ),
                        ),
                      ),
                    ),

                    // ---------- hint ----------
                    Positioned(
                      bottom: 14,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Text(
                            _cameraFailed
                                ? 'No camera found — using studio wrist. '
                                  'Drag · pinch · twist'
                                : 'Point at your wrist · drag · pinch · twist',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16),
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
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16),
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

    // Decorative arc marks, hinting at AR tracking.
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = CvColors.gold.withValues(alpha: 0.5);
    final target =
        Rect.fromCircle(center: Offset(cx, size.height * 0.5), radius: 130);
    for (int i = 0; i < 4; i++) {
      canvas.drawArc(
          target, i * math.pi / 2 + 0.25, math.pi / 2 - 0.5, false, arc);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
