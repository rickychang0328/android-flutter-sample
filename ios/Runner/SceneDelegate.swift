import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)

    guard let appDelegate = UIApplication.shared.delegate as? AppDelegate,
          let controller = window?.rootViewController as? FlutterViewController
    else {
      return
    }
    appDelegate.attachNativeBridge(binaryMessenger: controller.binaryMessenger)
  }

  override func sceneDidDisconnect(_ scene: UIScene) {
    (UIApplication.shared.delegate as? AppDelegate)?.detachNativeBridge()
    super.sceneDidDisconnect(scene)
  }
}
