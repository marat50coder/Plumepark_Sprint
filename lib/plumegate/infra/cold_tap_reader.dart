import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// Reads (and clears) the cold-start push URL that [SceneDelegate] wrote
/// into UserDefaults when the app was launched from a killed state by a
/// push tap.
///
/// The Dart key here (`pps_cold_tap`) MUST stay in sync with
/// `SceneDelegate.launchRouteKey` (`flutter.pps_cold_tap`) — the `flutter.`
/// prefix is how UserDefaults ↔ SharedPreferences are bridged.
class ColdTapReader {
  ColdTapReader._();

  static const String _bridgeKey = 'pps_cold_tap';

  /// Returns the pending cold-start URL, or `null` when none was captured.
  /// The value is deleted before it is returned so a subsequent launch never
  /// replays it.
  static Future<String?> consume() async {
    if (!Platform.isIOS) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_bridgeKey);
      final trimmed = raw?.trim();
      if (trimmed == null || trimmed.isEmpty) return null;
      await prefs.remove(_bridgeKey);
      return trimmed;
    } catch (_) {
      return null;
    }
  }
}
