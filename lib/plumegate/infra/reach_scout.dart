import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Two well-known DNS anchors the gray flow uses to confirm real reachability
/// on top of the interface-level `connectivity_plus` state. Picked so that no
/// single ad-blocker / VPN can neutralise both at once and so the strings
/// never overlap with the sibling apps' probe lists.
const List<String> _dnsAnchors = <String>[
  'icloud.com',
  'akamai.net',
];

/// Time-box for a single DNS lookup. Kept short because the retry button
/// waits synchronously for [ReachScout.canReachNetwork] to resolve.
const Duration _anchorTimeout = Duration(seconds: 3);

/// Interface + reachability checks for the gray flow.
class ReachScout {
  ReachScout({Connectivity? transport})
      : _connectivity = transport ?? Connectivity();

  final Connectivity _connectivity;

  Stream<List<ConnectivityResult>> get changes =>
      _connectivity.onConnectivityChanged;

  Future<bool> hasInterface() async {
    try {
      final report = await _connectivity.checkConnectivity();
      for (final entry in report) {
        if (entry != ConnectivityResult.none) return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Time-boxed DNS reachability probe against well-known hosts (never our
  /// own domain) so a VPN or a not-yet-propagated app domain cannot produce
  /// a false "offline". Each anchor gets its own [_anchorTimeout] budget, so
  /// the retry button can never hang beyond `anchors.length * timeout`.
  Future<bool> canReachNetwork() async {
    if (!await hasInterface()) return false;
    for (var index = 0; index < _dnsAnchors.length; index++) {
      if (await _resolvable(_dnsAnchors[index])) return true;
    }
    return false;
  }

  Future<bool> _resolvable(String host) async {
    try {
      final records = await InternetAddress.lookup(host).timeout(
        _anchorTimeout,
        onTimeout: () => const <InternetAddress>[],
      );
      for (final record in records) {
        if (record.rawAddress.isNotEmpty) return true;
      }
      return false;
    } catch (_) {
      // Try the next anchor before declaring offline.
      return false;
    }
  }
}
