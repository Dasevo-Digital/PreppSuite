import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:preppsuite_flutter/core/bounded_input.dart';
import 'package:preppsuite_flutter/features/emergency_points/application/emergency_points.dart';
import 'package:preppsuite_flutter/features/emergency_points/application/official_registers.dart';
import 'package:preppsuite_flutter/features/first_aid/application/defibrillators.dart'
    show distanceMetres;

/// The official registers of Switzerland and Norway (#530): reading what
/// the authorities answer, refusing what is not it, and keeping it.
void main() {
  const swiss = OfficialRegister.swissMeetingPoints;
  const norwegian = OfficialRegister.norwegianShelters;

  group('LV95 becomes WGS84', () {
    // What swisstopo's own service (REFRAME, lv95towgs84) answers for these
    // coordinates, asked on 27 December 2026: the projection's origin, the
    // corners of the country, Zurich and Schaffhausen.
    const reference = [
      (2600000.0, 1200000.0, 46.951082877, 7.438632495),
      (2700000.0, 1100000.0, 46.044130339, 8.730497076),
      (2486551.0, 1077415.0, 45.838854840, 5.978533731),
      (2830371.0, 1167000.0, 46.614505458, 10.446708186),
      (2683141.0, 1247100.0, 47.369495512, 8.539390063),
      (2693345.0, 1283219.0, 47.692934907, 8.682044673),
    ];

    for (final (east, north, latitude, longitude) in reference) {
      test('$east / $north', () {
        final at = wgs84FromLv95(east, north)!;
        expect(
          distanceMetres(at.latitude, at.longitude, latitude, longitude),
          lessThan(6),
        );
      });
    }

    test('coordinates of another system are refused', () {
      // The older LV03 lacks the leading 2 and 1, WGS84 is far smaller.
      expect(wgs84FromLv95(600000, 200000), isNull);
      expect(wgs84FromLv95(7.44, 46.95), isNull);
    });
  });

  group('the Swiss register', () {
    test('names, addresses and remarks', () {
      final read = parseOfficialRegister(
        swiss,
        _swiss([
          _aarau,
          _swissPoint(
            id: 'BS-0001',
            east: 2611000,
            north: 1267000,
            street: 'Rebgasse',
            number: null,
            town: 'Basel',
            postcode: 4058,
            remark: 'Der Notfalltreffpunkt befindet sich bei der Rebgasse',
          ),
          for (var i = 0; i < 2; i++)
            _swissPoint(
              id: 'GE-000$i',
              east: 2500000,
              north: 1118000 + i * 500,
              remark: 'Staatsvertrag',
            ),
        ]),
      );

      final [aarau, basel, geneva, _] = read.places;
      expect(aarau.id, 'AG-0001');
      expect(aarau.name, 'Busgarage BBA');
      expect(aarau.address, 'Neumattstrasse 20, 5000 Aarau');
      expect(aarau.latitude, closeTo(47.4004, 0.001));
      expect(aarau.longitude, closeTo(8.0653, 0.001));
      expect(aarau.note, isNull);

      expect(basel.name, isNull);
      expect(basel.address, 'Rebgasse, 4058 Basel');
      expect(
        basel.note,
        'Der Notfalltreffpunkt befindet sich bei der Rebgasse',
      );
      // The same remark at two points is the canton's bookkeeping.
      expect(geneva.note, isNull);
    });

    test('a place abroad is dropped, and too many of them drop the rest', () {
      final abroad = _swissPoint(id: 'X', east: 2880000, north: 1390000);
      final read = parseOfficialRegister(
        swiss,
        _swiss([for (var i = 0; i < 19; i++) _aarau, abroad]),
      );
      expect(read.places, hasLength(19));

      expect(
        () => parseOfficialRegister(swiss, _swiss([_aarau, abroad])),
        throwsFormatException,
      );
    });

    test('an answer that is not the register is refused', () {
      for (final answer in [
        '<html>Wartung</html>',
        '{}',
        '[]',
        '{"features": []}',
        '{"features": [{"properties": {"ntp-id": "1"}}]}',
        _text(_swiss([_aarau])).substring(0, 200),
      ]) {
        expect(
          () => parseOfficialRegister(swiss, utf8.encode(answer)),
          throwsFormatException,
          reason: answer,
        );
      }
    });

    test('more entries than any country has are refused', () {
      final flood = utf8.encode(
        '{"features": [${List.filled(officialRegisterMaxEntries + 1, '1').join(',')}]}',
      );
      expect(
        () => parseOfficialRegister(swiss, flood),
        throwsA(isA<InputTooLarge>()),
      );
    });
  });

  group('the Norwegian register', () {
    test('addresses and room', () {
      final read = parseOfficialRegister(
        norwegian,
        _norwegian([
          _norwegianPoint(
            id: 'TR-1',
            position: [30.041139, 69.727791],
            capacity: 150,
            address: 'Dr. Wessels gate 7',
          ),
          _norwegianPoint(
            id: 'TR-2',
            position: [10.739, 59.913],
            capacity: 0,
            address: 'Storgata 1 (off)',
          ),
          // As the service's own description has it.
          _norwegianPoint(
            id: 'TR-3',
            position: [10.74, 59.914],
            capacity: '195',
            address: null,
          ),
        ]),
      );

      final [kirkenes, oslo, third] = read.places;
      expect(kirkenes.id, 'TR-1');
      expect(kirkenes.address, 'Dr. Wessels gate 7');
      expect(kirkenes.capacity, 150);
      expect(kirkenes.latitude, 69.727791);
      expect(kirkenes.longitude, 30.041139);
      // "0 places" means the register does not know, not that nobody fits.
      expect(oslo.capacity, isNull);
      expect(oslo.address, 'Storgata 1');
      expect(third.capacity, 195);
      expect(third.address, isNull);
      // The service names no date; the list is as of the day it is fetched.
      expect(read.publishedAt, isNull);
    });

    test('swapped coordinates are refused rather than drawn in the sea', () {
      expect(
        () => parseOfficialRegister(
          norwegian,
          _norwegian([
            _norwegianPoint(id: 'a', position: [59.913, 10.739]),
          ]),
        ),
        throwsFormatException,
      );
    });

    test('an answer that is not the register is refused', () {
      final whole = _text(
        _norwegian([
          _norwegianPoint(id: 'a', position: [10.739, 59.913]),
        ]),
      );
      for (final answer in [
        '',
        'Service Unavailable',
        '{"detail":"Not Found"}',
        '{"type":"FeatureCollection","features":[]}',
        // What the service before this one says now.
        '<ows:ExceptionReport xmlns:ows="o"/>',
        // Cut off in the middle.
        whole.substring(0, whole.length - 30),
      ]) {
        expect(
          () => parseOfficialRegister(norwegian, utf8.encode(answer)),
          throwsFormatException,
          reason: answer,
        );
      }
    });
  });

  group('asking', () {
    test('the address names the country and nothing else', () async {
      final asked = <http.BaseRequest>[];
      final list = await fetchOfficialRegister(
        swiss,
        httpClient: MockClient((request) async {
          asked.add(request);
          return http.Response.bytes(
            _swiss([_aarau]),
            200,
            headers: {'last-modified': 'Tue, 15 Dec 2026 23:00:32 GMT'},
          );
        }),
      );
      expect(asked.single.url.toString(), swiss.address);
      expect(asked.single.method, 'GET');
      expect(list.places, hasLength(1));
      expect(list.publishedAt, DateTime.utc(2026, 12, 15, 23, 0, 32));
      expect(list.asOf, list.publishedAt);
    });

    test('an error status and an oversized answer bring nothing', () async {
      await expectLater(
        fetchOfficialRegister(
          swiss,
          httpClient: MockClient((_) async => http.Response('', 503)),
        ),
        throwsA(isA<http.ClientException>()),
      );
      await expectLater(
        fetchOfficialRegister(
          swiss,
          httpClient: MockClient(
            (_) async => http.Response.bytes(
              Uint8List(officialRegisterMaxBytes + 1),
              200,
            ),
          ),
        ),
        throwsA(isA<InputTooLarge>()),
      );
    });
  });

  group('where a register is offered', () {
    test('to a household in the country, or for a place in it', () {
      expect(swiss.offeredTo(household: 'CH'), isTrue);
      expect(swiss.offeredTo(household: 'DE'), isFalse);
      expect(swiss.offeredTo(household: null), isFalse);
      // Bern, Vaduz, Oslo.
      expect(
        swiss.offeredTo(household: 'DE', places: [(46.948, 7.447)]),
        isTrue,
      );
      expect(
        swiss.offeredTo(household: 'AT', places: [(47.141, 9.521)]),
        isTrue,
      );
      expect(
        norwegian.offeredTo(household: 'DE', places: [(59.913, 10.739)]),
        isTrue,
      );
    });

    test('the outlines follow the borders', () {
      for (final (name, latitude, longitude) in [
        ('Genf', 46.204, 6.143),
        ('Chiasso', 45.832, 9.031),
        ('Schaffhausen', 47.697, 8.635),
        ('Samnaun', 46.940, 10.360),
      ]) {
        expect(swiss.covers(latitude, longitude), isTrue, reason: name);
      }
      for (final (name, latitude, longitude) in [
        ('Freiburg', 47.996, 7.849),
        ('Singen', 47.763, 8.839),
        ('Bregenz', 47.503, 9.747),
        ('Como', 45.810, 9.085),
        ('Mulhouse', 47.750, 7.335),
      ]) {
        expect(swiss.covers(latitude, longitude), isFalse, reason: name);
      }
      for (final (name, latitude, longitude) in [
        ('Kirkenes', 69.727, 30.045),
        ('Vardø', 70.370, 31.100),
        ('Røst', 67.520, 12.100),
        ('Bergen', 60.390, 5.320),
        ('Røros', 62.570, 11.380),
      ]) {
        expect(norwegian.covers(latitude, longitude), isTrue, reason: name);
      }
      for (final (name, latitude, longitude) in [
        ('Göteborg', 57.700, 11.970),
        ('Karlstad', 59.380, 13.500),
        ('Kiruna', 67.856, 20.225),
        ('Murmansk', 68.970, 33.080),
        ('Skagen', 57.720, 10.580),
      ]) {
        expect(norwegian.covers(latitude, longitude), isFalse, reason: name);
      }
    });
  });

  group('one place in both sources', () {
    OfficialPlace official(String id, double latitude) =>
        OfficialPlace(id: id, latitude: latitude, longitude: 8.0, name: id);
    EmergencyPoint mapped(
      int id,
      double latitude, {
      EmergencyPointKind kind = EmergencyPointKind.helpPoint,
    }) => EmergencyPoint(
      id: id,
      kind: kind,
      latitude: latitude,
      longitude: 8.0,
      tags: {'name': 'osm $id'},
    );
    OfficialList list(List<OfficialPlace> places) =>
        OfficialList(places: places, fetchedAt: DateTime.utc(2026, 12, 27));

    test('appears once, as the authority names it, nearest first', () {
      final found = nearestHelpPlaces(
        latitude: 47,
        longitude: 8,
        official: list([official('far', 47.02), official('near', 47.005)]),
        mapped: [
          // 55 metres from "near": the same building.
          mapped(1, 47.0055),
          // 220 metres from it: another one.
          mapped(2, 47.007),
          mapped(3, 47.0051, kind: EmergencyPointKind.well),
        ],
      );
      expect(found.map((p) => p.name), ['near', 'osm 2', 'far']);
      expect(found.first.official, isNotNull);
      expect(found.first.mapped, isNull);
    });

    test('nothing beyond the radius, and no more than the search keeps', () {
      final found = nearestHelpPlaces(
        latitude: 47,
        longitude: 8,
        official: list([
          for (var i = 0; i < 30; i++) official('$i', 47 + i * 0.002),
          official('beyond', 47.2),
        ]),
        mapped: const [],
      );
      expect(found, hasLength(EmergencyPointKind.helpPoint.kept));
      expect(found.first.name, '0');

      expect(
        nearestHelpPlaces(
          latitude: 47,
          longitude: 8,
          official: list([official('beyond', 47.2)]),
          mapped: const [],
        ),
        isEmpty,
      );
    });

    test('without a register the search stays as it was', () {
      final found = nearestHelpPlaces(
        latitude: 47,
        longitude: 8,
        official: null,
        mapped: [mapped(1, 47.01), mapped(2, 47.002)],
      );
      expect(found.map((p) => p.mapped!.id), [2, 1]);
    });
  });

  group('keeping', () {
    late Directory dir;
    late OfficialRegisterStore store;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('official-registers');
      store = OfficialRegisterStore(directory: () async => dir);
    });
    tearDown(() => dir.deleteSync(recursive: true));

    final kept = OfficialList(
      fetchedAt: DateTime.utc(2026, 12, 27, 8),
      publishedAt: DateTime.utc(2026, 12, 15),
      places: const [
        OfficialPlace(
          id: 'AG-0001',
          latitude: 47.4,
          longitude: 8.06,
          name: 'Busgarage',
          address: 'Neumattstrasse 20',
          note: 'von hinten',
          capacity: 12,
        ),
        OfficialPlace(id: 'AG-0002', latitude: 47.5, longitude: 8.1),
      ],
    );

    ProviderContainer container(
      Future<OfficialList> Function(OfficialRegister) fetch,
    ) {
      final container = ProviderContainer(
        overrides: [
          officialRegisterStoreProvider.overrideWithValue(store),
          officialRegisterFetcherProvider.overrideWithValue(fetch),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('a list comes back as it was, each register on its own', () async {
      await store.save(swiss, kept);
      final again = await store.load(swiss);
      expect(again!.fetchedAt, kept.fetchedAt);
      expect(again.publishedAt, kept.publishedAt);
      expect(
        again.places.map((p) => p.toJson()),
        kept.places.map((p) => p.toJson()),
      );
      expect(await store.load(norwegian), isNull);

      await store.clear(swiss);
      expect(await store.load(swiss), isNull);
      expect(dir.listSync(), isEmpty);
    });

    test('a file that does not read counts as none', () async {
      await store.save(swiss, kept);
      (dir.listSync().single as File).writeAsBytesSync([1, 2, 3]);
      expect(await store.load(swiss), isNull);
    });

    test('nothing is fetched until it is asked for', () async {
      var fetched = 0;
      final c = container((_) async {
        fetched++;
        return kept;
      });
      expect(
        (await c.read(officialRegisterProvider(swiss).future)).kept,
        isNull,
      );
      expect(fetched, 0);

      await c.read(officialRegisterProvider(swiss).notifier).fetch();
      expect(fetched, 1);
      expect(c.read(officialRegisterProvider(swiss)).value!.kept, kept);
      expect((await store.load(swiss))!.places, hasLength(2));
    });

    test('a failed fetch leaves the list from before', () async {
      await store.save(swiss, kept);
      final c = container((_) async => throw const FormatException('no'));
      await c.read(officialRegisterProvider(swiss).notifier).fetch();
      final state = c.read(officialRegisterProvider(swiss)).value!;
      expect(state.error, isFormatException);
      expect(state.fetching, isFalse);
      expect(state.kept!.places, hasLength(2));
      expect((await store.load(swiss))!.places, hasLength(2));
    });

    test(
      'a first page alone does not take the place of the whole (#553)',
      () async {
        OfficialList of(int entries) => OfficialList(
          fetchedAt: DateTime.utc(2026, 12, 30),
          places: [
            for (var i = 0; i < entries; i++)
              OfficialPlace(id: '$i', latitude: 60, longitude: 10),
          ],
        );
        await store.save(norwegian, of(554));
        var answer = of(100);
        final c = container((_) async => answer);
        final notifier = c.read(officialRegisterProvider(norwegian).notifier);
        OfficialRegisterState state() =>
            c.read(officialRegisterProvider(norwegian)).value!;

        await notifier.fetch();
        expect(state().error, isFormatException);
        expect(state().kept!.places, hasLength(554));
        expect((await store.load(norwegian))!.places, hasLength(554));

        // A few less are a change like any other.
        answer = of(520);
        await notifier.fetch();
        expect(state().error, isNull);
        expect((await store.load(norwegian))!.places, hasLength(520));

        // And one that is really that short is taken once the old is removed.
        answer = of(100);
        await notifier.forget();
        await notifier.fetch();
        expect((await store.load(norwegian))!.places, hasLength(100));
      },
    );

    test('a list removed while it is fetched does not come back', () async {
      final answer = Completer<OfficialList>();
      final c = container((_) => answer.future);
      final notifier = c.read(officialRegisterProvider(swiss).notifier);
      final fetching = notifier.fetch();
      await pumpEventQueue();
      expect(c.read(officialRegisterProvider(swiss)).value!.fetching, isTrue);
      await notifier.forget();
      answer.complete(kept);
      await fetching;
      expect(c.read(officialRegisterProvider(swiss)).value!.kept, isNull);
      expect(await store.load(swiss), isNull);
    });
  });
}

String _text(Uint8List bytes) => utf8.decode(bytes);

/// A row as the file has it.
final _aarau = _swissPoint(
  id: 'AG-0001',
  east: 2647352,
  north: 1250156,
  building: 'Busgarage BBA',
  street: 'Neumattstrasse',
  number: '20',
  postcode: 5000,
  town: 'Aarau',
);

Map<String, Object?> _swissPoint({
  required String id,
  required double east,
  required double north,
  String? building,
  String? street,
  String? number,
  int? postcode,
  String? town,
  String? remark,
}) => {
  'type': 'Feature',
  'properties': {
    'ntp-id': id,
    'gebbezeichnung': building,
    'strasse': street,
    'nummer': number,
    'plz': postcode,
    'ort': town,
    'bemerkungen': remark,
  },
  'geometry': {
    'type': 'Point',
    'coordinates': [east, north],
  },
};

Uint8List _swiss(List<Map<String, Object?>> features) => utf8.encode(
  jsonEncode({'type': 'FeatureCollection', 'features': features}),
);

Map<String, Object?> _norwegianPoint({
  required String id,
  required List<double> position,
  Object? capacity = 100,
  String? address = 'Storgata 1',
}) => {
  'geometry': {'type': 'Point', 'coordinates': position},
  'properties': {'Id': id, 'StreetAddress': address, 'Capacity': capacity},
  'type': 'Feature',
};

/// The answer as the service gives it: no name, no date, WGS84.
Uint8List _norwegian(List<Map<String, Object?>> features) => utf8.encode(
  jsonEncode({'type': 'FeatureCollection', 'features': features}),
);
