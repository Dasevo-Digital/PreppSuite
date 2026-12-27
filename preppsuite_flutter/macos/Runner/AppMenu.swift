import AppKit
import FlutterMacOS
import WebKit

/// The menu bar, in the app's own language and connected to the app (#525).
///
/// The items live in `MainMenu.xib`, each with an `identifier`, which is
/// also the key its title arrives under from Dart. The titles come from
/// there, because the app has a language of its own to choose in Settings,
/// and `.strings` files beside the XIB would follow the system's.
///
/// Not Flutter's `PlatformMenuBar`: it replaces the whole menu with items
/// that all report to Dart, and Copy would then do nothing in the article
/// view and in a file panel, which are not Flutter's to answer for.
final class AppMenu: NSObject, NSMenuItemValidation {
  static let channelName = "preppsuite/menu"

  /// The titles last shown, for the seconds until Dart has started.
  private static let titlesKey = "preppsuite.menuTitles"

  private let channel: FlutterMethodChannel
  private weak var window: NSWindow?

  /// Whether Settings may be opened. Off until Dart says that nothing
  /// stands in front of the household: no app lock, no setup.
  private var settingsAvailable = false

  private var titles: [String: String]

  /// Held by the caller, as with `StorageBridge`: the handler is weak.
  static func register(with messenger: FlutterBinaryMessenger, window: NSWindow) -> AppMenu {
    let menu = AppMenu(messenger: messenger, window: window)
    menu.channel.setMethodCallHandler { [weak menu] call, result in
      menu?.handle(call, result)
    }
    return menu
  }

  private init(messenger: FlutterBinaryMessenger, window: NSWindow) {
    channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
    self.window = window
    titles = UserDefaults.standard.dictionary(forKey: Self.titlesKey) as? [String: String] ?? [:]
    super.init()
    // Next turn of the run loop: the window wakes from the XIB before the
    // application has been given its menu.
    DispatchQueue.main.async { [weak self] in self?.adopt() }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    switch call.method {
    case "setTitles":
      titles = call.arguments as? [String: String] ?? [:]
      UserDefaults.standard.set(titles, forKey: Self.titlesKey)
      applyTitles()
      result(nil)
    case "setSettingsAvailable":
      settingsAvailable = call.arguments as? Bool ?? false
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - The items

  /// The items this class answers for. The rest goes to the first
  /// responder, as the XIB says.
  private static let own: Set<Selector> = [
    #selector(openSettings(_:)), #selector(undo(_:)), #selector(redo(_:)),
    #selector(cut(_:)), #selector(copy(_:)), #selector(paste(_:)),
    #selector(selectAll(_:)), #selector(startSpeaking(_:)),
    #selector(toggleFullScreen(_:)),
  ]

  private func adopt() {
    eachItem { item in
      if let action = item.action, Self.own.contains(action) { item.target = self }
    }
    applyTitles()
  }

  private func applyTitles() {
    eachItem { item in
      guard let key = item.identifier?.rawValue, let title = title(key) else { return }
      item.title = title
      // What the menu bar shows is the submenu's title, not the item's.
      item.submenu?.title = title
    }
  }

  /// The title for [key], with the app's name in it: the test version has
  /// one of its own.
  private func title(_ key: String) -> String? {
    let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String
    return titles[key]?.replacingOccurrences(of: "APP_NAME", with: name ?? "PreppSuite")
  }

  private func eachItem(_ body: (NSMenuItem) -> Void) {
    func visit(_ menu: NSMenu?) {
      for item in menu?.items ?? [] {
        body(item)
        visit(item.submenu)
      }
    }
    visit(NSApp.mainMenu)
  }

  // MARK: - Actions

  @objc func openSettings(_ sender: Any?) {
    guard settingsAvailable else { return }
    channel.invokeMethod("openSettings", arguments: nil)
  }

  @objc func undo(_ sender: Any?) { edit("undo", #selector(undo(_:)), sender) }
  @objc func redo(_ sender: Any?) { edit("redo", #selector(redo(_:)), sender) }
  @objc func cut(_ sender: Any?) { edit("cut", #selector(cut(_:)), sender) }
  @objc func copy(_ sender: Any?) { edit("copy", #selector(copy(_:)), sender) }
  @objc func paste(_ sender: Any?) { edit("paste", #selector(paste(_:)), sender) }
  @objc func selectAll(_ sender: Any?) { edit("selectAll", #selector(selectAll(_:)), sender) }

  /// Reads the article out. Not a text field's content: that would include
  /// a passphrase.
  @objc func startSpeaking(_ sender: Any?) {
    guard !flutterHasFocus else { return }
    NSApp.sendAction(#selector(startSpeaking(_:)), to: nil, from: sender)
  }

  @objc func toggleFullScreen(_ sender: Any?) { window?.toggleFullScreen(sender) }

  /// Hands an edit command to whoever has the keyboard.
  ///
  /// In a Flutter text field that is a hidden `NSTextView`, which answers
  /// these selectors itself, for its copy of the text: Paste reached that
  /// copy and never the field, and Copy took a passphrase out of a field
  /// that hides it. Dart runs the command the shortcut would have run.
  private func edit(_ command: String, _ action: Selector, _ sender: Any?) {
    if flutterHasFocus {
      channel.invokeMethod("edit", arguments: command)
    } else {
      NSApp.sendAction(action, to: nil, from: sender)
    }
  }

  /// False in a file panel and in the article view, the one native view
  /// inside the window that has text.
  private var flutterHasFocus: Bool {
    guard let window = window, NSApp.keyWindow == nil || NSApp.keyWindow === window else {
      return false
    }
    var view = window.firstResponder as? NSView
    while let current = view {
      if current is WKWebView { return false }
      view = current.superview
    }
    return true
  }

  // MARK: - Validation

  func validateMenuItem(_ item: NSMenuItem) -> Bool {
    switch item.action {
    case #selector(openSettings(_:)):
      return settingsAvailable
    case #selector(toggleFullScreen(_:)):
      // AppKit would write this one itself, in the system's language.
      let full = window?.styleMask.contains(.fullScreen) ?? false
      if let title = title(full ? "menuExitFullScreen" : "menuEnterFullScreen") {
        item.title = title
      }
      return window != nil
    case #selector(startSpeaking(_:)) where flutterHasFocus:
      return false
    default:
      if flutterHasFocus { return true }
      guard let action = item.action,
            let target = NSApp.target(forAction: action, to: nil, from: item) as AnyObject?
      else { return false }
      if let target = target as? NSMenuItemValidation { return target.validateMenuItem(item) }
      if let target = target as? NSUserInterfaceValidations {
        return target.validateUserInterfaceItem(item)
      }
      return true
    }
  }
}
