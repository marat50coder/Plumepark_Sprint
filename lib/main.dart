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
  // Loading / gray screens support both orientations; the game locks landscape
  // once the player reaches it (see [lockLandscape]).
  SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  // Gray-flow services. The white game is initialised later, inside its own
  // LoadingScreen, on the organic path — never here.
  final vault = LaneVault();
  final agent = MaskedAgent();
  await Future.wait<void>(<Future<void>>[vault.initialize(), agent.prepare()]);

  var messagingReady = false;
  if (PlumeGateConfig.gateReady) {
    try {
      await Firebase.initializeApp();
      messagingReady = true;
    } catch (_) {
      // Attribution + config still run without Firebase; only push needs it.
    }
    if (messagingReady) {
      try {
        await FirebaseAppCheck.instance.activate(
          providerApple: kDebugMode
              ? const AppleDebugProvider()
              : const AppleAppAttestWithDeviceCheckFallbackProvider(),
        );
      } catch (_) {
        // App Check must never block FCM / gray routing.
      }
    }
  }

  final coordinator = LaneCoordinator(
    vault: vault,
    scout: ReachScout(),
    trace: TraceSignal(agent),
    dispatch: GateDispatch(agent, vault),
    pulse: PulseRelay(vault, enabled: messagingReady),
    agent: agent,
    runtimeEnabled: PlumeGateConfig.gateReady,
  );

  runApp(PlumeparkApp(coordinator: coordinator));
}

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
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
}
