import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;

import '../config/plume_gate_config.dart';

/// iOS build tag Safari reports in `Mobile/...`. Deliberately different from
/// the sibling apps' fallback build number so the fingerprint is unique.
const String _mobileBuildTag = '15E302';

/// Minimum iOS major version the fallback UA advertises. Anything lower gets
/// normalised up so the UA cannot claim iOS 12 on a device where WebKit
/// exposes iOS 18 features.
const int _minAdvertisedMajor = 18;

/// Fallback iOS version presented when the real system version can't be
/// resolved (non-iOS host / permission failure / plugin exception). Picked
/// to be different from the sibling apps' fallback so the UA string cannot
/// be used to cluster binaries.
const String _fallbackIosVersion = '18.4';

/// HTTP client that presents a Mobile Safari User-Agent (never a
/// Dart/Flutter/CFNetwork fingerprint). The same UA is reused by the WebView
/// so the partner backend sees one consistent client.
class MaskedAgent extends http.BaseClient {
  MaskedAgent({http.Client? transport, DeviceInfoPlugin? deviceInfo})
      : _transport = transport ?? http.Client(),
        _deviceInfo = deviceInfo ?? DeviceInfoPlugin();

  final http.Client _transport;
  final DeviceInfoPlugin _deviceInfo;
  String? _userAgent;

  String get userAgent => _userAgent ??= _buildFallback();

  Future<void> prepare() async {
    _userAgent = await _resolveUserAgent();
  }

  Future<String> _resolveUserAgent() async {
    if (!Platform.isIOS) return _buildFallback();
    try {
      final info = await _deviceInfo.iosInfo;
      final version = _normalizeSystemVersion(info.systemVersion);
      return _composeSafari(version);
    } catch (_) {
      return _buildFallback();
    }
  }

  String _normalizeSystemVersion(String raw) {
    final parts = <int>[];
    for (final chunk in raw.split('.')) {
      final value = int.tryParse(chunk);
      if (value == null) continue;
      parts.add(value);
      if (parts.length == 3) break;
    }
    if (parts.isEmpty || parts.first < _minAdvertisedMajor) {
      return _fallbackIosVersion;
    }
    return parts.join('.');
  }

  // GAME THEME CATEGORY: crash (no appid/appname suffix — see gray_user_agent).
  String _composeSafari(String iosVersion) {
    final cpuTag = iosVersion.replaceAll('.', '_');
    final buffer = StringBuffer('Mozilla/5.0 (iPhone; CPU iPhone OS ')
      ..write(cpuTag)
      ..write(' like Mac OS X) AppleWebKit/')
      ..write(PlumeGateConfig.webKitVersion)
      ..write(' (KHTML, like Gecko) Version/')
      ..write(PlumeGateConfig.safariVersion)
      ..write(' Mobile/')
      ..write(_mobileBuildTag)
      ..write(' Safari/')
      ..write(PlumeGateConfig.safariTail);
    return buffer.toString();
  }

  String _buildFallback() => _composeSafari(_fallbackIosVersion);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.putIfAbsent('User-Agent', () => userAgent);
    return _transport.send(request);
  }

  @override
  void close() => _transport.close();
}
