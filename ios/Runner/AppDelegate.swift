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

    if let controller = window?.rootViewController as? FlutterViewController {
      attachNativeBridge(binaryMessenger: controller.binaryMessenger)
    }

    return result
  }

  override func applicationWillTerminate(_ application: UIApplication) {
    detachNativeBridge()
    super.applicationWillTerminate(application)
  }
}
