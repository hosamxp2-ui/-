import 'package:flutter/material.dart';

abstract final class AppColors {
  static const ivory = Color(0xFFF9F5EA);
  static const green = Color(0xFF14463A);
  static const gold = Color(0xFFB08D57);
  static const ink = Color(0xFF1F2723);
  static const card = Colors.white;
}

ThemeData appTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.green).copyWith(
    primary: AppColors.green,
    secondary: AppColors.gold,
    surface: AppColors.ivory,
    onSurface: AppColors.ink,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.ivory,
    fontFamily: 'Amiri',
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.ivory,
      foregroundColor: AppColors.green,
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.card,
      indicatorColor: Color(0x3314463A),
    ),
    dividerColor: const Color(0x55B08D57),
  );
}
