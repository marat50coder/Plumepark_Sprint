// ignore_for_file: avoid_print
//
// Regenerator for lib/coopgate/config/sprint_gate.dart (and UA fragments).
// Round-trips through [veil]/[unveil] so a cipher edit cannot silently drift.

import 'package:plumepark_sprint/coopgate/core/xor_veil.dart';

void main() {
  const values = <String, String>{
    'config': 'https://plumeparksprint.com/config.php',
    'appsFlyerDevKey': 'wFQLE3pkdzNLynh6BGWG6F',
    'firebaseProjectNumber': '302466573690',
    'oneLinkHost': 'plumeparksprint.onelink.me',
    'webkit': '605.1.15',
    'safari': '18.5',
    'safariTail': '604.1',
    'gcdBase': 'https://gcdsdk.appsflyer.com/install_data/v5.0/',
    'firebaseProjectField': 'firebase_project_id',
    'ua0': 'Mozilla/5.0 (iPhone; CPU iPhone OS ',
    'ua1': ' like Mac OS X) AppleWebKit/',
    'ua2': ' (KHTML, like Gecko) Version/',
    'ua3': ' Mobile/',
    'ua4': ' Safari/',
    'uaBuild': '22E257',
  };

  for (final entry in values.entries) {
    final encoded = veil(entry.value);
    print('${entry.key}: $encoded');
    final roundtrip = unveil(encoded);
    if (roundtrip != entry.value) {
      throw StateError(
        'Round-trip failed for ${entry.key}: '
        '"${entry.value}" -> "$roundtrip"',
      );
    }
  }
  print('VERIFY: all values round-tripped');
}
