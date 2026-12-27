import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The two native halves of the compass, read as source (#532).
///
/// `integration_test/native_compass_test.dart` asks them on a device. What
/// these guard shows on none that lies on a table: a sensor left running, a
/// turned screen, a direction from magnetic north.
void main() {
  const android = 'android/app/src/main/kotlin/de/dasevo/preppsuite';
  final kotlin = File('$android/Compass.kt').readAsStringSync();
  final activity = File('$android/MainActivity.kt').readAsStringSync();
  final swift = File('ios/Runner/CompassBridge.swift').readAsStringSync();
  final delegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();
  final dart = File('lib/core/compass.dart').readAsStringSync();

  test('all three speak on one channel', () {
    const channel = 'de.dasevo.preppsuite/compass';
    for (final source in [kotlin, swift, dart]) {
      expect(source, contains(channel));
    }
  });

  test('what Dart reads is what they send', () {
    for (final key in [
      'matrix',
      'accuracy',
      'declination',
      'field',
      'expectedField',
      'status',
      'rotation',
    ]) {
      expect(kotlin, contains('"$key" to'), reason: key);
      expect(dart, contains("values['$key']"), reason: key);
    }
    for (final key in ['heading', 'accuracy']) {
      expect(swift, contains('"$key": newHeading'), reason: key);
    }
  });

  test('both are registered, and Android lets go with the engine', () {
    expect(activity, contains('compass = Compass('));
    expect(activity, contains('compass?.dispose()'));
    expect(delegate, contains('compass = CompassBridge.register('));
    // In the target, not only in the folder.
    expect(
      File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync(),
      contains('CompassBridge.swift in Sources'),
    );
  });

  test('the sensors stop when nobody looks', () {
    final stop = kotlin.substring(kotlin.indexOf('private fun stop()'));
    expect(stop, contains('sensors.unregisterListener(this)'));
    final stopped = swift.substring(swift.indexOf('case "stop":'));
    expect(stopped, contains('stopUpdatingHeading()'));
    expect(stopped, contains('stopUpdatingLocation()'));
  });

  test('north is true north, and a turned screen is allowed for', () {
    expect(kotlin, contains('GeomagneticField('));
    expect(kotlin, contains('getDisplay(Display.DEFAULT_DISPLAY)'));
    expect(swift, contains('newHeading.trueHeading'));
    expect(swift, isNot(contains('magneticHeading')));
    expect(swift, contains('manager.headingOrientation = orientation'));
  });

  test('neither asks for a permission of its own', () {
    expect(swift, isNot(contains('requestWhenInUseAuthorization')));
    expect(kotlin, isNot(contains('requestPermissions')));
  });
}
