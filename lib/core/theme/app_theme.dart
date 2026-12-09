import 'package:flutter/material.dart';

/// Material 3 theme and semantic domain colors for the Lawn Booking app.
class AppTheme {
  const AppTheme._();

  static const Color primarySeed = Color(0xFF1B6B4A);
  static const Color secondaryGold = Color(0xFFC58B1A);

  // Semantic slot & status palette
  static const Color daySlotFg = Color(0xFFB45309);
  static const Color daySlotBg = Color(0xFFFEF3C7);
  static const Color daySlotBorder = Color(0xFFF59E0B);

  static const Color nightSlotFg = Color(0xFF3730A3);
  static const Color nightSlotBg = Color(0xFFE0E7FF);
  static const Color nightSlotBorder = Color(0xFF6366F1);

  static const Color fullDayFg = Color(0xFF0F766E);
  static const Color fullDayBg = Color(0xFFCCFBF1);

  static const Color paidFg = Color(0xFF15803D);
  static const Color paidBg = Color(0xFFDCFCE7);

  static const Color pendingFg = Color(0xFFC2410C);
  static const Color pendingBg = Color(0xFFFFEDD5);

  static const Color tentativeFg = Color(0xFF9A3412);
  static const Color tentativeBg = Color(0xFFFEF08A);

  static const Color cancelledFg = Color(0xFF6B7280);
  static const Color cancelledBg = Color(0xFFF3F4F6);

  static ThemeData buildLightTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primarySeed,
      secondary: secondaryGold,
      brightness: Brightness.light,
      surface: const Color(0xFFF7F9F8),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF4F7F5),
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant.withAlpha(110)),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.8),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: colorScheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}
