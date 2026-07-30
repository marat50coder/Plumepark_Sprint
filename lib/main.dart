import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme.dart';
import 'plumegate/config/plume_gate_config.dart';
import 'plumegate/infra/gate_dispatch.dart';
import 'plumegate/infra/lane_vault.dart';
import 'plumegate/infra/masked_agent.dart';
import 'plumegate/infra/pulse_relay.dart';
import 'plumegate/infra/reach_scout.dart';
import 'plumegate/infra/trace_signal.dart';
import 'plumegate/lane_coordinator.dart';
import 'plumegate/pages/gate_splash.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _configureSystemChrome();

  final services = await _warmUpServices();
  final firebaseReady = await _initFirebase();
  final coordinator = _buildCoordinator(services, firebaseReady: firebaseReady);

  runApp(PlumeparkApp(coordinator: coordinator));
}

// ── Bootstrap helpers ────────────────────────────────────────────────────

void _configureSystemChrome() {
  // Loading / gray screens support both orientations; the game locks
  // landscape once the player reaches it (see [lockLandscape]).
  SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
}

class _GrayServices {
  const _GrayServices({required this.vault, required this.agent});
  final LaneVault vault;
  final MaskedAgent agent;
}

Future<_GrayServices> _warmUpServices() async {
  final vault = LaneVault();
  final agent = MaskedAgent();
  await Future.wait<void>(<Future<void>>[
    vault.initialize(),
    agent.prepare(),
  ]);
  return _GrayServices(vault: vault, agent: agent);
}

Future<bool> _initFirebase() async {
  if (!PlumeGateConfig.gateReady) return false;
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Attribution + config still run without Firebase; only push needs it.
    return false;
  }
  try {
    await FirebaseAppCheck.instance.activate(
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestWithDeviceCheckFallbackProvider(),
    );
  } catch (_) {
    // App Check must never block FCM / gray routing.
  }
  return true;
}

LaneCoordinator _buildCoordinator(
  _GrayServices services, {
  required bool firebaseReady,
}) {
  return LaneCoordinator(
    vault: services.vault,
    scout: ReachScout(),
    trace: TraceSignal(services.agent),
    dispatch: GateDispatch(services.agent, services.vault),
    pulse: PulseRelay(services.vault, enabled: firebaseReady),
    agent: services.agent,
    runtimeEnabled: PlumeGateConfig.gateReady,
  );
}

// ── App shell ───────────────────────────────────────────────────────────

class PlumeparkApp extends StatelessWidget {
  const PlumeparkApp({super.key, this.coordinator});

  final LaneCoordinator? coordinator;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Plumepark Sprint',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: GateSplash(coordinator: coordinator),
    );
  }
}

/// Locks the app to landscape once the player leaves the loading screen.
Future<void> lockLandscape() async {
  await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
}
