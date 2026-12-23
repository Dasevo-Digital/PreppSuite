import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/maps/application/map_download_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/place_search.dart';
import 'package:preppsuite_flutter/features/maps/application/tile_source.dart';
import 'package:preppsuite_flutter/features/maps/presentation/map_download_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/fixture_http_client.dart';

import 'accessibility.dart';

/// Searching a town and then choosing how far out to download — the path
/// that turns "a whole country" from impossible into a number.
void main() {
  String fixture(String name) =>
      File('test/fixtures/nominatim_$name.json').readAsStringSync();

  String url(String query, int limit) =>
      'https://nominatim.openstreetmap.org/search'
      '?format=jsonv2&q=$query&limit=$limit&addressdetails=1'
      '&accept-language=de';

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> show(
    WidgetTester tester, {
    MapTileProvider provider = MapTileProvider.openFreeMap,
  }) async {
    final client = PlaceSearchClient(
      httpClient: FixtureHttpClient({
        url('Hannover', 8): fixture('hannover'),
        url('Niedersachsen', 1): fixture('niedersachsen'),
        url('Deutschland', 1): fixture('deutschland'),
      }),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          placeSearchProvider.overrideWithValue(client),
          // The key lives in the platform's credential store, which a
          // test does not have.
          mapSourceProvider.overrideWith(
            (ref) async => (provider: provider, apiKey: null),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MapDownloadScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// Searches, picks the first hit, and waits out the two geocoder calls
  /// the screen spaces a second apart.
  Future<void> chooseHannover(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField).first, 'Hannover');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // Both hits are called "Hannover" — the city and an island off
    // Chile — so the row is what to tap, not the name.
    await tester.tap(find.byType(ListTile).first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('a searched town becomes the area', (tester) async {
    await show(tester);
    await chooseHannover(tester);

    expect(find.textContaining('Hannover · city'), findsOneWidget);
    expect(find.text('Sichtbarer Ausschnitt'), findsNothing);
    expect(find.text('Nur der Ort'), findsOneWidget);
  });

  // OpenFreeMap, the default, allows 3,000 tiles and 50 MB a download
  // since 24 November 2026 (#427). The same choice is planned within
  // that, and the screen says so and what the user's own key would give.
  testWidgets('the whole country is on offer once the rings resolve, '
      'within OpenFreeMap\'s limits', (tester) async {
    await show(tester);
    await chooseHannover(tester);

    expect(find.text('Mit Bundesland'), findsOneWidget);
    expect(find.text('Ganzes Land'), findsOneWidget);

    await tester.tap(find.text('Ganzes Land'));
    await tester.pump();

    // Every ring is still there, the outer ones coarser, and the town
    // at full detail. The world goes to level 2 here; to level 4 it alone
    // took more than half of the 50 MB (#503).
    expect(find.text('Welt: Stufe 0 bis 2, 21 Kacheln'), findsOneWidget);
    expect(
      find.text('Deutschland: Stufe 3 bis 7, 32 Kacheln'),
      findsOneWidget,
    );
    expect(
      find.text('Niedersachsen: Stufe 8 bis 9, 76 Kacheln'),
      findsOneWidget,
    );
    expect(
      find.text('Hannover: Stufe 10 bis 14, 252 Kacheln'),
      findsOneWidget,
    );
    // The size is the tiles' own, level by level, not a flat 45 kB each.
    expect(find.text('381 Kacheln, ungefähr 45 MB'), findsOneWidget);

    // Where the limit comes from, what the app plans because of it, and
    // what the user's own MapTiler key would give instead.
    expect(
      find.text(
        'OpenFreeMap erlaubt seit dem 24.11.2026 je Download höchstens '
        '3.000 Kacheln und 50 MB. Die App wählt die Detailstufen so, dass '
        'es hineinpasst. Größere Gebiete gehen mit einem eigenen '
        'MapTiler-Schlüssel.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Mit einem eigenen MapTiler-Schlüssel wären es 85.399 Kacheln, '
        'mit mehr Detailstufen.',
      ),
      findsOneWidget,
    );

    // And it is downloadable, which is the whole claim.
    final button = find.widgetWithText(FilledButton, 'Karte herunterladen');
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
  });

  // The own key would fetch the world two levels deeper and nothing more
  // of the town. That is no reason to get one (#503).
  testWidgets('a town that fits at full detail is not told to get a key', (
    tester,
  ) async {
    await show(tester);
    await chooseHannover(tester);

    expect(
      find.text('Hannover: Stufe 3 bis 14, 261 Kacheln'),
      findsOneWidget,
    );
    expect(find.textContaining('wären es'), findsNothing);
  });

  testWidgets('with the user\'s own MapTiler key the whole country keeps '
      'its depth', (tester) async {
    await show(tester, provider: MapTileProvider.mapTiler);
    await chooseHannover(tester);

    await tester.tap(find.text('Ganzes Land'));
    await tester.pump();

    // The staggered plan, ring by ring: the whole planet at the levels
    // where one tile fills a window, then the country coarse, then the
    // state at full detail. 341 + 20,498 + 64,560 tiles.
    expect(find.text('Welt: Stufe 0 bis 4, 341 Kacheln'), findsOneWidget);
    expect(
      find.text('Deutschland: Stufe 5 bis 12, 20498 Kacheln'),
      findsOneWidget,
    );
    expect(
      find.text('Niedersachsen: Stufe 13 bis 14, 64560 Kacheln'),
      findsOneWidget,
    );
    expect(find.textContaining('85399 Kacheln'), findsOneWidget);
    expect(find.textContaining('OpenFreeMap erlaubt'), findsNothing);
    expect(find.textContaining('wären es'), findsNothing);

    final button = find.widgetWithText(FilledButton, 'Karte herunterladen');
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
  });

  testWidgets('the download scope meets the accessibility guidelines', (
    tester,
  ) async {
    await show(tester);
    await expectAccessible(tester);
  });

  testWidgets('the download scope survives twice the font size', (
    tester,
  ) async {
    useLargeText(tester);
    await show(tester);
  });
}
