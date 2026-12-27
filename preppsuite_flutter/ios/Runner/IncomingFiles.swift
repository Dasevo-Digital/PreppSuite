import Flutter
import UIKit

/// Files another app hands to this one: "Open With" in Files, and "Open
/// in" or the share sheet of a messenger (#533).
///
/// Only collected here. The app may have been started by the file and Dart
/// not be running yet, or the app may be locked; `incoming_files.dart`
/// fetches with `take` when it can ask about them.
final class IncomingFiles {
  static let shared = IncomingFiles()

  /// As many as `IncomingFiles.most` in Dart.
  private static let most = 20

  private var waiting: [[String: Any]] = []
  private var channel: FlutterMethodChannel?

  private init() {}

  func attach(to messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "preppsuite/incoming", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self, call.method == "take" else {
        result(FlutterMethodNotImplemented)
        return
      }
      result(self.waiting)
      self.waiting = []
    }
    self.channel = channel
  }

  func add(_ contexts: Set<UIOpenURLContext>) {
    // A set has no order; by name is one somebody can follow.
    let files = contexts
      .filter { $0.url.isFileURL && !$0.url.hasDirectoryPath }
      .sorted { $0.url.lastPathComponent < $1.url.lastPathComponent }
    for context in files.prefix(Self.most - waiting.count) {
      waiting.append(Self.describe(context.url))
    }
    if !waiting.isEmpty { channel?.invokeMethod("arrived", arguments: nil) }
  }

  /// A file iOS opens where it lies becomes a bookmark at once: the way to
  /// it ends with the app, and nothing is copied, which for an archive
  /// would be gigabytes (see `StorageBridge.pick`). One that iOS has copied
  /// into the app's inbox is named by its path, and said to be a copy, for
  /// Dart to move or to delete.
  private static func describe(_ url: URL) -> [String: Any] {
    let name = url.lastPathComponent
    if isInboxCopy(url) {
      return ["location": url.path, "name": name, "copy": true]
    }
    return ["location": StorageBridge.remember(url)?["uri"] ?? url.path, "name": name]
  }

  /// Whether iOS made [url] for this app: `Documents/Inbox`, or a folder
  /// beside it in `tmp` whose name ends the same way. Decided by the place
  /// and not by `openInPlace`, because a copy is deleted after the import,
  /// and a file the person keeps in the app's folder must never be.
  private static func isInboxCopy(_ url: URL) -> Bool {
    let file = url.resolvingSymlinksInPath().path
    let home = URL(fileURLWithPath: NSHomeDirectory()).resolvingSymlinksInPath().path
    let folder = url.deletingLastPathComponent().lastPathComponent
    return file.hasPrefix(home + "/") && (folder == "Inbox" || folder.hasSuffix("-Inbox"))
  }
}
