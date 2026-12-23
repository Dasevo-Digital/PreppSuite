import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/maps/application/continents.dart';
import 'package:preppsuite_flutter/features/maps/application/map_area_download.dart';
import 'package:preppsuite_flutter/features/maps/application/map_download_plan.dart';
import 'package:preppsuite_flutter/features/maps/application/tile_download_limits.dart';
import 'package:preppsuite_flutter/features/maps/application/tile_source.dart';

/// Boxes as Nominatim gives them, so the numbers here are the numbers a
/// user actually gets.
MapArea box(double w, double s, double e, double n) => MapArea(
  minLongitude: w,
  minLatitude: s,
  maxLongitude: e,
  maxLatitude: n,
  maxZoom: 14,
);

final germany = box(5.8663, 47.2701, 15.0419, 55.0992);
final lowerSaxony = box(6.3459, 51.2951, 11.5981, 54.1378);
final hannover = box(9.6044, 52.3049, 9.9186, 52.4543);
final bavaria = box(8.9771, 47.2703, 13.8396, 50.5644);
final munich = box(11.3608, 48.0616, 11.7229, 48.2482);
final cologne = box(6.7725, 50.8304, 7.1620, 51.0850);
final northRhine = box(5.8664, 50.3226, 9.4617, 52.5315);
final berlin = box(13.0883, 52.3382, 13.7612, 52.6755);

