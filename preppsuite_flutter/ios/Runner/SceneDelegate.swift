import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  // Files handed over by another app (#533), first the ones that started
  // this one. Taken here rather than from the engine's plugins, which are
  // not all registered yet at a start. `FlutterDeepLinkingEnabled` is off
  // in Info.plist: Flutter would take the file's URL for a route.

  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    IncomingFiles.shared.add(connectionOptions.urlContexts)
    super.scene(scene, willConnectTo: session, options: connectionOptions)
  }

  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    IncomingFiles.shared.add(URLContexts)
    super.scene(scene, openURLContexts: URLContexts)
  }
}
