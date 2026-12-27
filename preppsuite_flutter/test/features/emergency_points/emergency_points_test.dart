import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:preppsuite_flutter/core/app_user_agent.dart';
import 'package:preppsuite_flutter/features/emergency_points/application/emergency_points.dart';
import 'package:preppsuite_flutter/features/emergency_points/presentation/emergency_points_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Emergency wells, help points and sirens from OpenStreetMap, kept for
/// the day without network (#127, #128).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Map<String, Object?> node(
    int id,
    double lat,
    double lon,
    Map<String, String> tags,
  ) => {'type': 'node', 'id': id, 'lat': lat, 'lon': lon, 'tags': tags};

  test('one request, each kind with its own radius', () async {
    String? query;
    final client = EmergencyPointClient(
      retryDelay: Duration.zero,
      httpClient: MockClient((request) async {
        query = request.bodyFields['data'];
        expect(request.headers['User-Agent'], appUserAgent());
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'elements': [
                node(1, 52.0, 10.0, {'emergency': 'siren'}),
              ],
            }),
          ),
          200,
        );
      }),
    );
    final found = await client.near(52.0, 10.0);
    // Each radius, grown by the most the snap to the grid can have moved
    // the centre (#293).
    int radiusOf(String tag) => int.parse(
      RegExp('"emergency"="$tag"\\]\\(around:(\\d+),').firstMatch(query!)![1]!,
    );
    expect(radiusOf('drinking_water'), inInclusiveRange(5000, 5700));
    expect(radiusOf('disaster_help_point'), inInclusiveRange(10000, 10700));
    expect(radiusOf('siren'), inInclusiveRange(2000, 2700));
    // An out per kind: under one shared limit Berlin's wells pushed out
    // everything else.
    expect('out 2000;'.allMatches(query!).length, 3);
    expect(found.single.kind, EmergencyPointKind.siren);
  });

  test('the position goes out on the grid, not to the metre (#293)', () async {
    String? query;
    final client = EmergencyPointClient(
      retryDelay: Duration.zero,
      httpClient: MockClient((request) async {
        query = request.bodyFields['data'];
        return http.Response.bytes(utf8.encode('{"elements": []}'), 200);
      }),
    );
    await client.near(52.268874, 10.526770);
    expect(query, contains(',52.27,10.53);'));
    expect(query, isNot(contains('52.2688')));
  });

  test('what the larger circle brings in beyond the radius is dropped', () {
    // A siren 2.3 km north: inside the grown circle, outside 2 km.
    final body = jsonEncode({
      'elements': [
        node(1, 52.0207, 10.0, {'emergency': 'siren'}),
        node(2, 52.0090, 10.0, {'emergency': 'siren'}),
      ],
    });
    final found = parseEmergencyPoints(body, 52.0, 10.0);
    expect(found.map((point) => point.id), [2]);
  });

  test('the nearest of each kind, and no more than kept', () {
    final wells = [
      for (var i = 0; i < 40; i++)
        node(100 + i, 52.0 + (40 - i) * 0.001, 10.0, {
          'emergency': 'drinking_water',
        }),
    ];
    final body = jsonEncode({
      'elements': [
        ...wells,
        node(2, 52.02, 10.0, {'emergency': 'disaster_help_point'}),
        node(3, 52.001, 10.0, {'emergency': 'disaster_help_point'}),
        node(4, 52.0, 10.0, {'emergency': 'fire_hydrant'}),
        {'type': 'way', 'id': 5},
      ],
    });
    final found = parseEmergencyPoints(body, 52.0, 10.0);
    final kept = [
      for (final point in found)
        if (point.kind == EmergencyPointKind.well) point,
    ];
    expect(kept.length, EmergencyPointKind.well.kept);
    // Nearest first: the last ones in the answer are nearest here.
    expect(kept.first.id, 139);
    expect(
      [
        for (final point in found)
          if (point.kind == EmergencyPointKind.helpPoint) point.id,
      ],
      [3, 2],
    );
    expect(found.any((point) => point.id == 4), isFalse);
  });

  test('what a point says about itself', () {
    // Berlin maps its Katastrophenschutz-Leuchttürme with contact:*.
    const helpPoint = EmergencyPoint(
      id: 1,
      kind: EmergencyPointKind.helpPoint,
      latitude: 52.5,
      longitude: 13.4,
      tags: {
        'name': 'Bezirk Mitte (Rathaus Mitte)',
        'contact:street': 'Karl-Marx-Allee',
        'contact:housenumber': '31',
      },
    );
    expect(helpPoint.address, 'Karl-Marx-Allee 31');

    const well = EmergencyPoint(
      id: 2,
      kind: EmergencyPointKind.well,
      latitude: 52.5,
      longitude: 13.4,
      tags: {
        'addr:full': 'Corinthstraße 20',
        'ref': '8',
        'pump:status': 'broken',
      },
    );
    expect(well.address, 'Corinthstraße 20');
    expect(well.ref, '8');
    expect(well.outOfOrder, isTrue);

    EmergencyPoint siren(String range) => EmergencyPoint(
      id: 3,
      kind: EmergencyPointKind.siren,
      latitude: 0,
      longitude: 0,
      tags: {'siren:range': range},
    );
    expect(siren('600').sirenRangeMetres, 600);
    expect(siren('600 m').sirenRangeMetres, 600);
    expect(siren('1,5 km').sirenRangeMetres, 1500);
    expect(siren('weit').sirenRangeMetres, isNull);
    // Four hundred digits are infinity to a double, and rounding that
    // threw while the screen was drawn (#277). A hundred kilometres is a
    // typo, not a siren.
    expect(siren('9' * 400).sirenRangeMetres, isNull);
    expect(siren('150 km').sirenRangeMetres, isNull);
    expect(siren('100 km').sirenRangeMetres, 100000);
  });

  test('whether the siren is heard', () {
    expect(sirenReach(null), SirenReach.none);
    expect(sirenReach(350), SirenReach.likely);
    expect(sirenReach(400), SirenReach.likely);
    expect(sirenReach(700), SirenReach.maybe);
    expect(sirenReach(850), SirenReach.maybe);
    expect(sirenReach(1200), SirenReach.unlikely);
    // A range mapped for that siren overrides the rule of thumb, both
    // ways.
    expect(sirenReach(1200, rangeMetres: 1500), SirenReach.likely);
    expect(sirenReach(350, rangeMetres: 300), SirenReach.unlikely);
  });

  test('a farther siren with a mapped range can be the answer', () {
    final search = EmergencyPointSearch(
      latitude: 52.0,
      longitude: 10.0,
      checkedAt: DateTime.utc(2026, 10, 8),
      found: const [
        // About 1.1 km, nothing mapped: unlikely on its own.
        EmergencyPoint(
          id: 1,
          kind: EmergencyPointKind.siren,
          latitude: 52.01,
          longitude: 10.0,
        ),
        // About 1.8 km, but mapped to reach two.
        EmergencyPoint(
          id: 2,
          kind: EmergencyPointKind.siren,
          latitude: 52.016,
          longitude: 10.0,
          tags: {'siren:range': '2000'},
        ),
      ],
    );
    expect(search.sirenReachHere, SirenReach.likely);
    // And that is the siren the card names, not the nearer one (#404).
    expect(search.audibleSiren!.siren.id, 2);
    expect(search.audibleSiren!.nearest, isFalse);
  });

  test('where every siren is as far, the nearest is named', () {
    final search = EmergencyPointSearch(
      latitude: 52.0,
      longitude: 10.0,
      checkedAt: DateTime.utc(2026, 10, 8),
      found: const [
        EmergencyPoint(
          id: 2,
          kind: EmergencyPointKind.siren,
          latitude: 52.02,
          longitude: 10.0,
        ),
        EmergencyPoint(
          id: 1,
          kind: EmergencyPointKind.siren,
          latitude: 52.01,
          longitude: 10.0,
        ),
      ],
    );
    expect(search.audibleSiren!.reach, SirenReach.unlikely);
    expect(search.audibleSiren!.siren.id, 1);
    expect(search.audibleSiren!.nearest, isTrue);
  });

  test('a search is kept', () async {
    final search = EmergencyPointSearch(
      latitude: 52.52,
      longitude: 13.405,
      placeName: 'Berlin',
      checkedAt: DateTime.utc(2026, 10, 8),
      found: const [
        EmergencyPoint(
          id: 1,
          kind: EmergencyPointKind.well,
          latitude: 52.521,
          longitude: 13.405,
          tags: {'ref': '199'},
        ),
      ],
    );
    await const EmergencyPointStore().save(search);
    final kept = await const EmergencyPointStore().load();
    expect(kept!.placeName, 'Berlin');
    expect(kept.found.single.kind, EmergencyPointKind.well);
    expect(kept.found.single.ref, '199');
  });

  Future<void> show(WidgetTester tester, EmergencyPointSearch search) async {
    await const EmergencyPointStore().save(search);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          locale: Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: EmergencyPointsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the siren first, then wells and help points', (tester) async {
    await show(
      tester,
      EmergencyPointSearch(
        latitude: 52.0,
        longitude: 10.0,
        placeName: 'Musterstadt',
        checkedAt: DateTime(2026, 10, 8),
        found: const [
          EmergencyPoint(
            id: 1,
            kind: EmergencyPointKind.well,
            latitude: 52.0045,
            longitude: 10.0,
            tags: {'addr:full': 'Corinthstraße 20', 'ref': '8'},
          ),
          EmergencyPoint(
            id: 2,
            kind: EmergencyPointKind.helpPoint,
            latitude: 52.0,
            longitude: 10.02,
            tags: {'name': 'Rathaus'},
          ),
          EmergencyPoint(
            id: 3,
            kind: EmergencyPointKind.siren,
            latitude: 52.003,
            longitude: 10.0,
          ),
        ],
      ),
    );
    expect(find.textContaining('Musterstadt'), findsOneWidget);
    expect(find.text('Sirene in Hörweite?'), findsOneWidget);
    expect(
      find.textContaining('330 m nördlich. Sie ist dort sehr wahrscheinlich'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Notbrunnen · 500 m nördlich'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Notbrunnen · 500 m nördlich'), findsOneWidget);
    expect(find.textContaining('Corinthstraße 20'), findsOneWidget);
    expect(find.textContaining('Nr. 8'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Rathaus · 1,4 km östlich'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rathaus · 1,4 km östlich'), findsOneWidget);
  });

  testWidgets('the card names the siren its answer comes from (#404)', (
    tester,
  ) async {
    await show(
      tester,
      EmergencyPointSearch(
        latitude: 52.0,
        longitude: 10.0,
        placeName: 'Musterstadt',
        checkedAt: DateTime(2026, 10, 8),
        found: const [
          // About 1.1 km, nothing mapped.
          EmergencyPoint(
            id: 1,
            kind: EmergencyPointKind.siren,
            latitude: 52.01,
            longitude: 10.0,
          ),
          // About 1.8 km, mapped to reach two.
          EmergencyPoint(
            id: 2,
            kind: EmergencyPointKind.siren,
            latitude: 52.016,
            longitude: 10.0,
            tags: {'siren:range': '2000'},
          ),
        ],
      ),
    );

    expect(
      find.textContaining(
        'Eine Sirene 1,8 km nördlich ist hier sehr '
        'wahrscheinlich zu hören, auch wenn eine andere näher steht.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Die nächste Sirene'), findsNothing);
    expect(
      find.textContaining('Reichweite laut Eintrag: 2,0 km'),
      findsOneWidget,
    );
  });

  testWidgets('a search kept by position is not called "here" (#404)', (
    tester,
  ) async {
    // Searched from home, opened on holiday: the distances are from home.
    await show(
      tester,
      EmergencyPointSearch(
        latitude: 52.0,
        longitude: 10.0,
        checkedAt: DateTime(2026, 11, 3),
        found: const [],
      ),
    );

    expect(
      find.textContaining('an der gespeicherten Position, Stand'),
      findsOneWidget,
    );
    expect(find.textContaining('hier, Stand'), findsNothing);
  });

  testWidgets('no siren mapped says what that does and does not mean', (
    tester,
  ) async {
    await show(
      tester,
      EmergencyPointSearch(
        latitude: 52.0,
        longitude: 10.0,
        checkedAt: DateTime(2026, 10, 8),
        found: const [],
      ),
    );
    expect(find.textContaining('keine Sirene eingetragen'), findsOneWidget);
    expect(find.textContaining('Warntag'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('kein Notbrunnen eingetragen'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('kein Notbrunnen eingetragen'), findsOneWidget);
  });
}
