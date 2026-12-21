import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// LAMHA design language — "Gold on Black" from Catalogue Vol. I:
/// black #0E0E0D fading from charcoal, core gold #C7A25B, a shifting
/// antique-to-champagne gold like light on a polished case, and a
/// quieter taupe for taglines. Serif display type. Built once, used
/// everywhere.
class CvColors {
  static const Color obsidian = Color(0xFF0E0E0D); // Black — scaffold
  static const Color graphite = Color(0xFF1A1A18); // cards
  static const Color slate = Color(0xFF262626); // Charcoal — fields
  static const Color line = Color(0xFF34332E); // hairline borders
  static const Color gold = Color(0xFFC7A25B); // Gold — core accent
  static const Color goldBright = Color(0xFFDCBC6F); // Soft Gold
  static const Color champagne = Color(0xFFEFDD9F); // Champagne
  static const Color ivory = Color(0xFFF5F2EA); // primary text
  static const Color fog = Color(0xFFB1A78B); // Tagline Taupe — secondary
  static const Color emerald = Color(0xFF3DAE7D); // success / price up
  static const Color ruby = Color(0xFFE05A5A); // errors / sale
  static const Color azure = Color(0xFF5B8DEF); // info

  // Antique Gold -> Champagne -> Antique Gold: the shifting gold that
  // copies the way polished metal catches light on a real watch case.
  static const LinearGradient goldSweep = LinearGradient(
    colors: [Color(0xFF997C52), Color(0xFFEFDD9F), Color(0xFF997C52)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class CvTheme {
  static ThemeData dark() {
    final base = ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: CvColors.obsidian,
      colorScheme: const ColorScheme.dark(
        primary: CvColors.gold,
        onPrimary: Color(0xFF14110A),
        secondary: CvColors.goldBright,
        onSecondary: Color(0xFF14110A),
        surface: CvColors.graphite,
        onSurface: CvColors.ivory,
        error: CvColors.ruby,
      ),
    );

    final text = base.textTheme;
    final serif = GoogleFonts.playfairDisplayTextTheme(text);
    final sans = GoogleFonts.interTextTheme(text);

    return base.copyWith(
      textTheme: sans.copyWith(
        displayLarge: serif.displayLarge?.copyWith(color: CvColors.ivory),
        displayMedium: serif.displayMedium?.copyWith(color: CvColors.ivory),
        displaySmall: serif.displaySmall?.copyWith(color: CvColors.ivory),
        headlineLarge: serif.headlineLarge
            ?.copyWith(color: CvColors.ivory, fontWeight: FontWeight.w600),
        headlineMedium: serif.headlineMedium
            ?.copyWith(color: CvColors.ivory, fontWeight: FontWeight.w600),
        headlineSmall: serif.headlineSmall
            ?.copyWith(color: CvColors.ivory, fontWeight: FontWeight.w600),
        titleLarge: sans.titleLarge
            ?.copyWith(color: CvColors.ivory, fontWeight: FontWeight.w600),
        bodyLarge: sans.bodyLarge?.copyWith(color: CvColors.ivory),
        bodyMedium: sans.bodyMedium?.copyWith(color: CvColors.fog),
        bodySmall: sans.bodySmall?.copyWith(color: CvColors.fog),
        labelLarge: sans.labelLarge?.copyWith(
            color: CvColors.ivory, letterSpacing: 1.1, fontWeight: FontWeight.w600),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: CvColors.ivory,
      ),
      cardTheme: CardThemeData(
        color: CvColors.graphite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: CvColors.line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CvColors.slate,
        hintStyle: const TextStyle(color: CvColors.fog),
        labelStyle: const TextStyle(color: CvColors.fog),
        prefixIconColor: CvColors.fog,
        suffixIconColor: CvColors.fog,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: CvColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: CvColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: CvColors.gold, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: CvColors.ruby),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: CvColors.ruby, width: 1.4),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: CvColors.gold,
          foregroundColor: const Color(0xFF14110A),
          minimumSize: const Size.fromHeight(54),
          textStyle: const TextStyle(
              fontWeight: FontWeight.w700, letterSpacing: 1.2, fontSize: 15),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: CvColors.gold,
          side: const BorderSide(color: CvColors.gold),
          minimumSize: const Size.fromHeight(54),
          textStyle: const TextStyle(
              fontWeight: FontWeight.w600, letterSpacing: 1.1, fontSize: 15),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: CvColors.goldBright),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: CvColors.slate,
        selectedColor: CvColors.gold,
        labelStyle: const TextStyle(color: CvColors.ivory, fontSize: 13),
        side: const BorderSide(color: CvColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      dividerTheme: const DividerThemeData(color: CvColors.line, thickness: 1),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: CvColors.graphite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: CvColors.slate,
        contentTextStyle: const TextStyle(color: CvColors.ivory),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: CvColors.gold,
        inactiveTrackColor: CvColors.line,
        thumbColor: CvColors.goldBright,
        overlayColor: Color(0x33C7A25B),
      ),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: CvColors.gold),
      tabBarTheme: const TabBarThemeData(
        labelColor: CvColors.gold,
        unselectedLabelColor: CvColors.fog,
        indicatorColor: CvColors.gold,
      ),
    );
  }
}

/// Gold gradient text used for brand moments.
class GoldText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  const GoldText(this.text, {super.key, this.style, this.textAlign});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) => CvColors.goldSweep.createShader(bounds),
      blendMode: BlendMode.srcIn,
      child: Text(text, style: style, textAlign: textAlign),
    );
  }
}
