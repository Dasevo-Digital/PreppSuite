import AlarmKit
import Flutter
import SwiftUI
import UIKit

/// Alarms of the blackout clock (#528), which ring through a muted phone
/// and a Focus. From iOS 26 on; before that the channel answers "none" and
/// the app goes on advising to set one by hand.
///
/// Only an alert at a fixed moment, without a countdown on the lock
/// screen. Apple ties a countdown to a presentation in a widget extension
/// ("Otherwise, the system may unexpectedly dismiss alarms and fail to
/// alert."), and an alarm somebody relies on is not the place to find out
/// about it. An alarm that only alerts needs neither that nor an
/// entitlement, just the person's consent and its purpose in Info.plist.
///
/// Nothing is remembered here: which alarms are set is what the system
/// lists, also after a restart. An alarm carries a time and one neutral
/// line of text, never the name of a device.
///
/// See `lib/features/energy/application/outage_alarms.dart`.
final class AlarmBridge: NSObject {
  static let channelName = "de.dasevo.preppsuite/alarm"

  private let channel: FlutterMethodChannel

  /// Not @discardableResult, for the reason `StorageBridge.register` gives:
  /// the handler holds the bridge weakly, so a dropped result is a channel
  /// that silently answers nothing.
  static func register(with messenger: FlutterBinaryMessenger) -> AlarmBridge {
    let bridge = AlarmBridge(messenger: messenger)
    bridge.channel.setMethodCallHandler { [weak bridge] call, result in
      bridge?.handle(call, result)
    }
    return bridge
  }

  private init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
    super.init()
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    if call.method == "openSettings" {
      // The app's own page: alarms have their switch there, not on the
      // page of its notifications.
      if let page = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(page)
      }
      result(nil)
      return
    }
    // The iPhone app on a Mac has no alarms to set.
    guard #available(iOS 26.0, *), !ProcessInfo.processInfo.isiOSAppOnMac else {
      result(call.method == "way" ? "none" : FlutterMethodNotImplemented)
      return
    }
    let arguments = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "way":
      result("ours")
    case "allowed":
      // Withdrawn in the settings, the system goes on listing an alarm and
      // does not ring it (seen on iOS 26.5). Not yet asked is not a no.
      result(AlarmManager.shared.authorizationState != .denied)
    case "list":
      answer(result) { try Self.list() }
    case "set":
      guard let at = arguments["at"] as? NSNumber, let title = arguments["title"] as? String else {
        result(FlutterError(code: "arguments", message: "no time", details: nil))
        return
      }
      let moment = Date(timeIntervalSince1970: at.doubleValue / 1000)
      Task { @MainActor in
        do {
          result(try await Self.set(moment, title: title))
        } catch {
          result(Self.failure(error))
        }
      }
    case "cancel":
      let ids = (arguments["ids"] as? [String] ?? []).compactMap(UUID.init(uuidString:))
      answer(result) {
        try Self.cancel(ids)
        return nil
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func answer(_ result: FlutterResult, _ work: () throws -> Any?) {
    do {
      result(try work())
    } catch {
      result(Self.failure(error))
    }
  }

  private static func failure(_ error: Error) -> FlutterError {
    FlutterError(code: "alarm", message: "\(error)", details: nil)
  }

  /// Every alarm of this app by its id, with its moment in milliseconds.
  @available(iOS 26.0, *)
  private static func list() throws -> [String: Int64] {
    var moments: [String: Int64] = [:]
    for alarm in try AlarmManager.shared.alarms {
      guard case .fixed(let date)? = alarm.schedule else { continue }
      moments[alarm.id.uuidString] = Int64((date.timeIntervalSince1970 * 1000).rounded())
    }
    return moments
  }

  /// Asks for permission where nobody has been asked yet.
  @available(iOS 26.0, *)
  private static func set(_ moment: Date, title: String) async throws -> String {
    let manager = AlarmManager.shared
    var allowed = manager.authorizationState
    if allowed == .notDetermined {
      allowed = try await manager.requestAuthorization()
    }
    guard allowed == .authorized else { return "notAllowed" }

    let line = LocalizedStringResource(stringLiteral: title)
    let alert: AlarmPresentation.Alert
    if #available(iOS 26.1, *) {
      alert = AlarmPresentation.Alert(title: line)
    } else {
      alert = AlarmPresentation.Alert(
        title: line,
        stopButton: AlarmButton(text: "OK", textColor: .white, systemImageName: "stop.circle"))
    }
    // The system draws the line in this colour on black: the dark green of
    // the app is hard to read there.
    let attributes = AlarmAttributes<OutageAlarm>(
      presentation: AlarmPresentation(alert: alert),
      tintColor: Color(red: 0x81 / 255, green: 0xC7 / 255, blue: 0x84 / 255))
    _ = try await manager.schedule(
      id: UUID(),
      configuration: .alarm(schedule: .fixed(moment), attributes: attributes))
    return "done"
  }

  @available(iOS 26.0, *)
  private static func cancel(_ ids: [UUID]) throws {
    var failed: Error?
    for id in ids {
      do {
        try AlarmManager.shared.cancel(id: id)
      } catch {
        failed = error
      }
    }
    if let failed { throw failed }
  }
}

/// What travels with an alarm besides its text: nothing.
@available(iOS 26.0, *)
private struct OutageAlarm: AlarmMetadata {}
