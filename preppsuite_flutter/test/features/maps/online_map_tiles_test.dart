import 'dart:io';
import 'dart:ui' show Brightness;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:preppsuite_flutter/core/app_user_agent.dart';
import 'package:preppsuite_flutter/features/maps/application/offline_map_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/online_map_tiles.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

import 'online_tiles_fixture.dart';

/// The online map comes from OpenFreeMap, not from OpenStreetMap's own
/// tile servers (#424).
///
/// The OSMF's tile usage policy counts an app handed out to the public as
/// heavy use, may block it without notice and forbids offline
/// prefetching; OpenFreeMap allows all of it, needs no key, and is where
/// the offline map comes from already.
void main() {
  group('the source', () {
    test('no code in the app asks OpenStreetMap\'s tile servers', () {
      final offenders = [
        for (final file in Directory('lib').listSync(recursive: true))
          if (file is File &&
              file.path.endsWith('.dart') &&
              RegExp(
                r'tile\.openstreetmap\.org|tile\.osm\.org',
              ).hasMatch(file.readAsStringSync()))
            file.path,
      ];

      expect(offenders, isEmpty);
    });

    test('tiles come from the address OpenFreeMap\'s description names, '
        'and say who is asking', () async {
      final asked = <http.Request>[];
      final tiles = OpenFreeMapTileProvider(
        httpClient: MockClient((request) async {
          asked.add(request);
          return request.url.path == '/planet'
              ? http.Response(openFreeMapDescription(), 200)
              : http.Response.bytes([1, 2, 3], 200);
        }),
      );

      final bytes = await tiles.provide(TileIdentity(10, 544, 339));

      expect(bytes, [1, 2, 3]);
      expect(asked.map((r) => '${r.url}'), [
        'https://tiles.openfreemap.org/planet',
        'https://tiles.openfreemap.org/planet/20261122_124456_pt/10/544/339.pbf',
      ]);
      expect(asked.last.headers['User-Agent'], appUserAgent());
      // The description too, and not as an offline download (#427).
      expect(asked.first.headers['User-Agent'], appUserAgent());
    });

    test('the renderer is told what the schema and the tiles are', () {
      final tiles = fakeOnlineTiles();

      // The OpenMapTiles schema stops at 14, in 512-pixel tiles: the same
      // as an archive, so both maps are drawn the same way.
      expect(tiles.minimumZoom, 0);
      expect(tiles.maximumZoom, 14);
      expect(tiles.tileOffset.zoomOffset, TileOffset.mapbox.zoomOffset);
      expect(tiles.type, TileProviderType.vector);
    });
  });

  group('the description', () {
    test('is read once for every tile asked for together', () async {
      var described = 0;
      final tiles = OpenFreeMapTileProvider(
        httpClient: MockClient((request) async {
          if (request.url.path == '/planet') {
            described++;
            return http.Response(openFreeMapDescription(), 200);
          }
          return http.Response.bytes([0], 200);
        }),
      );

      await Future.wait([
        for (var x = 0; x < 4; x++) tiles.provide(TileIdentity(2, x, 1)),
      ]);
      await tiles.provide(TileIdentity(2, 0, 0));

      expect(described, 1);
    });

    test('is read again after an hour, because the path moves with each '
        'planet build', () async {
      var now = DateTime(2026, 12, 1, 8);
      var template = openFreeMapTemplate;
      final asked = <String>[];
      final tiles = OpenFreeMapTileProvider(
        clock: () => now,
        httpClient: MockClient((request) async {
          asked.add('${request.url}');
          return request.url.path == '/planet'
              ? http.Response(openFreeMapDescription(template: template), 200)
              : http.Response.bytes([0], 200);
        }),
      );

      await tiles.provide(TileIdentity(1, 0, 0));
      template = 'https://tiles.openfreemap.org/planet/20261129_101010_pt/{z}/{x}/{y}.pbf';
      now = now.add(const Duration(minutes: 59));
      await tiles.provide(TileIdentity(1, 1, 0));
      now = now.add(const Duration(minutes: 2));
      await tiles.provide(TileIdentity(1, 1, 1));

      expect(asked, [
        'https://tiles.openfreemap.org/planet',
        'https://tiles.openfreemap.org/planet/20261122_124456_pt/1/0/0.pbf',
        'https://tiles.openfreemap.org/planet/20261122_124456_pt/1/1/0.pbf',
        'https://tiles.openfreemap.org/planet',
        'https://tiles.openfreemap.org/planet/20261129_101010_pt/1/1/1.pbf',
      ]);
    });

    test('that did not arrive is asked for again by the next tile', () async {
      var online = false;
      var failures = 0;
      final tiles = OpenFreeMapTileProvider(
        onFailure: () => failures++,
        httpClient: MockClient((request) async {
          if (!online) throw const SocketException('no route to host');
          return request.url.path == '/planet'
              ? http.Response(openFreeMapDescription(), 200)
              : http.Response.bytes([7], 200);
        }),
      );

      await expectLater(
        tiles.provide(TileIdentity(3, 4, 2)),
        throwsA(isA<ProviderException>()),
      );
      expect(failures, 1);

      online = true;
      expect(await tiles.provide(TileIdentity(3, 4, 2)), [7]);
      expect(failures, 1);
    });
  });

  group('a tile that does not come', () {
    Future<(ProviderException, int)> askWith(
      Future<http.Response> Function() tile,
    ) async {
      var failures = 0;
      final tiles = OpenFreeMapTileProvider(
        onFailure: () => failures++,
        httpClient: MockClient((request) async {
          if (request.url.path == '/planet') {
            return http.Response(openFreeMapDescription(), 200);
          }
          return tile();
        }),
      );
      try {
        await tiles.provide(TileIdentity(5, 17, 10));
      } on ProviderException catch (error) {
        return (error, failures);
      }
      fail('the tile was handed over');
    }

    test('because there is none is drawn empty and not reported', () async {
      final (error, failures) = await askWith(
        () async => http.Response('', 404),
      );

      // 404 is what the renderer reads as "nothing here".
      expect(error.statusCode, 404);
      expect(failures, 0);
    });

    test('because the server failed is reported', () async {
      final (error, failures) = await askWith(
        () async => http.Response('', 503),
      );

      expect(error.statusCode, 503);
      expect(failures, 1);
    });

    test('because there is no connection is reported', () async {
      final (_, failures) = await askWith(
        () async => throw const SocketException('network is unreachable'),
      );

      expect(failures, 1);
    });
  });

  group('the style', () {
    test('is the offline map\'s, under an id of its own', () {
      // The renderer files what it draws under the theme's id and the
      // tile's coordinates. One id for both maps would hand a square drawn
      // from the archive to the online map, empty ones included.
      final container = ProviderContainer();
      addTearDown(container.dispose);

      for (final brightness in Brightness.values) {
        final offline = container.read(mapThemeProvider(brightness));
        final online = container.read(onlineMapThemeProvider(brightness));

        expect(online.id, '${offline.id}-online');
        expect(online.id, isNot(offline.id));
        expect(online.tileSources, {'openmaptiles'});
        expect(online.layers.length, offline.layers.length);
      }
    });

    test('is dark in the dark, from the turned style', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final light = container.read(onlineMapThemeProvider(Brightness.light));
      final dark = container.read(onlineMapThemeProvider(Brightness.dark));

      expect(dark.id, isNot(light.id));
      expect(
        dark.id,
        '${container.read(mapThemeProvider(Brightness.dark)).id}-online',
      );
    });
  });
}
