import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:preppsuite_flutter/features/maps/application/map_area_download.dart';
import 'package:preppsuite_flutter/features/maps/application/map_download_plan.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_writer.dart';
import 'package:preppsuite_flutter/features/maps/application/tile_download_limits.dart';
import 'package:preppsuite_flutter/features/maps/application/tile_source.dart';

/// Answers every tile with its own coordinates, and nothing at all for a
/// chosen few.
class _TileServer extends http.BaseClient {
  _TileServer({
    this.missing = const {},
    this.status = 200,
    this.failAfter,
    this.tileBytes,
    this.bytesAt,
    this.delay = Duration.zero,
  });

  final Set<String> missing;
  final int status;

  /// Serves this many tiles and then breaks, the way a connection
  /// dropping part-way through an hour looks from here.
  final int? failAfter;

  /// Answers with this many bytes that do not compress, so a download
  /// can be made to weigh what a test needs.
  final int? tileBytes;

  /// The same, by zoom level: [tileBytes] where it says null.
  final int? Function(int zoom)? bytesAt;

  /// How long each answer takes, so requests overlap.
  final Duration delay;

  final requested = <String>[];
  final userAgents = <String?>[];

  int _inFlight = 0;
  int mostInFlight = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    requested.add(path);
    userAgents.add(request.headers['User-Agent']);

    _inFlight++;
    mostInFlight = max(mostInFlight, _inFlight);
    try {
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      return _answer(path);
    } finally {
      _inFlight--;
    }
  }

  http.StreamedResponse _answer(String path) {
    final limit = failAfter;
    if (limit != null && requested.length > limit) {
      return http.StreamedResponse(const Stream.empty(), 503);
    }

    if (missing.contains(path)) {
      return http.StreamedResponse(const Stream.empty(), 404);
    }
    if (status != 200) {
      return http.StreamedResponse(const Stream.empty(), status);
    }
    final zoom = int.parse(path.split('/')[1]);
    final size = bytesAt?.call(zoom) ?? tileBytes;
    final List<int> body = size == null
        ? utf8.encode('tile at $path')
        : _noise(size, requested.length);
    return http.StreamedResponse(
      Stream.value(body),
      200,
      contentLength: body.length,
    );
  }

  static Uint8List _noise(int length, int seed) {
    final random = Random(seed);
    return Uint8List.fromList([
      for (var i = 0; i < length; i++) random.nextInt(256),
    ]);
  }
}

const _germany = MapArea(
  minLongitude: 5.9,
  minLatitude: 47.3,
  maxLongitude: 15.0,
  maxLatitude: 55.1,
  maxZoom: 8,
);

