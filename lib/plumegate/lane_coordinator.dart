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
  /// startup → avoids a double attribution / config POST). The cache clears on
  /// completion so a later call — e.g. Retry after Wi-Fi returns — re-runs the
  /// whole pipeline instead of replaying a stale OfflineLane forever.
  Future<GateTarget> decide({
    required void Function(double value) onProgress,
  }) =>
      _decideFuture ??= _decide(onProgress: onProgress)
          .whenComplete(() => _decideFuture = null);

  Future<GateTarget> _decide({
    required void Function(double value) onProgress,
  }) async {
    if (!enabled) {
      onProgress(1);
      return const NativeLane();
    }

    pulse.onTokenChanged = _refreshForToken;
    final coldRoute = await ColdTapReader.consume();
    if (coldRoute != null) {
      await vault.saveRoute(LaneRoute.portal);
      await vault.consumePushUrl();
      unawaited(_backgroundDispatch());
      onProgress(1);
      return PortalLane(coldRoute, coldLaunch: true);
    }

    onProgress(0.12);
    return switch (vault.route) {
      LaneRoute.undecided => _firstDecision(onProgress),
      LaneRoute.portal => _returningPortal(onProgress),
      LaneRoute.native => _returningNative(onProgress),
    };
  }

  Future<GateTarget> _firstDecision(void Function(double) progress) async {
    if (!await scout.hasInterface()) {
      return const OfflineLane(returnToNative: false);
    }
    progress(0.28);
    try {
      await pulse.boot();
    } catch (_) {}
    if (!await scout.canReachNetwork()) {
      return const OfflineLane(returnToNative: false);
    }
    progress(0.48);
    await trace.awaitSignals();
    progress(0.72);
    final reply = await _requestConfig();
    progress(1);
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
      progress(1);
      return PortalLane(pending);
    }
    final cached = await vault.savedUrl();
    if (cached != null && !vault.cachedUrlExpired) {
      progress(1);
      return PortalLane(cached);
    }

    await Future.wait<void>(<Future<void>>[pulse.boot(), trace.start()]);
    if (!await scout.canReachNetwork()) {
      return const OfflineLane(returnToNative: false);
    }
    progress(0.62);
    await trace.awaitSignals(installTimeout: const Duration(seconds: 5));
    final reply = await _requestConfig();
    progress(1);
    if (reply.hasDestination) return PortalLane(reply.url!);
    if (cached != null) return PortalLane(cached);
    return const OfflineLane(returnToNative: false);
  }

  Future<GateTarget> _returningNative(void Function(double) progress) async {
    if (!await scout.hasInterface()) {
      progress(1);
      return const NativeLane();
    }
    await Future.wait<void>(<Future<void>>[pulse.boot(), trace.start()]);
    if (!await scout.canReachNetwork()) {
      progress(1);
      return const NativeLane();
    }
    progress(0.55);
    await trace.awaitSignals();
    final reply = await _requestConfig();
    progress(1);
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
    } catch (_) {}
  }

  Future<void> _refreshForToken(String token) async {
    try {
      await _requestConfig(token: token);
    } catch (_) {}
  }
}
