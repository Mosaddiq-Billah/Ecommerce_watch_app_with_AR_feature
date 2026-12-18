import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'providers/app_state.dart';
import 'screens/splash_screen.dart';
import 'services/auth_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final auth = AuthService();
  await auth.init(); // Initializes Firebase, or falls back to demo mode.

  final appState = AppState(auth);
  await appState.load();

  runApp(ChronoVaultApp(auth: auth, appState: appState));
}

class ChronoVaultApp extends StatelessWidget {
  final AuthService auth;
  final AppState appState;
  const ChronoVaultApp(
      {super.key, required this.auth, required this.appState});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: appState),
      ],
      child: MaterialApp(
        title: 'ChronoVault',
        debugShowCheckedModeBanner: false,
        theme: CvTheme.dark(),
        home: const SplashScreen(),
      ),
    );
  }
}
