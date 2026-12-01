import 'package:flutter/material.dart';

class BossColors {
  // Core sci-fi backdrop & accent tokens (preserved for existing tests & core painters)
  static const bgDark = Color(0xFF040812);
  static const amberGlow = Color(0xFFFFB300);
  static const amberBright = Color(0xFFFFD54F);
  static const amberDeep = Color(0xFFFF8F00);

  static const blueCore = Color(0xFF29B6F6);
  static const blueDeep = Color(0xFF1565C0);
  static const blueBright = Color(0xFF81D4FA);

  // Full AntiGem glassmorphic surface & crisp 1dp border tokens
  static const bgCanvas = Color(0xFF090D16);
  static const surfaceGlass = Color(0xFF111827);
  static const surfaceElevated = Color(0xFF172033);
  static const borderCrisp = Color(0xFF223047);

  static const bgDrawer = bgCanvas;
  static const bgTopBar = bgCanvas;
  static const cardDark = surfaceGlass;
  static const cardElevated = surfaceElevated;
  static const borderSubtle = Color(0xFF1E293B);

  static const crimsonArmor = Color(0xFFD32F2F);
  static const crimsonDeep = Color(0xFF7F0000);
  static const steelSlate = Color(0xFF23344D);

  static const textPrimary = Color(0xFFF3F6FC);
  static const textMuted = Color(0xFF8FA3BF);
  static const errorCoral = Color(0xFFFF6E6E);
}

ThemeData buildBossTheme() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: BossColors.bgCanvas,
      colorScheme: const ColorScheme.dark(
        primary: BossColors.blueCore,
        secondary: BossColors.amberGlow,
        tertiary: BossColors.blueBright,
        surface: BossColors.surfaceGlass,
        error: BossColors.errorCoral,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: BossColors.bgCanvas,
        foregroundColor: BossColors.textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardColor: BossColors.surfaceGlass,
      dividerTheme: const DividerThemeData(
        color: BossColors.borderSubtle,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: BossColors.surfaceElevated,
        contentTextStyle: const TextStyle(color: BossColors.textPrimary, fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: BossColors.borderCrisp, width: 1),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BossColors.surfaceGlass,
        labelStyle: const TextStyle(color: BossColors.textMuted, fontSize: 13),
        hintStyle: TextStyle(color: BossColors.textMuted.withValues(alpha: 0.72)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BossColors.borderCrisp, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BossColors.borderCrisp, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BossColors.amberGlow, width: 1.4),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: BossColors.surfaceGlass,
        selectedColor: BossColors.amberGlow.withValues(alpha: 0.18),
        side: const BorderSide(color: BossColors.borderCrisp, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: const TextStyle(color: BossColors.textPrimary, fontSize: 12),
      ),
    );
