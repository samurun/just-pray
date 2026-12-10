import Flutter
import UIKit
import UserNotifications
import WidgetKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Lets prayer alerts show as banners while the app is open, as the Swift app did.
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "WidgetSync") else { return }
    let channel = FlutterMethodChannel(name: "justpray/widget", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler(WidgetSync.handle)
    // see device.dart
    let device = FlutterMethodChannel(name: "justpray/device", binaryMessenger: registrar.messenger())
    device.setMethodCallHandler { call, result in
      switch call.method {
      case "keepAwake": UIApplication.shared.isIdleTimerDisabled = call.arguments as? Bool ?? false
      case "open": if let s = call.arguments as? String, let url = URL(string: s) { UIApplication.shared.open(url) }
      default: return result(FlutterMethodNotImplemented)
      }
      result(nil)
    }
  }
}

/// Hands the location and settings to the Home Screen widget through the App Group,
/// under the same keys the Swift app used, so a widget already on the Home Screen keeps working.
enum WidgetSync {
  static let groupID = "group.com.samurun.timetopray"

  static func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "save", let a = call.arguments as? [String: Any],
          let lat = a["lat"] as? Double, let lng = a["lng"] as? Double,
          let method = a["method"] as? String, let madhab = a["madhab"] as? String,
          let d = UserDefaults(suiteName: groupID)
    else { return result(FlutterMethodNotImplemented) }
    let adjust = a["adjust"] as? [Int] ?? []
    let changed = d.double(forKey: "lat") != lat || d.double(forKey: "lng") != lng
      || d.string(forKey: "method") != method || d.string(forKey: "madhab") != madhab
      || d.object(forKey: "lat") == nil || (d.array(forKey: "adjust") as? [Int] ?? []) != adjust
    if changed {
      d.set(lat, forKey: "lat")
      d.set(lng, forKey: "lng")
      d.set(method, forKey: "method")
      d.set(madhab, forKey: "madhab")
      d.set(adjust, forKey: "adjust")
      WidgetCenter.shared.reloadAllTimelines()
    }
    result(nil)
  }
}
