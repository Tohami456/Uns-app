import AVFoundation
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // لتظهر التنبيهات والتطبيق مفتوح، وليصل الضغط عليها إلى التطبيق.
    UNUserNotificationCenter.current().delegate = self
    // الدروس وقراءة الأوراد تُسمع ولو كان مفتاح الصامت مفعّلًا، وتستمر والشاشة مقفلة.
    try? AVAudioSession.sharedInstance().setCategory(.playback)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    guard let messenger = engineBridge.pluginRegistry.registrar(forPlugin: "OnsNative")?.messenger()
    else { return }
    FlutterEventChannel(name: "ons/compass", binaryMessenger: messenger)
      .setStreamHandler(CompassStream())
    // إبقاء الشاشة مضاءة أثناء الجرد التلقائي في السبحة.
    FlutterMethodChannel(name: "ons/screen", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        guard call.method == "keepOn" else { return result(FlutterMethodNotImplemented) }
        UIApplication.shared.isIdleTimerDisabled = (call.arguments as? Bool) == true
        result(nil)
      }
  }
}
