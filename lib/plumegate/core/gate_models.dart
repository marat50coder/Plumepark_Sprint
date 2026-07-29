/// Persisted routing decision for the gray flow.
enum LaneRoute {
  native,
  portal,
  undecided;

  String get storageValue => switch (this) {
    LaneRoute.native => 'native',
    LaneRoute.portal => 'portal',
    LaneRoute.undecided => 'undecided',
  };

  static LaneRoute parse(String? value) => switch (value) {
    'portal' || 'web' => LaneRoute.portal,
    'native' || 'game' => LaneRoute.native,
    _ => LaneRoute.undecided,
  };
}

/// Parsed config-endpoint response.
class GateReply {
  const GateReply({
    required this.accepted,
    this.url,
    this.expiresAt,
    this.reason,
  });

  factory GateReply.fromJson(Map<String, dynamic> json) {
    final rawExpiry = json['expires'];
    return GateReply(
      accepted: json['ok'] == true,
      url: json['url'] is String ? json['url'] as String : null,
      expiresAt: rawExpiry is num
          ? rawExpiry.toInt()
          : int.tryParse(rawExpiry?.toString() ?? ''),
      reason: json['message']?.toString(),
    );
  }

  factory GateReply.rejected(String reason) =>
      GateReply(accepted: false, reason: reason);

  final bool accepted;
  final String? url;
  final int? expiresAt;
  final String? reason;

  bool get hasDestination => accepted && (url?.isNotEmpty ?? false);
}

/// Where the boot pipeline decided to send the user.
sealed class GateTarget {
  const GateTarget();
}

final class NativeLane extends GateTarget {
  const NativeLane();
}

final class PortalLane extends GateTarget {
  const PortalLane(this.url, {this.coldLaunch = false});

  final String url;
  final bool coldLaunch;
}

final class OfflineLane extends GateTarget {
  const OfflineLane({required this.returnToNative});

  final bool returnToNative;
}