void main() {
  group('MapArea', () {
    test('counts the tiles an area comes to', () {
      // Counted independently against the Web Mercator formulas; these
      // are the numbers that decide whether an area may be asked for.
      expect(_germany.tileCount, 105);
      expect(
        const MapArea(
          minLongitude: 5.9,
          minLatitude: 47.3,
          maxLongitude: 15.0,
          maxLatitude: 55.1,
          maxZoom: 12,
        ).tileCount,
        20031,
      );
    });

    test('a whole country at street level is refused', () async {
      const wholeCountry = MapArea(
        minLongitude: 5.9,
        minLatitude: 47.3,
        maxLongitude: 15.0,
        maxLatitude: 55.1,
        maxZoom: 14,
      );
      expect(wholeCountry.tileCount, greaterThan(MapAreaDownloader.tileLimit));

      await expectLater(
        MapAreaDownloader(httpClient: _TileServer())
            .download(
              plan: MapDownloadPlan.single(wholeCountry),
              source: _source(14),
              targetPath: '/dev/null',
              workingDirectory: Directory.systemTemp,
            )
            .toList(),
        throwsA(isA<MapDownloadException>()),
      );
    });

    test('north is the smaller y, which is easy to get backwards', () {
      final tiles = const MapArea(
        minLongitude: 5.9,
        minLatitude: 47.3,
        maxLongitude: 15.0,
        maxLatitude: 55.1,
        minZoom: 6,
        maxZoom: 6,
      ).tiles().toList();

      expect(tiles, hasLength(6));
      expect(tiles.map((t) => t.y).reduce((a, b) => a < b ? a : b), 20);
      expect(tiles.map((t) => t.y).reduce((a, b) => a > b ? a : b), 22);
    });

    test('an area at the edge of the world stays inside the grid', () {
      final tiles = const MapArea(
        minLongitude: -180,
        minLatitude: -89,
        maxLongitude: 180,
        maxLatitude: 89,
        minZoom: 2,
        maxZoom: 2,
      ).tiles().toList();

      expect(tiles, hasLength(16));
      expect(tiles.every((t) => t.x >= 0 && t.x < 4), isTrue);
      expect(tiles.every((t) => t.y >= 0 && t.y < 4), isTrue);
    });
  });

  group('downloading', () {
    late Directory dir;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('map_download');
    });
    tearDown(() => dir.delete(recursive: true));

    test('builds an archive the app can open', () async {
      final server = _TileServer();
      final target = '${dir.path}/area.pmtiles';

      final progress =
          await MapAreaDownloader(
                httpClient: server,
                concurrency: 2,
              )
              .download(
                plan: MapDownloadPlan.single(_germany),
                source: _source(8),
                targetPath: target,
                workingDirectory: dir,
              )
              .toList();

      expect(progress.last.done, 105);
      expect(progress.last.total, 105);
      expect(server.requested, hasLength(105));

      final archive = await PmTilesArchive.open(
        await FileByteRangeSource.open(File(target)),
      );
      addTearDown(archive.close);

      expect(archive.header.maxZoom, 8);
      expect(
        utf8.decode((await archive.tile(6, 33, 20))!),
        'tile at /6/33/20.pbf',
      );

      // Without the layer list the app rejects the archive it just
      // built, because that is how it recognizes the schema.
      final metadata = await archive.metadata();
      expect(
        (metadata['vector_layers']! as List).first,
        containsPair('id', 'water'),
      );
    });

    test('tiles the server has nothing for are counted, not fatal', () async {
      final server = _TileServer(missing: {'/6/33/20.pbf', '/6/34/22.pbf'});
      final target = '${dir.path}/sparse.pmtiles';

      final progress =
          await MapAreaDownloader(
                httpClient: server,
                concurrency: 1,
              )
              .download(
                plan: MapDownloadPlan.single(
                  const MapArea(
                    minLongitude: 5.9,
                    minLatitude: 47.3,
                    maxLongitude: 15.0,
                    maxLatitude: 55.1,
                    minZoom: 6,
                    maxZoom: 6,
                  ),
                ),
                source: _source(8),
                targetPath: target,
                workingDirectory: dir,
              )
              .toList();

      expect(progress.last.missing, 2);
      expect(await File(target).exists(), isTrue);
    });

    test('a failing server produces no archive but keeps the tiles', () async {
      await expectLater(
        MapAreaDownloader(
              httpClient: _TileServer(status: 500),
              concurrency: 2,
            )
            .download(
              plan: MapDownloadPlan.single(_germany),
              source: _source(8),
              targetPath: '${dir.path}/broken.pmtiles',
              workingDirectory: dir,
            )
            .toList(),
        throwsA(isA<MapDownloadException>()),
      );

      // Nothing half-built is ever handed over as a map.
      expect(await File('${dir.path}/broken.pmtiles').exists(), isFalse);

      // But the working files stay, so a retry resumes instead of
      // starting the hour over again.
      expect(await File('${dir.path}/tiles.scratch').exists(), isTrue);
    });

    test('a second run fetches only what the first one missed', () async {
      final target = '${dir.path}/resumed.pmtiles';
      const area = MapArea(
        minLongitude: 5.9,
        minLatitude: 47.3,
        maxLongitude: 15.0,
        maxLatitude: 55.1,
        maxZoom: 6,
      );
      expect(area.tileCount, 15);

      // The connection drops after six tiles.
      final dropping = _TileServer(failAfter: 6);
      await expectLater(
        MapAreaDownloader(httpClient: dropping, concurrency: 1)
            .download(
              plan: MapDownloadPlan.single(area),
              source: _source(8),
              targetPath: target,
              workingDirectory: dir,
            )
            .toList(),
        throwsA(isA<MapDownloadException>()),
      );

      final second = _TileServer();
      final progress =
          await MapAreaDownloader(
                httpClient: second,
                concurrency: 1,
              )
              .download(
                plan: MapDownloadPlan.single(area),
                source: _source(8),
                targetPath: target,
                workingDirectory: dir,
                resume: true,
              )
              .toList();

      // Only the nine that never arrived were asked for again.
      expect(second.requested, hasLength(9));

      // Nine fetched but fifteen reported done: what the first run
      // stored counts towards the total, so the bar does not restart at
      // zero on a download that is nearly finished.
      expect(progress.last.done, 15);

      final archive = await PmTilesArchive.open(
        await FileByteRangeSource.open(File(target)),
      );
      addTearDown(archive.close);
      for (final tile in area.tiles()) {
        expect(
          await archive.tile(tile.z, tile.x, tile.y),
          isNotNull,
          reason: '${tile.z}/${tile.x}/${tile.y}',
        );
      }
    });

    test('a staggered download states its rings, not the world base, as '
        'its area (#389)', () async {
      final target = '${dir.path}/staggered.pmtiles';
      final plan = MapDownloadPlan([
        MapDownloadStep(label: 'Welt', area: MapArea.world(to: 2)),
        MapDownloadStep(label: 'Deutschland', area: _germany.band(3, 6)),
      ]);

      await MapAreaDownloader(httpClient: _TileServer(), concurrency: 2)
          .download(
            plan: plan,
            source: _source(8),
            targetPath: target,
            workingDirectory: dir,
          )
          .drain<void>();

      final archive = await PmTilesArchive.open(
        await FileByteRangeSource.open(File(target)),
      );
      addTearDown(archive.close);

      // The world base is in it...
      expect(archive.header.minZoom, 0);
      expect(await archive.tile(0, 0, 0), isNotNull);
      // ...and the box is Germany's.
      expect(archive.header.minLongitude, closeTo(5.9, 1e-6));
      expect(archive.header.minLatitude, closeTo(47.3, 1e-6));
      expect(archive.header.maxLongitude, closeTo(15.0, 1e-6));
      expect(archive.header.maxLatitude, closeTo(55.1, 1e-6));
      expect((await archive.metadata())['bounds'], '5.9,47.3,15.0,55.1');
      expect(archive.bounds.west, closeTo(5.9, 1e-6));
    });

    test('asking for more zoom than the source has is refused', () async {
      await expectLater(
        MapAreaDownloader(httpClient: _TileServer())
            .download(
              plan: MapDownloadPlan.single(_germany),
              source: _source(6),
              targetPath: '${dir.path}/too_deep.pmtiles',
              workingDirectory: dir,
            )
            .toList(),
        throwsA(isA<MapDownloadException>()),
      );
    });
  });

  // OpenFreeMap's terms of 24 November 2026: at most 3,000 tiles and
  // 50 MB a download, at most four requests at a time, and a User-Agent
  // that names the app (#427).
  group('the provider\'s limits', () {
    late Directory dir;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('map_download_limits');
    });
    tearDown(() => dir.delete(recursive: true));

    // Just over what OpenFreeMap allows in one download.
    const overThreeThousand = MapArea(
      minLongitude: 5.9,
      minLatitude: 47.3,
      maxLongitude: 15.0,
      maxLatitude: 55.1,
      minZoom: 11,
      maxZoom: 11,
    );

    test('an OpenFreeMap plan over 3,000 tiles is refused before the first '
        'request', () async {
      expect(
        overThreeThousand.tileCount,
        greaterThan(OpenFreeMapTerms.tilesPerDownload),
      );
      final server = _TileServer();

      await expectLater(
        MapAreaDownloader(httpClient: server)
            .download(
              plan: MapDownloadPlan.single(overThreeThousand),
              source: _source(14),
              targetPath: '${dir.path}/refused.pmtiles',
              workingDirectory: dir,
            )
            .toList(),
        throwsA(
          isA<MapDownloadOverLimit>()
              .having((e) => e.limit, 'limit', MapDownloadLimit.tiles)
              .having(
                (e) => e.provider,
                'provider',
                MapTileProvider.openFreeMap,
              ),
        ),
      );
      expect(server.requested, isEmpty);
      expect(await PmTilesWriter.scratchFileIn(dir).exists(), isFalse);
    });

    test(
      'the same plan from MapTiler, with the user\'s own key, runs',
      () async {
        expect(
          overThreeThousand.tileCount,
          lessThan(MapAreaDownloader.tileLimit),
        );
        final server = _TileServer();
        final target = '${dir.path}/maptiler.pmtiles';

        final progress = await MapAreaDownloader(httpClient: server)
            .download(
              plan: MapDownloadPlan.single(overThreeThousand),
              source: _source(14, provider: MapTileProvider.mapTiler),
              targetPath: target,
              workingDirectory: dir,
            )
            .last;

        expect(progress.done, overThreeThousand.tileCount);
        expect(await File(target).exists(), isTrue);
        // MapTiler sets no byte limit of its own; the app's request budget
        // is what bounds it.
        expect(MapTileProvider.mapTiler.downloadLimits.bytes, isNull);
        expect(
          MapTileProvider.mapTiler.downloadLimits.tiles,
          MapAreaDownloader.tileLimit,
        );
      },
    );

    // Sixty-four tiles of a megabyte that does not compress: the limit is
    // crossed at the fifty-first.
    const heavy = MapArea(
      minLongitude: -180,
      minLatitude: -85,
      maxLongitude: 180,
      maxLatitude: 85,
      minZoom: 3,
      maxZoom: 3,
    );

    test('past 50 MB the download stops and keeps nothing', () async {
      expect(
        heavy.tileCount * 1000000,
        greaterThan(OpenFreeMapTerms.bytesPerDownload),
      );
      final server = _TileServer(tileBytes: 1000000);
      final target = '${dir.path}/heavy.pmtiles';

      await expectLater(
        MapAreaDownloader(httpClient: server, concurrency: 2)
            .download(
              plan: MapDownloadPlan.single(heavy),
              source: _source(14),
              targetPath: target,
              workingDirectory: dir,
            )
            .toList(),
        throwsA(
          isA<MapDownloadOverLimit>().having(
            (e) => e.limit,
            'limit',
            MapDownloadLimit.bytes,
          ),
        ),
      );

      // It stopped there rather than fetching the rest...
      expect(server.requested.length, lessThan(heavy.tileCount));
      // ...and left no archive and nothing to resume: resuming would
      // only fetch more of what the provider does not allow.
      expect(await File(target).exists(), isFalse);
      expect(await PmTilesWriter.scratchFileIn(dir).exists(), isFalse);
      expect(await PmTilesWriter.journalFileIn(dir).exists(), isFalse);
    });

    // Germany to level 9: 105 small tiles down to level 8, and then more
    // than 50 MB in level 9 (#503).
    final germanyTo9 = _germany.withDetail(9);
    int? heavyAt9(int zoom) => zoom == 9 ? 200000 : null;

    test(
      'past 50 MB the levels that are complete stay as a map (#503)',
      () async {
        final server = _TileServer(bytesAt: heavyAt9);
        final target = '${dir.path}/shortened.pmtiles';

        final progress =
            await MapAreaDownloader(httpClient: server, concurrency: 4)
                .download(
                  plan: MapDownloadPlan.single(germanyTo9),
                  source: _source(14),
                  targetPath: target,
                  workingDirectory: dir,
                )
                .last;

        expect(server.requested.length, lessThan(germanyTo9.tileCount));
        expect(progress.shortenedTo, 8);

        final archive = await PmTilesArchive.open(
          await FileByteRangeSource.open(File(target)),
        );
        addTearDown(archive.close);

        // The renderer draws anything deeper from the level the header names
        // as the last, so it has to be the last one that is all there.
        expect(archive.header.maxZoom, 8);
        expect((await archive.metadata())['bounds'], '5.9,47.3,15.0,55.1');
        for (final tile in _germany.tiles()) {
          expect(
            await archive.tile(tile.z, tile.x, tile.y),
            isNotNull,
            reason: '${tile.z}/${tile.x}/${tile.y}',
          );
        }
        // What had arrived of level 9 is not carried along: 50 MB nobody
        // could look at.
        expect(await File(target).length(), lessThan(1000000));

        // And nothing is left to resume.
        expect(await PmTilesWriter.scratchFileIn(dir).exists(), isFalse);
        expect(await PmTilesWriter.journalFileIn(dir).exists(), isFalse);
      },
    );

    test(
      'a resumed download past 50 MB keeps its complete levels too',
      () async {
        final target = '${dir.path}/resumed_short.pmtiles';
        await expectLater(
          MapAreaDownloader(
                httpClient: _TileServer(bytesAt: heavyAt9, failAfter: 200),
                concurrency: 4,
              )
              .download(
                plan: MapDownloadPlan.single(germanyTo9),
                source: _source(14),
                targetPath: target,
                workingDirectory: dir,
              )
              .toList(),
          throwsA(isNot(isA<MapDownloadOverLimit>())),
        );

        final progress =
            await MapAreaDownloader(
                  httpClient: _TileServer(bytesAt: heavyAt9),
                  concurrency: 4,
                )
                .download(
                  plan: MapDownloadPlan.single(germanyTo9),
                  source: _source(14),
                  targetPath: target,
                  workingDirectory: dir,
                  resume: true,
                )
                .last;

        expect(progress.shortenedTo, 8);
        final archive = await PmTilesArchive.open(
          await FileByteRangeSource.open(File(target)),
        );
        addTearDown(archive.close);
        expect(archive.header.maxZoom, 8);
        expect(await archive.tile(8, 134, 84), isNotNull);
      },
    );

    test('a level the server has holes in still counts as complete', () async {
      final target = '${dir.path}/holes.pmtiles';
      final progress =
          await MapAreaDownloader(
                httpClient: _TileServer(
                  bytesAt: heavyAt9,
                  missing: {'/8/134/84.pbf', '/6/33/20.pbf'},
                ),
              )
              .download(
                plan: MapDownloadPlan.single(germanyTo9),
                source: _source(14),
                targetPath: target,
                workingDirectory: dir,
              )
              .last;

      expect(progress.shortenedTo, 8);
    });

    // A state coarse and a town in it deep, with the town's levels too
    // heavy: what is left is the state, and that is what it says it is.
    test('a shortened map states the area of the rings it still has', () async {
      final target = '${dir.path}/rings.pmtiles';
      const town = MapArea(
        minLongitude: 4.0,
        minLatitude: 52.0,
        maxLongitude: 12.0,
        maxLatitude: 53.0,
        maxZoom: 14,
      );
      await MapAreaDownloader(
            httpClient: _TileServer(bytesAt: (z) => z > 8 ? 1500000 : null),
          )
          .download(
            plan: MapDownloadPlan([
              MapDownloadStep(label: 'Welt', area: MapArea.world(to: 2)),
              MapDownloadStep(label: 'Land', area: _germany.band(3, 8)),
              MapDownloadStep(label: 'Ort', area: town.band(9, 11)),
            ]),
            source: _source(14),
            targetPath: target,
            workingDirectory: dir,
          )
          .drain<void>();

      final archive = await PmTilesArchive.open(
        await FileByteRangeSource.open(File(target)),
      );
      addTearDown(archive.close);
      expect(archive.header.maxZoom, 8);
      expect(archive.bounds.west, closeTo(5.9, 1e-6));
      expect((await archive.metadata())['bounds'], '5.9,47.3,15.0,55.1');
    });

    test('the same tiles from MapTiler are not held to 50 MB', () async {
      final target = '${dir.path}/heavy_maptiler.pmtiles';

      final progress =
          await MapAreaDownloader(
                httpClient: _TileServer(tileBytes: 1000000),
                concurrency: 2,
              )
              .download(
                plan: MapDownloadPlan.single(heavy),
                source: _source(14, provider: MapTileProvider.mapTiler),
                targetPath: target,
                workingDirectory: dir,
              )
              .last;

      expect(progress.done, heavy.tileCount);
      expect(await File(target).exists(), isTrue);
    });

    test('a resumed download counts what its earlier runs fetched', () async {
      final target = '${dir.path}/resumed.pmtiles';

      // Forty megabytes in the first run, cut off by the connection.
      await expectLater(
        MapAreaDownloader(
              httpClient: _TileServer(tileBytes: 1000000, failAfter: 40),
              concurrency: 1,
            )
            .download(
              plan: MapDownloadPlan.single(heavy),
              source: _source(14),
              targetPath: target,
              workingDirectory: dir,
            )
            .toList(),
        throwsA(isNot(isA<MapDownloadOverLimit>())),
      );

      // Twenty-four more would be well within 50 MB on their own.
      final second = _TileServer(tileBytes: 1000000);
      await expectLater(
        MapAreaDownloader(httpClient: second, concurrency: 1)
            .download(
              plan: MapDownloadPlan.single(heavy),
              source: _source(14),
              targetPath: target,
              workingDirectory: dir,
              resume: true,
            )
            .toList(),
        throwsA(isA<MapDownloadOverLimit>()),
      );
      expect(second.requested, hasLength(lessThan(24)));
      expect(await File(target).exists(), isFalse);
    });

    test('never more than four requests at a time', () async {
      final server = _TileServer(delay: const Duration(milliseconds: 5));

      await MapAreaDownloader(httpClient: server, concurrency: 12)
          .download(
            plan: MapDownloadPlan.single(_germany),
            source: _source(8),
            targetPath: '${dir.path}/polite.pmtiles',
            workingDirectory: dir,
          )
          .drain<void>();

      expect(server.mostInFlight, greaterThan(1));
      expect(
        server.mostInFlight,
        lessThanOrEqualTo(OpenFreeMapTerms.parallelRequests),
      );
    });

    test('every tile request names the app', () async {
      final server = _TileServer();

      await MapAreaDownloader(
            httpClient: server,
            userAgent: 'PreppSuite/9.9.9 (test)',
          )
          .download(
            plan: MapDownloadPlan.single(_germany),
            source: _source(8),
            targetPath: '${dir.path}/named.pmtiles',
            workingDirectory: dir,
          )
          .drain<void>();

      expect(server.userAgents, hasLength(_germany.tileCount));
      expect(server.userAgents.toSet(), {'PreppSuite/9.9.9 (test)'});
    });

    test('and without one given, it still does', () async {
      final server = _TileServer();

      await MapAreaDownloader(httpClient: server)
          .download(
            plan: MapDownloadPlan.single(_germany),
            source: _source(8),
            targetPath: '${dir.path}/default.pmtiles',
            workingDirectory: dir,
          )
          .drain<void>();

      expect(server.userAgents.toSet(), {mapDownloadUserAgent()});
      expect(mapDownloadUserAgent(), startsWith('PreppSuite '));
      expect(
        mapDownloadUserAgent('3.0.4'),
        'PreppSuite/3.0.4 (offline map download; '
        '+https://github.com/Dasevo-Digital/PreppSuite)',
      );
    });

    // MapTiler's TileJSON names MapTiler in its attribution, and the map
    // shows what the archive says. A source that said nothing still gets
    // the credit its provider's terms ask for (#427).
    test('the archive carries its provider\'s credit', () async {
      final target = '${dir.path}/credited.pmtiles';
      final source = VectorTileSource(
        tileTemplate: 'https://tiles.invalid/{z}/{x}/{y}.pbf',
        minZoom: 0,
        maxZoom: 14,
        vectorLayers: const [
          {'id': 'water'},
        ],
        provider: MapTileProvider.mapTiler,
      );

      await MapAreaDownloader(httpClient: _TileServer())
          .download(
            plan: MapDownloadPlan.single(_germany),
            source: source,
            targetPath: target,
            workingDirectory: dir,
          )
          .drain<void>();

      final archive = await PmTilesArchive.open(
        await FileByteRangeSource.open(File(target)),
      );
      addTearDown(archive.close);
      expect(
        (await archive.metadata())['attribution'],
        '© MapTiler © OpenStreetMap contributors',
      );
    });

    test('a source\'s own credit is kept where it names the provider, and '
        'completed where it does not', () {
      const maptiler =
          '<a href="https://www.maptiler.com/copyright/">&copy; MapTiler</a>';
      expect(MapTileProvider.mapTiler.creditFrom(maptiler), maptiler);
      expect(
        MapTileProvider.openFreeMap.creditFrom('© OpenStreetMap'),
        'OpenFreeMap © OpenMapTiles Data from OpenStreetMap',
      );
      expect(
        MapTileProvider.mapTiler.creditFrom(null),
        '© MapTiler © OpenStreetMap contributors',
      );
    });

    test('the TileJSON request names the app too', () async {
      final requests = <http.BaseRequest>[];
      final client = TileSourceClient(
        httpClient: _JsonServer(requests),
        userAgent: 'PreppSuite/9.9.9 (test)',
      );

      final source = await client.load(MapTileProvider.openFreeMap);

      expect(requests.single.headers['User-Agent'], 'PreppSuite/9.9.9 (test)');
      expect(source.provider, MapTileProvider.openFreeMap);
      expect(
        (await client.load(MapTileProvider.mapTiler, apiKey: 'k')).provider,
        MapTileProvider.mapTiler,
      );
    });
  });
}

/// A TileJSON, as both providers describe themselves.
class _JsonServer extends http.BaseClient {
  _JsonServer(this.requests);

  final List<http.BaseRequest> requests;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    final body = utf8.encode(
      jsonEncode({
        'tiles': ['https://tiles.invalid/{z}/{x}/{y}.pbf'],
        'minzoom': 0,
        'maxzoom': 14,
        'vector_layers': [
          {'id': 'water'},
        ],
      }),
    );
    return http.StreamedResponse(Stream.value(body), 200);
  }
}

VectorTileSource _source(
  int maxZoom, {
  MapTileProvider provider = MapTileProvider.openFreeMap,
}) => VectorTileSource(
  tileTemplate: 'https://tiles.invalid/{z}/{x}/{y}.pbf',
  minZoom: 0,
  maxZoom: maxZoom,
  vectorLayers: const [
    {'id': 'water'},
    {'id': 'transportation'},
  ],
  attribution: 'OpenStreetMap',
  provider: provider,
);
