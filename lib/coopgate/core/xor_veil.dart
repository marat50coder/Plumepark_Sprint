import 'dart:convert';

/// At-rest veil for gate credentials: standard base64 + a one-pass
/// position-keyed XOR. Distinct from the pantry-table / RC4 families used
/// elsewhere — one linear pass, no KSA/PRGA, no lookup table.
///
/// Re-run `dart run tool/encode_plume_values.dart` after changing [_salt]
/// and paste the new base64 blobs into `sprint_gate.dart`.
const String _salt = 'cps.veil.7com.plumepark.sprintgame';

List<int> _mix(List<int> input) {
  final salt = utf8.encode(_salt);
  final n = salt.length;
  return List<int>.generate(input.length, (i) {
    final k = salt[(i * 13) % n];
    return input[i] ^ k ^ ((i * 7) & 0xFF);
  });
}

String unveil(String encoded) {
  if (encoded.isEmpty) return '';
  return utf8.decode(_mix(base64Decode(encoded)));
}

/// Encoder mirror for `tool/encode_plume_values.dart`. Runtime never calls it.
String veil(String plain) => base64Encode(_mix(utf8.encode(plain)));
