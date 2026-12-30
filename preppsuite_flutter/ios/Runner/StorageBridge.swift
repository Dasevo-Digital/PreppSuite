import Flutter
import UIKit
import UniformTypeIdentifiers

/// Everything the app needs from storage the user picked.
///
/// iOS never hands out a path that keeps working. A folder or file chosen
/// in the document picker comes back as a *security-scoped* URL whose
/// access dies with the process — and unlike macOS, where this app simply
/// turns the sandbox off, there is no such escape here.
///
/// What survives is a bookmark: a blob that can be resolved back into the
/// same URL on a later launch. So the picker stores one and hands Dart an
/// opaque `bookmark://<id>` instead of a path. Dart never sees the blob,
/// and the scheme is what tells the Dart side which reader to use — the
/// same trick Android's `content://` plays.
///
/// The method names match `MainActivity.kt` exactly. That is deliberate:
/// one Dart implementation drives both, so the layout written into a
/// shared folder is the same one on either platform.
final class StorageBridge: NSObject {
  static let channelName = "preppsuite/storage"

  /// Where the bookmarks live between launches. Small — one blob per
  /// folder or archive the user ever picked.
  private static let bookmarksKey = "preppsuite.storageBookmarks"

  private static let scheme = "bookmark://"

  /// Held while the bookmark store is read and written back. A pick adds to
  /// it on the main thread while a folder call on `fileReads` may write a
  /// stale bookmark anew (#410), and either could otherwise drop the
  /// other's entry.
  private static let bookmarksLock = NSLock()

  private static func updateBookmarks(_ change: (inout [String: Data]) -> Void) {
    bookmarksLock.lock()
    defer { bookmarksLock.unlock() }
    var store = UserDefaults.standard.dictionary(forKey: bookmarksKey) as? [String: Data] ?? [:]
    change(&store)
    UserDefaults.standard.set(store, forKey: bookmarksKey)
  }

  private let channel: FlutterMethodChannel

  /// Set while the picker is open; there is only ever one.
  private var pendingPick: FlutterResult?

  /// Descriptors for archives being read in ranges, by uri.
  ///
  /// A map or encyclopedia archive is gigabytes and is read a few
  /// kilobytes at a time. Reopening it per read — and re-entering the
  /// security scope each time — is the difference between a map that pans
  /// and one that stutters.
  private var openFiles: [String: OpenFile] = [:]

  /// File work happens here rather than on the main thread, one call after
  /// another in the order Dart made them. A map being panned asks for tiles
  /// continuously, and file I/O in the middle of that is what turns smooth
  /// scrolling into jank. The shared folder's calls came later (#410): a
  /// device file of up to 64 MB or a picture of up to 24 MB written
  /// atomically into iCloud Drive or Nextcloud on the main thread froze the
  /// app, and on iOS that is also the thread Dart runs on.
  private let fileReads = DispatchQueue(label: "preppsuite.fileReads")

  /// Runs [work] on `fileReads` and answers on the main thread.
  ///
  /// Serial, so a write and the list or read after it happen in the order
  /// they were asked for, as they did on the main thread.
  private func onFileQueue(_ result: @escaping FlutterResult, _ work: @escaping () -> Any?) {
    fileReads.async {
      let value = work()
      DispatchQueue.main.async { result(value) }
    }
  }

  private final class OpenFile {
    init(url: URL, handle: FileHandle, scoped: Bool) {
      self.url = url
      self.handle = handle
      self.scoped = scoped
    }

    let url: URL
    let handle: FileHandle
    let scoped: Bool

    func close() {
      try? handle.close()
      if scoped { url.stopAccessingSecurityScopedResource() }
    }
  }

  @discardableResult
  static func register(with messenger: FlutterBinaryMessenger) -> StorageBridge {
    let bridge = StorageBridge(messenger: messenger)
    bridge.channel.setMethodCallHandler { [weak bridge] call, result in
      bridge?.handle(call, result)
    }
    return bridge
  }

