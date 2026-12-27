import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:preppsuite_flutter/core/compass.dart';
import 'package:preppsuite_flutter/features/shelters/application/shelter_bearing.dart';

/// The matrix Android gives for a phone whose screen points to [azimuth],
/// with its far edge raised by [pitch]: flat on the table at 0, held
/// upright at 90. [quarterTurns] is how far the screen has turned inside
/// the phone, which is held the other way round then.
List<double> _held({
  required double azimuth,
  double pitch = 0,
  int quarterTurns = 0,
}) {
  final (a, p) = (azimuth * math.pi / 180, pitch * math.pi / 180);
  // East, north, up; turned clockwise about the vertical.
  List<double> turned(double e, double n, double u) => [
    e * math.cos(a) + n * math.sin(a),
    -e * math.sin(a) + n * math.cos(a),
    u,
  ];
  final right = turned(1, 0, 0);
  final top = turned(0, math.cos(p), math.sin(p));
  final out = turned(0, -math.sin(p), math.cos(p));
  List<double> minus(List<double> v) => [for (final x in v) -x];
  // The phone's own axes. Turned a quarter against the clock its right-hand
  // side is up, and its top edge points left.
  final (x, y) = switch (quarterTurns) {
    1 => (top, minus(right)),
    2 => (minus(right), minus(top)),
    3 => (minus(top), right),
    _ => (right, top),
  };
  return [
    for (var row = 0; row < 3; row++) ...[x[row], y[row], out[row]],
  ];
}

Map<String, Object> _android({
  double azimuth = 0,
  double declination = 0,
  int status = 3,
  double accuracy = -1,
  double field = 49,
  double expectedField = 49,
  int rotation = 0,
}) => {
  'matrix': _held(azimuth: azimuth, pitch: 30, quarterTurns: rotation),
  'accuracy': accuracy,
  'declination': declination,
  'field': field,
  'expectedField': expectedField,
  'status': status,
  'rotation': rotation,
};

Matcher _degrees(double expected) => predicate<double>((value) {
  final off = (value - expected) % 360;
  return math.min(off, 360 - off) < 0.001;
}, 'about $expected degrees');

