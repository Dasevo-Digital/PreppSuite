import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:preppsuite_flutter/core/compass.dart';
import 'package:preppsuite_flutter/core/geolocation_service.dart';
import 'package:preppsuite_flutter/features/first_aid/application/defibrillators.dart';
import 'package:preppsuite_flutter/features/first_aid/presentation/defibrillator_screen.dart';
import 'package:preppsuite_flutter/features/maps/application/readable_position.dart';
import 'package:preppsuite_flutter/features/maps/presentation/way_dialog.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'accessibility.dart';

/// A device that stands somewhere, and may walk on.
class _Walking extends GeolocationService {
  _Walking(this.here, {this.accuracy = 10, this.takenAt});

  final LatLng here;
  final double accuracy;
  final DateTime? takenAt;
  final steps = StreamController<ReadablePosition>.broadcast();

  ReadablePosition at(LatLng place, {double? accuracy, DateTime? takenAt}) =>
      ReadablePosition(
        latitude: place.latitude,
        longitude: place.longitude,
        accuracyMetres: accuracy ?? this.accuracy,
        takenAt: takenAt ?? DateTime.now(),
      );

  @override
  Future<ReadablePosition> getCurrentFix() async => at(here, takenAt: takenAt);

  @override
  Stream<ReadablePosition> followFix() => steps.stream;
}

/// A sensor turned by hand.
class _Compass extends CompassService {
  _Compass({this.missing = false});

  final bool missing;
  StreamController<CompassReading>? _readings;
  var starts = 0;

  bool get runs => _readings != null;

  @override
  Stream<CompassReading> headings({
    required double latitude,
    required double longitude,
  }) {
    if (missing) return Stream.error(const CompassMissing());
    starts++;
    final readings = StreamController<CompassReading>(
      onCancel: () => _readings = null,
    );
    _readings = readings;
    return readings.stream;
  }

  void points(double degrees, {double? accuracy = 5}) =>
      _readings!.add(CompassReading(degrees: degrees, accuracy: accuracy));
}

const _here = LatLng(52.26, 10.52);

/// 1.1 km north of [_here].
const _north = LatLng(52.27, 10.52);

const _tooInaccurate =
    'Der Kompass ist gerade zu ungenau für einen Pfeil. Halte Abstand zu '
    'Autos und Metall und bewege das Telefon in einer liegenden Acht.';

