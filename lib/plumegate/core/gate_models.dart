/// Persisted routing decision for the gray flow.
enum LaneRoute {
  native('native', <String>['native', 'game']),
  portal('portal', <String>['portal', 'web']),
  undecided('undecided', <String>[]);

  const LaneRoute(this.storageValue, this._aliases);

  /// Canonical serialised form written to SharedPreferences.
  final String storageValue;

  /// Historical spellings accepted by [parse] so older installs keep routing
  /// after a rename.
  final List<String> _aliases;

  static LaneRoute parse(String? value) {
    if (value == null) return LaneRoute.undecided;
    final normalised = value.toLowerCase().trim();
    for (final route in LaneRoute.values) {
      if (route.storageValue == normalised) return route;
      for (final alias in route._aliases) {
        if (alias == normalised) return route;
      }
    }
    return LaneRoute.undecided;
  }
}

/// Parsed config-endpoint response.
class GateReply {
  const GateReply._({
    required this.accepted,
    this.url,
    this.expiresAt,
    this.reason,
  });

  const GateReply.rejected(String reason)
      : this._(accepted: false, reason: reason);

  factory GateReply.fromJson(Map<String, dynamic> json) {
    final isOk = json['ok'] == true;
    final rawUrl = json['url'];
    final rawExpiry = json['expires'];
    return GateReply._(
      accepted: isOk,
      url: rawUrl is String ? rawUrl : null,
      expiresAt: _readExpiry(rawExpiry),
      reason: json['message']?.toString(),
    );
  }

  static int? _readExpiry(Object? raw) {
    if (raw is num) return raw.toInt();
    if (raw == null) return null;
    return int.tryParse(raw.toString());
  }

  final bool accepted;
  final String? url;
  final int? expiresAt;
  final String? reason;

  bool get hasDestination {
    if (!accepted) return false;
    final candidate = url;
    return candidate != null && candidate.isNotEmpty;
  }
}

/// Where the boot pipeline decided to send the user.
///
/// Kept as a sealed hierarchy so `switch` expressions are exhaustive and the
/// splash cannot forget a new destination in the future.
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
