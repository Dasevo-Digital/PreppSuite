import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:preppsuite_flutter/core/geolocation_service.dart';
import 'package:preppsuite_flutter/core/private_preferences.dart';
import 'package:preppsuite_flutter/core/settings_arrival.dart';
import 'package:preppsuite_flutter/features/sharing/application/carried_settings.dart';
import 'package:preppsuite_flutter/features/warnings/application/heavy_rain_hazard.dart';
import 'package:preppsuite_flutter/features/warnings/application/river_flood.dart';
import 'package:preppsuite_flutter/features/warnings/presentation/heavy_rain_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The heavy rain screen shows the BKG's legend and nothing beyond it, and
/// says so plainly where the map has no data (#115).
void main() {
  Future<void> show(
    WidgetTester tester,
    HeavyRainHazard? kept, {
    Size size = const Size(400, 1600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    if (kept != null) await const HeavyRainStore().save(kept);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          locale: Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HeavyRainScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('nothing checked yet offers both ways to a place', (
    tester,
  ) async {
    await show(tester, null);
    expect(find.text('Meinen Standort verwenden'), findsOneWidget);
    expect(find.text('Adresse eingeben'), findsOneWidget);
    expect(find.textContaining('dl-de/by-2-0'), findsOneWidget);
  });

  testWidgets('an address checked on another device shows up here (#258)', (
    tester,
  ) async {
    await show(tester, null);
    expect(find.textContaining('Braunschweig'), findsNothing);

    await const HeavyRainStore().save(
      HeavyRainHazard(
        latitude: 52.2689,
        longitude: 10.5268,
        placeName: 'Braunschweig',
        checkedAt: DateTime(2026, 10, 6),
        covered: true,
        results: const {},
      ),
    );
    announceSettingsArrival();
    await tester.pumpAndSettle();

    expect(find.textContaining('Braunschweig'), findsOneWidget);
  });

  testWidgets('a kept answer is shown in the legend classes', (tester) async {
    await show(
      tester,
      HeavyRainHazard(
        latitude: 52.2689,
        longitude: 10.5268,
        placeName: 'Braunschweig',
        checkedAt: DateTime(2026, 10, 6),
        covered: true,
        results: const {
          HeavyRainScenario.exceptional: HeavyRainScenarioResult(
            maxDepthCm: 21,
            maxVelocity: 0.2,
          ),
          HeavyRainScenario.extreme: HeavyRainScenarioResult(
            maxDepthCm: 52,
            maxVelocity: 0.15,
          ),
        },
      ),
    );
    expect(find.textContaining('Braunschweig'), findsOneWidget);
    expect(find.text('Wassertiefe: 10 bis 30 cm'), findsOne);
    expect(find.text('Wassertiefe: 50 bis 100 cm'), findsOne);
    // What the two come to, first, in the deeper one's words.
    expect(find.text('Im schlimmeren Fall 50 bis 100 cm Wasser.'), findsOne);
    expect(find.text('Fließgeschwindigkeit: 0,2 bis 0,5 m/s'), findsOneWidget);
    expect(find.textContaining('Kanalisation und Versickerung'), findsOne);
  });

  testWidgets('the river map shows its three floods', (tester) async {
    await show(
      tester,
      HeavyRainHazard(
        latitude: 52.378,
        longitude: 9.7,
        placeName: 'Hannover',
        stateName: 'Niedersachsen',
        checkedAt: DateTime(2026, 10, 7),
        covered: true,
        river: const RiverFloodResult(
          covered: true,
          classes: {
            RiverFloodScenario.frequent: 0,
            RiverFloodScenario.hundred: 4,
            RiverFloodScenario.extreme: 5,
          },
        ),
      ),
    );
    expect(find.text('Hochwasser an Flüssen'), findsOneWidget);
    expect(find.text('Häufiges Hochwasser (HQhäufig)'), findsOneWidget);
    expect(find.text('laut Karte nicht überflutet'), findsOneWidget);
    expect(find.text('2 bis 4 m Wasser'), findsOneWidget);
    expect(
      find.text('Im schlimmsten Fall: mehr als 4 m Wasser.'),
      findsOneWidget,
    );
    expect(find.textContaining('NLWKN'), findsOneWidget);
  });

  testWidgets('the national map: a missing flood is "no map", not dry', (
    tester,
  ) async {
    await show(
      tester,
      HeavyRainHazard(
        latitude: 49.233,
        longitude: 6.993,
        placeName: 'Saarbrücken',
        stateName: 'Saarland',
        checkedAt: DateTime(2026, 10, 9),
        covered: true,
        river: const RiverFloodResult(
          covered: true,
          stateCode: 'SL',
          national: true,
          classes: {
            RiverFloodScenario.hundred: floodDepthUnknown,
            RiverFloodScenario.extreme: 5,
          },
        ),
      ),
    );
    expect(find.text('keine Karte für dieses Szenario'), findsOneWidget);
    expect(find.textContaining('nicht überflutet'), findsNothing);
    expect(find.text('überflutet, Tiefe nicht angegeben'), findsOneWidget);
    // The source line; the note on where the point goes names the BfG too.
    expect(
      find.textContaining('zusammengeführt von der Bundesanstalt'),
      findsOneWidget,
    );
  });

  testWidgets('one kind of rain mapped is not "both cases" (#489)', (
    tester,
  ) async {
    await show(
      tester,
      HeavyRainHazard(
        latitude: 49.233,
        longitude: 6.98,
        placeName: 'Saarbrücken',
        stateName: 'Saarland',
        checkedAt: DateTime(2026, 12, 23),
        covered: true,
        results: const {
          HeavyRainScenario.exceptional: HeavyRainScenarioResult(maxDepthCm: 6),
          HeavyRainScenario.extreme: HeavyRainScenarioResult(),
        },
      ),
    );
    expect(find.textContaining('In beiden Fällen'), findsNothing);
    expect(find.text('Wassertiefe: unter 10 cm'), findsOneWidget);
    expect(
      find.text('Für diese Stelle enthält die Karte keinen Wert.'),
      findsOneWidget,
    );
  });

  testWidgets('a state without data is not called dry', (tester) async {
    await show(
      tester,
      HeavyRainHazard(
        latitude: 48.137,
        longitude: 11.575,
        stateName: 'Bayern',
        checkedAt: DateTime(2026, 10, 6),
        covered: false,
      ),
    );
    expect(find.textContaining('Für Bayern enthält'), findsOneWidget);
    expect(find.textContaining('Wassertiefe'), findsNothing);
  });

  HeavyRainHazard dryHere({RiverFloodResult? river}) => HeavyRainHazard(
    latitude: 52.27,
    longitude: 10.52,
    placeName: 'Musterweg 1, Braunschweig',
    stateName: 'Niedersachsen',
    checkedAt: DateTime(2026, 10, 20),
    covered: true,
    results: const {
      HeavyRainScenario.exceptional: HeavyRainScenarioResult(
        maxDepthCm: 4,
        maxVelocity: 0.1,
      ),
      HeavyRainScenario.extreme: HeavyRainScenarioResult(
        maxDepthCm: 8,
        maxVelocity: 0.1,
      ),
    },
    river:
        river ??
        const RiverFloodResult(
          covered: true,
          classes: {
            RiverFloodScenario.frequent: 0,
            RiverFloodScenario.hundred: 0,
            RiverFloodScenario.extreme: 0,
          },
        ),
  );

  testWidgets('a dry place says so first, and shows no empty boxes', (
    tester,
  ) async {
    await show(tester, dryHere());
    expect(find.text('In beiden Fällen kaum Wasser: unter 10 cm.'), findsOne);
    expect(find.text('In keinem der drei Fälle überflutet.'), findsOne);
    // Five scenarios, five empty drops -- not squares that read as
    // unticked checkboxes.
    expect(find.byIcon(Icons.water_drop_outlined), findsNWidgets(5));
    expect(find.byType(Checkbox), findsNothing);
  });

  testWidgets('a flood whose map could not be asked says that (#489)', (
    tester,
  ) async {
    await show(
      tester,
      dryHere(
        river: const RiverFloodResult(
          covered: true,
          national: true,
          classes: {RiverFloodScenario.frequent: 0},
          unanswered: {RiverFloodScenario.hundred, RiverFloodScenario.extreme},
        ),
      ),
    );
    expect(find.textContaining('nicht abfragbar'), findsNWidgets(2));
    expect(find.text('keine Karte für dieses Szenario'), findsNothing);
    expect(find.text('In keinem der drei Fälle überflutet.'), findsNothing);
  });

  testWidgets('a flood not mapped here is no "dry" for the river', (
    tester,
  ) async {
    await show(
      tester,
      dryHere(
        river: const RiverFloodResult(
          covered: true,
          national: true,
          classes: {
            RiverFloodScenario.hundred: 0,
            RiverFloodScenario.extreme: 0,
          },
        ),
      ),
    );
    expect(find.text('In keinem der drei Fälle überflutet.'), findsNothing);
    expect(find.byIcon(Icons.help_outline), findsOneWidget);
  });

  testWidgets(
    'on a wide window it reads from the top, the cards side by side',
    (
      tester,
    ) async {
      // The columns used to be dealt in turn: the rarer rain at the top
      // left under the address, the other at the top right, the buttons to
      // ask again between the cards and the small print.
      await show(tester, dryHere(), size: const Size(1300, 900));
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      double left(String text) => tester.getTopLeft(find.text(text)).dx;

      final address = top(
        'Musterweg 1, Braunschweig, abgefragt am 20. Okt. 2026',
      );
      expect(top('Adresse eingeben'), greaterThan(address));
      expect(top('Starkregen'), greaterThan(top('Adresse eingeben')));
      expect(top('Hochwasser an Flüssen'), top('Starkregen'));
      expect(left('Hochwasser an Flüssen'), greaterThan(left('Starkregen')));

      // Both rain scenarios in one card, the more frequent first.
      final exceptional = find.text('Außergewöhnlicher Starkregen');
      final extreme = find.text('Extremer Starkregen');
      final card = find.ancestor(of: exceptional, matching: find.byType(Card));
      expect(find.descendant(of: card, matching: extreme), findsOneWidget);
      expect(
        top('Extremer Starkregen'),
        greaterThan(top('Außergewöhnlicher Starkregen')),
      );
      // The small print last. Its wording is store_review_texts_test's.
      expect(
        top(lookupAppLocalizations(const Locale('de')).heavyRainPrivacy),
        greaterThan(top('Extremer Starkregen')),
      );
    },
  );

  group('a dry answer from before #489', () {
    /// What a version before it kept for the Leine floodplain in Hannover,
    /// where the map shows 2 to 4 m.
    final oldDry = jsonEncode({
      'latitude': 52.378,
      'longitude': 9.7,
      'placeName': 'Auenweg 1, Hannover',
      'stateName': 'Niedersachsen',
      'checkedAt': '2026-12-01T10:00:00.000Z',
      'covered': true,
      'results': {
        'exceptional': {'maxDepthCm': 21.0, 'maxVelocity': 0.1},
        'extreme': {'maxDepthCm': 52.0, 'maxVelocity': 0.1},
      },
      'river': {
        'covered': true,
        'stateCode': 'NI',
        'classes': {'frequent': 0, 'hundred': 0, 'extreme': 0},
      },
    });
    const key = 'heavyRainHazard.v1';
    const leine =
        '{"results":[{"layerId":20,"attributes":{"UniqueValue.Pixel Value":'
        '"3"}},{"layerId":21,"attributes":{"UniqueValue.Pixel Value":"4"}},'
        '{"layerId":22,"attributes":{"UniqueValue.Pixel Value":"14"}}]}';

    Future<List<Uri>> open(
      WidgetTester tester,
      Future<http.Response> Function(http.Request request) answer,
    ) async {
      tester.view.physicalSize = const Size(400, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final asked = <Uri>[];
      final client = MockClient((request) {
        asked.add(request.url);
        return answer(request);
      });
      final geolocation = GeolocationService(httpClient: client);
      addTearDown(geolocation.close);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: HeavyRainScreen(
              client: HeavyRainClient(httpClient: client),
              riverClient: RiverFloodClient(httpClient: client),
              geolocation: geolocation,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return asked;
    }

    setUp(() => SharedPreferences.setMockInitialValues({}));

    testWidgets('is not shown as dry offline, but as no longer reliable', (
      tester,
    ) async {
      await const PrivatePreferences().setString(key, oldDry);
      await open(tester, (_) => throw TimeoutException('offline'));

      expect(find.textContaining('nicht überflutet.'), findsNothing);
      expect(find.text('laut Karte nicht überflutet'), findsNothing);
      expect(
        find.text('Die gespeicherte Auskunft ist nicht mehr verlässlich.'),
        findsOneWidget,
      );
      expect(find.textContaining('vom 1. Dez. 2026'), findsOneWidget);
      expect(find.text('Erneut abfragen'), findsOneWidget);
      // The rain beside it was never in question.
      expect(find.text('Wassertiefe: 50 bis 100 cm'), findsOneWidget);
    });

    testWidgets('is asked again on opening, at that map alone', (tester) async {
      await const PrivatePreferences().setString(key, oldDry);
      final asked = await open(tester, (_) async => http.Response(leine, 200));

      expect(asked.map((uri) => uri.host).toSet(), {
        'www.umweltkarten-niedersachsen.de',
      });
      expect(find.text('2 bis 4 m Wasser'), findsNWidgets(2));
      expect(find.textContaining('nicht mehr verlässlich'), findsNothing);
      // The rest of the place is from the day it was checked, the river
      // from today, and both are said.
      expect(find.textContaining('abgefragt am 1. Dez. 2026'), findsOneWidget);
      expect(
        find.textContaining('Hochwasserkarte abgefragt am'),
        findsOneWidget,
      );

      final kept = await const HeavyRainStore().load();
      expect(kept!.river!.outdated, isFalse);
      expect(kept.river!.classes[RiverFloodScenario.hundred], 4);
    });

    testWidgets('does not come back in from another device', (tester) async {
      // This device has the right answer; the other one still runs the
      // version that reads the map as dry, and sends its own.
      await const HeavyRainStore().save(
        HeavyRainHazard(
          latitude: 52.378,
          longitude: 9.7,
          placeName: 'Auenweg 1, Hannover',
          stateName: 'Niedersachsen',
          checkedAt: DateTime(2026, 12, 23),
          covered: true,
          river: const RiverFloodResult(
            covered: true,
            stateCode: 'NI',
            classes: {
              RiverFloodScenario.frequent: 3,
              RiverFloodScenario.hundred: 4,
              RiverFloodScenario.extreme: 4,
            },
          ),
        ),
      );
      var online = false;
      await open(tester, (_) async {
        if (!online) throw TimeoutException('offline');
        return http.Response(leine, 200);
      });
      expect(find.text('2 bis 4 m Wasser'), findsNWidgets(2));

      expect(await applyCarriedSettings({key: oldDry}), 1);
      await tester.pumpAndSettle();
      expect(find.text('laut Karte nicht überflutet'), findsNothing);
      expect(find.textContaining('nicht mehr verlässlich'), findsOneWidget);

      online = true;
      announceSettingsArrival();
      await tester.pumpAndSettle();
      expect(find.text('2 bis 4 m Wasser'), findsNWidgets(2));
    });
  });

  testWidgets('without the state there is no "not in yet" for the river', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final client = MockClient(
      (request) async => switch (request.url) {
        Uri(host: 'nominatim.openstreetmap.org', path: '/search') =>
          http.Response('[{"lat":"49.974","lon":"9.145"}]', 200),
        // The state lookup is refused.
        Uri(host: 'nominatim.openstreetmap.org') => http.Response('', 429),
        // Aschaffenburg, by the word of Hessen's layer.
        Uri(host: 'sgx.geodatenzentrum.de') => http.Response(
          "Results for FeatureType 'https://bkg.bund.de/starkregen:"
          "he_tiefe_agw':\nTiefe = 0.0\n",
          200,
        ),
        _ => fail('no river map to ask: ${request.url}'),
      },
    );
    final geolocation = GeolocationService(httpClient: client);
    addTearDown(geolocation.close);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HeavyRainScreen(
            client: HeavyRainClient(httpClient: client),
            riverClient: RiverFloodClient(httpClient: client),
            geolocation: geolocation,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adresse eingeben'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Hauptstraße 1');
    await tester.tap(find.text('Abfragen'));
    await tester.pumpAndSettle();

    expect(find.textContaining('unter 10 cm'), findsNothing);
    expect(find.textContaining('noch nicht eingebunden'), findsNothing);
    expect(find.textContaining('Bundesland ließ sich'), findsOneWidget);
  });

  group('checked again at the same place', () {
    /// Shows a kept answer from 1 December with all three floods for
    /// [stateCode], refreshes it, and gives the river maps [river].
    Future<void> refresh(
      WidgetTester tester, {
      required String stateCode,
      required String stateName,
      required http.Response Function(Uri uri) river,
    }) async {
      tester.view.physicalSize = const Size(400, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      await const HeavyRainStore().save(
        HeavyRainHazard(
          latitude: 51.056,
          longitude: 13.739,
          placeName: 'Am Ufer',
          stateName: stateName,
          checkedAt: DateTime(2026, 12, 1),
          covered: true,
          river: RiverFloodResult(
            covered: true,
            stateCode: stateCode,
            national: RiverFloodClient.isNational(stateCode),
            classes: const {
              RiverFloodScenario.frequent: 3,
              RiverFloodScenario.hundred: 4,
              RiverFloodScenario.extreme: 5,
            },
          ),
        ),
      );
      final client = MockClient(
        (request) async => switch (request.url.host) {
          'nominatim.openstreetmap.org' => http.Response(
            jsonEncode({
              'address': {'state': stateName},
            }),
            200,
          ),
          'sgx.geodatenzentrum.de' => http.Response(
            "Results for FeatureType 'https://bkg.bund.de/starkregen:"
            "${stateCode.toLowerCase()}_tiefe_extrem':\nTiefe = 40.0\n",
            200,
          ),
          _ => river(request.url),
        },
      );
      final geolocation = GeolocationService(httpClient: client);
      addTearDown(geolocation.close);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: HeavyRainScreen(
              client: HeavyRainClient(httpClient: client),
              riverClient: RiverFloodClient(httpClient: client),
              geolocation: geolocation,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Erneut abfragen'));
      await tester.pumpAndSettle();
      expect(find.text('Wassertiefe: 30 bis 50 cm'), findsOneWidget);
    }

    Future<void> expectKept() async {
      expect(find.text('mehr als 4 m Wasser'), findsOneWidget);
      expect(
        find.text('Hochwasserkarte abgefragt am 1. Dez. 2026.'),
        findsOneWidget,
      );
      expect(find.textContaining('keine verwertbare Antwort'), findsOneWidget);
      final kept = await const HeavyRainStore().load();
      expect(kept!.river!.checkedAt, DateTime(2026, 12, 1).toUtc());
    }

    testWidgets('a river map that fails keeps what it said before (#489)', (
      tester,
    ) async {
      await refresh(
        tester,
        stateCode: 'NI',
        stateName: 'Niedersachsen',
        river: (_) => http.Response('', 503),
      );
      await expectKept();
    });

    testWidgets('and so does one that has lost two of its floods', (
      tester,
    ) async {
      await refresh(
        tester,
        stateCode: 'SN',
        stateName: 'Sachsen',
        river: (uri) {
          if (!uri.path.contains('/Wassertiefen_live_RWH/')) {
            return http.Response('{"error":{"code":500}}', 200);
          }
          return http.Response(
            uri.path.endsWith('/layers')
                ? '{"layers":[{"id":8,"name":"DESN","extent":{"xmin":0,'
                      '"ymin":0,"xmax":1e8,"ymax":1e8},"drawingInfo":'
                      '{"renderer":{"field1":"T_Class"}}}]}'
                : '{"features":[]}',
            200,
          );
        },
      );
      await expectKept();
    });
  });
}
