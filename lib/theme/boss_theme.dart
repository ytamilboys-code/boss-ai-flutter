import 'package:flutter/material.dart';

class BossColors {
  static const bgDark = Color(0xFF040812);
  static const bgDrawer = Color(0xFF070E1D);
  static const bgTopBar = Color(0xFF060C19);
  static const cardDark = Color(0xFF0B1426);
  static const cardElevated = Color(0xFF111F38);
  static const borderSubtle = Color(0xFF1D3557);

  static const amberGlow = Color(0xFFFFB300);
  static const amberBright = Color(0xFFFFD54F);
  static const amberDeep = Color(0xFFFF8F00);

  static const blueCore = Color(0xFF29B6F6);
  static const blueDeep = Color(0xFF1565C0);
  static const blueBright = Color(0xFF81D4FA);

  static const crimsonArmor = Color(0xFFD32F2F);
  static const crimsonDeep = Color(0xFF7F0000);
  static const steelSlate = Color(0xFF23344D);

  static const textPrimary = Color(0xFFF1F5FB);
  static const textMuted = Color(0xFF8AA4C8);
  static const errorCoral = Color(0xFFFF6E6E);
}

ThemeData buildBossTheme() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: BossColors.bgDark,
      colorScheme: const ColorScheme.dark(
        primary: BossColors.blueCore,
        secondary: BossColors.amberGlow,
        tertiary: BossColors.blueBright,
        surface: BossColors.cardDark,
        error: BossColors.errorCoral,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: BossColors.bgTopBar,
        foregroundColor: BossColors.textPrimary,
        elevation: 0,
      ),
      cardColor: BossColors.cardDark,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BossColors.cardDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BossColors.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BossColors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BossColors.amberGlow, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: BossColors.cardElevated,
        selectedColor: BossColors.amberGlow.withValues(alpha: 0.22),
        side: const BorderSide(color: BossColors.borderSubtle),
        labelStyle: const TextStyle(color: BossColors.textPrimary, fontSize: 12),
      ),
    );
