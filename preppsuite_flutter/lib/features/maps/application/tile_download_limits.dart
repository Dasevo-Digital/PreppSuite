import '../../../core/app_user_agent.dart';

/// What OpenFreeMap's terms allow one offline download, as they stand
/// since 24 November 2026 (#427).
///
/// From the terms of service at openfreemap.org/tos ("Last Updated:
/// November 24, 2026"): an app may let its users download areas for
/// offline use if each download is at most 3,000 tiles and at most 50 MB,
/// made with at most 4 parallel requests, and sent with a unique
/// User-Agent identifying the app. Larger areas only as several downloads,
/// each started by the user and each within these limits, or by
/// arrangement with OpenFreeMap.
///
/// Until there is an arrangement (`docs/anfrage-openfreemap.md`) the app
/// keeps to these figures, and a larger area needs the user's own MapTiler
/// key. They are here and nowhere else: the downloader enforces them, the
/// planner plans within them and the screen names them.
abstract final class OpenFreeMapTerms {
  /// When the figures below were last changed by OpenFreeMap.
  static final updated = DateTime(2026, 11, 24);

  static const tilesPerDownload = 3000;

  /// Decimal megabytes, as the terms write them.
  static const bytesPerDownload = 50 * 1000 * 1000;

  static const parallelRequests = 4;
}

/// What a tile at [zoom] is reckoned to weigh, compressed as it is fetched
/// and stored, in an area of which [townShare] is town.
///
/// Until 3.1.0 this was one figure, 45 kB for every tile, and it was a
/// guess. A tile of the world at level 2 weighs ten times that, so a
/// download that was reckoned to fit in 50 MB ran into them with half its
/// levels missing (#503). These are measured, from OpenFreeMap on
/// 23 December 2026: Niedersachsen for the land to level 11, Köln for the
/// town, each rounded up by about a tenth. The land from level 12 on lies
/// between Wolfsburg (9 to 23 kB) and Köln. Köln is among the densest
/// there are, so a small town comes out well below its estimate, which is
/// the side to be wrong on.
int estimatedTileBytes(int zoom, {required double townShare}) {
  final level = zoom.clamp(0, _landTileBytes.length - 1);
  final land = _landTileBytes[level];
  return (land + (_townTileBytes[level] - land) * townShare).round();
}

/// The same for a tile of the whole world, most of which is sea.
int estimatedWorldTileBytes(int zoom) =>
    _worldTileBytes[zoom.clamp(0, _worldTileBytes.length - 1)];

/// To level 4, the deepest a base goes.
const _worldTileBytes = [55000, 125000, 485000, 155000, 55000];

const _landTileBytes = [
  ...[55000, 130000, 800000, 600000, 450000],
  ...[320000, 230000, 230000, 195000, 160000],
  ...[95000, 50000, 30000, 22000, 20000],
];

const _townTileBytes = [
  ...[55000, 130000, 800000, 600000, 450000],
  ...[320000, 295000, 295000, 280000, 285000],
  ...[165000, 85000, 56000, 45000, 61000],
];

/// What one download may ask of the provider it comes from.
class TileDownloadLimits {
  const TileDownloadLimits({
    required this.tiles,
    required this.parallelRequests,
    required this.worldBase,
    this.bytes,
  });

  /// The most tiles one download may hold, the world base included.
  final int tiles;

  /// The most bytes one download may fetch, or null where there is no
  /// such limit.
  final int? bytes;

  final int parallelRequests;

  /// The last level the whole world is fetched to under every map.
  ///
  /// To level 4 the world is 341 tiles and some 29 MB, more than half of
  /// what OpenFreeMap allows for everything. To level 2 it is 21 tiles and
  /// 7 MB, and the map draws the levels between from it
  /// (`PmTilesVectorTileProvider.levelsAbove`, #503).
  final int worldBase;

  static const openFreeMap = TileDownloadLimits(
    tiles: OpenFreeMapTerms.tilesPerDownload,
    bytes: OpenFreeMapTerms.bytesPerDownload,
    parallelRequests: OpenFreeMapTerms.parallelRequests,
    worldBase: 2,
  );

  /// Whether a download of [tileCount] tiles weighing [estimatedBytes] is
  /// planned at all.
  ///
  /// Both, not the tiles alone: 3,000 tiles would be well over 100 MB. The
  /// byte limit in the downloader is the guard for the areas where the
  /// tiles turn out heavier than reckoned.
  bool fits({required int tileCount, required int estimatedBytes}) {
    final bytes = this.bytes;
    return tileCount <= tiles && (bytes == null || estimatedBytes <= bytes);
  }
}

/// The User-Agent a map download sends with every request, the TileJSON
/// included.
///
/// OpenFreeMap's terms ask for one that identifies the app; a client's
/// default (`Dart/<version> (dart:io)`) is shared by every Dart program
/// there is. The app's own name ([appUserAgent]) with the purpose added.
String mapDownloadUserAgent([String? version]) =>
    appUserAgent(version, 'offline map download');

/// [mapDownloadUserAgent] with the installed version, or without a
/// version where the platform does not say.
Future<String> installedMapDownloadUserAgent() =>
    installedAppUserAgent(purpose: 'offline map download');
