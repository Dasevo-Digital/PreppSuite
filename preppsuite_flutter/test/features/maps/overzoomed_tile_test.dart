import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/maps/application/overzoomed_tile.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_tile_provider.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart' hide VectorTileLayer;
import 'package:vector_tile/vector_tile.dart';
import 'package:vector_tile/raw/raw_vector_tile.dart' as raw;

import 'pmtiles_fixture.dart';

/// A tile the archive does not hold is drawn from the nearest level above
/// it (#503). The renderer does that only past the archive's deepest
/// level; in between, a missing tile came out as empty background, which
/// is why the whole world was fetched to level 4 for every map.
void main() {
  int zigzag(int value) => (value << 1) ^ (value >> 63);

  /// One layer of points and one line, in a tile of 4096 units.
  Uint8List tileWith({
    Map<String, (int, int)> points = const {},
    Map<String, List<(int, int)>> lines = const {},
    int extent = 4096,
  }) {
    final names = [...points.keys, ...lines.keys];
    List<int> geometry(List<(int, int)> path) {
      final out = <int>[(1 << 3) | 1];
      var (x, y) = (0, 0);
      for (final (i, (px, py)) in path.indexed) {
        if (i == 1) out.add(((path.length - 1) << 3) | 2);
        out
          ..add(zigzag(px - x))
          ..add(zigzag(py - y));
        (x, y) = (px, py);
      }
      return out;
    }

    return raw.VectorTile(
      layers: [
        raw.VectorTile_Layer(
          name: 'place',
          version: 2,
          extent: extent,
          keys: ['name'],
          values: [
            for (final name in names) raw.VectorTile_Value(stringValue: name),
          ],
          features: [
            for (final (i, point) in points.values.indexed)
              raw.VectorTile_Feature(
                type: raw.VectorTile_GeomType.POINT,
                tags: [0, i],
                geometry: geometry([point]),
              ),
            for (final (i, line) in lines.values.indexed)
              raw.VectorTile_Feature(
                type: raw.VectorTile_GeomType.LINESTRING,
                tags: [0, points.length + i],
                geometry: geometry(line),
              ),
          ],
        ),
      ],
    ).writeToBuffer();
  }

  Future<PmTilesVectorTileProvider> provider(
    Map<(int, int, int), List<int>> tiles, {
    int maxZoom = 6,
  }) async {
    final dir = Directory.systemTemp.createTempSync('overzoom');
    final file = File('${dir.path}/map.pmtiles')
      ..writeAsBytesSync(buildBinaryArchive(maxZoom: maxZoom, tiles: tiles));
    final archive = await PmTilesArchive.open(
      await FileByteRangeSource.open(file),
    );
    addTearDown(() async {
      await archive.close();
      dir.deleteSync(recursive: true);
    });
    return PmTilesVectorTileProvider(archive);
  }

  VectorTileLayer only(Uint8List bytes) =>
      VectorTile.fromBytes(bytes: bytes).layers.single;

  test('a missing tile is its part of the tile above', () async {
    // Level 2 is there and level 4 is not. Tile 4/9/5 is column 1, row 1
    // of the sixteen under 2/2/1: units 1024 to 2048 both ways.
    final map = await provider({
      (2, 2, 1): tileWith(
        points: {'inside': (1100, 1500), 'far away': (3900, 3900)},
        lines: {
          'through': [(0, 1200), (4096, 1600)],
        },
      ),
    });

    final layer = only(await map.provide(TileIdentity(4, 9, 5)));

    // A quarter of the units across, so everything is drawn four times
    // the size.
    expect(layer.extent, 1024);
    expect(layer.features, hasLength(2));
    final point = layer.features[0].decodeGeometry()! as GeometryPoint;
    expect(point.coordinates, [1100 - 1024, 1500 - 1024]);
    final line = layer.features[1].decodeGeometry()! as GeometryLineString;
    expect(line.coordinates, [
      [-1024, 1200 - 1024],
      [4096 - 1024, 1600 - 1024],
    ]);
  });

  test('what it says about itself comes along, and nothing more', () async {
    final map = await provider({
      (2, 2, 1): tileWith(
        points: {'far away': (3900, 3900), 'inside': (1100, 1500)},
        lines: {
          'elsewhere': [(3000, 3000), (3100, 3100)],
        },
      ),
    });

    final layer = only(await map.provide(TileIdentity(4, 9, 5)));

    final feature = layer.features.single;
    expect(feature.decodeProperties()['name']!.stringValue, 'inside');
    // The names of what stayed behind are not carried into every part.
    expect(
      layer.values.map((value) => value.stringValue),
      isNot(
        contains('far away'),
      ),
    );
    expect(layer.values, hasLength(2));
  });

  test('a feature that crosses the edge is on both sides of it', () async {
    final map = await provider({
      (0, 0, 0): tileWith(
        lines: {
          'river': [(1000, 1000), (3000, 1000)],
        },
      ),
    });

    final west = only(await map.provide(TileIdentity(1, 0, 0)));
    final east = only(await map.provide(TileIdentity(1, 1, 0)));
    expect(west.extent, 2048);
    expect(
      (west.features.single.decodeGeometry()! as GeometryLineString)
          .coordinates,
      [
        [1000, 1000],
        [3000, 1000],
      ],
    );
    expect(
      (east.features.single.decodeGeometry()! as GeometryLineString)
          .coordinates,
      [
        [-1048, 1000],
        [952, 1000],
      ],
    );
  });

  test('the nearest level above is the one that is taken', () async {
    final map = await provider({
      (1, 1, 0): tileWith(points: {'coarse': (2000, 3000)}),
      (3, 4, 2): tileWith(points: {'finer': (2100, 2100)}),
    });

    final layer = only(await map.provide(TileIdentity(4, 9, 5)));
    expect(layer.extent, 2048);
    expect(layer.values.single.stringValue, 'finer');
  });

  test('a tile that is there is handed over as it is', () async {
    final tile = tileWith(points: {'here': (10, 10)});
    final map = await provider({
      (3, 4, 2): tileWith(points: {'above': (2100, 2100)}),
      (4, 9, 5): tile,
    });

    expect(await map.provide(TileIdentity(4, 9, 5)), tile);
  });

  test('a part with nothing in it is an empty tile, not a miss', () async {
    final map = await provider({
      (3, 4, 2): tileWith(points: {'above': (100, 100)}),
    });

    final part = await map.provide(TileIdentity(4, 9, 5));
    expect(VectorTile.fromBytes(bytes: part).layers, isEmpty);
  });

  test('three levels up is as far as it looks', () async {
    final map = await provider({
      (2, 2, 1): tileWith(points: {'inside': (2000, 2000)}),
    });

    expect(await map.provide(TileIdentity(5, 19, 11)), isNotEmpty);
    await expectLater(
      map.provide(TileIdentity(6, 39, 23)),
      throwsA(
        isA<ProviderException>().having((e) => e.statusCode, 'status', 404),
      ),
    );
  });

  test('a tile above that is not one is damage, not a crash', () async {
    final map = await provider({
      (3, 4, 2): [0x1a, 0xff, 0xff, 0x03, 0x01],
    });

    await expectLater(
      map.provide(TileIdentity(4, 9, 5)),
      throwsA(
        isA<ProviderException>()
            .having((e) => e.statusCode, 'status', 422)
            .having((e) => e.retryable, 'retryable', Retryable.none),
      ),
    );
  });

  test('a whole tile comes apart into parts that are the whole', () {
    final random = math.Random(7);
    final points = {
      for (var i = 0; i < 200; i++)
        'p$i': (random.nextInt(4096), random.nextInt(4096)),
    };
    final parent = tileWith(points: points);

    final seen = <String, (int, int)>{};
    for (var column = 0; column < 4; column++) {
      for (var row = 0; row < 4; row++) {
        final part = overzoomedTile(
          parent,
          levels: 2,
          column: column,
          row: row,
        )!;
        for (final feature in only(part).features) {
          final [x, y] =
              (feature.decodeGeometry()! as GeometryPoint).coordinates;
          if (x < 0 || y < 0 || x >= 1024 || y >= 1024) continue;
          seen[feature.decodeProperties()['name']!.stringValue!] = (
            x.toInt() + column * 1024,
            y.toInt() + row * 1024,
          );
        }
      }
    }
    expect(seen, points);
  });
}
