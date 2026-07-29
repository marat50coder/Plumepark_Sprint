import 'dart:typed_data';

/// Position-mixed xorshift64 keystream cipher. All gate credentials are stored
/// as opaque byte arrays and decoded lazily through [revealBytes]; nothing
/// sensitive ships as a plaintext string literal.
///
/// The seed below MUST stay in sync with tool/encode_plume_values.dart. After
/// changing it, re-run `dart run tool/encode_plume_values.dart` and paste the
/// fresh arrays into plume_gate_config.dart — a single stale byte silently
/// corrupts the decoded value.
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
    x ^= (x << 13) & mask;
    x ^= x >>> 7;
    x ^= (x << 17) & mask;
    out[i] = (x >>> ((i & 7) * 8)) & 0xff;
  }
  return out;
}

String revealBytes(List<int> encoded) {
  if (encoded.isEmpty) return '';
  final drift = _drift(encoded.length);
  final plain = Uint8List(encoded.length);
  for (var i = 0; i < encoded.length; i++) {
    plain[i] = (encoded[i] - drift[i] - (i * 17)) & 0xff;
  }
  return String.fromCharCodes(plain);
}
