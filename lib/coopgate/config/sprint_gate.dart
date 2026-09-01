import '../core/xor_veil.dart';

/// Central configuration for the gray flow.
///
/// Public legal URLs stay in the clear (they are declared in App Store
/// Connect). Credentials that should not sit as plaintext in the IPA are
/// stored as base64+XOR blobs and decoded once on first access.
///
/// The gate stays disabled (white game only) until [configEndpoint],
/// [appsFlyerKey] and [firebaseProjectNumber] are all non-empty.
abstract final class SprintGate {
  static const String appTitle = 'Plumepark Sprint';
  static const String bundleId = 'com.plumepark.sprintgame';

  /// iOS App Store numeric id (drives GCD lookups + the store_id field).
  static const String iosStoreId = '6792740828';

  /// ~3.84 days. Off the three-day snooze ladder shared by sibling templates.
  static const int pushSnoozeSeconds = 331847;

  /// Organic GCD recheck window. Off the template `6`.
  static const int organicRecheckSeconds = 8;

  static const String privacyUrl =
      'https://plumeparksprint.com/privacy-policy.html';
  static const String supportUrl = 'https://plumeparksprint.com/support.html';

  static const String _blobConfig =
      'C10IAAp4ZjA7P11MUE5ua21pacCOjZ7morC2/dSKycun8qOr5hY=';
  static const String _blobAppsFlyerKey = 'FG8tPDxxOXQvKWZtTFBnL0RdTvXRpQ==';
  static const String _blobFirebaseProject = 'UBlORE90fCh4ZRER';
  static const String _blobOneLinkHost = 'E0UJHRwyKG0gIFhTXFB7N2l0fN6OjYHmrLo=';
  static const String _blobWebkit = 'VRlJXkhseCo=';
  static const String _blobSafari = 'UhFSRQ==';
  static const String _blobSafariTail = 'VRlIXkg=';
  static const String _blobGcdBase =
      'C10IAAp4ZjAsMExSUVUheHZqatSLmo+677y0v5iMyd669OG30QIOBBoeI3R0Zww=';
  static const String _blobFirebaseProjectField = 'BUAOFRsjOnoUI1pOX1tsbVlzfQ==';

  static String? _cachedConfig;
  static String? _cachedAppsFlyerKey;
  static String? _cachedFirebaseProject;
  static String? _cachedOneLink;
  static String? _cachedWebkit;
  static String? _cachedSafari;
  static String? _cachedSafariTail;
  static String? _cachedGcdBase;
  static String? _cachedFirebaseProjectField;

  static String get configEndpoint => _cachedConfig ??= unveil(_blobConfig);
  static String get appsFlyerKey =>
      _cachedAppsFlyerKey ??= unveil(_blobAppsFlyerKey);
  static String get firebaseProjectNumber =>
      _cachedFirebaseProject ??= unveil(_blobFirebaseProject);
  static String get oneLinkHost => _cachedOneLink ??= unveil(_blobOneLinkHost);
  static String get webKitVersion => _cachedWebkit ??= unveil(_blobWebkit);
  static String get safariVersion => _cachedSafari ??= unveil(_blobSafari);
  static String get safariTail => _cachedSafariTail ??= unveil(_blobSafariTail);
  static String get gcdBase => _cachedGcdBase ??= unveil(_blobGcdBase);
  static String get firebaseProjectField =>
      _cachedFirebaseProjectField ??= unveil(_blobFirebaseProjectField);

  static String get platformStoreId => 'id$iosStoreId';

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
