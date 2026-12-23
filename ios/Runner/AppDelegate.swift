import AudioToolbox
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let channelName = "com.flipclock.flip_clock_app/system"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SystemFeedbackPlugin") {
      let channel = FlutterMethodChannel(
        name: channelName,
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        switch call.method {
        case "getSystemSounds":
          result([
            ["id": "1005", "title": "Alarm", "category": "Alarm"],
            ["id": "1007", "title": "Tri-tone", "category": "Notification"],
            ["id": "1013", "title": "Alert Bell", "category": "Notification"],
            ["id": "1008", "title": "Chime", "category": "Notification"],
            ["id": "1057", "title": "Tink", "category": "System"],
            ["id": "1104", "title": "Tock", "category": "System"],
            ["id": "1020", "title": "Anticipate", "category": "Alert"],
          ])
        case "playSystemSound":
          let args = call.arguments as? [String: Any]
          let idStr = args?["id"] as? String ?? ""
          let soundId = UInt32(idStr) ?? 1005 // Default to iOS Alarm sound
          AudioServicesPlaySystemSound(SystemSoundID(soundId))
          result(true)
        case "showAlarmNotification":
          result(true)
        case "stopAlarm":
          result(true)
        case "updateStopwatchNotification":
          result(true)
        case "updateTimerNotification":
          result(true)
        case "vibrate":
          AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
          result(true)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }
}
