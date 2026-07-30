import '../core/mist_cipher.dart';

/// Central configuration for the gray flow. Every credential ships as an
/// obfuscated byte array and is decoded lazily through [revealBytes].
///
/// Regenerate arrays with `dart run tool/encode_plume_values.dart` after any
/// change to `mist_cipher.dart` and confirm the printed VERIFY line matches
/// the source plaintext.
///
/// The gate stays disabled (white game only) until [configEndpoint],
/// [appsFlyerKey] and [firebaseProjectNumber] are all non-empty.
abstract final class PlumeGateConfig {
  // App identity — Plumepark Sprint.
  static const String appTitle = 'Plumepark Sprint';
  static const String bundleId = 'com.plumepark.sprintgame';

  /// iOS App Store numeric id (drives GCD lookups + the store_id field).
  static const String iosStoreId = '6792740828';

  static const int pushSnoozeSeconds = 259200; // 3 days.
  static const int organicRecheckSeconds = 6;

  // ── Encoded strings (regenerate with tool/encode_plume_values.dart) ──

  static const List<int> _blobConfig = <int>[
    54, 129, 208, 9, 74, 184, 96, 100, 117, 204, 58, 137, 202, 110, 181, 136,
    214, 142, 78, 246, 238, 61, 158, 228, 157, 72, 43, 29, 200, 67, 19, 17,
    137, 249, 219, 201, 185, 167,
  ];
  static const List<int> _blobPrivacy = <int>[
    54, 129, 208, 9, 74, 184, 96, 100, 117, 204, 58, 137, 202, 110, 181, 136,
    214, 142, 78, 246, 238, 61, 158, 228, 157, 72, 43, 29, 217, 41, 82, 145,
    129, 121, 182, 51, 56, 153, 227, 213, 8, 211, 227, 99, 211, 95, 155,
  ];
  static const List<int> _blobSupport = <int>[
    54, 129, 208, 9, 74, 184, 96, 100, 117, 204, 58, 137, 202, 110, 181, 136,
    214, 142, 78, 246, 238, 61, 158, 228, 157, 72, 43, 29, 201, 55, 144, 161,
    143, 91, 130, 180, 185, 175, 35, 173,
  ];
  static const List<int> _blobGcd = <int>[
    54, 129, 208, 9, 74, 184, 96, 100, 130, 107, 254, 132, 218, 92, 98, 32,
    237, 238, 82, 236, 190, 83, 98, 70, 96, 199, 35, 62, 4, 63, 19, 169, 148,
    185, 226, 211, 106, 143, 36, 237, 10, 137, 66, 9, 110, 181, 107,
  ];
  static const List<int> _blobWebkit = <int>[
    104, 9, 205, 52, 102, 224, 227, 52,
  ];
  static const List<int> _blobSafari = <int>[111, 10, 121, 167];
  static const List<int> _blobSafariTail = <int>[104, 9, 209, 52, 102];
  static const List<int> _blobAppsFlyerKey = <int>[
    41, 63, 60, 35, 169, 166, 147, 70, 129, 138, 86, 249, 139, 98, 243, 106,
    255, 20, 226, 92, 35, 141,
  ];
  static const List<int> _blobFirebaseProject = <int>[
    109, 9, 201, 39, 118, 176, 226, 36, 182, 17, 11, 35,
  ];
  static const List<int> _blobOneLinkHost = <int>[
    46, 132, 204, 147, 171, 36, 207, 254, 126, 105, 46, 4, 138, 98, 240, 170,
    210, 47, 154, 231, 238, 61, 229, 228, 163, 7,
  ];

  // Cached decoded strings — each blob is decoded once, on first access, then
  // memoised. Cuts per-request work and keeps a single source of truth per
  // field so the gateReady check can't disagree with the callers.
  static String? _cachedConfig;
  static String? _cachedPrivacy;
  static String? _cachedSupport;
  static String? _cachedGcd;
  static String? _cachedWebkit;
  static String? _cachedSafari;
  static String? _cachedSafariTail;
  static String? _cachedAppsFlyerKey;
  static String? _cachedFirebaseProject;
  static String? _cachedOneLink;

  static String get configEndpoint =>
      _cachedConfig ??= revealBytes(_blobConfig);
  static String get privacyUrl => _cachedPrivacy ??= revealBytes(_blobPrivacy);
  static String get supportUrl => _cachedSupport ??= revealBytes(_blobSupport);
  static String get gcdBase => _cachedGcd ??= revealBytes(_blobGcd);
  static String get webKitVersion =>
      _cachedWebkit ??= revealBytes(_blobWebkit);
  static String get safariVersion =>
      _cachedSafari ??= revealBytes(_blobSafari);
  static String get safariTail =>
      _cachedSafariTail ??= revealBytes(_blobSafariTail);
  static String get appsFlyerKey =>
      _cachedAppsFlyerKey ??= revealBytes(_blobAppsFlyerKey);
  static String get firebaseProjectNumber =>
      _cachedFirebaseProject ??= revealBytes(_blobFirebaseProject);
  static String get oneLinkHost =>
      _cachedOneLink ??= revealBytes(_blobOneLinkHost);

  static String get platformStoreId => 'id$iosStoreId';

  /// Gate needs config endpoint + AF key + Firebase project number only.
  /// Never gate on optional values (OneLink etc.) — a missing optional field
  /// would silently switch the whole app to white-only.
  static bool get gateReady {
    for (final part in <String>[
      configEndpoint,
      appsFlyerKey,
      firebaseProjectNumber,
    ]) {
      if (part.isEmpty) return false;
    }
    return true;
  }
}