void main() {
  late _Walking walking;
  late _Compass compass;

  setUp(() {
    walking = _Walking(_here);
    compass = _Compass();
  });

  Future<void> open(
    WidgetTester tester, {
    LatLng target = _north,
    bool still = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: child!,
        ),
        home: Scaffold(
          body: WayButton(
            label: 'Spielplatz',
            target: target,
            geolocation: walking,
            compass: compass,
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Wie weit, welche Richtung'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Through one fade, and the frame that takes away what faded out.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    for (var frame = 0; frame < 3; frame++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  /// The reading arrives and is drawn, and no time passes.
  Future<void> atOnce(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
  }

  final arrow = find.byIcon(Icons.navigation);

  /// How far the arrow is turned clockwise from the screen's upper edge.
  int turned(WidgetTester tester) {
    final transform = tester.widget<Transform>(
      find.ancestor(of: arrow, matching: find.byType(Transform)).first,
    );
    final matrix = transform.transform;
    final radians = math.atan2(matrix.entry(1, 0), matrix.entry(0, 0));
    return (radians * 180 / math.pi).round() % 360;
  }

  testWidgets('an arrow points to the place and turns against the phone', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('1,1 km nördlich'), findsOneWidget);
    expect(find.text('Luftlinie, kein Weg.'), findsOneWidget);
    expect(arrow, findsNothing);

    // Turned to the north, the place is straight ahead.
    compass.points(0);
    await settle(tester);
    expect(turned(tester), 0);
    expect(find.text('Der Pfeil ist auf etwa 10° genau.'), findsOneWidget);

    // To the east it is on the left, and it gets there without a tween.
    compass.points(90);
    await atOnce(tester);
    expect(turned(tester), 270);
    compass.points(200);
    await atOnce(tester);
    expect(turned(tester), 160);
  });

  testWidgets('a position that may be far off widens what the arrow claims', (
    tester,
  ) async {
    walking = _Walking(_here, accuracy: 400);
    await open(tester);
    compass.points(0);
    await settle(tester);
    // 400 m to the side on 1.1 km are 21 degrees, and the compass has 5.
    expect(find.text('Der Pfeil ist auf etwa 25° genau.'), findsOneWidget);
  });

  testWidgets('a bad compass leaves the words, and says what helps', (
    tester,
  ) async {
    await open(tester);
    compass.points(0, accuracy: 60);
    await settle(tester);
    // Not at once: a sensor just started is unsure for a moment.
    expect(find.text(_tooInaccurate), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.text(_tooInaccurate), findsOneWidget);
    expect(find.text('1,1 km nördlich'), findsOneWidget);
    expect(arrow, findsNothing);

    // Good again: not for a single reading, but for a second of them.
    compass.points(0);
    await settle(tester);
    expect(arrow, findsNothing);
    compass.points(0, accuracy: null);
    await settle(tester);
    compass.points(0);
    await settle(tester);
    expect(arrow, findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(arrow, findsOneWidget);
    expect(find.text(_tooInaccurate), findsNothing);

    // Next to a car: gone at once, not two seconds later.
    compass.points(0, accuracy: null);
    await settle(tester);
    expect(arrow, findsNothing);
    expect(find.text(_tooInaccurate), findsOneWidget);
  });

  testWidgets('a sensor that never answers is no gap in the dialog', (
    tester,
  ) async {
    await open(tester);
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.text(_tooInaccurate), findsOneWidget);
  });

  testWidgets('a phone without a compass says so', (tester) async {
    compass = _Compass(missing: true);
    await open(tester);
    await settle(tester);
    expect(find.text('1,1 km nördlich'), findsOneWidget);
    expect(
      find.text(
        'Dieses Gerät hat keinen Kompass, deshalb gibt es keinen Pfeil.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('so close that the position decides, there is no arrow', (
    tester,
  ) async {
    walking = _Walking(_here, accuracy: 30);
    // 50 m away.
    await open(tester, target: const LatLng(52.26045, 10.52));
    expect(find.textContaining('nur auf etwa 30 m genau'), findsOneWidget);
    expect(find.text('50 m nördlich'), findsOneWidget);
    expect(compass.starts, 0);
  });

  testWidgets('no arrow from where somebody was an hour ago', (tester) async {
    walking = _Walking(
      _here,
      takenAt: DateTime.now().subtract(const Duration(hours: 1)),
    );
    await open(tester);
    expect(find.textContaining('Keine frische Messung'), findsOneWidget);
    expect(compass.starts, 0);

    // The receiver has it after all.
    walking.steps.add(walking.at(_here));
    await settle(tester);
    expect(find.textContaining('Keine frische Messung'), findsNothing);
    expect(compass.starts, 1);
  });

  testWidgets('distance and arrow go along with somebody walking', (
    tester,
  ) async {
    await open(tester);
    compass.points(0);
    await settle(tester);
    // Past the place, to its north-east.
    walking.steps.add(walking.at(const LatLng(52.28, 10.53634)));
    await settle(tester);
    expect(find.text('1,6 km südwestlich'), findsOneWidget);
    expect(turned(tester), 225);

    // A position from before does not take it back.
    walking.steps.add(
      walking.at(
        _here,
        takenAt: DateTime.now().subtract(const Duration(minutes: 1)),
      ),
    );
    await settle(tester);
    expect(find.text('1,6 km südwestlich'), findsOneWidget);
    expect(compass.starts, 1);
  });

  testWidgets('sensor and receiver run only while the dialog is seen', (
    tester,
  ) async {
    await open(tester);
    compass.points(0);
    await settle(tester);
    expect(compass.runs, isTrue);
    expect(walking.steps.hasListener, isTrue);

    void become(AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);
    become(AppLifecycleState.inactive);
    become(AppLifecycleState.hidden);
    become(AppLifecycleState.paused);
    expect(compass.runs, isFalse);
    expect(walking.steps.hasListener, isFalse);

    become(AppLifecycleState.hidden);
    become(AppLifecycleState.inactive);
    become(AppLifecycleState.resumed);
    await settle(tester);
    expect(compass.runs, isTrue);
    expect(walking.steps.hasListener, isTrue);
    // The phone has been turned in the pocket: no arrow until it is known.
    expect(arrow, findsNothing);

    await tester.tap(find.text('Schließen'));
    await settle(tester);
    expect(compass.runs, isFalse);
    expect(walking.steps.hasListener, isFalse);
  });

  testWidgets('with less motion asked for it moves in coarse steps', (
    tester,
  ) async {
    await open(tester, still: true);
    compass.points(0);
    await settle(tester);
    compass.points(356);
    await atOnce(tester);
    expect(turned(tester), 0);
    compass.points(330);
    await atOnce(tester);
    expect(turned(tester), 30);
  });

  testWidgets('a screen reader hears the direction, and not the turning', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    compass.points(0);
    await settle(tester);
    expect(find.bySemanticsLabel('1,1 km nördlich'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Pfeil')), findsNothing);

    // The same nodes with the same words, whichever way the phone turns.
    String spoken() =>
        tester.getSemantics(find.byType(AlertDialog)).toStringDeep();
    final before = spoken();
    for (final degrees in [10.0, 80.0, 200.0]) {
      compass.points(degrees);
      await atOnce(tester);
      expect(spoken(), before);
    }
    semantics.dispose();
  });

  testWidgets('fits a small phone at twice the font size', (tester) async {
    useLargeText(tester);
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await open(tester);
    compass.points(45);
    await settle(tester);
    // An overflow would have failed the pump.
    await tester.scrollUntilVisible(
      find.text('52.27000, 10.52000'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
  });

  group('on a computer', () {
    for (final platform in [
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
    ]) {
      testWidgets('there is no arrow: ${platform.name}', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        await open(tester);
        await settle(tester);
        final starts = compass.starts;
        final follows = walking.steps.hasListener;
        debugDefaultTargetPlatformOverride = null;
        expect(find.text('1,1 km nördlich'), findsOneWidget);
        expect(find.textContaining('Kompass'), findsNothing);
        expect(starts, 0);
        expect(follows, isFalse);
      });
    }
  });

  group('a defibrillator in the list', () {
    Future<void> list(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      // Looked for around an address somewhere else.
      await const DefibrillatorStore().save(
        DefibrillatorSearch(
          latitude: 52.2689,
          longitude: 10.5268,
          placeName: 'Braunschweig',
          checkedAt: DateTime(2026, 10, 6),
          found: const [
            Defibrillator(
              id: 1,
              latitude: 52.27,
              longitude: 10.52,
              tags: {'name': 'Rathaus'},
            ),
          ],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DefibrillatorScreen(geolocation: walking, compass: compass),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('has the way from where the phone is, not from the address', (
      tester,
    ) async {
      await list(tester);
      await tester.ensureVisible(find.byTooltip('Wie weit, welche Richtung'));
      await tester.tap(find.byTooltip('Wie weit, welche Richtung'));
      await settle(tester);
      expect(find.text('1,1 km nördlich'), findsOneWidget);
      compass.points(0);
      await settle(tester);
      expect(turned(tester), 0);
    });

    testWidgets('has none on a computer', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      await list(tester);
      debugDefaultTargetPlatformOverride = null;
      expect(find.textContaining('Rathaus'), findsOneWidget);
      expect(find.byTooltip('Wie weit, welche Richtung'), findsNothing);
    });
  });
}
