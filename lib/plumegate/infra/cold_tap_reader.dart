import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// Reads (and clears) the cold-start push URL that [SceneDelegate] wrote into
/// UserDefaults when the app was launched from a killed state by a push tap.
///
/// The Dart key here (`pps_cold_tap`) MUST stay in sync with
/// `SceneDelegate.launchRouteKey` (`flutter.pps_cold_tap`) — the `flutter.`
/// prefix is how UserDefaults ↔ SharedPreferences are bridged.
class ColdTapReader {
  static const String _dartKey = 'pps_cold_tap';

  static Future<String?> consume() async {
    if (!Platform.isIOS) return null;
    try {
      final preferences = await SharedPreferences.getInstance();
      final value = preferences.getString(_dartKey)?.trim();
      if (value == null || value.isEmpty) return null;
      await preferences.remove(_dartKey);
      return value;
    } catch (_) {
      return null;
    }
  }
}
