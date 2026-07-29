import 'dart:convert';

import '../config/plume_gate_config.dart';
import '../core/gate_models.dart';
import 'lane_vault.dart';
import 'masked_agent.dart';
import 'trace_signal.dart';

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
      plumeTrace(() => '[PPS.GATE] request ${jsonEncode(payload)}');
      final response = await _agent
          .post(
            Uri.parse(PlumeGateConfig.configEndpoint),
            headers: const <String, String>{
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));
      plumeTrace(
        () => '[PPS.GATE] response ${response.statusCode} ${response.body}',
      );
      if (response.statusCode != 200) {
        return GateReply.rejected('http_${response.statusCode}');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return GateReply.rejected('invalid_response');
      final reply = GateReply.fromJson(Map<String, dynamic>.from(decoded));
      if (reply.hasDestination) {
        await _vault.cacheUrl(reply.url!, reply.expiresAt);
      }
      return reply;
    } catch (error) {
      plumeTrace(() => '[PPS.GATE] failed: $error');
      return GateReply.rejected('network_failure');
    }
  }
}
