import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var nativeBridge: NativeBridge?

  func attachNativeBridge(binaryMessenger: FlutterBinaryMessenger) {
    guard nativeBridge == nil else {
      return
    }
    let bridge = NativeBridge(binaryMessenger: binaryMessenger)
    bridge.attach()
    nativeBridge = bridge
  }

  func detachNativeBridge() {
    nativeBridge?.detach()
    nativeBridge = nil
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    // 在 super.application 之後，window 和 rootViewController 通常已經準備就緒
    if let controller = window?.rootViewController as? FlutterViewController {
      let bridge = NativeBridge(binaryMessenger: controller.binaryMessenger)
      bridge.attach()
      nativeBridge = bridge
    }
    return result
  }

  override func applicationWillTerminate(_ application: UIApplication) {
    detachNativeBridge()
    super.applicationWillTerminate(application)
  }
}
