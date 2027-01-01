import CoreMotion
import Network
import UIKit
import Flutter
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  /// Tells Dart to play the full adhan in the app (see `FullAdhanCoordinator` and
  /// `docs/ADHAN_SOUNDS.md`).
  private var fullAdhanChannel: FlutterMethodChannel?
  private var homeWidget: HomeWidgetChannel?
  private var video: VideoChannel?

  /// Whether the connection in use is paid for by the megabyte, or in Low Data Mode.
  private static func isMetered(_ answer: @escaping (Bool) -> Void) {
    let monitor = NWPathMonitor()
    monitor.pathUpdateHandler = { path in
      // One answer is enough; the monitor is held until then.
      monitor.pathUpdateHandler = nil
      monitor.cancel()
      let metered = path.isExpensive || path.isConstrained
      DispatchQueue.main.async { answer(metered) }
    }
    monitor.start(queue: DispatchQueue(label: "hadeeths.device.path"))
  }

  /// A folder left out of iCloud backups, for files that can be downloaded again.
  private static func unbackedFolder() -> String? {
    let files = FileManager.default
    guard
      var folder = files.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
        .appendingPathComponent("unbacked", isDirectory: true)
    else { return nil }
    do {
      try files.createDirectory(at: folder, withIntermediateDirectories: true)
      var values = URLResourceValues()
      values.isExcludedFromBackup = true
      try folder.setResourceValues(values)
      return folder.path
    } catch {
      return nil
    }
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let controller = window?.rootViewController as? FlutterViewController {
      // The installed version (`name+build`), for the rating prompt's once-per-version rule.
      FlutterMethodChannel(name: "hadeeths/app_info", binaryMessenger: controller.binaryMessenger)
        .setMethodCallHandler { call, result in
          guard call.method == "version" else {
            result(FlutterMethodNotImplemented)
            return
          }
          let info = Bundle.main.infoDictionary
          let name = info?["CFBundleShortVersionString"] as? String
          let build = info?["CFBundleVersion"] as? String
          if let name = name, let build = build {
            result("\(name)+\(build)")
          } else {
            result(nil)
          }
        }
      FlutterMethodChannel(name: "hadeeths/device", binaryMessenger: controller.binaryMessenger)
        .setMethodCallHandler { call, result in
          switch call.method {
          case "metered":
            AppDelegate.isMetered { metered in result(metered) }
          case "unbackedFolder":
            result(AppDelegate.unbackedFolder())
          default:
            result(FlutterMethodNotImplemented)
          }
        }
      FlutterEventChannel(name: "hadeeths/compass", binaryMessenger: controller.binaryMessenger)
        .setStreamHandler(CompassStreamHandler())
      AdhanNotificationSounds.register(with: controller.binaryMessenger)
      homeWidget = HomeWidgetChannel(messenger: controller.binaryMessenger)
      video = VideoChannel(messenger: controller.binaryMessenger)
      fullAdhanChannel = FlutterMethodChannel(
        name: "hadeeths/full_adhan", binaryMessenger: controller.binaryMessenger)
    }
    // Lets prayer reminders show while the app is open, and the app suppress or hand off a
    // reminder's sound (see userNotificationCenter below).
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// A tap on a home-screen widget, or a `sakina://` link; any other address goes on to the plugins.
  override func application(
    _ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    if homeWidget?.open(url) == true { return true }
    return super.application(app, open: url, options: options)
  }

  // MARK: - UNUserNotificationCenterDelegate

  /// A reminder is about to show while the app is open. A "Full adhan" one (see
  /// `PrayerNotificationInfo`) hands off to the app instead of playing its own short clip, so the
  /// two never overlap; everything else keeps whatever sound/alert it was scheduled with.
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    let content = notification.request.content
    let info = PrayerNotificationInfo(userInfo: content.userInfo)
    var options: UNNotificationPresentationOptions = [.banner, .list]
    if info?.fullAdhan == true, let adhanId = info?.adhanId {
      fullAdhanChannel?.invokeMethod("playFullAdhan", arguments: ["adhanId": adhanId])
    } else if content.sound != nil {
      options.insert(.sound)
    }
    completionHandler(options)
  }

  /// The user tapped a reminder. A "Full adhan" one asks the app to play the full recording; by
  /// now its own short clip (if the app was not in the foreground to suppress it) has already
  /// played as the notification was delivered, so there is nothing to avoid overlapping with.
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    let info = PrayerNotificationInfo(userInfo: response.notification.request.content.userInfo)
    if info?.fullAdhan == true, let adhanId = info?.adhanId {
      fullAdhanChannel?.invokeMethod("playFullAdhan", arguments: ["adhanId": adhanId])
    }
    completionHandler()
  }
}

/// What a prayer-time reminder's notification says about playing the full adhan in the app, read
/// from `userInfo["payload"]` — `flutter_local_notifications` stores the Dart `NotificationContent`
/// payload string there verbatim, and `NotificationPayload.encode` (`notification_sync.dart`)
/// includes `adhan`/`full` only for a reminder carrying a chosen adhan.
private struct PrayerNotificationInfo {
  let adhanId: String?
  let fullAdhan: Bool

  init?(userInfo: [AnyHashable: Any]) {
    guard
      let text = userInfo["payload"] as? String,
      let data = text.data(using: .utf8),
      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
      json["k"] as? String == "prayer"
    else {
      return nil
    }
    adhanId = json["adhan"] as? String
    fullAdhan = json["full"] as? Bool ?? false
  }
}

/// The compass readings for the Qibla screen: gravity, and the magnetic field with the phone's own
/// magnetism already removed by iOS. The raw magnetometer (what `sensors_plus` reads) includes that
/// magnetism, which on an iPhone is many times stronger than the Earth's field.
///
/// Each event is `[ax, ay, az, mx, my, mz]` in m/s² and microtesla. The field is all zeros until
/// iOS has calibrated it. Runs only while Dart listens; needs no permission.
private final class CompassStreamHandler: NSObject, FlutterStreamHandler {
  private let motion = CMMotionManager()

  func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    let frame = CMAttitudeReferenceFrame.xMagneticNorthZVertical
    guard motion.isDeviceMotionAvailable,
      CMMotionManager.availableAttitudeReferenceFrames().contains(frame)
    else {
      return FlutterError(code: "NO_SENSOR", message: "No compass on this device", details: nil)
    }
    motion.deviceMotionUpdateInterval = 1.0 / 30.0
    // Lets iOS show its own calibration screen when it needs the phone moved.
    motion.showsDeviceMovementDisplay = true
    motion.startDeviceMotionUpdates(using: frame, to: .main) { data, error in
      if let error = error {
        events(
          FlutterError(code: "UNAVAILABLE", message: error.localizedDescription, details: nil))
        return
      }
      guard let data = data else { return }
      let up = data.gravity
      let field = data.magneticField
      let known = field.accuracy != .uncalibrated
      // iOS gives gravity pointing down; Dart expects "up", as an accelerometer at rest reports.
      events([
        -up.x * 9.81, -up.y * 9.81, -up.z * 9.81,
        known ? field.field.x : 0.0, known ? field.field.y : 0.0, known ? field.field.z : 0.0,
      ])
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    motion.stopDeviceMotionUpdates()
    return nil
  }
}
