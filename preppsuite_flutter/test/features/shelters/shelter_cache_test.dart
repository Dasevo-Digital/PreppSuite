import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/shelters/application/geo_bounds.dart';
import 'package:preppsuite_flutter/features/shelters/application/shelter_cache.dart';
import 'package:preppsuite_flutter/features/shelters/application/shelter_classification.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const bounds = GeoBoundingBox(
    west: 10.50,
    south: 52.20,
    east: 10.60,
    north: 52.30,
  );

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'preserves the classified, dated answer for the same map area',
    () async {
      const shelter = ClassifiedShelter(
        id: 'osm:42',
        name: 'Testschutzraum',
        lat: 52.25,
        lon: 10.55,
        confidence: ShelterConfidence.yellow,
        sourceLabel: 'OpenStreetMap',
        subtitle: 'bunker',
      );
      const cache = ShelterCache();

      await cache.save(bounds, overpass: [shelter]);
      final restored = await cache.load(bounds);

      expect(restored, isNotNull);
      expect(restored!.overpass!.shelters, hasLength(1));
      expect(restored.overpass!.shelters.single.id, shelter.id);
      expect(
        restored.overpass!.shelters.single.confidence,
        ShelterConfidence.yellow,
      );
      expect(restored.overpass!.shelters.single.subtitle, 'bunker');
    },
  );

  group('each directory for itself (#493)', () {
    ClassifiedShelter shelter(String id) => ClassifiedShelter(
      id: id,
      name: id,
      lat: 52.25,
      lon: 10.55,
      confidence: ShelterConfidence.yellow,
      sourceLabel: 'Test',
    );
    int daysAgo(int days) => DateTime.now()
        .toUtc()
        .subtract(Duration(days: days))
        .millisecondsSinceEpoch;
    String stored(String id) =>
        '{"id":"$id","name":"$id","lat":52.25,"lon":10.55,'
        '"confidence":"yellow","source":"Test"}';
    const box = '52.20000:10.50000:52.30000:10.60000';

    test('saving one leaves the other as it was, date and all', () async {
      const cache = ShelterCache();
      await cache.save(
        bounds,
        wwbota: [shelter('wwbota:1')],
        overpass: [shelter('osm:1'), shelter('osm:2')],
      );
      final first = (await cache.load(bounds))!.overpass!;
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await cache.save(bounds, wwbota: const []);

      final entry = (await cache.load(bounds))!;
      expect(entry.wwbota!.shelters, isEmpty);
      expect(entry.overpass!.shelters.map((s) => s.id), ['osm:1', 'osm:2']);
      expect(entry.overpass!.savedAt, first.savedAt);
      expect(entry.wwbota!.savedAt!.isAfter(first.savedAt!), isTrue);

      // Neither answered: nothing to write down.
      await cache.save(bounds);
      expect((await cache.load(bounds))!.overpass!.shelters, hasLength(2));
    });

    test('a list of both from before is split', () async {
      final then = daysAgo(2);
      SharedPreferences.setMockInitialValues({
        'shelterCache.v3':
            '{"$box":{"savedAt":$then,'
            '"shelters":[${stored('wwbota:1')},${stored('osm:1')}]}}',
      });
      final entry = (await const ShelterCache().load(bounds))!;
      expect(entry.wwbota!.shelters.single.id, 'wwbota:1');
      expect(entry.overpass!.shelters.single.id, 'osm:1');
      expect(entry.wwbota!.savedAt!.millisecondsSinceEpoch, then);

      // The answer that comes in replaces its own half only.
      await const ShelterCache().save(bounds, wwbota: const []);
      final after = (await const ShelterCache().load(bounds))!;
      expect(after.wwbota!.shelters, isEmpty);
      expect(after.overpass!.savedAt!.millisecondsSinceEpoch, then);
    });

    test('a directory the old list does not name is unknown', () async {
      SharedPreferences.setMockInitialValues({
        'shelterCache.v3':
            '{"$box":{"savedAt":${daysAgo(2)},'
            '"shelters":[${stored('wwbota:1')}]}}',
      });
      final entry = (await const ShelterCache().load(bounds))!;
      expect(entry.overpass, isNull);
    });

    test('one past its week goes, the other stays', () async {
      SharedPreferences.setMockInitialValues({
        'shelterCache.v3':
            '{"$box":{"savedAt":${daysAgo(1)},"directories":{'
            '"wwbota":{"savedAt":${daysAgo(1)},'
            '"shelters":[${stored('wwbota:1')}]},'
            '"overpass":{"savedAt":${daysAgo(8)},'
            '"shelters":[${stored('osm:1')}]}}}}',
      });
      final entry = (await const ShelterCache().load(bounds))!;
      expect(entry.wwbota, isNotNull);
      expect(entry.overpass, isNull);
    });
  });

  test('does not reuse a different search area', () async {
    const cache = ShelterCache();
    await cache.save(bounds, overpass: const []);

    final otherArea = await cache.load(
      const GeoBoundingBox(
        west: 10.51,
        south: 52.20,
        east: 10.60,
        north: 52.30,
      ),
    );

    expect(otherArea, isNull);
  });

  // The preferences hold every cached area in full (#255).
  group('what is kept', () {
    GeoBoundingBox area(int i) => GeoBoundingBox(
      west: 10 + i / 100,
      south: 52,
      east: 10.1 + i / 100,
      north: 52.1,
    );

    // No key store in these tests, so the one value is plain JSON here.
    Future<int> cachedAreas() async {
      final raw = (await SharedPreferences.getInstance()).getString(
        'shelterCache.v3',
      );
      return raw == null ? 0 : (jsonDecode(raw) as Map).length;
    }

    test('at most ten areas, the newest', () async {
      const cache = ShelterCache();
      for (var i = 0; i < 14; i++) {
        await cache.save(area(i), overpass: const []);
      }

      expect(await cachedAreas(), ShelterCache.maxAreas);
      expect(await cache.load(area(13)), isNotNull);
    });

    test('an area past its week is removed, not only ignored', () async {
      final old = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 8))
          .millisecondsSinceEpoch;
      SharedPreferences.setMockInitialValues({
        'shelterCache.v2.1:2:3:4': '{"savedAt":$old,"shelters":[]}',
        'shelterCache.v2.broken': 'not json',
        // From before bus stops stopped counting as shelters (#338).
        'shelterCache.v1.1:2:3:4': '{"savedAt":$old,"shelters":[]}',
      });

      await const ShelterCache().save(bounds, overpass: const []);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('shelterCache.v2.1:2:3:4'), isFalse);
      expect(prefs.containsKey('shelterCache.v2.broken'), isFalse);
      expect(prefs.containsKey('shelterCache.v1.1:2:3:4'), isFalse);
      expect(await cachedAreas(), 1);
    });

    test('deleting the household takes every area along', () async {
      const cache = ShelterCache();
      await cache.save(area(1), overpass: const []);
      await cache.save(area(2), overpass: const []);
      await (await SharedPreferences.getInstance()).setString('keep', 'me');

      await cache.clear();

      expect(await cachedAreas(), 0);
      expect(
        (await SharedPreferences.getInstance()).getString('keep'),
        'me',
      );
    });
  });

  // Each area was a key of its own, named after the box to a metre, with
  // the answer beside it in the clear (#342).
  group('where somebody looked', () {
    test('names no key', () async {
      const cache = ShelterCache();
      await cache.save(bounds, overpass: const []);
      await cache.save(
        const GeoBoundingBox(west: 9.9, south: 53.5, east: 10.0, north: 53.6),
        overpass: const [],
      );

      expect((await SharedPreferences.getInstance()).getKeys(), {
        'shelterCache.v3',
      });
      expect(await const ShelterCache().load(bounds), isNotNull);
    });

    test(
      'kept in the clear before is taken in, and the old key goes',
      () async {
        final recent = DateTime.now()
            .toUtc()
            .subtract(const Duration(days: 2))
            .millisecondsSinceEpoch;
        SharedPreferences.setMockInitialValues({
          'shelterCache.v2.52.20000:10.50000:52.30000:10.60000':
              '{"savedAt":$recent,"shelters":[{"id":"osm:42",'
              '"name":"Testschutzraum","lat":52.25,"lon":10.55,'
              '"confidence":"yellow","source":"OpenStreetMap"}]}',
        });

        final entry = await const ShelterCache().load(bounds);

        expect(entry!.overpass!.shelters.single.name, 'Testschutzraum');
        expect(entry.overpass!.savedAt!.millisecondsSinceEpoch, recent);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getKeys(), {'shelterCache.v3'});
      },
    );
  });
}
