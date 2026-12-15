import 'dart:async' show unawaited;
import 'dart:typed_data';

import 'package:flutter/material.dart' show Brightness;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart' show Theme;

import '../../../core/http_client.dart';
import 'offline_map_providers.dart' show mapThemeProvider;
import 'tile_source.dart';
import '../../../core/app_user_agent.dart';

/// The map from the network: OpenFreeMap's vector tiles, drawn by the same
/// renderer and in the same style as the offline map (#424).
///
/// It used to be the raster tiles of the OpenStreetMap Foundation's own
/// tile servers. Those are run for editing and light use; the OSMF's tile
/// usage policy counts an app handed out to the public as heavy use and
/// may block it without notice, and a preparedness app whose map goes
/// blank because somebody else's server stopped answering it has picked
/// the wrong server. OpenFreeMap allows commercial apps, sets
/// no limit on map views, needs no key and no account -- and it is where
/// the offline map is downloaded from already. Same schema, same style: the
/// map looks the same with an archive and without one, labels in German
/// included, and the dark map is the turned style rather than a filter laid
/// over finished pictures.
///
/// The tile address is read from OpenFreeMap's TileJSON, not compiled in,
/// for the reason [TileSourceClient] gives: the path carries the date of
/// the planet build and moves with every new one.
class OpenFreeMapTileProvider implements VectorTileProvider {
  OpenFreeMapTileProvider({
    http.Client? httpClient,
    this.onFailure,
    DateTime Function()? clock,
  }) : _http = httpClient ?? TimeoutClient(),
       _clock = clock ?? DateTime.now;

  final http.Client _http;
  final DateTime Function() _clock;

  /// Called whenever a tile did not arrive for a reason other than "there
  /// is no tile there": no connection, a timeout, a server that refused or
  /// failed. The map says so, rather than leaving an empty square that
  /// reads as a fault in the app.
  final void Function()? onFailure;

  /// How long a read description is used before it is read again.
  ///
  /// OpenFreeMap serves it with `max-age=3600`, and the dated path in it
  /// stops being the current one with the next planet build. An app left
  /// open for days would otherwise keep asking for a build that is gone.
  static const descriptionLifetime = Duration(hours: 1);

  Future<VectorTileSource>? _description;
  DateTime? _describedAt;

  /// The OpenMapTiles schema ends at 14; the renderer draws deeper zoom
  /// levels from the zoom-14 tile, as it does from an archive.
  @override
  int get maximumZoom => 14;

  @override
  int get minimumZoom => 0;

  /// 512-pixel tiles, as in the archive; see `PmTilesVectorTileProvider`.
  @override
  TileOffset get tileOffset => TileOffset.mapbox;

  @override
  TileProviderType get type => TileProviderType.vector;

  @override
  Future<Uint8List> provide(TileIdentity tile) async {
    final http.Response response;
    try {
      final source = await _source();
      response = await _http.get(
        source.tileUrl(tile.z, tile.x, tile.y),
        // Who is asking. OpenFreeMap asks an app that downloads from it
        // to name itself, and the map does the same, with the installed
        // version (#437).
        headers: {'User-Agent': currentAppUserAgent()},
      );
    } on Exception catch (error) {
      // No connection, a timeout, or no usable description: in each case
      // the tile did not arrive, and asking again later may well work.
      onFailure?.call();
      throw ProviderException(message: '$error', retryable: Retryable.retry);
    }

    final status = response.statusCode;
    if (status == 200) return response.bodyBytes;
    if (status == 204 || status == 404) {
      // Nothing there to draw, which the renderer shows as an empty tile.
      throw ProviderException(
        message: 'no tile at ${tile.key()}',
        statusCode: status,
        retryable: Retryable.none,
      );
    }
    onFailure?.call();
    throw ProviderException(
      message: 'the tile server answered $status',
      statusCode: status,
      retryable: Retryable.retry,
    );
  }

  /// The description, read if there is no current one.
  ///
  /// The map waits for it before it sets up a renderer: without it there
  /// is nothing to draw, and a device without a connection is better told
  /// once than once for every tile on screen.
  Future<VectorTileSource> describe() => _source();

  /// The description names the app as the tiles do; without a value of
  /// its own the client would say "offline map download" (#427).
  Future<VectorTileSource> _describe() => TileSourceClient(
    httpClient: _http,
    userAgent: currentAppUserAgent(),
  ).load(MapTileProvider.openFreeMap);

  /// The description, read once and shared by every tile asked for while
  /// it is read. A failed read is forgotten, so the next tile asks again
  /// instead of every tile failing on one bad moment.
  Future<VectorTileSource> _source() {
    final now = _clock();
    final current = _description;
    final describedAt = _describedAt;
    if (current != null &&
        describedAt != null &&
        now.difference(describedAt) < descriptionLifetime) {
      return current;
    }

    final loading = _describe();
    _description = loading;
    _describedAt = now;
    unawaited(
      loading.then<void>(
        (_) {},
        onError: (Object _) {
          if (identical(_description, loading)) _description = null;
        },
      ),
    );
    return loading;
  }
}

/// The style of the online map: the offline map's, under an id of its own.
///
/// The renderer files every picture it draws under the theme's id and the
/// tile's coordinates, in Flutter's image cache and on disk, and under
/// nothing else. With one id for both maps, a square drawn from the archive
/// would be handed back when the map switched to the network, including
/// the empty squares past the edge of the archive.
final onlineMapThemeProvider = Provider.family<Theme, Brightness>((
  ref,
  brightness,
) {
  final theme = ref.watch(mapThemeProvider(brightness));
  return theme.copyWith(id: '${theme.id}-online');
});
