import CoreLocation
import Flutter
import UIKit

/// Which way the phone is turned, for the arrow to a place (#532).
///
/// Core Location works out true north, allows for a turned screen and says
/// how far off it may be; this passes it on. See `lib/core/compass.dart`.
///
/// It runs between `start` and `stop` and at no other time. The permission
/// is the one for the location, which the way to a place has asked for
/// already; this never asks.
final class CompassBridge: NSObject, CLLocationManagerDelegate {
  static let channelName = "de.dasevo.preppsuite/compass"

  private let channel: FlutterMethodChannel

  /// Made when the first arrow is drawn, not when the app starts.
  private lazy var manager: CLLocationManager = {
    let manager = CLLocationManager()
    manager.delegate = self
    manager.headingFilter = 1
    // Only for true north, which Core Location gives no heading from
    // without knowing roughly where it is: the declination is the same for
    // kilometres around.
    manager.desiredAccuracy = kCLLocationAccuracyThreeKilometers
    return manager
  }()

  /// Not @discardableResult, for the reason `StorageBridge.register` gives:
  /// the handler holds the bridge weakly, so a dropped result is a channel
  /// that silently answers nothing.
  static func register(with messenger: FlutterBinaryMessenger) -> CompassBridge {
    let bridge = CompassBridge(messenger: messenger)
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
    switch call.method {
    case "start":
      guard CLLocationManager.headingAvailable() else {
        result(false)
        return
      }
      manager.headingOrientation = Self.screenOrientation()
      manager.startUpdatingLocation()
      manager.startUpdatingHeading()
      result(true)
    case "stop":
      manager.stopUpdatingHeading()
      manager.stopUpdatingLocation()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
    let orientation = Self.screenOrientation()
    guard manager.headingOrientation == orientation else {
      // Measured against the edge that was up before; the next one is right.
      manager.headingOrientation = orientation
      return
    }
    channel.invokeMethod(
      "heading",
      arguments: [
        "heading": newHeading.trueHeading,
        "accuracy": newHeading.headingAccuracy,
      ])
  }

  /// The location is only for the declination; `geolocation_service.dart`
  /// measures the one the way starts from.
  func locationManager(
    _ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]
  ) {}

  /// Without a location there is no true north, and the headings say so.
  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}

  /// Which edge of the phone is up on the screen. Left and right change
  /// places: the interface turns against the device.
  private static func screenOrientation() -> CLDeviceOrientation {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
    switch scene?.interfaceOrientation {
    case .landscapeLeft: return .landscapeRight
    case .landscapeRight: return .landscapeLeft
    case .portraitUpsideDown: return .portraitUpsideDown
    default: return .portrait
    }
  }
}
