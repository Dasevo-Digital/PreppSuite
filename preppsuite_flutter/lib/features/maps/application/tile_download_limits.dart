import 'dart:math' as math;

import 'package:package_info_plus/package_info_plus.dart';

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

/// What a tile in a plan is reckoned to weigh, compressed as it is fetched
/// and stored.
///
/// A guess, not a measurement: a tile of a city centre is many times one
/// of a field, and neither is known before it arrives. It is what the
/// screen's size estimate has always used, and it is what turns a limit
/// in megabytes into one in tiles for the planner ([planBudget]).
const estimatedTileBytes = 45000;

/// What one download may ask of the provider it comes from.
class TileDownloadLimits {
  const TileDownloadLimits({
    required this.tiles,
    required this.parallelRequests,
    this.bytes,
  });

  /// The most tiles one download may hold, the world base included.
  final int tiles;

  /// The most bytes one download may fetch, or null where there is no
  /// such limit.
  final int? bytes;

  final int parallelRequests;

  static const openFreeMap = TileDownloadLimits(
    tiles: OpenFreeMapTerms.tilesPerDownload,
    bytes: OpenFreeMapTerms.bytesPerDownload,
    parallelRequests: OpenFreeMapTerms.parallelRequests,
  );

  /// How many tiles a plan may hold so that it fits both limits.
  ///
  /// The tile limit alone would plan 3,000 tiles that at the estimated
  /// size come to some 135 MB: a download stopped at 50 MB, partway and
  /// with nothing kept. Planned in this budget, the estimate says it fits,
  /// and the byte limit is the guard for the areas where tiles turn out
  /// heavier than reckoned.
  int get planBudget {
    final bytes = this.bytes;
    if (bytes == null) return tiles;
    return math.min(tiles, bytes ~/ estimatedTileBytes);
  }
}

/// Where the app can be found, for a server that wants to know who is
/// asking. The public mirror of the code.
const _projectUrl = 'https://github.com/Dasevo-Digital/PreppSuite';

/// The User-Agent a map download sends with every request, the TileJSON
/// included.
///
/// OpenFreeMap's terms ask for one that identifies the app; a client's
/// default (`Dart/<version> (dart:io)`) is shared by every Dart program
/// there is. No address of anybody in it, only the app, its version and
/// where its code is.
String mapDownloadUserAgent([String? version]) {
  final named = version == null || version.isEmpty
      ? 'PreppSuite'
      : 'PreppSuite/$version';
  return '$named (offline map download; +$_projectUrl)';
}

/// [mapDownloadUserAgent] with the installed version, or without a
/// version where the platform does not say.
Future<String> installedMapDownloadUserAgent() async {
  try {
    return mapDownloadUserAgent((await PackageInfo.fromPlatform()).version);
  } on Object {
    return mapDownloadUserAgent();
  }
}
