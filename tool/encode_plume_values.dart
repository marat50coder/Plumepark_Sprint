// ignore_for_file: avoid_print
//
// Regenerator for lib/plumegate/config/plume_gate_config.dart.
//
// The math lives in lib/plumegate/core/mist_cipher.dart (concealBytes /
// revealBytes) — this tool just calls it, prints Dart source-ready arrays and
// verifies a round-trip. If you edit the cipher, re-run this file, paste the
// new arrays into the config and confirm the printed VERIFY line is OK.

import 'package:plumepark_sprint/plumegate/core/mist_cipher.dart';

void main() {
  const values = <String, String>{
    'config': 'https://plumeparksprint.com/config.php',
    'privacy': 'https://plumeparksprint.com/privacy-policy.html',
    'support': 'https://plumeparksprint.com/support.html',
    'gcd': 'https://gcdsdk.appsflyer.com/install_data/v5.0/',
    'webkit': '605.1.15',
    'safari': '18.5',
    'safariTail': '604.1',
    'appsFlyerDevKey': 'wFQLE3pkdzNLynh6BGWG6F',
    'firebaseProjectNumber': '302466573690',
    'oneLinkHost': 'plumeparksprint.onelink.me',
  };

  for (final entry in values.entries) {
    final concealed = concealBytes(entry.value);
    print('${entry.key}: <int>[${concealed.join(', ')}]');
    final roundtrip = revealBytes(concealed);
    if (roundtrip != entry.value) {
      throw StateError(
        'Round-trip failed for ${entry.key}: '
        '"${entry.value}" -> "$roundtrip"',
      );
    }
  }
  print('VERIFY: all values round-tripped');
}
