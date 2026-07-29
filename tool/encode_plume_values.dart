// ignore_for_file: avoid_print

import 'dart:typed_data';

// Keep this seed IN SYNC with lib/plumegate/core/mist_cipher.dart (_driftSeed).
// Changing it here without changing the library (or vice-versa) silently
// corrupts every decoded credential.
const List<int> _driftSeed = <int>[
  0x70, 0x4C, 0x75, 0x6D, 0x33, 0x2A, 0x53, 0x71, 0x37, 0x2E, 0x21, 0x6B,
];

int _mixSeed() {
  const mask = 0xFFFFFFFFFFFFFFFF;
  var h = 0xcbf29ce484222325; // FNV-1a offset basis
  for (final b in _driftSeed) {
    h ^= b;
    h = (h * 0x100000001b3) & mask; // FNV-1a prime
  }
  return h == 0 ? 0x9E3779B97F4A7C15 : h;
}

Uint8List _drift(int length) {
  const mask = 0xFFFFFFFFFFFFFFFF;
  var x = _mixSeed();
  final out = Uint8List(length);
  for (var i = 0; i < length; i++) {
    // xorshift64 keystream.
    x ^= (x << 13) & mask;
    x ^= x >>> 7;
    x ^= (x << 17) & mask;
    out[i] = (x >>> ((i & 7) * 8)) & 0xff;
  }
  return out;
}

List<int> fold(String value) {
  final bytes = Uint8List.fromList(value.codeUnits);
  final drift = _drift(bytes.length);
  return List<int>.generate(
    bytes.length,
    (index) => (bytes[index] + drift[index] + (index * 17)) & 0xff,
  );
}

String reveal(List<int> encoded) {
  if (encoded.isEmpty) return '';
  final drift = _drift(encoded.length);
  return String.fromCharCodes(
    List<int>.generate(
      encoded.length,
      (index) => (encoded[index] - drift[index] - (index * 17)) & 0xff,
    ),
  );
}

void main() {
  const values = <String, String>{
    'config': 'https://plumeparksprint.com/config.php',
    'privacy': 'https://plumeparksprint.com/privacy-policy.html',
    'support': 'https://plumeparksprint.com/support.html',
    'gcd': 'https://gcdsdk.appsflyer.com/install_data/v5.0/',
    'webkit': '605.1.15',
    'safari': '18.6',
    'safariTail': '604.1',
    'appsFlyerDevKey': 'wFQLE3pkdzNLynh6BGWG6F',
    'firebaseProjectNumber': '302466573690',
    'oneLinkHost': 'plumeparksprint.onelink.me',
  };

  for (final entry in values.entries) {
    final encoded = fold(entry.value);
    print('${entry.key}: <int>[${encoded.join(', ')}]');
    if (reveal(encoded) != entry.value) {
      throw StateError('Round-trip failed for ${entry.key}');
    }
  }
  print('VERIFY: all values round-tripped');
}
