import Cocoa
import FlutterMacOS

/// Files the Finder hands to the app: "Open With", a double click, a drop
/// on the icon in the Dock (#533). A drop into the window comes to Dart by
/// itself, through `desktop_drop`.
///
/// Only collected here. The app may have been started by the file and Dart
/// not be running yet, or the app may be locked; `incoming_files.dart`
/// fetches with `take` when it can ask about them. The sandbox lets the app
/// read each of them until it ends, so a path is enough; whatever is kept
/// gets a bookmark from `StorageBridge` then.
final class IncomingFiles {
  static let shared = IncomingFiles()

  /// As many as `IncomingFiles.most` in Dart.
  private static let most = 20

  private var waiting: [URL] = []
  private var channel: FlutterMethodChannel?

  private init() {}

  func attach(to messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "preppsuite/incoming", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self, call.method == "take" else {
        result(FlutterMethodNotImplemented)
        return
      }
      result(self.waiting.map { ["location": $0.path, "name": $0.lastPathComponent] })
      self.waiting = []
    }
    self.channel = channel
  }

  func add(_ urls: [URL]) {
    let files = urls.filter { $0.isFileURL && !$0.hasDirectoryPath }
    waiting.append(contentsOf: files.prefix(Self.most - waiting.count))
    if !waiting.isEmpty { channel?.invokeMethod("arrived", arguments: nil) }
  }
}
