import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'map_download_plan.dart';
import 'pmtiles_archive.dart' show tileIdFor;
import 'pmtiles_writer.dart';
import 'tile_download_limits.dart';
import 'tile_source.dart';
import '../../../core/http_client.dart';

/// The name a map built here gives itself in its metadata. A backup reads
/// it to tell such a map, which shows where the household lives, from an
/// extract anybody can download (#342), so it is a published name.
const builtMapName = 'PreppSuite';

/// A rectangle of the world at a range of zoom levels.
class MapArea {
  const MapArea({
    required this.minLongitude,
    required this.minLatitude,
    required this.maxLongitude,
    required this.maxLatitude,
    required this.maxZoom,
    this.minZoom = 0,
  });

  final double minLongitude;
  final double minLatitude;
  final double maxLongitude;
  final double maxLatitude;

  /// Always fetched from zoom 0 by default: the low levels are a handful
  /// of tiles and without them the map is blank until it is zoomed in.
  final int minZoom;

  final int maxZoom;

  /// How many tiles this comes to — the number that decides whether an
  /// area is reasonable to ask a free tile server for.
  int get tileCount {
    var count = 0;
    for (var z = minZoom; z <= maxZoom; z++) {
      final range = _rangeAt(z);
      count += (range.maxX - range.minX + 1) * (range.maxY - range.minY + 1);
    }
    return count;
  }

  /// What the tiles come to in bytes, compressed, as far as that can be
  /// said before they are fetched ([estimatedTileBytes]).
  int get estimatedBytes {
    final world = coversWholeWorld;
    final share = _townShare;
    var bytes = 0;
    for (var z = minZoom; z <= maxZoom; z++) {
      final range = _rangeAt(z);
      bytes +=
          (range.maxX - range.minX + 1) *
          (range.maxY - range.minY + 1) *
          (world
              ? estimatedWorldTileBytes(z)
              : estimatedTileBytes(z, townShare: share));
    }
    return bytes;
  }

  /// How much of the area is reckoned as town: the first quarter of a
  /// square degree, about the box of Berlin, and land beyond that. So a
  /// city is all town, a state hardly any, and a larger area never comes
  /// out lighter than a smaller one.
  double get _townShare {
    final size = (maxLongitude - minLongitude) * (maxLatitude - minLatitude);
    return size <= 0.25 ? 1 : 0.25 / size;
  }

  /// The whole planet, at the zoom levels worth having everywhere.
  ///
  /// Without this a download only ever holds the tiles its own box
  /// touched — and at zoom 3 a single tile already spans Barcelona to
  /// Warsaw. Zoomed out, the map was one square floating in empty grey,
  /// with nothing beside it to draw.
  ///
  /// It is affordable precisely because it is the low levels: zoom 0 to
  /// 4 is 341 tiles for the entire world, against a budget of a hundred
  /// thousand. The cut is at 4 because that is roughly where one tile
  /// stops filling a desktop window on its own. A provider that limits the
  /// bytes gets a smaller one ([TileDownloadLimits.worldBase], #503).
  static const worldBaseZoom = 4;

  static MapArea world({int from = 0, int to = worldBaseZoom}) => MapArea(
    minLongitude: -180,
    minLatitude: -85.05,
    maxLongitude: 180,
    maxLatitude: 85.05,
    minZoom: from,
    maxZoom: to,
  );

  /// Whether this is the whole planet rather than a region in it — the
  /// base [world] gives every download.
  bool get coversWholeWorld =>
      minLongitude <= -180 &&
      maxLongitude >= 180 &&
      minLatitude <= -85 &&
      maxLatitude >= 85;

  /// The same box over a different range of zoom levels.
  MapArea band(int from, int to) => MapArea(
    minLongitude: minLongitude,
    minLatitude: minLatitude,
    maxLongitude: maxLongitude,
    maxLatitude: maxLatitude,
    minZoom: from,
    maxZoom: to,
  );

  MapArea withDetail(int detail) => MapArea(
    minLongitude: minLongitude,
    minLatitude: minLatitude,
    maxLongitude: maxLongitude,
    maxLatitude: maxLatitude,
    minZoom: minZoom,
    maxZoom: detail,
  );

  /// Every tile in the area, low zoom levels first.
  Iterable<({int z, int x, int y})> tiles() sync* {
    for (var z = minZoom; z <= maxZoom; z++) {
      final range = _rangeAt(z);
      for (var x = range.minX; x <= range.maxX; x++) {
        for (var y = range.minY; y <= range.maxY; y++) {
          yield (z: z, x: x, y: y);
        }
      }
    }
  }

