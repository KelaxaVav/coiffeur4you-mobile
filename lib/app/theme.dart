import 'package:material_ui/material_ui.dart';

/// Refined Coiffeur 4 you Basel design tokens — Swiss editorial warmth
/// meeting Material 3 & Apple HIG accessibility (WCAG AA+ contrast).
class SalonColors {
  // Warm Layered Surfaces
  static const Color alabaster = Color(0xFFFAF7F2);
  static const Color surfaceSubtle = Color(0xFFF3EDE3);
  static const Color surfaceElevated = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEBE3D7);

  // Editorial Ink Hierarchy
  static const Color espresso = Color(0xFF1D1714);
  static const Color espressoSoft = Color(0xFF2D241F);
  static const Color stone = Color(0xFF645A52);
  static const Color stoneLight = Color(0xFF8C8077);

  // Champagne Accents
  static const Color champagne = Color(0xFFCBB082);
  static const Color champagneSoft = Color(0xFFF3E9D8);
  static const Color champagneDark = Color(0xFF8E6B3C);

  // Hairlines & Borders
  static const Color hairline = Color(0xFFE6DDD1);
  static const Color hairlineStrong = Color(0xFFD5C8B8);

  // Semantic Status (AA+ contrast pairs)
  static const Color emeraldBg = Color(0xFFE8F7F0);
  static const Color emeraldBorder = Color(0xFFB7E4CE);
  static const Color emeraldText = Color(0xFF0B5D3B);

  static const Color amberBg = Color(0xFFFFF8E8);
  static const Color amberBorder = Color(0xFFEBD099);
  static const Color amberText = Color(0xFF844D0A);

  static const Color dangerBg = Color(0xFFFEEFEF);
  static const Color dangerBorder = Color(0xFFF5C2C2);
  static const Color dangerText = Color(0xFF9F1D1D);
}

class SalonTypography {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static const TextStyle eyebrow = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.6,
    color: SalonColors.champagneDark,
  );

  static const TextStyle displayTitle = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    height: 1.15,
    color: SalonColors.espresso,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: SalonColors.espresso,
  );

  static const TextStyle metricNumber = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    fontFeatures: tabular,
    color: SalonColors.alabaster,
  );

  static const TextStyle timeLabel = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    fontFeatures: tabular,
    color: SalonColors.espresso,
  );

  static const TextStyle priceTag = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    fontFeatures: tabular,
    color: SalonColors.espresso,
  );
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
    error: SalonColors.dangerText,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: baseScheme,
    scaffoldBackgroundColor: SalonColors.alabaster,
    appBarTheme: const AppBarTheme(
      backgroundColor: SalonColors.alabaster,
      foregroundColor: SalonColors.espresso,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleSpacing: 20,
      titleTextStyle: TextStyle(
        color: SalonColors.espresso,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
    ),
    cardTheme: CardThemeData(
      color: SalonColors.surfaceElevated,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: SalonColors.hairline),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: SalonColors.surfaceElevated,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      labelStyle: const TextStyle(fontSize: 14, color: SalonColors.stone),
      hintStyle: const TextStyle(fontSize: 14, color: SalonColors.stoneLight),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: SalonColors.hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: SalonColors.hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: SalonColors.espresso, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: SalonColors.dangerText),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: SalonColors.espresso,
        foregroundColor: SalonColors.alabaster,
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: SalonColors.espresso,
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: SalonColors.hairlineStrong),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: SalonColors.surfaceElevated,
      selectedColor: SalonColors.espresso,
      labelStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: SalonColors.espresso,
      ),
      secondaryLabelStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: SalonColors.alabaster,
      ),
      side: const BorderSide(color: SalonColors.hairline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return SalonColors.espresso;
          }
          return SalonColors.surfaceElevated;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return SalonColors.alabaster;
          }
          return SalonColors.stone;
        }),
        side: const WidgetStatePropertyAll(
          BorderSide(color: SalonColors.hairline),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: SalonColors.espresso,
      contentTextStyle: const TextStyle(
        color: SalonColors.alabaster,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      actionTextColor: SalonColors.champagne,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: SalonColors.surfaceElevated,
      indicatorColor: SalonColors.champagneSoft,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 22,
          color: selected ? SalonColors.espresso : SalonColors.stoneLight,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? SalonColors.espresso : SalonColors.stone,
        );
      }),
    ),
    dividerTheme: const DividerThemeData(
      color: SalonColors.hairline,
      thickness: 1,
      space: 1,
    ),
  );
}
