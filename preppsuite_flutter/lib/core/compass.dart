/// Which way the device is turned, from true north (#532).
///
/// A bridge of its own rather than a package: both systems have the fused
/// reading ready, and what the packages around it leave out is what makes
/// it right -- the declination on Android, the way the screen is turned,
/// and how far off the reading may be. About a hundred lines on either
/// side, `Compass.kt` and `CompassBridge.swift`; nothing is stored or sent.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Where there is a compass to ask. Macs and PCs have none.
bool get mayHaveCompass =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// One reading.
class CompassReading {
  const CompassReading({required this.degrees, required this.accuracy});

  /// Where the top of the screen points: degrees from true north,
  /// clockwise, 0 up to 360.
  final double degrees;

  /// How many degrees it may be off to either side, or null where the
  /// device says that the reading is worth nothing.
  final double? accuracy;

  /// What `CompassBridge.swift` sends. Core Location works out true north
  /// and the turned screen itself, and marks what it cannot with a
  /// negative number.
  @visibleForTesting
  static CompassReading? fromIos(Map<Object?, Object?> values) {
    final heading = _number(values['heading']);
    final accuracy = _number(values['accuracy']);
    if (heading == null || accuracy == null) return null;
    return CompassReading(
      degrees: heading < 0 ? 0 : heading % 360,
      accuracy: heading < 0 || accuracy < 0 ? null : accuracy,
    );
  }

  /// What `Compass.kt` sends: the rotation matrix as the sensor gives it,
  /// what has to be added to it, and what the magnetometer behind it makes
  /// of its surroundings.
  @visibleForTesting
  static CompassReading? fromAndroid(Map<Object?, Object?> values) {
    final matrix = values['matrix'];
    final declination = _number(values['declination']);
    final field = _number(values['field']);
    final expected = _number(values['expectedField']);
    final turns = values['rotation'];
    final status = values['status'];
    if (matrix is! List ||
        matrix.length != 9 ||
        matrix.any((value) => _number(value) == null) ||
        declination == null ||
        field == null ||
        expected == null ||
        turns is! int ||
        status is! int) {
      return null;
    }
    final magnetic = headingFromRotation(
      [for (final value in matrix) _number(value)!],
      quarterTurns: turns,
    );
    final radians = _number(values['accuracy']) ?? -1;
    return CompassReading(
      degrees: (magnetic + declination + 360) % 360,
      accuracy: switch (status) {
        // SENSOR_STATUS_NO_CONTACT and SENSOR_STATUS_UNRELIABLE.
        <= 0 => null,
        // Steel close by: the calibration says how well the sensor knows
        // itself, and nothing about a field that is not the earth's.
        _ when (field - expected).abs() > expected * _fieldTolerance => null,
        // The estimate, where the sensor makes one.
        _ when radians > 0 => radians * 180 / math.pi,
        3 => 10,
        2 => 20,
        _ => 45,
      },
    );
  }

  /// How far the measured field may be from the one the earth has there. A
  /// quarter is about twelve microtesla in Germany, where the part that
  /// turns the needle has twenty.
  static const _fieldTolerance = 0.25;

  /// Finite, or null: a sensor starting up may answer NaN.
  static double? _number(Object? value) =>
      value is num && value.isFinite ? value.toDouble() : null;
}

/// Where the top of the screen points, in degrees from magnetic north.
///
/// [matrix] is Android's, row by row: it turns the device's axes into east,
/// north and up. [quarterTurns] is `Display.getRotation()`.
///
/// Held flat, the screen's upper edge points somewhere. Held upright it
/// points at the sky, and what points is the back of the phone. The two are
/// added up, so that nothing jumps on the way from one to the other.
double headingFromRotation(List<double> matrix, {int quarterTurns = 0}) {
  // The screen's upper edge as one of the device's axes: turned a quarter
  // counter-clockwise, the right-hand side is up.
  final (axis, sign) = switch (quarterTurns % 4) {
    1 => (0, 1),
    2 => (1, -1),
    3 => (0, -1),
    _ => (1, 1),
  };
  final east = sign * matrix[axis] - matrix[2];
  final north = sign * matrix[3 + axis] - matrix[5];
  return (math.atan2(east, north) * 180 / math.pi + 360) % 360;
}

/// This device has no compass.
class CompassMissing implements Exception {
  const CompassMissing();
}

class CompassService {
  const CompassService();

  static const _channel = MethodChannel('de.dasevo.preppsuite/compass');

  /// Whoever listens now: the last one to begin.
  static StreamController<CompassReading>? _current;

  /// The readings from now on, for somebody at [latitude], [longitude] --
  /// Android works out the declination from it, on the device. The sensor
  /// runs only while somebody listens. One listener at a time: a second one
  /// takes over from the first.
  ///
  /// Fails with [CompassMissing] where there is no sensor.
  Stream<CompassReading> headings({
    required double latitude,
    required double longitude,
  }) {
    late final StreamController<CompassReading> readings;
    readings = StreamController(
      onListen: () async {
        _current = readings;
        _channel.setMethodCallHandler((call) async {
          final values = call.arguments;
          if (call.method != 'heading' || values is! Map) return;
          final reading = values.containsKey('matrix')
              ? CompassReading.fromAndroid(values)
              : CompassReading.fromIos(values);
          if (reading != null && !readings.isClosed) readings.add(reading);
        });
        var started = false;
        try {
          started =
              await _channel.invokeMethod<bool>('start', {
                'latitude': latitude,
                'longitude': longitude,
              }) ??
              false;
        } on PlatformException {
          // As good as none.
        } on MissingPluginException {
          // A platform without the bridge.
        }
        if (!started && !readings.isClosed) {
          readings.addError(const CompassMissing());
          await readings.close();
        }
      },
      onCancel: () async {
        // Taken over: the sensor runs for somebody else now.
        if (_current != readings) return;
        _current = null;
        _channel.setMethodCallHandler(null);
        try {
          await _channel.invokeMethod<void>('stop');
        } on PlatformException {
          // Nothing left to stop.
        } on MissingPluginException {
          // Nothing was started.
        }
      },
    );
    return readings.stream;
  }
}

/// Up to how many degrees off a reading still carries an arrow, and from
/// how many it does again. Eight directions are 45 degrees each: an arrow
/// that may be off by more than most of one says less than the word.
const compassWorstDegrees = 35.0;
const compassGoodDegrees = 30.0;

/// Whether a reading that may be off by [accuracy] is good enough for an
/// arrow. One that [shows] already stays a little longer, so that it does
/// not come and go at the limit.
bool compassCarriesArrow(double? accuracy, {required bool shows}) =>
    accuracy != null &&
    accuracy <= (shows ? compassWorstDegrees : compassGoodDegrees);
