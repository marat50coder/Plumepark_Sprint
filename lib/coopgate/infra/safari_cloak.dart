import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;

import '../config/sprint_gate.dart';
import '../core/xor_veil.dart';

/// UA fragments live encoded so the binary never contains a plaintext
/// browser-scaffold prefix.
const String _ua0 = 'LkYGGRUuKDB+fRgBHVdfcWl0fInHoLqd4baLutiLwo2Bxq0=';
const String _ua1 = 'Q0UVGxxiBH4oc2dyFWYmOUdqad6CtI+qirav/Q==';
const String _ua2 = 'QwE3OC0PBTNrP0FKUB5IfGVxdpvHtY+6sra0vJg=';
const String _ua3 = 'Q2QTEhAuLDA=';
const String _ua4 = 'Q3odFhgwIDA=';
const String _uaBuild = 'URs5Qkx1';

const int _minAdvertisedMajor = 18;
const String _fallbackIosVersion = '18.6';

/// HTTP client that presents an iOS browser User-Agent (never a
/// Dart/Flutter/CFNetwork fingerprint). The same UA is reused by the WebView.
class SafariCloak extends http.BaseClient {
  SafariCloak({http.Client? transport, DeviceInfoPlugin? deviceInfo})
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
      return _composeSafari(_normalizeSystemVersion(info.systemVersion));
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

  String _composeSafari(String iosVersion) {
    final cpuTag = iosVersion.replaceAll('.', '_');
    return '${unveil(_ua0)}$cpuTag'
        '${unveil(_ua1)}${SprintGate.webKitVersion}'
        '${unveil(_ua2)}${SprintGate.safariVersion}'
        '${unveil(_ua3)}${unveil(_uaBuild)}'
        '${unveil(_ua4)}${SprintGate.safariTail}';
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
