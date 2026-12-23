import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:preppsuite_flutter/features/maps/application/map_source_preference.dart';
import 'package:preppsuite_flutter/features/maps/application/offline_map_providers.dart';
import 'package:preppsuite_flutter/features/shelters/presentation/shelter_map_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoOfflineMap extends OfflineMapController {
  @override
  Future<OfflineMapState> build() async => const OfflineMapState();
}

class _OnlineMapSource extends MapSourceController {
  @override
  MapSourcePreference build() => MapSourcePreference.online;
}

/// The place search and the two shelter directories, each up or down.
class _Directories {
  var wwbota = true;
  var overpass = true;

  /// Bunkers WWBOTA knows of; the second goes between two searches.
  var bunkers = ['Hochbunker Nord', 'Hochbunker Mitte'];

  http.Client get client => MockClient((request) async {
    if (request.url.host.startsWith('nominatim')) {
      return http.Response('[{"lat":"52.25","lon":"10.55"}]', 200);
    }
    if (request.url.host == 'api.wwbota.org') {
      if (!wwbota) return http.Response('', 503);
      return http.Response(
        jsonEncode([
          for (final (index, name) in bunkers.indexed)
            {
              'reference': 'B/DL-$index',
              'name': name,
              'type': 'Bunker',
              'lat': 52.26,
              'long': 10.56,
            },
        ]),
        200,
      );
    }
    if (!overpass) return http.Response('', 400);
    return http.Response(
      '{"elements":[{"type":"node","id":7,"lat":52.24,"lon":10.54,'
      '"tags":{"military":"bunker","name":"Stollen Süd"}}]}',
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
}

/// On a phone the map used to be fixed above the only scrollable portion,
/// together with a full-height legend. The map attribution's information
/// affordance already explains its source, so the page now keeps the map and
/// the actions in the one scroll view without repeating a large guide above it.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> show(
    WidgetTester tester, {
    http.Client? client,
    double height = 844,
  }) async {
    await tester.binding.setSurfaceSize(Size(390, height));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          offlineMapProvider.overrideWith(_NoOfflineMap.new),
          mapSourceProvider.overrideWith(_OnlineMapSource.new),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ShelterMapScreen(key: UniqueKey(), httpClient: client),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('keeps the map compact without a duplicate marker guide', (
    tester,
  ) async {
    await show(tester);

    expect(find.byType(ListView), findsOneWidget);
    expect(
      tester.getSize(find.byType(FlutterMap)).height,
      lessThanOrEqualTo(240),
    );
    expect(
      find.textContaining(
        'offiziell als nutzbarer Schutzraum bestätigt',
        findRichText: true,
      ),
      findsNothing,
    );
    expect(find.byType(ExpansionTile), findsNothing);

    final locationButton = find.text('Standort direkt untersuchen');
    await tester.dragUntilVisible(
      locationButton,
      find.byType(ListView),
      const Offset(0, -250),
    );
    expect(locationButton, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  Future<void> search(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), 'Braunschweig');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
  }

  Finder text(String part) => find.textContaining(part, skipOffstage: false);

  testWidgets('a directory that fails keeps what it said before, with its '
      'date (#493)', (tester) async {
    final directories = _Directories();
    await show(tester, client: directories.client, height: 3000);
    await search(tester);
    for (final name in ['Hochbunker Nord', 'Hochbunker Mitte', 'Stollen']) {
      expect(text(name), findsWidgets, reason: name);
    }
    expect(text('Stand vom'), findsNothing);

    // OpenStreetMap is gone, WWBOTA answers and has taken one out.
    directories
      ..overpass = false
      ..bunkers = ['Hochbunker Nord'];
    await show(tester, client: directories.client, height: 3000);
    await search(tester);
    expect(text('Hochbunker Nord'), findsWidgets);
    expect(text('Hochbunker Mitte'), findsNothing);
    expect(text('Stollen Süd'), findsWidgets);
    expect(text('Stand vom'), findsOneWidget);

    // Opened again with neither: both are still there, each with its date.
    directories.wwbota = false;
    await show(tester, client: directories.client, height: 3000);
    await search(tester);
    expect(text('Hochbunker Nord'), findsWidgets);
    expect(text('Stollen Süd'), findsWidgets);
    expect(text('Stand vom'), findsNWidgets(2));
  });

  testWidgets('an empty list with a directory missing is not "nothing here" '
      '(#493)', (tester) async {
    final directories = _Directories()
      ..overpass = false
      ..bunkers = [];
    await show(tester, client: directories.client, height: 3000);
    await search(tester);
    expect(text('nichts gefunden'), findsNothing);
    expect(text('ist offen'), findsOneWidget);
    expect(text('Stand vom'), findsNothing);

    directories.wwbota = false;
    await show(tester, client: directories.client, height: 3000);
    await search(tester);
    expect(text('nichts gefunden'), findsNothing);
  });

  testWidgets('explains the marker colours behind the info button', (
    tester,
  ) async {
    // Off the page, not out of the app. Three colours where red means
    // "not released, historic or for information only" are not
    // self-explanatory, and the sentence saying this map replaces no
    // official instruction had nowhere left to stand.
    await show(tester);

    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();

    expect(
      find.textContaining(
        'offiziell als nutzbarer Schutzraum bestätigt',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'nicht freigegeben, historisch oder nur Infozweck',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('ersetzt keine behördliche Warnung'),
      findsOneWidget,
    );
  });
}
