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
  /// stops filling a desktop window on its own.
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
  int? budget,
  int lowest = 8,
  int highest = 14,
}) {
  final ceiling = budget ?? limit ?? MapAreaDownloader.tileLimit;
  for (var detail = highest; detail >= lowest; detail--) {
    if (area.withDetail(detail).tileCount <= ceiling) return detail;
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
  });

  final int done;
  final int total;

  /// Tile bytes stored so far, so the size can be shown as it grows —
  /// there is no way to know it in advance.
  final int bytes;

  /// Tiles the server had nothing for. Ordinary rather than an error: a
  /// vector set is sparse where there is nothing to draw.
  final int missing;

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

  /// The tiles weighed more than one download may fetch. Stopped there,
  /// and nothing of it kept.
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
  /// fourteen gigabytes and as many requests, which is not something to
  /// ask of a tile server run for other people.
  static const tileLimit = 100000;

  /// Fetches the plan's tiles and assembles the archive at [targetPath].
  ///
  /// With [resume] the tiles a previous run already stored are skipped
  /// and its scratch file is added to rather than replaced. Without it,
  /// anything half-finished in [workingDirectory] is thrown away first.
  ///
  /// The source's provider sets the limits ([MapTileProviderLimits]): a
  /// plan with more tiles than one download may hold is refused before
  /// the first request, and a download whose tiles weigh more than it may
  /// fetch stops there with [MapDownloadOverLimit] and keeps nothing. A
  /// resumed download counts what its earlier runs fetched.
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
            await writer.add(tile.z, tile.x, tile.y, response.bodyBytes);
            // Measured as the tiles are stored, compressed: that is the
            // size they travel at from a server that sends them
            // compressed, and what the finished map weighs. A resumed
            // download starts from what its earlier runs fetched.
            if (byteLimit != null && writer.fetchedLength > byteLimit) {
              throw MapDownloadOverLimit(
                limit: MapDownloadLimit.bytes,
                provider: source.provider,
                limits: limits,
              );
            }
          }
          done++;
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
        minZoom: plan.minZoom,
        maxZoom: plan.maxZoom,
        minLongitude: plan.minLongitude,
        minLatitude: plan.minLatitude,
        maxLongitude: plan.maxLongitude,
        maxLatitude: plan.maxLatitude,
        metadata: {
          'name': builtMapName,
          'format': 'pbf',
          'type': 'baselayer',
          // The box once more, in the MBTiles spelling other readers know
          // (#389): west, south, east, north.
          'bounds':
              '${plan.minLongitude},${plan.minLatitude},'
              '${plan.maxLongitude},${plan.maxLatitude}',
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
      );
    } finally {
      // Also reached when the subscriber cancels, which stops the workers
      // at their next tile. The working files stay: cancelling is how a
      // download of an hour gets paused, and throwing the tiles away
      // would make pausing the same as starting over.
      //
      // Except past the byte limit. Resuming would only fetch more of
      // what the provider does not allow, and what is there is a map
      // with its deeper levels missing, so it goes.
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
