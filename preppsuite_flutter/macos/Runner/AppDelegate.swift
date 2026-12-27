import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  /// Files from the Finder (#533), also the one the app was started with:
  /// AppKit calls this before the app has finished launching.
  override func application(_ application: NSApplication, open urls: [URL]) {
    IncomingFiles.shared.add(urls)
    super.application(application, open: urls)
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
