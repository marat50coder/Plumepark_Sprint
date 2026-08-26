import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/gate_models.dart';

/// SharedPreferences / SecureStorage key prefix. Isolated so the whole
/// gray-flow namespace can be relocated with a single edit if a Keychain
/// migration is ever needed.
const String _prefsNamespace = 'pps.lane';

/// Concrete key names. Kept together so the prefix cannot silently drift.
const String _kRoute = '$_prefsNamespace.route';
const String _kExpiry = '$_prefsNamespace.expiry';
const String _kCachedAt = '$_prefsNamespace.cached_at';
const String _kInviteAfter = '$_prefsNamespace.invite.after';
const String _kPushAllowed = '$_prefsNamespace.push.allowed';
const String _kPushDenied = '$_prefsNamespace.push.os_denied';

const String _kSecureDestination = '$_prefsNamespace.secure.destination';
const String _kSecurePending = '$_prefsNamespace.secure.pending';

/// Hard safety net on how long a cached destination URL is trusted, even
/// when the server sent a longer explicit expiry. Prevents a stale portal
/// from surviving a big clock jump (device date change, long-suspended
/// process, etc.) that would otherwise let a dead URL keep loading.
const int _maxCacheAgeSeconds = 24 * 60 * 60;

int _epochSeconds() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

/// Persists the routing decision, cached/pending offer URLs and push-invite
/// bookkeeping. Session URLs live in the Keychain (secure storage);
/// everything else in SharedPreferences.
class LaneVault {
  LaneVault({FlutterSecureStorage? secure})
      : _secure = secure ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secure;
  SharedPreferences? _preferences;

  SharedPreferences get _prefs {
    final prefs = _preferences;
    if (prefs == null) {
      throw StateError('LaneVault used before initialize()');
    }
    return prefs;
  }

  Future<void> initialize() async {
    _preferences ??= await SharedPreferences.getInstance();
  }

  // ── Route ────────────────────────────────────────────────────────────

  LaneRoute get route => LaneRoute.parse(_prefs.getString(_kRoute));

  Future<void> saveRoute(LaneRoute route) =>
      _prefs.setString(_kRoute, route.storageValue);

  // ── Cached destination ───────────────────────────────────────────────

  Future<String?> savedUrl() async {
    try {
      return await _secure.read(key: _kSecureDestination);
    } catch (_) {
      return null;
    }
  }

  Future<void> cacheUrl(String url, int? expiresAt) async {
    try {
      await _secure.write(key: _kSecureDestination, value: url);
      // Always refresh the "cached at" wall-clock so the safety ceiling
      // resets on every successful fetch.
      await _prefs.setInt(_kCachedAt, _epochSeconds());
      if (expiresAt != null) {
        await _prefs.setInt(_kExpiry, expiresAt);
      } else {
        // Server dropped the explicit expiry — do the same locally so a
        // stale value from a previous response cannot keep the cache alive.
        await _prefs.remove(_kExpiry);
      }
    } catch (_) {
      // Cache failure is never fatal; the caller re-fetches next launch.
    }
  }

  bool get cachedUrlExpired {
    // Safety ceiling: trust the cache for at most [_maxCacheAgeSeconds]
    // regardless of what the server sent. Also treat a missing "cached at"
    // stamp (older builds) as expired so we always re-fetch on upgrade.
    final cachedAt = _prefs.getInt(_kCachedAt);
    if (cachedAt == null) return true;
    if (_epochSeconds() - cachedAt >= _maxCacheAgeSeconds) return true;

    final expiry = _prefs.getInt(_kExpiry);
    if (expiry == null) return true;
    return _epochSeconds() >= expiry;
  }

  // ── Pending push URL (single-shot) ───────────────────────────────────

  Future<void> stashPushUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    try {
      await _secure.write(key: _kSecurePending, value: trimmed);
    } catch (_) {
      // Stashing is best-effort; push handlers will retry on next open.
    }
  }

  Future<String?> consumePushUrl() async {
    try {
      final value = await _secure.read(key: _kSecurePending);
      if (value != null) {
        await _secure.delete(key: _kSecurePending);
      }
      return value;
    } catch (_) {
      return null;
    }
  }

  // ── Push permission bookkeeping ──────────────────────────────────────

  bool get pushAllowed => _prefs.getBool(_kPushAllowed) ?? false;
  bool get pushDeniedByOs => _prefs.getBool(_kPushDenied) ?? false;

  Future<void> setPushAllowed(bool value) =>
      _prefs.setBool(_kPushAllowed, value);

  Future<void> markPushDeniedByOs() => _prefs.setBool(_kPushDenied, true);

  bool get shouldShowPushInvite {
    if (pushAllowed || pushDeniedByOs) return false;
    final after = _prefs.getInt(_kInviteAfter);
    if (after == null) return true;
    return _epochSeconds() >= after;
  }

  Future<void> snoozePushInvite(int epochSeconds) =>
      _prefs.setInt(_kInviteAfter, epochSeconds);
}