  ({int minX, int minY, int maxX, int maxY}) _rangeAt(int zoom) {
    final side = 1 << zoom;
    int clamp(int value) => value < 0 ? 0 : (value >= side ? side - 1 : value);

    // Y grows southwards, so the northern edge gives the smaller index.
    return (
      minX: clamp(_longitudeToX(minLongitude, zoom)),
      maxX: clamp(_longitudeToX(maxLongitude, zoom)),
      minY: clamp(_latitudeToY(maxLatitude, zoom)),
      maxY: clamp(_latitudeToY(minLatitude, zoom)),
    );
  }

  static int _longitudeToX(double longitude, int zoom) =>
      ((longitude + 180) / 360 * (1 << zoom)).floor();

  static int _latitudeToY(double latitude, int zoom) {
    // Web Mercator, which is what every {z}/{x}/{y} scheme means.
    final clamped = latitude.clamp(-85.05112878, 85.05112878);
    final radians = clamped * pi / 180;
    return ((1 - log(tan(radians) + 1 / cos(radians)) / pi) / 2 * (1 << zoom))
        .floor();
  }
}

/// The deepest detail level [area] still fits [limit] at, or null if even
/// [lowest] is too much.
///
/// This is what makes "a whole Bundesland at the highest detail level" a
/// question with an answer rather than a slider to guess at: the levels
/// differ by a factor of four each, so the one that fits is never obvious
/// and being one off means tens of thousands of tiles.
int? deepestDetailWithin(
  MapArea area, {
  int? limit,
  TileDownloadLimits? limits,
  int lowest = 8,
  int highest = 14,
}) {
  final ceiling = limit ?? MapAreaDownloader.tileLimit;
  for (var detail = highest; detail >= lowest; detail--) {
    final candidate = area.withDetail(detail);
    final fits =
        limits?.fits(
          tileCount: candidate.tileCount,
          estimatedBytes: candidate.estimatedBytes,
        ) ??
        candidate.tileCount <= ceiling;
    if (fits) return detail;
  }
  return null;
}

/// How far a map download has got.
class MapDownloadProgress {
  const MapDownloadProgress({
    required this.done,
    required this.total,
    required this.bytes,
    required this.missing,
    this.shortenedTo,
  });

  final int done;
  final int total;

  /// Tile bytes stored so far, so the size can be shown as it grows —
  /// there is no way to know it in advance.
  final int bytes;

  /// Tiles the server had nothing for. Ordinary rather than an error: a
  /// vector set is sparse where there is nothing to draw.
  final int missing;

  /// Set on the last report of a download that reached its provider's byte
  /// limit: the level the finished map goes to, short of the one it was
  /// planned for (#503).
  final int? shortenedTo;

  double get fraction => total == 0 ? 0 : done / total;
}

class MapDownloadException implements Exception {
  const MapDownloadException(this.message);

  final String message;

  @override
  String toString() => 'MapDownloadException: $message';
}

/// Which of a provider's limits a download ran into.
enum MapDownloadLimit {
  /// The plan holds more tiles than one download may. Refused before the
  /// first request.
  tiles,

  /// The tiles weighed more than one download may fetch, and what had
  /// arrived by then was not a map yet. Stopped there, and nothing kept.
  bytes,
}

/// A download that would ask more of its provider than the provider
/// allows (#427).
class MapDownloadOverLimit extends MapDownloadException {
  const MapDownloadOverLimit({
    required this.limit,
    required this.provider,
    required this.limits,
  }) : super('over the limit for one download');

  final MapDownloadLimit limit;
  final MapTileProvider provider;
  final TileDownloadLimits limits;

  @override
  String toString() => 'MapDownloadOverLimit: ${limit.name}, ${provider.name}';
}

/// What one download from a provider may ask of it.
extension MapTileProviderLimits on MapTileProvider {
  /// The credit the provider's terms ask for.
  String get credit => switch (this) {
    MapTileProvider.openFreeMap =>
      'OpenFreeMap © OpenMapTiles Data from OpenStreetMap',
    MapTileProvider.mapTiler => '© MapTiler © OpenStreetMap contributors',
  };

  /// [stated], the source's own attribution, if it names the provider,
  /// and [credit] otherwise: a TileJSON that said nothing, or that
  /// credited only the data, still leaves the archive naming who served
  /// it.
  String creditFrom(String? stated) {
    final name = switch (this) {
      MapTileProvider.openFreeMap => 'openfreemap',
      MapTileProvider.mapTiler => 'maptiler',
    };
    return stated != null && stated.toLowerCase().contains(name)
        ? stated
        : credit;
  }

