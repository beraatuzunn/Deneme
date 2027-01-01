import 'dart:ui' show FontVariation;

import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFFEEF1EC);
  static const ink = Color(0xFF17251E);
  static const primary = Color(0xFF1F6B47);
  static const tag = Color(0xFFFFD84D);
  static const grid = Color(0x1F17251E);
}

const _fontFamily = 'Bricolage Grotesque';

// Değişken fontta kalın yazı için 'wght' ekseni ayrıca verilir.
const _titleStyle = TextStyle(
  fontFamily: _fontFamily,
  fontSize: 22,
  fontWeight: FontWeight.w700,
  fontVariations: [FontVariation('wght', 700)],
  color: AppColors.ink,
);

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.tag,
    onSecondary: AppColors.ink,
    surface: AppColors.background,
    onSurface: AppColors.ink,
  );

  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: _fontFamily,
    scaffoldBackgroundColor: AppColors.background,
  );

  return base.copyWith(
    textTheme: base.textTheme.copyWith(titleLarge: _titleStyle),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      scrolledUnderElevation: 0,
      titleTextStyle: _titleStyle,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.tag,
    ),
  );
}
