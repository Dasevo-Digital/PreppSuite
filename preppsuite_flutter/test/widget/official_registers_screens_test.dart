import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:preppsuite_flutter/core/geolocation_service.dart';
import 'package:preppsuite_flutter/features/emergency_points/application/emergency_points.dart';
import 'package:preppsuite_flutter/features/emergency_points/application/official_registers.dart';
import 'package:preppsuite_flutter/features/emergency_points/presentation/emergency_points_screen.dart';
import 'package:preppsuite_flutter/features/household/application/household_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/map_source_preference.dart';
import 'package:preppsuite_flutter/features/maps/application/offline_map_providers.dart';
import 'package:preppsuite_flutter/features/maps/presentation/map_screen.dart';
import 'package:preppsuite_flutter/features/shelters/presentation/shelter_map_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'accessibility.dart';

class _NoOfflineMap extends OfflineMapController {
  @override
  Future<OfflineMapState> build() async => const OfflineMapState();
}

class _OnlineMapSource extends MapSourceController {
  @override
  MapSourcePreference build() => MapSourcePreference.online;
}

class _Household extends HouseholdProfileController {
  _Household(this.country);

  final String country;

  @override
  Future<HouseholdProfile?> build() async =>
      HouseholdProfile(id: 'h', name: 'Test', countryCode: country);
}

/// Keeps the registers without a file: real file reads do not run in a
/// widget test's clock.
class _InMemory extends OfficialRegisterStore {
  _InMemory([Map<OfficialRegister, OfficialList>? kept]) : kept = kept ?? {};

  final Map<OfficialRegister, OfficialList> kept;

  @override
  Future<OfficialList?> load(OfficialRegister register) async => kept[register];

  @override
  Future<void> save(OfficialRegister register, OfficialList list) async =>
      kept[register] = list;

  @override
  Future<void> clear(OfficialRegister register) async => kept.remove(register);
}