void main() {
  group('a single ring', () {
    test('a town reaches the deepest level', () {
      final plan = staggeredPlan(
        rings: [MapDownloadRing(label: 'Hannover', box: hannover)],
      )!;

      // The world base and the town itself.
      expect(plan.steps, hasLength(2));
      expect(plan.maxZoom, 14);
      expect(plan.tileCount, lessThan(1000));
    });

    test('a country on its own has to give up detail', () {
      final plan = staggeredPlan(
        rings: [MapDownloadRing(label: 'Deutschland', box: germany)],
      )!;

      // 319,812 tiles at level 14; this is what fits instead.
      expect(plan.maxZoom, 13);
      expect(plan.tileCount, lessThanOrEqualTo(MapAreaDownloader.tileLimit));
    });
  });

  group('staggered', () {
    // The question this whole feature exists to answer: a country
    // completely offline, with street-level detail where it matters.
    test('a whole country fits once it is staggered', () {
      final plan = staggeredPlan(
        rings: [
          MapDownloadRing(label: 'Deutschland', box: germany),
          MapDownloadRing(label: 'Niedersachsen', box: lowerSaxony),
        ],
      )!;

      expect(plan.steps.map((s) => s.label), [
        'world',
        'Deutschland',
        'Niedersachsen',
      ]);

      // The world comes first and from zoom 0, so a zoomed-out map is
      // never a single tile in an empty window.
      expect(plan.steps.first.area.minZoom, 0);
      expect(plan.steps.first.area.maxZoom, MapArea.worldBaseZoom);

      // No gap between the country and the state.
      expect(
        plan.steps.last.area.minZoom,
        plan.steps[1].area.maxZoom + 1,
      );

      // The innermost ring always reaches the deepest level.
      expect(plan.steps.last.area.maxZoom, 14);

      // Whole-country coverage to zoom 12, Niedersachsen to 14 — an
      // eighth of what the flat download would have been.
      expect(plan.steps[1].area.maxZoom, 12);
      expect(plan.tileCount, lessThanOrEqualTo(MapAreaDownloader.tileLimit));
      expect(germany.tileCount ~/ plan.tileCount, greaterThanOrEqualTo(3));
    });

    // With room for the whole state at full detail, holding a level back
    // for the town would be less map for the same budget.
    test('a ring its neighbour already covers drops out', () {
      final plan = staggeredPlan(
        rings: [
          MapDownloadRing(label: 'Deutschland', box: germany),
          MapDownloadRing(label: 'Niedersachsen', box: lowerSaxony),
          MapDownloadRing(label: 'Hannover', box: hannover),
        ],
      )!;

      expect(plan.steps.map((s) => s.label), [
        'world',
        'Deutschland',
        'Niedersachsen',
      ]);
      expect(plan.steps.last.area.maxZoom, 14);

      // Bands are contiguous and never overlap, which is what makes the
      // tile count a plain sum.
      for (var i = 1; i < plan.steps.length; i++) {
        expect(
          plan.steps[i].area.minZoom,
          plan.steps[i - 1].area.maxZoom + 1,
        );
      }
      expect(plan.tileCount, lessThanOrEqualTo(MapAreaDownloader.tileLimit));
    });

    test('a tight budget still produces a usable plan', () {
      final plan = staggeredPlan(
        rings: [
          MapDownloadRing(label: 'Deutschland', box: germany),
          MapDownloadRing(label: 'Niedersachsen', box: lowerSaxony),
          MapDownloadRing(label: 'Hannover', box: hannover),
        ],
        budget: 20000,
      )!;

      expect(plan.tileCount, lessThanOrEqualTo(20000));
      expect(plan.steps.last.area.maxZoom, 14);
      // The country is still whole, just coarser, and all three rings
      // now earn their place — behind the world base.
      expect(plan.steps, hasLength(4));
      expect(plan.steps.first.area.minZoom, 0);
      for (var i = 1; i < plan.steps.length; i++) {
        expect(plan.steps[i].area.minZoom, plan.steps[i - 1].area.maxZoom + 1);
      }
    });

    test('the world is always in there, and it is cheap', () {
      final plan = staggeredPlan(
        rings: [MapDownloadRing(label: 'Hannover', box: hannover)],
        worldLabel: 'Welt',
      )!;

      final base = plan.steps.first;
      expect(base.label, 'Welt');
      expect(base.area.minZoom, 0);
      expect(base.area.maxZoom, MapArea.worldBaseZoom);
      // The whole planet, not the box of any ring: at zoom 3 one tile
      // spans Barcelona to Warsaw, and a download that only took the
      // tiles its own box touched left that one square floating in grey.
      expect(base.area.minLongitude, -180);
      expect(base.area.maxLongitude, 180);
      // 341 tiles against a budget of a hundred thousand.
      expect(base.tileCount, 341);
    });

    // What "download all of Europe" actually gets you, and at what cost
    // to the rings inside it.
    test('a continent fits as the outermost ring', () {
      final plan = staggeredPlan(
        rings: [
          MapDownloadRing(label: 'Europa', box: Continent.europe.areaAt(14)),
          MapDownloadRing(label: 'Deutschland', box: germany),
          MapDownloadRing(label: 'Niedersachsen', box: lowerSaxony),
        ],
        worldLabel: 'Welt',
      )!;

      expect(plan.steps.map((s) => s.label), [
        'Welt',
        'Europa',
        'Deutschland',
        'Niedersachsen',
      ]);

      // Europe down to zoom 9 — regional roads — and the innermost ring
      // still reaches street level. That is the trade: the country gives
      // up its middle levels to the continent.
      expect(plan.steps[1].area.maxZoom, 9);
      expect(plan.steps.last.area.maxZoom, 14);
      expect(plan.tileCount, lessThanOrEqualTo(MapAreaDownloader.tileLimit));

      // Contiguous, so the tile count stays a plain sum.
      for (var i = 1; i < plan.steps.length; i++) {
        expect(plan.steps[i].area.minZoom, plan.steps[i - 1].area.maxZoom + 1);
      }
    });

    test('nothing fits is an answer, not a crash', () {
      final world = box(-180, -85, 180, 85);
      expect(
        staggeredPlan(
          rings: [
            MapDownloadRing(label: 'Welt', box: world),
            MapDownloadRing(label: 'Welt', box: world),
          ],
          budget: 100,
        ),
        isNull,
      );
    });

    test('every tile is offered once', () {
      final plan = staggeredPlan(
        rings: [
          MapDownloadRing(label: 'Niedersachsen', box: lowerSaxony),
          MapDownloadRing(label: 'Hannover', box: hannover),
        ],
        budget: 3000,
      )!;

      final tiles = plan.tiles().toList();
      expect(tiles, hasLength(plan.tileCount));
      expect(
        tiles.map((t) => '${t.z}/${t.x}/${t.y}').toSet(),
        hasLength(tiles.length),
      );
    });
  });

  // OpenFreeMap's terms of 24 November 2026: at most 3,000 tiles and
  // 50 MB a download (#427). The plan has to fit before anything is
  // asked for, world base included.
  group('within OpenFreeMap\'s limits', () {
    const limits = TileDownloadLimits.openFreeMap;

    MapDownloadRing ring(String label, MapArea box) =>
        MapDownloadRing(label: label, box: box);

    final choices = {
      'Köln': [ring('Köln', cologne)],
      'Köln, ganzes Land': [
        ring('Deutschland', germany),
        ring('Nordrhein-Westfalen', northRhine),
        ring('Köln', cologne),
      ],
      'Hannover': [ring('Hannover', hannover)],
      'Hannover mit Niedersachsen': [
        ring('Niedersachsen', lowerSaxony),
        ring('Hannover', hannover),
      ],
      'Hannover, ganzes Land': [
        ring('Deutschland', germany),
        ring('Niedersachsen', lowerSaxony),
        ring('Hannover', hannover),
      ],
      'Hannover, ganzer Kontinent': [
        ring('Europa', Continent.europe.areaAt(14)),
        ring('Deutschland', germany),
        ring('Niedersachsen', lowerSaxony),
        ring('Hannover', hannover),
      ],
      'München mit Bayern': [ring('Bayern', bavaria), ring('München', munich)],
      'Niedersachsen': [ring('Niedersachsen', lowerSaxony)],
      'Bayern': [ring('Bayern', bavaria)],
      'Berlin': [ring('Berlin', berlin)],
      'Berlin, ganzes Land': [
        ring('Deutschland', germany),
        ring('Berlin', berlin),
      ],
      'Deutschland': [ring('Deutschland', germany)],
    };

    for (final MapEntry(key: name, value: rings) in choices.entries) {
      test('$name never exceeds 3,000 tiles or the estimated 50 MB', () {
        final plan = staggeredPlan(rings: rings, limits: limits)!;

        expect(
          plan.tileCount,
          lessThanOrEqualTo(OpenFreeMapTerms.tilesPerDownload),
        );
        expect(
          plan.estimatedBytes,
          lessThanOrEqualTo(OpenFreeMapTerms.bytesPerDownload),
        );
        // Still whole when zoomed out, and still about the place.
        expect(plan.steps.first.area.coversWholeWorld, isTrue);
        expect(plan.steps.first.area.maxZoom, limits.worldBase);
        expect(plan.steps.last.label, rings.last.label);
        expect(plan.minLongitude, rings.first.box.minLongitude);
        for (var i = 1; i < plan.steps.length; i++) {
          expect(
            plan.steps[i].area.minZoom,
            plan.steps[i - 1].area.maxZoom + 1,
          );
        }
      });
    }

    // What 3.1.0 planned for Köln: the world to level 4, the city to 14,
    // and 45 kB a tile. It said 41 MB and came to 58 (#503).
    test('the plan that ran into the limit is seen to be over it', () {
      final before = staggeredPlan(rings: choices['Köln']!, budget: 1111)!;

      expect(before.steps.first.area.maxZoom, 4);
      expect(before.maxZoom, 14);
      expect(before.tileCount * 45000, lessThan(limits.bytes!));
      expect(before.estimatedBytes, greaterThan(limits.bytes!));
    });

    // Fetched on 23 December 2026: 526 tiles, 37,015,731 bytes.
    test('Köln reaches full detail, and its size is about right', () {
      final plan = staggeredPlan(rings: choices['Köln']!, limits: limits)!;

      expect(plan.maxZoom, 14);
      expect(plan.tileCount, 526);
      expect(plan.estimatedBytes, inInclusiveRange(37015731, 42000000));
    });

    test('a town keeps its full detail; the state around it gives up '
        'levels', () {
      final plan = staggeredPlan(
        rings: choices['Hannover mit Niedersachsen']!,
        limits: limits,
      )!;

      expect(plan.steps.map((s) => s.label), [
        'world',
        'Niedersachsen',
        'Hannover',
      ]);
      expect(plan.steps.last.area.maxZoom, 14);
      expect(plan.steps[1].area.maxZoom, inInclusiveRange(9, 11));
    });

    test('a state on its own goes to level 10', () {
      for (final name in ['Niedersachsen', 'Bayern']) {
        final plan = staggeredPlan(rings: choices[name]!, limits: limits)!;
        expect(plan.maxZoom, 10, reason: name);
      }
    });

    // The state one level deeper left the country two tiles at level 4.
    test('the country around a large city stays a map of the country', () {
      final plan = staggeredPlan(
        rings: choices['Köln, ganzes Land']!,
        limits: limits,
      )!;

      expect(plan.steps.map((s) => s.label), [
        'world',
        'Deutschland',
        'Nordrhein-Westfalen',
        'Köln',
      ]);
      expect(plan.steps[1].area.maxZoom, greaterThanOrEqualTo(6));
      expect(plan.maxZoom, 14);
    });

    // Berlin at zoom 14 alone is more than the limits hold beside the
    // world, so the innermost ring could not reach 14 under any cut, and
    // there was no plan at all.
    test('a city too large for full detail inside its country gives up a '
        'level rather than the plan', () {
      final plan = staggeredPlan(
        rings: choices['Berlin, ganzes Land']!,
        limits: limits,
      );

      expect(plan, isNotNull);
      expect(plan!.steps.map((s) => s.label), [
        'world',
        'Deutschland',
        'Berlin',
      ]);
      expect(plan.steps.last.area.maxZoom, 13);

      // With the user's own key the same choice reaches street level.
      final ownKey = staggeredPlan(rings: choices['Berlin, ganzes Land']!)!;
      expect(ownKey.steps.last.area.maxZoom, 14);
    });

    test('the user\'s own key plans as before: the world to level 4, and '
        'tiles counted, not bytes', () {
      final ownKey = MapTileProvider.mapTiler.downloadLimits;
      for (final rings in choices.values) {
        final plan = staggeredPlan(rings: rings, limits: ownKey)!;
        final before = staggeredPlan(rings: rings)!;
        expect(plan.toJson(), before.toJson());
        expect(plan.steps.first.area.maxZoom, 4);
      }
    });
  });

  group('what a download is reckoned to weigh', () {
    test('a tile of the world weighs what it weighs, not an average', () {
      // Measured on 23 December 2026: 7.5 MB for levels 0 to 2 and some
      // 29 MB to level 4, where 45 kB a tile made 0.9 and 15.
      expect(
        MapArea.world(to: 2).estimatedBytes,
        inInclusiveRange(7500000, 9000000),
      );
      expect(
        MapArea.world().estimatedBytes,
        inInclusiveRange(29000000, 34000000),
      );
    });

    test('a town is full, a state has land between its towns', () {
      int perTile(MapArea area, int zoom) =>
          area.band(zoom, zoom).estimatedBytes ~/
          area.band(zoom, zoom).tileCount;

      for (var zoom = 9; zoom <= 14; zoom++) {
        expect(
          perTile(cologne, zoom),
          greaterThan(perTile(lowerSaxony, zoom)),
          reason: 'level $zoom',
        );
        expect(perTile(berlin, zoom), perTile(cologne, zoom));
      }
    });

    test('a larger area is never reckoned lighter than one inside it', () {
      var before = 0;
      for (var step = 1; step <= 60; step++) {
        final half = step * 0.03;
        final area = box(9 - half, 52 - half, 9 + half, 52 + half);
        expect(area.estimatedBytes, greaterThanOrEqualTo(before));
        before = area.estimatedBytes;
      }
    });

    test('the area on the screen is held to the bytes as well', () {
      // Köln and what is around it, which the tile limit alone would let
      // through at level 14.
      final around = box(6.55, 50.7, 7.35, 51.2);
      const limits = TileDownloadLimits.openFreeMap;
      expect(around.tileCount, lessThan(limits.tiles));
      expect(around.estimatedBytes, greaterThan(limits.bytes!));

      final deepest = deepestDetailWithin(around, limits: limits)!;
      expect(deepest, 13);
      expect(
        around.withDetail(deepest).estimatedBytes,
        lessThanOrEqualTo(limits.bytes!),
      );
    });
  });

  test('a plan cut to a level loses what lies deeper', () {
    final plan = staggeredPlan(
      rings: [
        MapDownloadRing(label: 'Niedersachsen', box: lowerSaxony),
        MapDownloadRing(label: 'Hannover', box: hannover),
      ],
      limits: TileDownloadLimits.openFreeMap,
    )!;
    final state = plan.steps[1].area.maxZoom;

    expect(plan.to(14).toJson(), plan.toJson());
    expect(plan.to(13).steps, hasLength(3));
    expect(plan.to(13).maxZoom, 13);
    final without = plan.to(state);
    expect(without.steps.map((s) => s.label), ['world', 'Niedersachsen']);
    expect(without.minLongitude, lowerSaxony.minLongitude);
  });
}
