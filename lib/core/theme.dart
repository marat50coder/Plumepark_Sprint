import 'package:flutter/material.dart';

/// Central palette for the minimalist warm garden theme.
class AppColors {
  static const gold = Color(0xFFF5A623);
  static const goldDeep = Color(0xFFE8890B);
  static const green = Color(0xFF7CB342);
  static const greenDeep = Color(0xFF558B2F);
  static const cream = Color(0xFFFFF7E6);
  static const ink = Color(0xFF2E2A24);
  static const inkSoft = Color(0xFF6B6255);

  static const skyTop = Color(0xFFFDF3D6);
  static const skyBottom = Color(0xFFE9F3D0);

  static const danger = Color(0xFFE0552B);
  static const cyan = Color(0xFF35B7C7);
  static const purple = Color(0xFF8E63C9);

  static const glass = Color(0xF2FFFFFF);
  static const shadow = Color(0x33000000);
}

/// Backdrop gradient used across menu / shop screens.
const kAppBackground = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [AppColors.skyTop, AppColors.skyBottom],
);

class AppText {
  static const display = TextStyle(
    fontFamily: 'Baloo2',
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    letterSpacing: 0.2,
  );
  static const heading = TextStyle(
    fontFamily: 'Baloo2',
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );
  static const body = TextStyle(
    fontFamily: 'Quicksand',
    fontWeight: FontWeight.w600,
    color: AppColors.inkSoft,
  );
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.cream,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.gold,
      primary: AppColors.gold,
      secondary: AppColors.green,
      surface: AppColors.cream,
    ),
    fontFamily: 'Quicksand',
    textTheme: const TextTheme().apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),
  );
}
