import 'package:material_ui/material_ui.dart';

import '../../data/dummy_watches.dart';
import '../../theme.dart';
import '../../widgets/watch_face.dart';
import 'login_screen.dart';
import 'signup_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final featured = houseCatalog[0];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const Spacer(),
              // Hero watch with golden halo.
              Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    CvColors.gold.withValues(alpha: 0.18),
                    Colors.transparent,
                  ]),
                ),
                child:
                    WatchFace(style: featured.style, size: 210, showStrap: false),
              ),
              const Spacer(),
              GoldText(
                'Own Your Time',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .displaySmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              const Text(
                'LAMHA — timeless moments. Original Pakistani watches, '
                'none above Rs 7,000, each with free engraving and an '
                'Asli Passport. See it on your wrist before it is yours.',
                textAlign: TextAlign.center,
                style: TextStyle(color: CvColors.fog, height: 1.5),
              ),
              const SizedBox(height: 36),
              ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SignupScreen())),
                child: const Text('CREATE ACCOUNT'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LoginScreen())),
                child: const Text('SIGN IN'),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