  /// OpenFreeMap has said what it allows ([OpenFreeMapTerms]). MapTiler
  /// is paid for by the user's own key and keeps the app's own budget,
  /// [MapAreaDownloader.tileLimit], four requests at a time.
  TileDownloadLimits get downloadLimits => switch (this) {
    MapTileProvider.openFreeMap => TileDownloadLimits.openFreeMap,
    MapTileProvider.mapTiler => const TileDownloadLimits(
      tiles: MapAreaDownloader.tileLimit,
      parallelRequests: 4,
      worldBase: MapArea.worldBaseZoom,
    ),
  };
}

/// Builds an offline map archive by fetching an area's tiles.
///
/// There is no ready-made archive to download in the schema this app
/// draws — the ones circulating are Protomaps schema and would come out
/// blank. So the archive is assembled here from a tile server that speaks
/// OpenMapTiles, which is also the only way to get an extract of exactly
/// the area someone cares about.
class MapAreaDownloader {
  MapAreaDownloader({
    http.Client? httpClient,
    this.concurrency = 4,
    String? userAgent,
  }) : _httpClient = httpClient ?? TimeoutClient(),
       userAgent = userAgent ?? mapDownloadUserAgent();

  final http.Client _httpClient;

  /// How many tiles are in flight at once. Small on purpose: these are
  /// public servers run for other people too, and the download is
  /// measured in thousands of requests. Never more than the provider
  /// allows ([TileDownloadLimits.parallelRequests]).
  final int concurrency;

  /// Sent with every tile; see [mapDownloadUserAgent].
  final String userAgent;

  /// Above this an area is refused rather than started, whatever the
  /// provider. OpenFreeMap allows far less ([OpenFreeMapTerms]); this is
  /// the budget of a download with the user's own key.
  ///
  /// Set so that every German Bundesland fits at the deepest level the
  /// sources offer — the largest, Bayern, comes to 68,028 tiles at zoom
  /// 14 — and a whole country does not: Germany would be 317,618, some
  /// seven gigabytes and as many requests, which is not something to
  /// ask of a tile server run for other people.
  static const tileLimit = 100000;

  /// The level a map has to reach to be worth keeping when its download
  /// was cut short: towns and the roads between them. The screen offers
  /// nothing shallower either.
  static const leastUsefulZoom = 8;