void main() {
  group('where the screen points', () {
    test('is the same flat, tilted, upright and leaned back', () {
      for (final azimuth in [0.0, 37.0, 90.0, 180.0, 271.0, 359.0]) {
        for (final pitch in [0.0, 30.0, 60.0, 90.0, 110.0]) {
          expect(
            headingFromRotation(_held(azimuth: azimuth, pitch: pitch)),
            _degrees(azimuth),
            reason: 'azimuth $azimuth, pitch $pitch',
          );
        }
      }
    });

    test('does not change with the screen turned inside the phone', () {
      for (var turns = 0; turns < 4; turns++) {
        for (final pitch in [0.0, 45.0, 90.0]) {
          expect(
            headingFromRotation(
              _held(azimuth: 123, pitch: pitch, quarterTurns: turns),
              quarterTurns: turns,
            ),
            _degrees(123),
            reason: '$turns quarter turns, pitch $pitch',
          );
        }
      }
      // What it would be without: a quarter turn off.
      expect(
        headingFromRotation(_held(azimuth: 123, quarterTurns: 1)),
        _degrees(33),
      );
    });
  });

  group('a reading from Android', () {
    test('is from true north, not from magnetic north', () {
      // Iceland is about eleven degrees west, Seattle fifteen east.
      expect(
        CompassReading.fromAndroid(
          _android(azimuth: 5, declination: -11),
        )!.degrees,
        _degrees(354),
      );
      expect(
        CompassReading.fromAndroid(
          _android(azimuth: 350, declination: 15),
        )!.degrees,
        _degrees(5),
      );
    });

    test('takes the sensor\'s own estimate, in degrees', () {
      final reading = CompassReading.fromAndroid(
        _android(accuracy: math.pi / 12),
      )!;
      expect(reading.accuracy, closeTo(15, 0.001));
    });

    test('goes by the calibration where there is no estimate', () {
      double? of(int status) =>
          CompassReading.fromAndroid(_android(status: status))!.accuracy;
      expect(of(3), lessThan(of(2)!));
      expect(compassCarriesArrow(of(3), shows: false), isTrue);
      expect(compassCarriesArrow(of(2), shows: false), isTrue);
      expect(compassCarriesArrow(of(1), shows: true), isFalse);
      expect(of(0), isNull);
      expect(of(-1), isNull);
    });

    test('is worth nothing beside steel, whatever the sensor says', () {
      double? within(double field) => CompassReading.fromAndroid(
        _android(field: field, accuracy: 0.1),
      )!.accuracy;
      expect(within(49), isNotNull);
      expect(within(58), isNotNull);
      expect(within(80), isNull);
      expect(within(20), isNull);
    });

    test('is dropped when it is not one', () {
      expect(CompassReading.fromAndroid({}), isNull);
      expect(
        CompassReading.fromAndroid(_android()..['matrix'] = [1.0, 2.0]),
        isNull,
      );
      expect(
        CompassReading.fromAndroid(
          _android()..['matrix'] = List.filled(9, double.nan),
        ),
        isNull,
      );
    });
  });

  group('a reading from iOS', () {
    test('is taken as it is', () {
      final reading = CompassReading.fromIos({
        'heading': 271.5,
        'accuracy': 8,
      })!;
      expect(reading.degrees, 271.5);
      expect(reading.accuracy, 8);
    });

    test('is worth nothing without true north or without a field', () {
      expect(
        CompassReading.fromIos({'heading': -1.0, 'accuracy': 8.0})!.accuracy,
        isNull,
      );
      expect(
        CompassReading.fromIos({'heading': 12.0, 'accuracy': -1.0})!.accuracy,
        isNull,
      );
    });
  });

  test('an arrow that is there does not flicker at the limit', () {
    expect(compassCarriesArrow(32, shows: false), isFalse);
    expect(compassCarriesArrow(32, shows: true), isTrue);
    expect(compassCarriesArrow(36, shows: true), isFalse);
    expect(compassCarriesArrow(null, shows: true), isFalse);
  });

  test('the bearing in degrees and the word for it agree', () {
    const here = LatLng(52.2689, 10.5268);
    expect(bearingDegrees(here, const LatLng(53, 10.5268)), _degrees(0));
    expect(bearingDegrees(here, const LatLng(52, 10.5268)), _degrees(180));
    // Braunschweig to Berlin, worked out separately from the two vectors.
    final berlin = bearingDegrees(here, const LatLng(52.5163, 13.3777));
    expect(berlin, closeTo(80.779, 0.001));
    expect(
      bearingFrom(here, const LatLng(52.5163, 13.3777)),
      CompassPoint.values[(berlin / 45).round() % 8],
    );
  });

  group('the sensor', () {
    const channel = MethodChannel('de.dasevo.preppsuite/compass');
    final calls = <MethodCall>[];
    var present = true;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      calls.clear();
      present = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return call.method == 'start' ? present : null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
    });

    Future<void> send(Map<String, Object> values) =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage(
              channel.name,
              channel.codec.encodeMethodCall(MethodCall('heading', values)),
              (_) {},
            );

    Stream<CompassReading> headings() =>
        const CompassService().headings(latitude: 52.2689, longitude: 10.5268);

    test('runs while somebody listens and at no other time', () async {
      final stream = headings();
      await pumpEventQueue();
      expect(calls, isEmpty);

      final read = <double>[];
      final listening = stream.listen((reading) => read.add(reading.degrees));
      await pumpEventQueue();
      expect(calls.single.method, 'start');
      expect(calls.single.arguments, {
        'latitude': 52.2689,
        'longitude': 10.5268,
      });

      await send({'heading': 12.0, 'accuracy': 5.0});
      await send(_android(azimuth: 40));
      await pumpEventQueue();
      expect(read, [12, _degrees(40)]);

      await listening.cancel();
      expect(calls.last.method, 'stop');
      expect(calls, hasLength(2));
    });

    test('says so where there is none', () async {
      present = false;
      await expectLater(headings(), emitsError(isA<CompassMissing>()));
    });

    test('goes to whoever listens last, and stays on', () async {
      final read = <double>[];
      final first = headings().listen((_) => fail('taken over'));
      await pumpEventQueue();
      final second = headings().listen((reading) => read.add(reading.degrees));
      await pumpEventQueue();
      await first.cancel();
      expect(calls.map((call) => call.method), ['start', 'start']);
      await send({'heading': 99.0, 'accuracy': 5.0});
      await pumpEventQueue();
      expect(read, [99]);
      unawaited(second.cancel());
      await pumpEventQueue();
      expect(calls.last.method, 'stop');
    });
  });
}
