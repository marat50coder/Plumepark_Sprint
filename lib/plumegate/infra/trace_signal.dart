import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../config/plume_gate_config.dart';
import 'masked_agent.dart';

/// Debug-only sink. `assert` strips both the closure AND its string literals
/// from release builds so no grep-able tag ships in the shipped binary — the
/// caller pays the cost of building the message only when the runtime is
/// still willing to print it.
void plumeTrace(Object? Function() build) {
  assert(() {
    final message = build();
    debugPrint(message is String ? message : '$message');
    return true;
  }());
}

/// Formats a log line with the Plumepark tag shape (`<plumepark:tag> body`).
/// Kept separate from [plumeTrace] so the tag string is itself lazy — never
/// concatenated in release paths.
String _line(String tag, String body) => '<plumepark:$tag> $body';

/// Time-boxes AppsFlyer install / deep-link waits so the config request can
/// always fire; the SDK sometimes never invokes the callback (e.g. behind an
/// ad-blocking VPN).
const Duration _defaultInstallBudget = Duration(seconds: 8);
const Duration _deepLinkBudget = Duration(seconds: 5);
const Duration _attentionSettleDelay = Duration(milliseconds: 320);
const Duration _gcdBudget = Duration(seconds: 12);

/// AppsFlyer wrapper: warms up the SDK, gathers install / re-open / deep-link
/// attribution and composes the flat config-endpoint body.
class TraceSignal {
  TraceSignal(this._agent);

  final MaskedAgent _agent;
  AppsflyerSdk? _sdk;
  Map<String, dynamic>? _install;
  Map<String, dynamic>? _reopen;
  Map<String, dynamic>? _deepLink;
  Future<void>? _startFuture;
  final Completer<void> _installReady = Completer<void>();
  final Completer<void> _deepLinkReady = Completer<void>();

  Future<void> start() => _startFuture ??= _start();

  Future<void> _start() async {
    if (!PlumeGateConfig.gateReady) {
      _completeEmpty();
      return;
    }
    try {
      await _promptTracking();
      final sdk = _spawnSdk();
      _sdk = sdk;
      _subscribeCallbacks(sdk);
      await sdk.initSdk(
        registerConversionDataCallback: true,
        registerOnAppOpenAttributionCallback: true,
        registerOnDeepLinkingCallback: true,
      );
    } catch (error) {
      plumeTrace(() => _line('trace', 'init failed: $error'));
      _completeEmpty();
    }
  }

  AppsflyerSdk _spawnSdk() {
    return AppsflyerSdk(
      AppsFlyerOptions(
        afDevKey: PlumeGateConfig.appsFlyerKey,
        appId: PlumeGateConfig.iosStoreId,
        showDebug: kDebugMode,
        timeToWaitForATTUserAuthorization: 4,
      ),
    );
  }

  void _subscribeCallbacks(AppsflyerSdk sdk) {
    sdk.onInstallConversionData(_acceptInstall);
    sdk.onAppOpenAttribution((raw) => _reopen = _flatten(raw));
    sdk.onDeepLinking((result) {
      final event = result.deepLink?.clickEvent;
      if (event != null) {
        _deepLink = Map<String, dynamic>.from(event);
      }
      if (!_deepLinkReady.isCompleted) _deepLinkReady.complete();
    });
  }

  Future<void> _promptTracking() async {
    if (!Platform.isIOS) return;
    final status = await AppTrackingTransparency.trackingAuthorizationStatus;
    if (status != TrackingStatus.notDetermined) return;
    // ATT is silently dropped unless the app is already active — wait for
    // the first frame plus a short beat before asking.
    await WidgetsBinding.instance.endOfFrame;
    await Future<void>.delayed(_attentionSettleDelay);
    await AppTrackingTransparency.requestTrackingAuthorization();
  }

  Future<void> _acceptInstall(dynamic raw) async {
    try {
      final received = _flatten(raw);
      final status = received['status']?.toString().toLowerCase();
      // AppsFlyer delivers a {status:failure,...,data:"Request failed"} map
      // when it can't reach its servers (e.g. an ad-blocking VPN blackholes
      // *.appsflyersdk.com). Never merge that error map into the payload.
      final servedError = status == 'failure' ||
          (received['af_status'] == null && received.containsKey('status'));
      plumeTrace(
        () => _line(
          'trace',
          'conversion status=$status '
              'af_status=${received['af_status']} keys=${received.keys.toList()}',
        ),
      );
      _install = await _classifyInstall(
        received: received,
        servedError: servedError,
      );
    } catch (error) {
      plumeTrace(() => _line('trace', 'conversion parse error: $error'));
      _install = <String, dynamic>{};
    } finally {
      if (!_installReady.isCompleted) _installReady.complete();
    }
  }