  private init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
    super.init()
  }

  // MARK: - Dispatch

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let arguments = call.arguments as? [String: Any] ?? [:]

    switch call.method {
    case "pick":
      pick(folder: true, result)
    case "pickFile":
      pick(folder: false, result)
    case "release":
      result(release(arguments["uri"] as? String ?? ""))
    case "openFile":
      result(openFile(arguments["uri"] as? String ?? "",
        token: arguments["fileToken"] as? String))
    case "readRange":
      readRange(
        arguments["fileToken"] as? String ?? arguments["uri"] as? String ?? "",
        offset: (arguments["offset"] as? NSNumber)?.uint64Value ?? 0,
        length: (arguments["length"] as? NSNumber)?.intValue ?? 0,
        result
      )
    case "closeFile":
      closeFile(arguments["fileToken"] as? String ?? arguments["uri"] as? String ?? "")
      result(nil)
    case "ensureWritable":
      onFileQueue(result) { self.ensureWritable(arguments["uri"] as? String ?? "") }
    case "excludeFromBackup":
      result(excludeFromBackup(arguments["path"] as? String ?? ""))
    case "list":
      onFileQueue(result) {
        self.list(arguments["uri"] as? String ?? "", arguments["path"] as? String ?? "")
      }
    case "read":
      onFileQueue(result) {
        self.read(arguments["uri"] as? String ?? "", arguments["path"] as? String ?? "",
          maxBytes: arguments["maxBytes"] as? Int ?? 64 * 1024 * 1024)
      }
    case "write":
      onFileQueue(result) {
        do {
          try self.write(
            arguments["uri"] as? String ?? "",
            path: arguments["path"] as? String ?? "",
            contents: arguments["contents"] as? String ?? ""
          )
          return nil
        } catch {
          return FlutterError(code: "write-failed", message: "The selected folder could not be written.", details: nil)
        }
      }
    case "delete":
      onFileQueue(result) {
        self.delete(arguments["uri"] as? String ?? "", arguments["path"] as? String ?? "")
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - Picking

  private func pick(folder: Bool, _ result: @escaping FlutterResult) {
    pendingPick?(nil)
    pendingPick = result

    // asCopy is false on purpose. The default copies the chosen file into
    // the app's container, which for a country map extract or a Wikipedia
    // archive means several gigabytes written twice — and then thrown
    // away with the next cache sweep, taking the archive with it.
    let picker = UIDocumentPickerViewController(
      forOpeningContentTypes: folder ? [.folder] : [.item],
      asCopy: false
    )
    picker.delegate = self
    picker.allowsMultipleSelection = false
    picker.shouldShowFileExtensions = true

    guard let presenter = Self.topViewController() else {
      pendingPick = nil
      result(nil)
      return
    }
    presenter.present(picker, animated: true)
  }

  /// Turns a picked URL into something that still works next week.
  ///
  /// The bookmark has to be made while the security scope is held, or it
  /// records a URL the app will not be allowed to reopen.
  ///
  /// Not only for the picker: `IncomingFiles` comes here with a file
  /// another app opens in this one (#533).
  static func remember(_ url: URL) -> [String: String]? {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }

    guard let data = try? url.bookmarkData() else { return nil }

    let identifier = UUID().uuidString
    updateBookmarks { $0[identifier] = data }

    return ["uri": scheme + identifier, "label": url.lastPathComponent]
  }

  /// Forgets a bookmark nothing remembers any more, and answers whether
  /// there was one. Whether it is still in use, Dart knows.
  private func release(_ uri: String) -> Bool {
    guard uri.hasPrefix(Self.scheme) else { return false }
    var removed = false
    Self.updateBookmarks {
      removed = $0.removeValue(forKey: String(uri.dropFirst(Self.scheme.count))) != nil
    }
    return removed
  }

  // MARK: - Bookmarks

  private func resolve(_ uri: String) -> URL? {
    guard uri.hasPrefix(Self.scheme) else { return nil }
    let identifier = String(uri.dropFirst(Self.scheme.count))

    let store = UserDefaults.standard.dictionary(forKey: Self.bookmarksKey) as? [String: Data] ?? [:]
    guard let data = store[identifier] else { return nil }

    var stale = false
    guard let url = try? URL(resolvingBookmarkData: data, bookmarkDataIsStale: &stale) else {
      return nil
    }

    // A stale bookmark still resolves; it just will not survive many more
    // launches unless it is written again.
    if stale {
      let scoped = url.startAccessingSecurityScopedResource()
      defer { if scoped { url.stopAccessingSecurityScopedResource() } }
      if let fresh = try? url.bookmarkData() {
        Self.updateBookmarks { $0[identifier] = fresh }
      }
    }
    return url
  }

  /// Runs [body] with the security scope held, or returns nil when the
  /// bookmark no longer resolves — which happens when the folder is
  /// deleted, or the app is reinstalled.
  private func withAccess<T>(_ uri: String, _ body: (URL) -> T?) -> T? {
    guard let url = resolve(uri) else { return nil }
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    return body(url)
  }

  // MARK: - Folder operations

  /// Keeps a file out of iCloud's backup.
  ///
  /// An archive lands in this app's Documents folder, which iOS backs up
  /// by default — so without this a multi-gigabyte encyclopedia would be
  /// uploaded to the user's iCloud, over their connection and against
  /// their storage quota. Apple asks for this flag on anything that can
  /// simply be downloaded again.
  ///
  /// Takes a plain path rather than a bookmark: what this marks is a file
  /// the app wrote itself, inside its own container, where there is no
  /// security scope to open.
  private func excludeFromBackup(_ path: String) -> Bool {
    guard !path.isEmpty else { return false }

    var url = URL(fileURLWithPath: path)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    do {
      try url.setResourceValues(values)
      return true
    } catch {
      return false
    }
  }

  private func ensureWritable(_ uri: String) -> Bool {
    return withAccess(uri) { root in
      guard FileManager.default.isWritableFile(atPath: root.path) else { return false }
      return directory(in: root, segments: ["preppsuite", "devices"], create: true) != nil
    } ?? false
  }

  private func list(_ uri: String, _ path: String) -> [String] {
    return withAccess(uri) { root -> [String] in
      guard let folder = directory(in: root, segments: Self.segments(path), create: false) else {
        return []
      }
      let entries = (try? FileManager.default.contentsOfDirectory(
        at: folder,
        includingPropertiesForKeys: [.isRegularFileKey]
      )) ?? []
      var names: [String] = []
      var seen = Set<String>()
      for entry in entries
      where (try? entry.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true {
        // A file iCloud has not downloaded yet is a placeholder named
        // `.<name>.icloud` (#398). Listed as that, it was dropped by the
        // caller, which looks for `.json`, and never read: the other
        // devices' rows and pictures did not arrive while the run reported
        // success. Under its own name the caller reads it, and `read`
        // fetches it. Not fetched here: of the pictures only the missing
        // ones are read, and fetching all would undo what iOS freed.
        let name = Self.cloudPlaceholderTarget(entry.lastPathComponent) ?? entry.lastPathComponent
        if seen.insert(name).inserted { names.append(name) }
      }
      return names
    } ?? []
  }

  /// The name iCloud's placeholder `.<name>.icloud` stands for, or nil.
  ///
  /// iOS and macOS up to 13 keep such a placeholder in place of a file in
  /// iCloud Drive that is not on the device. Later systems, and other
  /// providers such as Nextcloud, list the file under its own name.
  private static func cloudPlaceholderTarget(_ name: String) -> String? {
    let suffix = ".icloud"
    guard name.hasPrefix("."), name.hasSuffix(suffix), name.count > suffix.count + 1 else {
      return nil
    }
    return String(name.dropFirst().dropLast(suffix.count))
  }

  private static func cloudPlaceholder(for file: URL) -> URL {
    return file.deletingLastPathComponent()
      .appendingPathComponent(".\(file.lastPathComponent).icloud")
  }

  /// How long a read waits for iCloud to download a file.
  ///
  /// The read blocks `fileReads`, and with it every other folder call and
  /// the map's tiles. After this it gives up with `read-failed`, which costs
  /// a device file or a picture only this run; the download goes on, and a
  /// later run reads the file.
  private static let downloadWait: TimeInterval = 30

  private static let readFailed = FlutterError(
    code: "read-failed", message: "The file could not be read.", details: nil)

  /// Read to its end and not UTF-8: a file broken off within a letter, or
  /// damaged. Apart from `read-failed`, because waiting does not help here
  /// and `household.json` has a spare for it (#551).
  private static let readNoText = FlutterError(
    code: "read-no-text", message: "The file is not text.", details: nil)

  private func read(_ uri: String, _ path: String, maxBytes: Int) -> Any? {
    let limit = max(0, min(maxBytes, 64 * 1024 * 1024))
    return withAccess(uri) { root -> Any? in
      var segments = Self.segments(path)
      guard let name = segments.popLast(),
            let folder = directory(in: root, segments: segments, create: false)
      else { return nil }

      let file = folder.appendingPathComponent(name)
      let placeholder = Self.cloudPlaceholder(for: file)
      let files = FileManager.default
      // Asked for here as well as by the coordinated read below (#398), so
      // that the download goes on when the read stops waiting for it.
      let pending = !files.fileExists(atPath: file.path) && files.fileExists(atPath: placeholder.path)
      if pending { try? files.startDownloadingUbiquitousItem(at: file) }
      var text: Any?
      // Coordinated because the folder is the whole point of the feature
      // and it is normally a cloud one — iCloud Drive, Nextcloud. An
      // uncoordinated read of a file another device just wrote can find a
      // placeholder that has not been downloaded yet; a coordinated one
      // waits for the download. For an iCloud placeholder up to
      // `downloadWait` only, as its download no longer needs the read.
      // Other providers fetch for the read itself, so that one waits.
      let coordinator = NSFileCoordinator()
      let giveUp = DispatchWorkItem { coordinator.cancel() }
      if pending {
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + Self.downloadWait, execute: giveUp)
      }
      defer { giveUp.cancel() }
      var coordinationError: NSError?
      coordinator.coordinate(readingItemAt: file, options: [], error: &coordinationError) { url in
        do {
          let handle = try FileHandle(forReadingFrom: url)
          defer { handle.closeFile() }
          var data = Data()
          while data.count <= limit {
            let chunk: Data
            let count = min(8192, limit - data.count + 1)
            if #available(macOS 10.15.4, iOS 13.0, *) {
              chunk = try handle.read(upToCount: count) ?? Data()
            } else { chunk = handle.readData(ofLength: count) }
            if chunk.isEmpty { break }
            data.append(chunk)
          }
          if data.count > limit {
            text = FlutterError(code: "read-too-large", message: "File exceeds the read limit.", details: nil)
          } else { text = String(data: data, encoding: .utf8) ?? Self.readNoText }
        } catch {
          // Not nil where the file is there: nil says it is not, and the
          // caller may then write a new one over it. A placeholder is a
          // file that is there.
          let there = files.fileExists(atPath: url.path) || files.fileExists(atPath: placeholder.path)
          text = there ? Self.readFailed : nil
        }
      }
      if coordinationError != nil && text == nil { return Self.readFailed }
      return text
    }
  }

  private func write(_ uri: String, path: String, contents: String) throws {
    guard let root = resolve(uri) else { throw CocoaError(.fileNoSuchFile) }
    let scoped = root.startAccessingSecurityScopedResource()
    defer { if scoped { root.stopAccessingSecurityScopedResource() } }
    var segments = Self.segments(path)
    guard let name = segments.popLast(),
          let folder = directory(in: root, segments: segments, create: true)
    else { throw CocoaError(.fileWriteUnknown) }

    let file = folder.appendingPathComponent(name)
    var coordinationError: NSError?
    var written: Result<Void, Error>?
    NSFileCoordinator().coordinate(writingItemAt: file, options: .forReplacing, error: &coordinationError) { url in
      written = Result { try contents.write(to: url, atomically: true, encoding: .utf8) }
    }
    if let error = coordinationError { throw error }
    guard let outcome = written else { throw CocoaError(.fileWriteUnknown) }
    try outcome.get()
  }

  /// Removes one file inside the folder: a picture no row names any more
  /// (#376). Coordinated like a write, so a cloud provider that is still
  /// downloading the file is not handed a hole. False when there was
  /// nothing to remove or it could not go; either way the caller tries
  /// again on a later run.
  private func delete(_ uri: String, _ path: String) -> Bool {
    return withAccess(uri) { root -> Bool? in
      var segments = Self.segments(path)
      guard let name = segments.popLast(), name != ".", name != "..",
            !segments.contains(".."),
            let folder = directory(in: root, segments: segments, create: false)
      else { return false }
      let file = folder.appendingPathComponent(name)
      guard FileManager.default.fileExists(atPath: file.path) else {
        // Not downloaded (#398). Fetched, so that a later run finds the
        // file itself to remove rather than its placeholder.
        if FileManager.default.fileExists(atPath: Self.cloudPlaceholder(for: file).path) {
          try? FileManager.default.startDownloadingUbiquitousItem(at: file)
        }
        return false
      }
      var removed = false
      var coordinationError: NSError?
      NSFileCoordinator().coordinate(writingItemAt: file, options: .forDeleting, error: &coordinationError) { url in
        removed = (try? FileManager.default.removeItem(at: url)) != nil
      }
      return removed
    } ?? false
  }

  private func directory(in root: URL, segments: [String], create: Bool) -> URL? {
    var current = root
    for segment in segments {
      current = current.appendingPathComponent(segment, isDirectory: true)

      var isDirectory: ObjCBool = false
      if FileManager.default.fileExists(atPath: current.path, isDirectory: &isDirectory) {
        if !isDirectory.boolValue { return nil }
        continue
      }
      guard create else { return nil }
      guard (try? FileManager.default.createDirectory(at: current, withIntermediateDirectories: true)) != nil
      else { return nil }
    }
    return current
  }

  private static func segments(_ path: String) -> [String] {
    return path.split(separator: "/").map(String.init)
  }

  // MARK: - Ranged reads, for the map and encyclopedia archives

  private func openFile(_ uri: String, token: String? = nil) -> Bool {
    let key = token ?? uri
    closeFile(key)

    guard let url = resolve(uri) else { return false }
    let scoped = url.startAccessingSecurityScopedResource()
    guard let handle = try? FileHandle(forReadingFrom: url) else {
      if scoped { url.stopAccessingSecurityScopedResource() }
      return false
    }
    // The scope stays open until closeFile: it is what the descriptor
    // hangs on, and reacquiring it per read would cost more than the read.
    openFiles[key] = OpenFile(url: url, handle: handle, scoped: scoped)
    return true
  }

  private func readRange(
    _ uri: String,
    offset: UInt64,
    length: Int,
    _ result: @escaping FlutterResult
  ) {
    guard let file = openFiles[uri] else {
      result(FlutterError(code: "not-open", message: "no open descriptor for \(uri)", details: nil))
      return
    }

    fileReads.async {
      do {
        try file.handle.seek(toOffset: offset)
        let data = try file.handle.read(upToCount: length) ?? Data()
        DispatchQueue.main.async { result(FlutterStandardTypedData(bytes: data)) }
      } catch {
        DispatchQueue.main.async {
          result(FlutterError(code: "read-failed", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  private func closeFile(_ uri: String) {
    openFiles.removeValue(forKey: uri)?.close()
  }

  // MARK: - Presentation

  private static func topViewController() -> UIViewController? {
    let scene = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .first { $0.activationState == .foregroundActive }
      ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first

    var controller = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController
      ?? scene?.windows.first?.rootViewController
    while let presented = controller?.presentedViewController {
      controller = presented
    }
    return controller
  }
}

extension StorageBridge: UIDocumentPickerDelegate {
  func documentPicker(
    _ controller: UIDocumentPickerViewController,
    didPickDocumentsAt urls: [URL]
  ) {
    guard let result = pendingPick else { return }
    pendingPick = nil

    guard let url = urls.first else {
      result(nil)
      return
    }
    result(Self.remember(url))
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    pendingPick?(nil)
    pendingPick = nil
  }
}
