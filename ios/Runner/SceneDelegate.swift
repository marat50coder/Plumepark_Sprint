import Flutter
import UIKit
import UserNotifications

/// Captures a cold-start push tap (app launched from killed state) that iOS
/// delivers through the scene connection — NOT Firebase's swizzled path — and
/// hands the destination URL to Dart via UserDefaults.
///
/// `bridgeKey` MUST stay in sync with `ColdTapReader._bridgeKey`
/// (`pps_cold_tap`); the `flutter.` prefix bridges UserDefaults ↔
/// SharedPreferences.
final class SceneDelegate: FlutterSceneDelegate {

  /// Ordered list of payload fields the Dart side accepts as a destination.
  /// Kept as a static constant so the extractor never accidentally desyncs
  /// from `PulseRelay._destinationFields`.
  private static let destinationFields: [String] = [
    "deep_link", "target", "url", "deeplink", "link"
  ]

  /// Nested-container keys the extractor descends into before giving up.
  private static let wrapperFields: [String] = ["payload", "data"]

  /// UserDefaults key the Dart side reads via SharedPreferences.
  static let bridgeKey = "flutter.pps_cold_tap"

  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)

    guard let response = connectionOptions.notificationResponse else { return }
    let payload = response.notification.request.content.userInfo
    guard let destination = Self.firstDestination(inside: payload) else {
      return
    }

    let defaults = UserDefaults.standard
    defaults.set(destination, forKey: Self.bridgeKey)
    defaults.synchronize()

    #if DEBUG
    NSLog("<plumepark:cold> captured notification destination")
    #endif
  }

  // MARK: - Extraction

  private static func firstDestination(
    inside payload: [AnyHashable: Any]
  ) -> String? {
    if let direct = extractString(from: payload) { return direct }
    for container in wrapperFields {
      guard let nested = payload[container] as? [AnyHashable: Any] else {
        continue
      }
      if let inner = extractString(from: nested) { return inner }
    }
    return nil
  }

  private static func extractString(
    from dictionary: [AnyHashable: Any]
  ) -> String? {
    for field in destinationFields {
      guard let raw = dictionary[field] as? String else { continue }
      let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
      if trimmed.isEmpty == false { return trimmed }
    }
    return nil
  }
}
