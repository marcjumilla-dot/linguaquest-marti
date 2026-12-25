import 'package:material_ui/material_ui.dart';

/// Explorer Adventure visual theme tailored for a 10-year-old learner:
/// crisp contrast, warm light canvas, energetic teal/amber accents,
/// neither preschool-childish nor corporate-adult.
class AppTheme {
  AppTheme._();

  static const Color primaryTeal = Color(0xFF1F7A6E);
  static const Color deepNavy = Color(0xFF18314F);
  static const Color warmAmber = Color(0xFFE89A2C);
  static const Color coralFeedback = Color(0xFFD9534F);
  static const Color emeraldSuccess = Color(0xFF2E9E62);
  static const Color canvasWarm = Color(0xFFF6F8F7);
  static const Color cardSurface = Color(0xFFFFFFFF);

  static Color parseHex(String hex) {
    final cleaned = hex.replaceFirst('#', '');
    final value = int.tryParse('FF$cleaned', radix: 16);
    return value != null ? Color(value) : primaryTeal;
  }

  static ThemeData lightTheme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primaryTeal,
      primary: primaryTeal,
      secondary: warmAmber,
      surface: canvasWarm,
      error: coralFeedback,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvasWarm,
      appBarTheme: const AppBarTheme(
        backgroundColor: canvasWarm,
        foregroundColor: deepNavy,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: deepNavy,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFE2E8EC), width: 1.2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          side: const BorderSide(color: Color(0xFFC8D4DC), width: 1.4),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: deepNavy,
          fontSize: 26,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
        titleLarge: TextStyle(
          color: deepNavy,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: deepNavy,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: TextStyle(
          color: Color(0xFF223447),
          fontSize: 16,
          height: 1.4,
        ),
        bodyMedium: TextStyle(
          color: Color(0xFF475A6E),
          fontSize: 14,
          height: 1.4,
        ),
      ),
    );
  }
}
