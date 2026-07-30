import 'dart:typed_data';

/// Table-permutation + position-XOR obfuscation for gate credentials.
///
/// The scheme is intentionally distinct from any other portfolio app: a
/// 128-entry lookup table is deterministically shuffled from [_pantry], then
/// each byte is unmasked by XOR-ing with `table[i & 127]`, rotating right by
/// `(i * 5) mod 8` bits, and finally subtracting a position-tied nibble.
///
/// If you change [_pantry], [_slot], [_rotBias] or [_nibbleStep] you MUST
/// re-run `dart run tool/encode_plume_values.dart`, replace every byte-array
/// in `plume_gate_config.dart` and confirm the printed VERIFY block matches
/// the source plaintext.
const List<int> _pantry = <int>[
  0xA3, 0x1F, 0x5C, 0x92, 0x08, 0xD7, 0xB4, 0x6E,
  0x2B, 0xFD, 0x71, 0x40, 0xC5, 0x88, 0x19, 0xEA,
];

const int _slot = 0x9B;
const int _rotBias = 5;
const int _nibbleStep = 0x2D;

Uint8List _weaveTable() {
  final table = Uint8List(128);
  var seed = _slot & 0xFF;
  for (var pos = 0; pos < 128; pos++) {
    final ingredient = _pantry[pos & (_pantry.length - 1)];
    seed = (seed + ingredient + ((pos * 31) & 0xFF)) & 0xFF;
    seed ^= (seed << 1) & 0xFF;
    table[pos] = seed;
  }
  for (var pass = 0; pass < 2; pass++) {
    for (var pos = 0; pos < 128; pos++) {
      final swap = (table[pos] + _pantry[(pos + pass) & (_pantry.length - 1)]) & 0x7F;
      final tmp = table[pos];
      table[pos] = table[swap];
      table[swap] = tmp;
    }
  }
  return table;
}

int _rotateRight8(int value, int by) {
  final bits = by & 7;
  if (bits == 0) return value & 0xFF;
  return ((value >> bits) | (value << (8 - bits))) & 0xFF;
}

int _rotateLeft8(int value, int by) {
  final bits = by & 7;
  if (bits == 0) return value & 0xFF;
  return ((value << bits) | (value >> (8 - bits))) & 0xFF;
}

Uint8List _table = _weaveTable();

String revealBytes(List<int> encoded) {
  if (encoded.isEmpty) return '';
  final buffer = Uint8List(encoded.length);
  for (var i = 0; i < encoded.length; i++) {
    var v = encoded[i] & 0xFF;
    v = (v - ((i * _nibbleStep) & 0xFF)) & 0xFF;
    v = _rotateRight8(v, (i * _rotBias) & 7);
    v ^= _table[i & 127];
    buffer[i] = v;
  }
  return String.fromCharCodes(buffer);
}

/// Encoder mirror. Kept only for reference and reuse from the tool; the
/// runtime never encodes — it only [revealBytes]. Exposed as a top-level
/// symbol so `tool/encode_plume_values.dart` can call the exact same math the
/// runtime uses (guarantees a lossless round-trip).
List<int> concealBytes(String plain) {
  final bytes = Uint8List.fromList(plain.codeUnits);
  final out = List<int>.filled(bytes.length, 0);
  for (var i = 0; i < bytes.length; i++) {
    var v = bytes[i] ^ _table[i & 127];
    v = _rotateLeft8(v, (i * _rotBias) & 7);
    v = (v + ((i * _nibbleStep) & 0xFF)) & 0xFF;
    out[i] = v;
  }
  return out;
}
