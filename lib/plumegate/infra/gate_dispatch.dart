import 'dart:convert';

import '../config/plume_gate_config.dart';
import '../core/gate_models.dart';
import 'lane_vault.dart';
import 'masked_agent.dart';
import 'trace_signal.dart';

const Duration _dispatchTimeout = Duration(seconds: 15);
const Map<String, String> _jsonHeaders = <String, String>{
  'Accept': 'application/json',
  'Content-Type': 'application/json',
};

/// POSTs the flat attribution body to the config endpoint and parses the
/// gate decision. A successful destination is cached for returning launches.
class GateDispatch {
  GateDispatch(this._agent, this._vault);

  final MaskedAgent _agent;
  final LaneVault _vault;

  Future<GateReply> request(Map<String, dynamic> payload) async {
    if (!PlumeGateConfig.gateReady) {
      return GateReply.rejected('credentials_unavailable');
    }
    try {
      plumeTrace(() => '<plumepark:gate> request ${jsonEncode(payload)}');
      final response = await _postJson(payload);
      plumeTrace(
        () => '<plumepark:gate> response ${response.statusCode} '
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
      plumeTrace(() => '<plumepark:gate> failed: $error');
      return GateReply.rejected('network_failure');
    }
  }

  Future<_HttpReply> _postJson(Map<String, dynamic> payload) async {
    final response = await _agent
        .post(
          Uri.parse(PlumeGateConfig.configEndpoint),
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