/// Where the official registers show (#530): the emergency points, the
/// main map and the shelter map.
void main() {
  const swiss = OfficialRegister.swissMeetingPoints;
  const norwegian = OfficialRegister.norwegianShelters;

  setUp(() => SharedPreferences.setMockInitialValues({}));

  // Around the station square in Bern.
  final bern = OfficialList(
    publishedAt: DateTime(2026, 12, 15, 12),
    fetchedAt: DateTime(2026, 12, 27, 12),
    places: const [
      OfficialPlace(
        id: 'BE-0001',
        latitude: 46.9500,
        longitude: 7.4470,
        name: 'Schulhaus Mitte',
        address: 'Beispielweg 1, 3000 Bern',
        note: 'von Süden her anfahren',
      ),
      OfficialPlace(id: 'BE-0002', latitude: 46.9700, longitude: 7.4470),
      OfficialPlace(
        id: 'GE-0001',
        latitude: 46.2040,
        longitude: 6.1430,
        name: 'Schulhaus Genf',
      ),
    ],
  );

  final oslo = OfficialList(
    publishedAt: DateTime(2026, 12, 27),
    fetchedAt: DateTime(2026, 12, 27, 12),
    places: const [
      OfficialPlace(
        id: 'a',
        latitude: 59.9135,
        longitude: 10.7390,
        address: 'Storgata 1',
        capacity: 1200,
      ),
      OfficialPlace(id: 'b', latitude: 59.9200, longitude: 10.7390),
      // The same address, another room.
      OfficialPlace(
        id: 'c',
        latitude: 59.9135,
        longitude: 10.7390,
        address: 'Storgata 1',
        capacity: 300,
      ),
      OfficialPlace(
        id: 'd',
        latitude: 60.3900,
        longitude: 5.3200,
        address: 'Bergen 1',
      ),
    ],
  );

  /// How often a register was asked for.
  late List<OfficialRegister> fetched;
  setUp(() => fetched = []);

  Future<void> show(
    WidgetTester tester,
    Widget screen, {
    required String country,
    required _InMemory store,
    Object? failure,
  }) async {
    await tester.binding.setSurfaceSize(const Size(420, 3000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          offlineMapProvider.overrideWith(_NoOfflineMap.new),
          mapSourceProvider.overrideWith(_OnlineMapSource.new),
          householdProfileProvider.overrideWith(() => _Household(country)),
          officialRegisterStoreProvider.overrideWithValue(store),
          officialRegisterFetcherProvider.overrideWithValue((register) async {
            fetched.add(register);
            if (failure != null) throw failure;
            return register == swiss ? bern : oslo;
          }),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder text(String part) => find.textContaining(part, skipOffstage: false);

  group('emergency points', () {
    GeolocationService at(double latitude, double longitude) =>
        GeolocationService(
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode([
                {'lat': '$latitude', 'lon': '$longitude'},
              ]),
              200,
            ),
          ),
        );

    EmergencyPointClient osm(List<Object?>? elements) => EmergencyPointClient(
      retryDelay: Duration.zero,
      httpClient: MockClient(
        (_) async => elements == null
            ? http.Response('', 504)
            : http.Response(jsonEncode({'elements': elements}), 200),
      ),
    );

    Map<String, Object?> helpPoint(int id, double latitude, String name) => {
      'type': 'node',
      'id': id,
      'lat': latitude,
      'lon': 7.4470,
      'tags': {'emergency': 'disaster_help_point', 'name': name},
    };

    Future<void> ask(WidgetTester tester, String place) async {
      await tester.tap(find.text('Adresse eingeben'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), place);
      await tester.tap(find.text('Abfragen'));
      await tester.pumpAndSettle();
    }

    testWidgets('a household in Switzerland is offered the register, and '
        'nothing is fetched before the tap', (tester) async {
      final store = _InMemory();
      await show(
        tester,
        const EmergencyPointsScreen(),
        country: 'CH',
        store: store,
      );
      expect(text('Notfalltreffpunkte in der Schweiz'), findsOneWidget);
      expect(text('etwa 1,5 MB'), findsOneWidget);
      expect(text('Dein Standort geht dabei nicht hinaus'), findsOneWidget);
      expect(text('Besetzt sind die Orte erst'), findsOneWidget);
      expect(fetched, isEmpty);

      await tester.tap(find.text('Verzeichnis laden'));
      await tester.pumpAndSettle();
      expect(fetched, [swiss]);
      expect(
        text('3 Einträge, Stand 15. Dez. 2026, geladen am 27. Dez. 2026'),
        findsOneWidget,
      );
      expect(text('(BABS), opendata.swiss'), findsOneWidget);
      expect(find.text('Verzeichnis laden'), findsNothing);

      await tester.tap(find.text('Entfernen'));
      await tester.pumpAndSettle();
      expect(store.kept, isEmpty);
      expect(find.text('Verzeichnis laden'), findsOneWidget);
    });

    testWidgets('a household elsewhere is not, until it asks about a place '
        'there', (tester) async {
      await show(
        tester,
        EmergencyPointsScreen(client: osm([]), geolocation: at(46.948, 7.447)),
        country: 'DE',
        store: _InMemory(),
      );
      expect(text('Notfalltreffpunkte in der Schweiz'), findsNothing);
      await ask(tester, 'Bern');
      expect(text('Notfalltreffpunkte in der Schweiz'), findsOneWidget);
      expect(find.text('Verzeichnis laden'), findsOneWidget);
    });

    testWidgets('both sources make one list, each place once', (tester) async {
      await show(
        tester,
        EmergencyPointsScreen(
          client: osm([
            // 33 metres from the authority's entry.
            helpPoint(1, 46.9503, 'Treffpunkt aus OSM'),
            helpPoint(2, 46.9600, 'Eigener Punkt'),
          ]),
          geolocation: at(46.948, 7.447),
        ),
        country: 'CH',
        store: _InMemory({swiss: bern}),
      );
      await ask(tester, 'Bern');

      expect(text('Schulhaus Mitte · 220 m nördlich'), findsOneWidget);
      expect(text('Beispielweg 1, 3000 Bern'), findsOneWidget);
      expect(text('von Süden her anfahren'), findsOneWidget);
      expect(text('Treffpunkt aus OSM'), findsNothing);
      expect(text('Eigener Punkt'), findsOneWidget);
      expect(text('Notfalltreffpunkt · 2,4 km nördlich'), findsOneWidget);
      expect(text('Schulhaus Genf'), findsNothing);
      expect(text('3 im Umkreis von 10 km'), findsOneWidget);
    });

    testWidgets('OpenStreetMap down: the register answers for the place '
        'asked about, and says nothing of sirens', (tester) async {
      await show(
        tester,
        EmergencyPointsScreen(
          client: osm(null),
          geolocation: at(46.948, 7.447),
        ),
        country: 'CH',
        store: _InMemory({swiss: bern}),
      );
      await ask(tester, 'Bern');
      expect(text('Keiner der Suchdienste'), findsOneWidget);
      expect(find.text('Notfalltreffpunkte, Bern'), findsOneWidget);
      expect(text('Schulhaus Mitte · 220 m nördlich'), findsOneWidget);
      expect(find.text('Sirene in Hörweite?'), findsNothing);
      expect(find.text('Trinkwasser-Notbrunnen'), findsNothing);
    });

    testWidgets('a failure says so and leaves the list', (tester) async {
      await show(
        tester,
        const EmergencyPointsScreen(),
        country: 'CH',
        store: _InMemory({swiss: bern}),
        failure: const SocketException('no'),
      );
      await tester.tap(find.text('Neu laden'));
      await tester.pumpAndSettle();
      expect(text('Das gespeicherte bleibt'), findsOneWidget);
      expect(text('3 Einträge'), findsOneWidget);
    });

    testWidgets('the card is usable for everyone', (tester) async {
      await show(
        tester,
        const EmergencyPointsScreen(),
        country: 'CH',
        store: _InMemory({swiss: bern}),
      );
      await expectAccessible(tester);
    });
  });

  group('the main map', () {
    testWidgets('shows the meeting points once close enough', (tester) async {
      await show(
        tester,
        const MapScreen(focus: LatLng(46.9500, 7.4470), focusLabel: 'Bern'),
        country: 'CH',
        store: _InMemory({swiss: bern}),
      );
      final point = find.bySemanticsLabel('Schulhaus Mitte');
      expect(point, findsOneWidget);
      expect(find.bySemanticsLabel('Schulhaus Genf'), findsNothing);

      await tester.tap(point);
      await tester.pumpAndSettle();
      expect(text('amtlicher Notfalltreffpunkt (BABS)'), findsOneWidget);

      tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!
          .move(const LatLng(46.95, 7.447), 8);
      await tester.pumpAndSettle();
      expect(point, findsNothing);
    });
  });

  group('the shelter map', () {
    http.Client directories(double latitude, double longitude) => MockClient(
      (request) async {
        if (request.url.host.startsWith('nominatim')) {
          return http.Response(
            '[{"lat":"$latitude","lon":"$longitude"}]',
            200,
          );
        }
        if (request.url.host == 'api.wwbota.org') {
          return http.Response('[]', 200);
        }
        Map<String, Object?> bunker(
          int id,
          double lat,
          Map<String, String> tags,
        ) => {
          'type': 'node',
          'id': id,
          'lat': lat,
          'lon': longitude,
          'tags': {'military': 'bunker', ...tags},
        };
        return http.Response(
          jsonEncode({
            'elements': [
              // 40 metres from the authority's entry: the same shelter.
              bunker(1, latitude + 0.0005, {'name': 'Tilfluktsrom OSM'}),
              // As near, and something else.
              bunker(2, latitude + 0.0006, {
                'name': 'Geschützstand',
                'bunker_type': 'gun_emplacement',
              }),
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      },
    );

    Future<void> search(WidgetTester tester) async {
      await tester.enterText(find.byType(TextField), 'Oslo');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
    }

    testWidgets('offers the Norwegian register and shows it in blue, not as '
        'open', (tester) async {
      await show(
        tester,
        ShelterMapScreen(httpClient: directories(59.913, 10.739)),
        country: 'DE',
        store: _InMemory(),
      );
      expect(text('Öffentliche Schutzräume in Norwegen'), findsNothing);
      await search(tester);
      expect(text('Öffentliche Schutzräume in Norwegen'), findsOneWidget);
      expect(text('nicht, dass der Raum jetzt offen ist'), findsOneWidget);
      expect(text('Tilfluktsrom OSM'), findsWidgets);
      // The sentence about Germany's shelters is no answer in Oslo.
      expect(text('in Deutschland'), findsNothing);
      expect(find.text('Blau 0'), findsNothing);

      await tester.tap(find.text('Verzeichnis laden'));
      await tester.pumpAndSettle();
      expect(fetched, [norwegian]);
      expect(find.text('Blau 3'), findsOneWidget);
      expect(find.text('Grün 0'), findsOneWidget);
      // Two rooms at one address, and one without an address.
      expect(find.text('Storgata 1'), findsNWidgets(2));
      expect(find.text('Öffentlicher Schutzraum'), findsOneWidget);
      expect(text('für 1200 Personen ausgelegt'), findsOneWidget);
      expect(text('Blau · DSB'), findsWidgets);
      expect(find.text('Bergen 1'), findsNothing);
      expect(find.text('Tilfluktsrom OSM'), findsNothing);
      expect(find.text('Geschützstand'), findsOneWidget);
      expect(text('(NLOD)'), findsOneWidget);

      await tester.tap(find.byTooltip('Einordnung der Markierungen'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'genutzt wird er erst, wenn die Behörden es anordnen',
          findRichText: true,
        ),
        findsOneWidget,
      );
    });

    testWidgets('in Germany nothing of it shows', (tester) async {
      await show(
        tester,
        ShelterMapScreen(httpClient: directories(52.25, 10.55)),
        country: 'DE',
        store: _InMemory(),
      );
      await search(tester);
      expect(text('Norwegen'), findsNothing);
      expect(text('Blau'), findsNothing);
      expect(text('Zurzeit sind in Deutschland'), findsOneWidget);
    });
  });
}
