import Flutter
import WidgetKit

/// The iOS side of `hadeeths/home_widget` (see `home_widget_bridge.dart`): writes what the widgets
/// show where they can read it, and passes on which page a tap on one asked for.
final class HomeWidgetChannel {
  static let scheme = "sakina-widget"

  // The same names as WidgetStore in SakinaWidget/SkyModel.swift.
  private let store = UserDefaults(suiteName: "group.com.hadeeths.eg")
  private let channel: FlutterMethodChannel
  private var launchRoute: String?
  private var launchRouteTaken = false

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "hadeeths/home_widget", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(nil) }
      switch call.method {
      case "update":
        self.save(call.arguments as? String, key: "snapshot", widget: "PrayerWidget")
      case "clear":
        self.save(nil, key: "snapshot", widget: "PrayerWidget")
      case "updateKhatma":
        self.save(call.arguments as? String, key: "khatma", widget: "KhatmaWidget")
      case "setEnabled":
        break  // iOS always lists the widgets that are in the app.
      case "takeLaunchRoute":
        self.launchRouteTaken = true
        result(self.launchRoute)
        self.launchRoute = nil
        return
      default:
        return result(FlutterMethodNotImplemented)
      }
      result(nil)
    }
  }

  private func save(_ text: String?, key: String, widget: String) {
    // iOS allows a widget only so many reloads a day: none for a copy it already has.
    guard store?.string(forKey: key) != text else { return }
    store?.set(text, forKey: key)
    WidgetCenter.shared.reloadTimelines(ofKind: widget)
  }

  /// Whether `url` came from a widget. Kept for the app to ask for while it is still starting.
  func open(_ url: URL) -> Bool {
    guard url.scheme == Self.scheme, let route = url.host else { return false }
    if launchRouteTaken {
      channel.invokeMethod("openRoute", arguments: route)
    } else {
      launchRoute = route
    }
    return true
  }
}