  Future<Map<String, dynamic>> _classifyInstall({
    required Map<String, dynamic> received,
    required bool servedError,
  }) async {
    if (servedError) return <String, dynamic>{};
    if (received['af_status'] != 'Organic') return received;
    // First-run false "Organic" → recheck via GCD after a short wait.
    await Future<void>.delayed(
      const Duration(seconds: PlumeGateConfig.organicRecheckSeconds),
    );
    final gcd = await _fetchGcd();
    return gcd ?? received;
  }

  Map<String, dynamic> _flatten(dynamic raw) {
    if (raw is! Map) return <String, dynamic>{};
    final map = Map<String, dynamic>.from(raw);
    final payload = map['payload'];
    if (payload is Map) {
      return Map<String, dynamic>.from(payload);
    }
    return map;
  }

  Future<Map<String, dynamic>?> _fetchGcd() async {
    final uid = await appsFlyerId();
    if (uid == null || uid.isEmpty) return null;
    // iOS GCD keys off the numeric App Store id, not the bundle id.
    final base = PlumeGateConfig.gcdBase;
    final joiner = base.contains('?') ? '&' : '?';
    final uri = Uri.parse(
      '$base${joiner}app_id=${PlumeGateConfig.iosStoreId}&device_id=$uid',
    );
    try {
      final response = await _agent
          .get(
            uri,
            headers: <String, String>{
              'Authorization': 'Bearer ${PlumeGateConfig.appsFlyerKey}',
            },
          )
          .timeout(_gcdBudget);
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> awaitSignals({
    Duration installTimeout = _defaultInstallBudget,
  }) async {
    await start();
    await Future.wait<void>(<Future<void>>[
      _installReady.future.timeout(installTimeout, onTimeout: () {}),
      _deepLinkReady.future.timeout(_deepLinkBudget, onTimeout: () {}),
    ]);
  }

  Future<String?> appsFlyerId() async {
    try {
      return await _sdk?.getAppsFlyerUID();
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> compose({
    required String locale,
    String? pushToken,
  }) async {
    final body = <String, dynamic>{};
    _mergeInto(body, _install);
    _mergeIntoWithoutOverride(body, _reopen);
    _mergeIntoWithoutOverride(body, _deepLink);

    final afId = await appsFlyerId();
    body['af_id'] = afId ?? body['af_id'] ?? '';
    body['bundle_id'] = PlumeGateConfig.bundleId;
    body['os'] = 'iOS';
    body['store_id'] = PlumeGateConfig.platformStoreId;
    body['locale'] = locale;

    final shouldAttachToken = pushToken != null &&
        pushToken.isNotEmpty &&
        PlumeGateConfig.firebaseProjectNumber.isNotEmpty;
    if (shouldAttachToken) {
      body['push_token'] = pushToken;
      body['firebase_project_id'] = PlumeGateConfig.firebaseProjectNumber;
    }

    await _maybeAttachIdfa(body);
    plumeTrace(() => _line('trace', 'payload ${jsonEncode(body)}'));
    return body;
  }

  void _mergeInto(Map<String, dynamic> target, Map<String, dynamic>? source) {
    if (source == null) return;
    target.addAll(source);
  }

  void _mergeIntoWithoutOverride(
    Map<String, dynamic> target,
    Map<String, dynamic>? source,
  ) {
    if (source == null) return;
    source.forEach((key, value) => target.putIfAbsent(key, () => value));
  }

  Future<void> _maybeAttachIdfa(Map<String, dynamic> body) async {
    if (!Platform.isIOS) return;
    try {
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status != TrackingStatus.authorized) return;
      final idfa = await AppTrackingTransparency.getAdvertisingIdentifier();
      if (idfa.isEmpty || idfa.startsWith('00000000-')) return;
      body['sub_id_10'] = idfa;
    } catch (_) {
      // Never let an IDFA lookup crash the config request.
    }
  }

  void _completeEmpty() {
    if (!_installReady.isCompleted) _installReady.complete();
    if (!_deepLinkReady.isCompleted) _deepLinkReady.complete();
  }
}
