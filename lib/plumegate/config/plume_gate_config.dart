import '../core/mist_cipher.dart';

/// Central configuration for the gray flow. Every secret is an obfuscated byte
/// array decoded lazily through [revealBytes]; regenerate them with
/// `dart run tool/encode_plume_values.dart` after any seed change and confirm
/// the printed VERIFY block round-trips exactly.
///
/// The gate stays disabled (white game only) until [configEndpoint],
/// [appsFlyerKey] and [firebaseProjectNumber] are all non-empty.
abstract final class PlumeGateConfig {
  // App identity — Plumepark Sprint.
  static const String appTitle = 'Plumepark Sprint';
  static const String bundleId = 'com.plumepark.sprintgame';

  /// iOS App Store numeric id (drives GCD lookups + the store_id field).
  static const String iosStoreId = '6792740828';

  static const int pushSnoozeSeconds = 259200; // 3 days
  static const int organicRecheckSeconds = 6;

  // ── Encoded secrets (dart run tool/encode_plume_values.dart) ──────────
  // config endpoint — https://plumeparksprint.com/config.php
  static const List<int> _configEndpoint = <int>[
    242, 21, 236, 179, 138, 0, 184, 236, 63, 236, 9, 79, 214, 187, 191, 208,
    125, 205, 63, 231, 77, 53, 134, 0, 147, 102, 75, 2, 70, 150, 3, 96, 122,
    168, 94, 226, 245, 224,
  ];
  // privacy policy URL — https://plumeparksprint.com/privacy-policy.html
  static const List<int> _privacy = <int>[
    242, 21, 236, 179, 138, 0, 184, 236, 63, 236, 9, 79, 214, 187, 191, 208,
    125, 205, 63, 231, 77, 53, 134, 0, 147, 102, 75, 2, 83, 153, 254, 112, 114,
    164, 169, 159, 253, 223, 219, 208, 247, 186, 144, 71, 211, 34, 58,
  ];
  // support URL — https://plumeparksprint.com/support.html
  static const List<int> _support = <int>[
    242, 21, 236, 179, 138, 0, 184, 236, 63, 236, 9, 79, 214, 187, 191, 208,
    125, 205, 63, 231, 77, 53, 134, 0, 147, 102, 75, 2, 86, 156, 5, 106, 128,
    179, 164, 160, 245, 228, 220, 211,
  ];
  // AppsFlyer GCD base — https://gcdsdk.appsflyer.com/install_data/v5.0/
  static const List<int> _gcd = <int>[
    242, 21, 236, 179, 138, 0, 184, 236, 54, 227, 248, 85, 213, 182, 140, 191,
    130, 202, 66, 219, 80, 64, 119, 68, 94, 90, 77, 64, 18, 144, 3, 109, 133,
    162, 156, 222, 236, 212, 208, 219, 245, 112, 216, 20, 141, 229, 253,
  ];
  // User-Agent version fragments — bumped per project (see gray_user_agent).
  static const List<int> _webkit = <int>[192, 209, 173, 113, 72, 244, 186, 242];
  static const List<int> _safari = <int>[187, 217, 166, 121];
  static const List<int> _safariTail = <int>[192, 209, 172, 113, 72];
  // AppsFlyer Dev Key
  static const List<int> _appsFlyerKey = <int>[
    1, 231, 201, 143, 92, 249, 249, 40, 51, 250, 226, 46, 234, 185, 198, 148,
    84, 161, 38, 188, 26, 13,
  ];
  // Firebase project number (GCM_SENDER_ID)
  static const List<int> _firebaseProject = <int>[
    189, 209, 170, 119, 77, 252, 190, 244, 2, 182, 205, 18,
  ];
  // OneLink host — OPTIONAL, must NEVER gate the flow.
  static const List<int> _oneLinkHost = <int>[
    250, 13, 237, 176, 124, 54, 234, 47, 58, 243, 4, 84, 218, 185, 210, 140,
    129, 200, 52, 225, 77, 53, 125, 0, 157, 92,
  ];

  static String get configEndpoint => revealBytes(_configEndpoint);
  static String get privacyUrl => revealBytes(_privacy);
  static String get supportUrl => revealBytes(_support);
  static String get gcdBase => revealBytes(_gcd);
  static String get webKitVersion => revealBytes(_webkit);
  static String get safariVersion => revealBytes(_safari);
  static String get safariTail => revealBytes(_safariTail);
  static String get appsFlyerKey => revealBytes(_appsFlyerKey);
  static String get firebaseProjectNumber => revealBytes(_firebaseProject);
  static String get oneLinkHost => revealBytes(_oneLinkHost);

  static String get platformStoreId => 'id$iosStoreId';

  /// Gate needs config endpoint + AF key + Firebase project number only.
  /// ⚠️ Never add optional values (OneLink etc.) here — a missing optional
  /// field would silently switch the whole app to white-only.
  static bool get gateReady =>
      configEndpoint.isNotEmpty &&
      appsFlyerKey.isNotEmpty &&
      firebaseProjectNumber.isNotEmpty;
}
