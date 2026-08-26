import 'dart:async';
import 'dart:io';

import 'config/plume_gate_config.dart';
import 'core/gate_models.dart';
import 'infra/cold_tap_reader.dart';
import 'infra/gate_dispatch.dart';
import 'infra/lane_vault.dart';
import 'infra/masked_agent.dart';
import 'infra/pulse_relay.dart';
import 'infra/reach_scout.dart';
import 'infra/trace_signal.dart';

/// Progress milestones surfaced to the splash bar. Kept as named constants
/// so the pipeline reads as a state machine and the numbers are easy to
/// tweak in one place.
class _Beat {
  const _Beat._();
  static const double undecidedInterfaceOk = 0.28;
  static const double undecidedNetworkOk = 0.48;
  static const double undecidedSignalsResolved = 0.72;
  static const double returningNetworkOk = 0.62;
  static const double nativeNetworkOk = 0.55;
  static const double coldStartLead = 0.12;
  static const double done = 1.0;
}

/// The whole routing brain. [decide] runs the cold-start → connectivity →
/// attribution → config pipeline and returns where to send the user.
class LaneCoordinator {
  LaneCoordinator({
    required this.vault,
    required this.scout,
    required this.trace,
    required this.dispatch,
    required this.pulse,
    required this.agent,
    required this.runtimeEnabled,
  });

  final LaneVault vault;
  final ReachScout scout;
  final TraceSignal trace;
  final GateDispatch dispatch;
  final PulseRelay pulse;
  final MaskedAgent agent;
  final bool runtimeEnabled;

  bool get enabled => runtimeEnabled && PlumeGateConfig.gateReady;

  Future<GateTarget>? _decideFuture;

  /// De-duplicates only *concurrent* calls (the splash can build twice at
  /// startup → avoids a double attribution / config POST). The cache clears
  /// on completion so a later call — e.g. Retry after Wi-Fi returns —
  /// re-runs the whole pipeline instead of replaying a stale OfflineLane
  /// forever.
  Future<GateTarget> decide({
    required void Function(double value) onProgress,
  }) {
    final pending = _decideFuture;
    if (pending != null) return pending;
    final fresh = _decide(onProgress: onProgress)
        .whenComplete(() => _decideFuture = null);
    _decideFuture = fresh;
    return fresh;
  }

  Future<GateTarget> _decide({
    required void Function(double value) onProgress,
  }) async {
    if (!enabled) {
      onProgress(_Beat.done);
      return const NativeLane();
    }

    pulse.onTokenChanged = _refreshForToken;

    final coldRoute = await ColdTapReader.consume();
    if (coldRoute != null) return _routeColdStart(coldRoute, onProgress);

    onProgress(_Beat.coldStartLead);
    return _routeByStoredRoute(onProgress);
  }

  Future<GateTarget> _routeColdStart(
    String url,
    void Function(double) onProgress,
  ) async {
    await vault.saveRoute(LaneRoute.portal);
    await vault.consumePushUrl();
    unawaited(_backgroundDispatch());
    onProgress(_Beat.done);
    return PortalLane(url, coldLaunch: true);
  }

  Future<GateTarget> _routeByStoredRoute(void Function(double) onProgress) {
    switch (vault.route) {
      case LaneRoute.undecided:
        return _firstDecision(onProgress);
      case LaneRoute.portal:
        return _returningPortal(onProgress);
      case LaneRoute.native:
        return _returningNative(onProgress);
    }
  }

  Future<GateTarget> _firstDecision(void Function(double) progress) async {
    if (!await scout.hasInterface()) {
      return const OfflineLane(returnToNative: false);
    }
    progress(_Beat.undecidedInterfaceOk);

    try {
      await pulse.boot();
    } catch (_) {
      // Pulse failure is never fatal for the gate — attribution + config can
      // still resolve without a push token.
    }

    if (!await scout.canReachNetwork()) {
      return const OfflineLane(returnToNative: false);
    }
    progress(_Beat.undecidedNetworkOk);

    await trace.awaitSignals();
    progress(_Beat.undecidedSignalsResolved);

    final reply = await _requestConfig();
    progress(_Beat.done);

    if (reply.hasDestination) {
      await vault.saveRoute(LaneRoute.portal);
      return PortalLane(reply.url!);
    }
    await vault.saveRoute(LaneRoute.native);
    return const NativeLane();
  }

  Future<GateTarget> _returningPortal(void Function(double) progress) async {
    if (!await scout.hasInterface()) {
      return const OfflineLane(returnToNative: false);
    }

    final pending = await vault.consumePushUrl();
    if (pending != null && pending.isNotEmpty) {
      progress(_Beat.done);
      return PortalLane(pending);
    }

    final cached = await vault.savedUrl();
    final cacheStillValid = cached != null && !vault.cachedUrlExpired;
    if (cacheStillValid) {
      // Fast-path: use the cached URL immediately, but still warm up push
      // + attribution in the background. That way the permit screen's
      // `canOfferPermission()` gate has a live FirebaseMessaging instance
      // and any subsequent config POST carries a fresh token / attribution
      // — without paying for the round-trip on every launch.
      unawaited(pulse.boot());
      unawaited(trace.start());
      progress(_Beat.done);
      return PortalLane(cached);
    }

    await Future.wait<void>(<Future<void>>[pulse.boot(), trace.start()]);

    if (!await scout.canReachNetwork()) {
      return const OfflineLane(returnToNative: false);
    }
    progress(_Beat.returningNetworkOk);

    await trace.awaitSignals(installTimeout: const Duration(seconds: 5));
    final reply = await _requestConfig();
    progress(_Beat.done);

    if (reply.hasDestination) return PortalLane(reply.url!);
    if (cached != null) return PortalLane(cached);
    return const OfflineLane(returnToNative: false);
  }

  Future<GateTarget> _returningNative(void Function(double) progress) async {
    if (!await scout.hasInterface()) {
      progress(_Beat.done);
      return const NativeLane();
    }

    await Future.wait<void>(<Future<void>>[pulse.boot(), trace.start()]);

    if (!await scout.canReachNetwork()) {
      progress(_Beat.done);
      return const NativeLane();
    }
    progress(_Beat.nativeNetworkOk);

    await trace.awaitSignals();
    final reply = await _requestConfig();
    progress(_Beat.done);

    if (!reply.hasDestination) return const NativeLane();
    await vault.saveRoute(LaneRoute.portal);
    return PortalLane(reply.url!);
  }

  Future<GateReply> _requestConfig({String? token}) async {
    final body = await trace.compose(
      locale: Platform.localeName.replaceAll('-', '_'),
      pushToken: token ?? pulse.token,
    );
    return dispatch.request(body);
  }

  Future<void> _backgroundDispatch() async {
    try {
      await Future.wait<void>(<Future<void>>[
        pulse.boot(),
        trace.awaitSignals(),
      ]);
      await _requestConfig();
    } catch (_) {
      // Cold-start background dispatch is fire-and-forget by design.
    }
  }

  Future<void> _refreshForToken(String token) async {
    try {
      await _requestConfig(token: token);
    } catch (_) {
      // Token-refresh background dispatch is fire-and-forget by design.
    }
  }
}
