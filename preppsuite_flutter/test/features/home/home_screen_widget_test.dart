import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:preppsuite_flutter/features/home/application/home_screen_widget.dart';
import 'package:preppsuite_flutter/features/home/application/status_lights.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_coverage.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_freshness.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_status_store.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations_de.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/categories.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The home screen widget shows the overview's two lamps (#105).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final l10n = AppLocalizationsDe();

  HomeWidgetSnapshot snapshot({
    SupplyStatus supply = const SupplyStatus(
      light: SupplyLight.short,
      daysCovered: 4,
    ),
    SituationStatus situation = const SituationStatus(),
    WarningFreshness freshness = WarningFreshness.current,
    String? warningsAsOf = '14:05',
  }) => buildHomeWidgetSnapshot(
    supply: supply,
    situation: situation,
    l10n: l10n,
    freshness: freshness,
    coverage: WarningCoverage.official,
    warningsAsOf: warningsAsOf,
  );

  group('the snapshot', () {
    test('says how far the supply reaches, in the app language', () {
      final s = snapshot();
      expect(s.supplyState, 'short');
      expect(s.supplyText, 'Vorrat: Reicht 4 von 10 Tagen');
    });

    test('a quiet situation is called quiet, not safe', () {
      final s = snapshot();
      expect(s.situationState, 'none');
      expect(s.situationText, 'Lage: Keine amtliche Warnung');
    });

    test('warnings carry their count and the highest level', () {
      final s = snapshot(
        situation: const SituationStatus(
          highest: WarningSeverity.severe,
          count: 2,
        ),
      );
      expect(s.situationState, 'severe');
      expect(s.situationText, contains('2 Warnungen'));
      expect(s.situationText, contains('Schwer'));
    });

    // The native widgets draw four levels; one not given counts as
    // moderate and is named as not given (#308).
    test('a level not given is drawn as moderate and named so', () {
      final s = snapshot(
        situation: const SituationStatus(
          highest: WarningSeverity.unknown,
          count: 1,
        ),
      );
      expect(s.situationState, 'moderate');
      expect(s.situationText, contains('Stufe nicht angegeben'));
    });

    test('nothing recorded is said as such', () {
      final s = snapshot(
        supply: const SupplyStatus(light: SupplyLight.unknown),
      );
      expect(s.supplyState, 'unknown');
      expect(s.supplyText, 'Vorrat: Noch nichts eingetragen');
    });

    test('never passes for live: it carries its time', () {
      expect(snapshot().updatedText, 'Stand: 14:05');
    });

    test('out of date, quiet is not called quiet (#394)', () {
      final s = snapshot(freshness: WarningFreshness.stale);
      expect(s.situationState, 'stale');
      expect(s.situationText, 'Lage: Stand veraltet');
      expect(s.updatedText, 'Stand: 14:05');
    });

    test('before the first poll it says so, and gives no time', () {
      final s = snapshot(
        freshness: WarningFreshness.never,
        warningsAsOf: null,
      );
      expect(s.situationState, 'stale');
      expect(s.situationText, 'Lage: Noch nicht abgerufen');
      expect(s.updatedText, isEmpty);
    });

    test('a warning in force is named however old the feeds are', () {
      final s = snapshot(
        freshness: WarningFreshness.stale,
        situation: const SituationStatus(
          highest: WarningSeverity.extreme,
          count: 1,
        ),
      );
      expect(s.situationState, 'extreme');
      expect(s.situationText, contains('Extrem'));
    });

    // The native widgets have no words of their own; what is written here
    // is what stands on the home screen (#524).
    test('outside Germany it is quiet about the weather alone', () async {
      await initializeDateFormatting('de');
      final polled = DateTime.utc(2026, 12, 27, 10);
      String text(String country, String source) => homeWidgetSnapshotAt(
        supply: const SupplyStatus(light: SupplyLight.unknown),
        relevant: const [],
        status: WarningPollStatus(sourceComplete: {source: polled}),
        countryCode: country,
        l10n: l10n,
        now: polled.add(const Duration(minutes: 5)),
      ).situationText;

      expect(text('CH', 'meteoalarm'), 'Lage: Keine Wetterwarnung');
      expect(text('NL', 'meteoalarm'), 'Lage: Keine Wetterwarnung');
      expect(text('DE', 'bbk'), 'Lage: Keine amtliche Warnung');
    });

    test('the time is the last complete poll, not the drawing', () async {
      await initializeDateFormatting('de');
      final polled = DateTime(2026, 11, 9, 14, 5);
      final s = homeWidgetSnapshotAt(
        supply: const SupplyStatus(light: SupplyLight.unknown),
        relevant: const [],
        status: WarningPollStatus(sourceComplete: {'bbk': polled.toUtc()}),
        countryCode: 'DE',
        l10n: l10n,
        now: DateTime(2026, 11, 10, 9, 30),
      );
      expect(s.updatedText, contains('9.11.'));
      expect(s.updatedText, contains('14:05'));
      expect(s.situationState, 'stale');
    });
  });

  // No poll runs without a network, with notifications off or when iOS
  // does not start one, and then nobody writes "out of date" (#492).
  group('goes out of date by itself (#492)', () {
    final polled = DateTime.utc(2026, 12, 20, 10);

    Map<String, String> at(DateTime now, {List<Warning> relevant = const []}) =>
        homeWidgetSnapshotAt(
          supply: const SupplyStatus(light: SupplyLight.unknown),
          relevant: relevant,
          status: WarningPollStatus(sourceComplete: {'bbk': polled}),
          countryCode: 'DE',
          l10n: l10n,
          now: now,
        ).toData();

    setUp(() => initializeDateFormatting('de'));

    test('"no warning" carries when it ends, and what to say then', () {
      final data = at(polled.add(const Duration(minutes: 5)));

      expect(data['situationText'], 'Lage: Keine amtliche Warnung');
      expect(data['staleText'], 'Lage: Stand veraltet');
      final from = DateTime.fromMillisecondsSinceEpoch(
        int.parse(data['staleFrom']!) * 1000,
        isUtc: true,
      );
      expect(from, polled.add(warningStaleAfter));

      // From just after that moment on the app itself says the same.
      final later = at(from.add(const Duration(seconds: 1)));
      expect(later['situationText'], data['staleText']);
      expect(later['situationState'], 'stale');
    });

    // The rule of `warningFreshness`, for a telephone that starts in the
    // past after its battery was empty (#494).
    test('nor does it hold before the poll it came from', () {
      final data = at(polled);
      final before = DateTime.fromMillisecondsSinceEpoch(
        int.parse(data['staleBefore']!) * 1000,
        isUtc: true,
      );
      expect(before, polled.subtract(warningClockTolerance));
      expect(at(before)['situationState'], 'none');

      final wrong = at(before.subtract(const Duration(seconds: 1)));
      expect(wrong['situationText'], data['staleText']);
      expect(wrong['situationState'], 'stale');
      expect(wrong['staleBefore'], isEmpty);
    });

    test('a warning in force stays named, and what is out of date already '
        'has nothing to turn into', () {
      final warning = Warning(
        source: 'bbk',
        externalId: 'one',
        countryCode: 'DE',
        severity: 'severe',
        eventType: 'Hochwasser',
        headline: 'Hochwasser',
        effective: polled,
        sent: polled,
        updatedAt: polled,
        notified: true,
      );
      final active = at(polled, relevant: [warning]);
      expect(active['situationState'], 'severe');
      expect(active['staleFrom'], isEmpty);
      expect(active['staleText'], isEmpty);
      expect(at(polled.add(const Duration(days: 1)))['staleFrom'], isEmpty);
    });

    test('the native widgets read every field, and look at the clock', () {
      final swift = File(
        'ios/PreppSuiteWidget/PreppSuiteWidget.swift',
      ).readAsStringSync();
      final kotlin = File(
        'android/app/src/main/kotlin/de/dasevo/preppsuite/'
        'PreppSuiteWidgetProvider.kt',
      ).readAsStringSync();
      for (final key in snapshot().toData().keys) {
        expect(swift, contains('"$key"'), reason: 'Swift');
        expect(kotlin, contains('"$key"'), reason: 'Kotlin');
      }

      // Android redraws only when asked to, and not more often than every
      // thirty minutes.
      final info = File(
        'android/app/src/main/res/xml/preppsuite_widget_info.xml',
      ).readAsStringSync();
      final period = RegExp(
        r'android:updatePeriodMillis="(\d+)"',
      ).firstMatch(info)!.group(1)!;
      expect(Duration(milliseconds: int.parse(period)), warningStaleAfter);
    });
  });

  group('the publisher', () {
    final calls = <MethodCall>[];

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('home_widget'), (
            call,
          ) async {
            calls.add(call);
            return true;
          });
    });

    test('writes every field and asks the widget to redraw', () async {
      final publisher = HomeWidgetPublisher(enabled: true);

      expect(await publisher.publish(snapshot()), isTrue);

      final saved = {
        for (final call in calls)
          if (call.method == 'saveWidgetData')
            (call.arguments as Map)['id']: (call.arguments as Map)['data'],
      };
      expect(saved['supplyState'], 'short');
      expect(saved['updatedText'], 'Stand: 14:05');
      expect(calls.last.method, 'updateWidget');
      expect(
        (calls.last.arguments as Map)['android'],
        'PreppSuiteWidgetProvider',
      );
    });

    test('the same snapshot twice is published once', () async {
      final publisher = HomeWidgetPublisher(enabled: true);
      await publisher.publish(snapshot());
      calls.clear();

      expect(await publisher.publish(snapshot()), isFalse);
      expect(calls, isEmpty);
    });

    test('the time carries its day (#332)', () async {
      await initializeDateFormatting('de');
      final stamp = homeWidgetStamp(DateTime(2026, 11, 9, 14, 5), 'de');
      expect(stamp, contains('9.11.'));
      expect(stamp, contains('14:05'));
    });

    test('the background worker sets the lamp it knows about (#332)', () async {
      SharedPreferences.setMockInitialValues({'localeOverride': 'de'});
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await db.upsertWarning(
        WarningsCompanion.insert(
          source: 'bbk',
          externalId: 'one',
          countryCode: 'DE',
          regionKey: const Value('05334'),
          severity: 'extreme',
          eventType: 'Evakuierung',
          headline: 'Evakuierung',
          effective: DateTime.utc(2026),
          sent: DateTime.utc(2026),
          updatedAt: DateTime.utc(2026),
        ),
      );

      await publishHomeWidgetSituation(
        database: db,
        filter: const WarningRegionFilter(
          countryCode: 'DE',
          ownRegionKey: '053340000000',
        ),
        publisher: HomeWidgetPublisher(enabled: true),
        now: DateTime(2026, 11, 9, 14, 20),
        status: WarningPollStatus(
          sourceComplete: {'bbk': DateTime(2026, 11, 9, 14, 5).toUtc()},
        ),
      );

      final saved = {
        for (final call in calls)
          if (call.method == 'saveWidgetData')
            (call.arguments as Map)['id']: (call.arguments as Map)['data'],
      };
      expect(saved['situationState'], 'extreme');
      expect(saved['updatedText'], contains('9.11.'));
      expect(saved['updatedText'], contains('14:05'));
      // Written as well, or the ones of the last calm hour would stay.
      expect(saved['staleFrom'], isEmpty);
      expect(saved['staleText'], isEmpty);
      expect(
        saved.containsKey('supplyText'),
        isFalse,
        reason: 'that lamp needs a household the worker does not have',
      );
      expect(calls.last.method, 'updateWidget');
    });

    test(
      'a run that reached no feed does not stamp the widget now (#394)',
      () async {
        // The background run publishes after every attempt. It wrote the
        // moment of the attempt, so a telephone a day without a network
        // said "calm" with the stamp of a minute ago.
        SharedPreferences.setMockInitialValues({
          'localeOverride': 'de',
          'warningPollLastComplete.bbk': DateTime(
            2026,
            11,
            8,
            7,
            45,
          ).toUtc().toIso8601String(),
        });
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        await publishHomeWidgetSituation(
          database: db,
          filter: const WarningRegionFilter(
            countryCode: 'DE',
            ownRegionKey: '053340000000',
          ),
          publisher: HomeWidgetPublisher(enabled: true),
          now: DateTime(2026, 11, 9, 14, 5),
        );

        final saved = {
          for (final call in calls)
            if (call.method == 'saveWidgetData')
              (call.arguments as Map)['id']: (call.arguments as Map)['data'],
        };
        expect(saved['situationState'], 'stale');
        expect(saved['situationText'], 'Lage: Stand veraltet');
        expect(saved['updatedText'], contains('8.11.'));
        expect(saved['updatedText'], contains('7:45'));
      },
    );

    test('a deleted household empties the widget (#336)', () async {
      await HomeWidgetPublisher(enabled: true).clear();

      final cleared = [
        for (final call in calls)
          if (call.method == 'saveWidgetData')
            (call.arguments as Map)['id'] as String,
      ];
      expect(
        cleared,
        containsAll(['supplyText', 'situationText', 'staleText']),
      );
      expect(
        calls
            .where((call) => call.method == 'saveWidgetData')
            .every((call) => (call.arguments as Map)['data'] == null),
        isTrue,
      );
      expect(calls.last.method, 'updateWidget');
    });

    test('where there is no widget, nothing is called', () async {
      final publisher = HomeWidgetPublisher(enabled: false);

      expect(await publisher.publish(snapshot()), isFalse);
      expect(calls, isEmpty);
    });
  });
}
