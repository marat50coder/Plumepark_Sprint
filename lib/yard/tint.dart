import 'package:flutter/material.dart';

/// Central palette for the minimalist warm garden theme.
class YardTint {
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
const kYardWash = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [YardTint.skyTop, YardTint.skyBottom],
);

class YardType {
  static const display = TextStyle(
    fontFamily: 'Baloo2',
    fontWeight: FontWeight.w700,
    color: YardTint.ink,
    letterSpacing: 0.2,
  );
  static const heading = TextStyle(
    fontFamily: 'Baloo2',
    fontWeight: FontWeight.w600,
    color: YardTint.ink,
  );
  static const body = TextStyle(
    fontFamily: 'Quicksand',
    fontWeight: FontWeight.w600,
    color: YardTint.inkSoft,
  );
}

ThemeData weaveYardTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: YardTint.cream,
    colorScheme: ColorScheme.fromSeed(
      seedColor: YardTint.gold,
      primary: YardTint.gold,
      secondary: YardTint.green,
      surface: YardTint.cream,
    ),
    fontFamily: 'Quicksand',
    splashFactory: InkRipple.splashFactory,
    visualDensity: VisualDensity.standard,
    textTheme: const TextTheme().apply(
      bodyColor: YardTint.ink,
      displayColor: YardTint.ink,
    ),
  );
}
