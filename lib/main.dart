import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme.dart';
import 'coopgate/config/sprint_gate.dart';
import 'coopgate/infra/config_post.dart';
import 'coopgate/infra/route_cask.dart';
import 'coopgate/infra/safari_cloak.dart';
import 'coopgate/infra/push_hub.dart';
import 'coopgate/infra/net_feel.dart';
import 'coopgate/infra/attr_pulse.dart';
import 'coopgate/route_brain.dart';
import 'coopgate/pages/boot_curtain.dart';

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
  final RouteCask vault;
  final SafariCloak agent;
}

Future<_GrayServices> _warmUpServices() async {
  final vault = RouteCask();
  final agent = SafariCloak();
  await Future.wait<void>(<Future<void>>[
    vault.initialize(),
    agent.prepare(),
  ]);
  return _GrayServices(vault: vault, agent: agent);
}

Future<bool> _initFirebase() async {
  if (!SprintGate.gateReady) return false;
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

RouteBrain _buildCoordinator(
  _GrayServices services, {
  required bool firebaseReady,
}) {
  return RouteBrain(
    vault: services.vault,
    scout: NetFeel(),
    trace: AttrPulse(services.agent),
    dispatch: ConfigPost(services.agent, services.vault),
    pulse: PushHub(services.vault, enabled: firebaseReady),
    agent: services.agent,
    runtimeEnabled: SprintGate.gateReady,
  );
}

// ── App shell ───────────────────────────────────────────────────────────

class PlumeparkApp extends StatelessWidget {
  const PlumeparkApp({super.key, this.coordinator});

  final RouteBrain? coordinator;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Plumepark Sprint',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: BootCurtain(coordinator: coordinator),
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
