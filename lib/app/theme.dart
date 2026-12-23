import 'package:material_ui/material_ui.dart';

/// Matches the Coiffeur 4 you Basel warm editorial palette
/// (alabaster linen, rich espresso ink, and champagne gold accents).
class SalonColors {
  static const Color alabaster = Color(0xFFFAF7F2);
  static const Color linen = Color(0xFFF2ECE2);
  static const Color espresso = Color(0xFF231C18);
  static const Color stone = Color(0xFF6B6058);
  static const Color champagne = Color(0xFFC8A97E);
  static const Color champagneDark = Color(0xFF9C7B4F);
  static const Color hairline = Color(0xFFE4DBD0);
  static const Color emeraldBg = Color(0xFFECFDF5);
  static const Color emeraldText = Color(0xFF065F46);
  static const Color amberBg = Color(0xFFFFFBEB);
  static const Color amberText = Color(0xFF92400E);
  static const Color dangerBg = Color(0xFFFEF2F2);
  static const Color dangerText = Color(0xFF991B1B);
}

ThemeData buildSalonTheme() {
  final baseScheme = ColorScheme.fromSeed(
    seedColor: SalonColors.champagneDark,
    brightness: Brightness.light,
    surface: SalonColors.alabaster,
    primary: SalonColors.espresso,
    onPrimary: SalonColors.alabaster,
    secondary: SalonColors.champagneDark,
    onSecondary: SalonColors.alabaster,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: baseScheme,
    scaffoldBackgroundColor: SalonColors.alabaster,
    appBarTheme: const AppBarTheme(
      backgroundColor: SalonColors.alabaster,
      foregroundColor: SalonColors.espresso,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: SalonColors.espresso,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: SalonColors.hairline),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SalonColors.hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SalonColors.hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SalonColors.espresso, width: 1.4),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: SalonColors.espresso,
        foregroundColor: SalonColors.alabaster,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        textStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: SalonColors.espresso,
        side: const BorderSide(color: SalonColors.hairline),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: SalonColors.champagne.withValues(alpha: 0.25),
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected ? SalonColors.espresso : SalonColors.stone,
        );
      }),
    ),
    dividerTheme: const DividerThemeData(
      color: SalonColors.hairline,
      thickness: 1,
    ),
  );
}
