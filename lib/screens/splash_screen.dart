import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/watch.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/watch_face.dart';
import 'auth/welcome_screen.dart';
import 'shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..forward();
    _go();
  }

  Future<void> _go() async {
    await Future.delayed(const Duration(milliseconds: 2100));
    if (!mounted) return;
    final auth = context.read<AuthService>();
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, a, _) => FadeTransition(
        opacity: a,
        child: auth.signedIn ? const ShellScreen() : const WelcomeScreen(),
      ),
      transitionDuration: const Duration(milliseconds: 500),
    ));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _c, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween(begin: 0.85, end: 1.0).animate(
                CurvedAnimation(parent: _c, curve: Curves.easeOutBack)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const WatchFace(
                  style: WatchStyle(
                    dialColorCenter: Color(0xFF1C2230),
                    dialColorEdge: Color(0xFF0A0D14),
                    indexStyle: IndexStyle.roman,
                    guillocheDial: true,
                    hasDate: false,
                  ),
                  size: 150,
                  showStrap: false,
                ),
                const SizedBox(height: 32),
                GoldText(
                  'ChronoVault',
                  style: Theme.of(context)
                      .textTheme
                      .displaySmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text(
                  'C U R A T E D   T I M E P I E C E S',
                  style: TextStyle(
                      color: CvColors.fog, fontSize: 11, letterSpacing: 3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
