import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'halls/dawn_curtain.dart';
import 'yard/tint.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _primeChrome();
  runApp(const CoopDashApp());
}

Future<void> _primeChrome() async {
  await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
}

/// Pins the stage to landscape after the loading curtain hands off.
Future<void> pinWideStage() async {
  await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
}

class CoopDashApp extends StatelessWidget {
  const CoopDashApp({super.key});

  static final GlobalKey<NavigatorState> _nav = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Plumepark Sprint',
      navigatorKey: _nav,
      debugShowCheckedModeBanner: false,
      theme: weaveYardTheme(),
      home: const DawnCurtain(),
      builder: (context, child) => child ?? const SizedBox.shrink(),
    );
  }
}
