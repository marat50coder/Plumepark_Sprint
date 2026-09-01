import 'dart:convert';

import '../config/sprint_gate.dart';
import '../core/gate_models.dart';
import 'route_cask.dart';
import 'safari_cloak.dart';
import 'attr_pulse.dart';

const Duration _dispatchTimeout = Duration(seconds: 19);
const Map<String, String> _jsonHeaders = <String, String>{
  'Accept': 'application/json',
  'Content-Type': 'application/json',
};

/// POSTs the flat attribution body to the config endpoint and parses the
/// gate decision. A successful destination is cached for returning launches.
class ConfigPost {
  ConfigPost(this._agent, this._vault);

  final SafariCloak _agent;
  final RouteCask _vault;

  Future<GateReply> request(Map<String, dynamic> payload) async {
    if (!SprintGate.gateReady) {
      return GateReply.rejected('credentials_unavailable');
    }
    try {
      cpsLog(() => '<cps:gate> request ${jsonEncode(payload)}');
      final response = await _postJson(payload);
      cpsLog(
        () => '<cps:gate> response ${response.statusCode} '
            '${response.body}',
      );
      if (response.statusCode != 200) {
        return GateReply.rejected('http_${response.statusCode}');
      }
      final reply = _parseReply(response.body);
      if (reply.hasDestination) {
        await _vault.cacheUrl(reply.url!, reply.expiresAt);
      }
      return reply;
    } catch (error) {
      cpsLog(() => '<cps:gate> failed: $error');
      return GateReply.rejected('network_failure');
    }
  }

  Future<_HttpReply> _postJson(Map<String, dynamic> payload) async {
    final response = await _agent
        .post(
          Uri.parse(SprintGate.configEndpoint),
          headers: _jsonHeaders,
          body: jsonEncode(payload),
        )
        .timeout(_dispatchTimeout);
    return _HttpReply(response.statusCode, response.body);
  }

  GateReply _parseReply(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } catch (_) {
      return GateReply.rejected('invalid_response');
    }
    if (decoded is! Map) return GateReply.rejected('invalid_response');
    return GateReply.fromJson(Map<String, dynamic>.from(decoded));
  }
}

class _HttpReply {
  const _HttpReply(this.statusCode, this.body);
  final int statusCode;
  final String body;
}