  /// Fetches the plan's tiles and assembles the archive at [targetPath].
  ///
  /// With [resume] the tiles a previous run already stored are skipped
  /// and its scratch file is added to rather than replaced. Without it,
  /// anything half-finished in [workingDirectory] is thrown away first.
  ///
  /// The source's provider sets the limits ([MapTileProviderLimits]): a
  /// plan with more tiles than one download may hold is refused before
  /// the first request. A download whose tiles weigh more than it may
  /// fetch stops there. The tiles come level by level, so the levels before
  /// that one are complete, and they become the map
  /// ([MapDownloadProgress.shortenedTo], #503); short of [leastUsefulZoom]
  /// it ends with [MapDownloadOverLimit] and keeps nothing. A resumed
  /// download counts what its earlier runs fetched.
  Stream<MapDownloadProgress> download({
    required MapDownloadPlan plan,
    required VectorTileSource source,
    required String targetPath,
    required Directory workingDirectory,
    bool resume = false,
  }) async* {
    if (plan.maxZoom > source.maxZoom) {
      throw MapDownloadException(
        'this source only goes to zoom ${source.maxZoom}',
      );
    }
    final limits = source.provider.downloadLimits;
    final total = plan.tileCount;
    if (total > limits.tiles) {
      throw MapDownloadOverLimit(
        limit: MapDownloadLimit.tiles,
        provider: source.provider,
        limits: limits,
      );
    }
    final byteLimit = limits.bytes;
    final parallel = min(concurrency, limits.parallelRequests);
    final headers = {'User-Agent': userAgent};

    final writer = resume
        ? await PmTilesWriter.resume(workingDirectory)
        : await PmTilesWriter.create(workingDirectory);

    final alreadyStored = writer.storedTileIds;
    final queue = [
      for (final tile in plan.tiles())
        if (!alreadyStored.contains(tileIdFor(tile.z, tile.x, tile.y))) tile,
    ];

    // What a previous run finished counts towards the total, or the bar
    // would start at zero on a download that is nearly done.
    final carried = total - queue.length;

    var done = carried;
    var missing = 0;
    var next = 0;
    var complete = false;

    /// Set once the provider's byte limit has been reached.
    var full = false;
    bool isFull() => byteLimit != null && writer.fetchedLength > byteLimit;

    /// What each level still has to get. A tile the server has nothing for
    /// is dealt with too.
    final open = <int, int>{};
    for (final tile in queue) {
      open.update(tile.z, (count) => count + 1, ifAbsent: () => 1);
    }

    Object? failure;
    StackTrace? failureTrace;

    // A handful of workers off one queue: a tile request is almost all
    // waiting, so one at a time would take many times as long — and many
    // at once would be rude to a server run for other people too.
    //
    // A worker keeps its own failure rather than throwing, so that one
    // bad tile stops the others instead of leaving their futures
    // unhandled.
    Future<void> worker() async {
      while (true) {
        // Asked before each request as well: a run that ended just past the
        // limit leaves nothing more to fetch.
        if (full = full || isFull()) return;
        final index = next++;
        if (index >= queue.length) return;
        final tile = queue[index];

        try {
          final response = await _httpClient.get(
            source.tileUrl(tile.z, tile.x, tile.y),
            headers: headers,
          );

          // The status decides first. An empty body is only "nothing to
          // draw here" when the server said the request was fine —
          // reading an empty 503 the same way would fill a map with
          // holes and call it finished.
          if (response.statusCode == 404 || response.statusCode == 204) {
            // Ordinary rather than an error: a vector set is sparse
            // wherever there is nothing to draw.
            missing++;
          } else if (response.statusCode != 200) {
            throw MapDownloadException(
              'the tile server answered ${response.statusCode}',
            );
          } else if (response.bodyBytes.isEmpty) {
            missing++;
          } else {
            // Measured as the tiles are stored, compressed: that is the
            // size they travel at from a server that sends them
            // compressed, and what the finished map weighs. A resumed
            // download starts from what its earlier runs fetched.
            await writer.add(tile.z, tile.x, tile.y, response.bodyBytes);
          }
          done++;
          open[tile.z] = open[tile.z]! - 1;
        } on Object catch (error, trace) {
          failure ??= error;
          failureTrace ??= trace;
          next = queue.length;
          return;
        }
      }
    }

    try {
      var running = true;
      final workers = Future.wait([
        for (var i = 0; i < parallel; i++) worker(),
      ]).whenComplete(() => running = false);

      while (running) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        yield MapDownloadProgress(
          done: done,
          total: total,
          bytes: writer.dataLength,
          missing: missing,
        );
      }
      await workers;

      // Everything up to here arrived. Only at the limit is that less than
      // the plan; a tile that failed beside it is one the map does without.
      var reached = plan.maxZoom;
      if (full) {
        for (var z = plan.minZoom; z <= plan.maxZoom; z++) {
          if ((open[z] ?? 0) == 0) continue;
          reached = z - 1;
          break;
        }
        if (reached < plan.maxZoom && reached < leastUsefulZoom) {
          failure = MapDownloadOverLimit(
            limit: MapDownloadLimit.bytes,
            provider: source.provider,
            limits: limits,
          );
          failureTrace = StackTrace.current;
        } else {
          failure = null;
        }
      }
      final built = plan.to(reached);

      if (failure != null) {
        Error.throwWithStackTrace(failure!, failureTrace!);
      }
      if (writer.tileCount == 0) {
        throw const MapDownloadException(
          'the server had no tiles for this area',
        );
      }

      await writer.finish(
        path: targetPath,
        minZoom: built.minZoom,
        // What is drawn deeper than this comes from this level, so it has
        // to be the last one that is all there.
        maxZoom: built.maxZoom,
        minLongitude: built.minLongitude,
        minLatitude: built.minLatitude,
        maxLongitude: built.maxLongitude,
        maxLatitude: built.maxLatitude,
        metadata: {
          'name': builtMapName,
          'format': 'pbf',
          'type': 'baselayer',
          // The box once more, in the MBTiles spelling other readers know
          // (#389): west, south, east, north.
          'bounds':
              '${built.minLongitude},${built.minLatitude},'
              '${built.maxLongitude},${built.maxLatitude}',
          'vector_layers': source.vectorLayers,
          // The credit the map shows (#427): the source's own where it
          // names the provider, the one its terms ask for where it does
          // not. The map tells the providers apart by this text.
          'attribution': source.provider.creditFrom(source.attribution),
        },
      );
      complete = true;

      yield MapDownloadProgress(
        done: done,
        total: total,
        bytes: writer.dataLength,
        missing: missing,
        shortenedTo: reached < plan.maxZoom ? reached : null,
      );
    } finally {
      // Also reached when the subscriber cancels, which stops the workers
      // at their next tile. The working files stay: cancelling is how a
      // download of an hour gets paused, and throwing the tiles away
      // would make pausing the same as starting over.
      //
      // Except past the byte limit. Resuming would only fetch more of
      // what the provider does not allow, and what is there did not make a
      // map, so it goes.
      next = queue.length;
      if (!complete) {
        final overLimit = failure;
        if (overLimit is MapDownloadOverLimit &&
            overLimit.limit == MapDownloadLimit.bytes) {
          await writer.abandon();
        } else {
          await writer.close();
        }
      }
    }
  }
}
