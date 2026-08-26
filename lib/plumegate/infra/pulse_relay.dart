import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';

import 'lane_vault.dart';

@pragma('vm:entry-point')
Future<void> ppsBackgroundMessage(RemoteMessage _) async {}

/// Ordered list of payload keys the gray flow will consider a "destination".
/// Kept as a constant instead of a literal-in-function so the compiler stores
/// it once and the shape is easy to swap per app.
const List<String> _destinationFields = <String>[
  'deep_link',
  'target',
  'url',
  'deeplink',
  'link',
];

/// Nested-container keys that push payloads sometimes wrap the destination
/// in (e.g. `{ "payload": { "deep_link": "…" } }`).
const List<String> _wrapperFields = <String>['payload', 'data'];

/// Polling budget when waiting for an APNs token to materialise. The APNs
/// swizzler can take a couple of hundred milliseconds after a fresh consent
/// grant, so we retry a handful of times instead of blocking on a single
/// slow attempt.
const Duration _apnsPollDelay = Duration(milliseconds: 550);

/// Firebase Messaging / APNs wrapper: token warm-up, foreground presentation,
/// push-tap URL extraction and permission requests.
class PulseRelay {
  PulseRelay(this._vault, {required this.enabled});

  final LaneVault _vault;
  final bool enabled;
  FirebaseMessaging? _messaging;
  Future<void>? _bootFuture;
  Future<bool>? _permissionFuture;
  String? _token;

  void Function(String url)? onDestination;
  void Function(String token)? onTokenChanged;

  String? get token => _token;

  Future<void> boot() => _bootFuture ??= _boot();

  Future<void> _boot() async {
    if (!enabled) return;
    final messaging = FirebaseMessaging.instance;
    _messaging = messaging;
    await _drainInitialMessage(messaging);
    _wireListeners(messaging);
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
    FirebaseMessaging.onBackgroundMessage(ppsBackgroundMessage);
    await _waitForApns();
    _token = await messaging.getToken();
  }

  Future<void> _drainInitialMessage(FirebaseMessaging messaging) async {
    final initial = await messaging.getInitialMessage().timeout(
      const Duration(seconds: 4),
      onTimeout: () => null,
    );
    if (initial == null) return;
    final url = _extract(initial.data);
    if (url != null) await _vault.stashPushUrl(url);
  }

  void _wireListeners(FirebaseMessaging messaging) {
    messaging.onTokenRefresh.listen((value) {
      _token = value;
      onTokenChanged?.call(value);
    });
    FirebaseMessaging.onMessageOpenedApp.listen(_handleOpenedMessage);
  }

  void _handleOpenedMessage(RemoteMessage message) {
    final url = _extract(message.data);
    if (url == null) return;
    final callback = onDestination;
    if (callback != null) {
      callback(url);
      return;
    }
    _vault.stashPushUrl(url);
  }

  String? _extract(Map<String, dynamic> payload) {
    for (final key in _destinationFields) {
      final value = payload[key];
      if (value is String) {
        final trimmed = value.trim();
        if (trimmed.isNotEmpty) return trimmed;
      }
    }
    for (final wrapper in _wrapperFields) {
      final nested = payload[wrapper];
      if (nested is! Map) continue;
      final inner = _extract(Map<String, dynamic>.from(nested));
      if (inner != null) return inner;
    }
    return null;
  }

  Future<void> _waitForApns({int attempts = 6}) async {
    final messaging = _messaging;
    if (messaging == null) return;
    for (var attempt = 0; attempt < attempts; attempt++) {
      try {
        final apns = await messaging.getAPNSToken();
        if (apns != null && apns.isNotEmpty) return;
      } catch (_) {
        // Retry; APNs swizzler can miss the first calls after launch.
      }
      await Future<void>.delayed(_apnsPollDelay);
    }
  }

  Future<bool> canOfferPermission() async {
    if (!enabled || _vault.pushDeniedByOs) return false;
    // Boot on demand: the returning-portal fast-path (valid URL cache) does
    // NOT call [boot] to save time, so [_messaging] can still be null the
    // first time the splash asks whether to re-show the permit prompt after
    // a snooze expires. Without this lazy boot, `null messaging → false`
    // silently swallowed the "3 days elapsed → invite again" logic.
    await boot();
    final messaging = _messaging;
    if (messaging == null) return false;
    final settings = await messaging.getNotificationSettings();
    switch (settings.authorizationStatus) {
      case AuthorizationStatus.denied:
        await _vault.markPushDeniedByOs();
        return false;
      case AuthorizationStatus.notDetermined:
      case AuthorizationStatus.provisional:
        return true;
      case AuthorizationStatus.authorized:
        return false;
    }
  }

  Future<bool> askPermission() {
    return _permissionFuture ??= _performPermissionRequest().whenComplete(
      () => _permissionFuture = null,
    );
  }

  Future<bool> _performPermissionRequest() async {
    if (!enabled) return false;
    final messaging = _messaging;
    if (messaging == null) return false;
    final result = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    final accepted =
        result.authorizationStatus == AuthorizationStatus.authorized ||
            result.authorizationStatus == AuthorizationStatus.provisional;
    await _vault.setPushAllowed(accepted);
    if (!accepted &&
        result.authorizationStatus == AuthorizationStatus.denied) {
      await _vault.markPushDeniedByOs();
    }
    if (accepted) {
      // Token can take longer to arrive right after consent.
      await _waitForApns(attempts: 14);
      _token = await messaging.getToken();
      final settled = _token;
      if (settled != null && settled.isNotEmpty) {
        onTokenChanged?.call(settled);
      }
    }
    return accepted;
  }
}
