import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart' as vtr;

import '../../../l10n/generated/app_localizations.dart';
import '../../../core/feature_activity.dart';
import '../../../core/http_client.dart';
import '../../../core/memory_pressure_listener.dart';
import '../application/map_source_preference.dart';
import '../application/offline_map_providers.dart';
import '../application/online_map_tiles.dart';
import '../application/pmtiles_tile_provider.dart';
import '../application/vector_tile_disk_cache.dart';

/// The map itself, from a local archive when there is one and from
/// OpenFreeMap's tile servers otherwise (#424) -- the same vector tiles,
/// drawn in the same style, so the two look alike.
///
/// The fallback is the point: an offline map is a large download that most
/// people will not have made, and a preparedness app whose map is blank
/// until they do would be worse than one that simply needs a connection.
///
/// The user can also send it to the network with an archive open, which
/// is what [mapSourceProvider] carries: an extract ends at the edge of
/// what was downloaded, and looking past that edge should not mean
/// forgetting the archive to do it.
class BaseMapLayer extends ConsumerStatefulWidget {
  const BaseMapLayer({super.key});

  /// How long a map that is no longer being looked at keeps its renderer.
  ///
  /// It used to be dropped the moment the tab lost focus, which made
  /// every return to the map a cold start: the parsed-tile cache went
  /// with it, and the whole screenful had to be read, decoded and
  /// rasterised again. Measured on a 1.9 GB country extract, opening the
  /// archive is 3 ms and the first tile 8 ms — but reading and decoding a
  /// screenful of 48 tiles is 117 ms of work that was being repeated for
  /// nothing every time somebody checked the shopping list and came back.
  ///
  /// A minute rather than forever, because there are two map
  /// destinations and their caches are 48 MiB each on desktop. Somebody
  /// switching tabs gets the map back instantly; somebody who has moved
  /// on gets the memory back. Memory pressure ends it early.
  static const releaseGrace = Duration(seconds: 60);

  @override
  ConsumerState<BaseMapLayer> createState() => _BaseMapLayerState();
}

class _BaseMapLayerState extends ConsumerState<BaseMapLayer> {
  late final MemoryPressureListener _memory;
  int _cacheGeneration = 0;
  bool _lowMemory = false;

  /// Whether the renderer has actually been let go.
  bool _released = false;
  Timer? _release;

  /// Whether this map is the one on screen. Kept as a field so the
  /// memory-pressure callback can act on it without a build context.
  bool _active = true;

  @override
  void initState() {
    super.initState();
    _memory = MemoryPressureListener(() {
      if (!mounted) return;
      setState(() {
        _lowMemory = true;
        _cacheGeneration++;
        // Pressure ends the grace period outright. Holding a cache for a
        // map nobody is looking at is exactly what there is no room for.
        if (!_active) {
          _release?.cancel();
          _release = null;
          _released = true;
        }
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // FeatureActivity is an inherited widget, so this runs on every
    // change of it — which is what starts and stops the grace period.
    _active = FeatureActivity.of(context);
    if (_active) {
      _release?.cancel();
      _release = null;
      if (_released) setState(() => _released = false);
      return;
    }

    if (_released || _release != null) return;
    _release = Timer(BaseMapLayer.releaseGrace, () {
      if (mounted) setState(() => _released = true);
    });
  }

  @override
  void dispose() {
    _release?.cancel();
    _memory.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Still read, and still the thing that decides — a released renderer
    // stays released until this says the map is being looked at again.
    final active = FeatureActivity.of(context);
    if (!active && _released) return const SizedBox.shrink();
    final brightness = Theme.of(context).brightness;
    final archive = usesOfflineMap(ref)
        ? ref.watch(offlineMapProvider).value?.archive
        : null;

    if (archive != null) {
      return _vectorLayer(
        // The archive is part of the key (#292). The layer compares its
        // theme and nothing about its tile providers when it is handed new
        // ones, and its caches keep the provider they were made with: a map
        // still on screen when another archive was taken into use went on
        // reading the one just closed, and every tile not yet in memory
        // stayed blank.
        key: ValueKey((_cacheGeneration, archive)),
        // The archive is part of the theme's id as well, because the
        // rendered tiles are cached under it, in a cache the whole app
        // shares (#427); see [archiveMapThemeProvider].
        theme: ref.watch(
          archiveMapThemeProvider((
            brightness: brightness,
            archive: archive.header.fingerprint,
          )),
        ),
        tiles: PmTilesVectorTileProvider(archive),
        cacheFolder: offlineVectorTileCacheFolder,
      );
    }

    // Nothing to draw until OpenFreeMap has said where its tiles are; the
    // notice above the map says why, and [onlineMapReadyProvider] keeps
    // asking.
    if (!ref.watch(onlineMapReadyProvider).hasValue) {
      return const SizedBox.shrink();
    }

    // The network, through the same renderer and the same style: dark
    // where the app is dark, because the style is turned, not the
    // pictures. Its own theme id and its own folder keep what it draws and
    // fetches apart from the archive's; see [onlineMapThemeProvider] and
    // [onlineVectorTileCacheFolder].
    return _vectorLayer(
      key: ValueKey(('online', _cacheGeneration)),
      theme: ref.watch(onlineMapThemeProvider(brightness)),
      tiles: ref.watch(onlineMapTilesProvider),
      cacheFolder: onlineVectorTileCacheFolder,
      // OpenFreeMap builds the planet about once a week, and the file names
      // in the cache do not say which build a tile is from.
      fileCacheTtl: const Duration(days: 7),
    );
  }

  /// One renderer for both sources, with the budgets below.
  Widget _vectorLayer({
    required Key key,
    required vtr.Theme theme,
    required VectorTileProvider tiles,
    Future<Directory> Function()? cacheFolder,
    Duration fileCacheTtl = VectorTileLayer.defaultCacheTtl,
  }) {
    final mobile = Platform.isAndroid || Platform.isIOS;
    return VectorTileLayer(
      key: key,
      theme: theme,
      // The source name is the one the built-in style refers to; whether
      // the tiles behind it come from a file or a server is the whole
      // difference between the two maps.
      tileProviders: TileProviders({'openmaptiles': tiles}),
      // The library types this through a conditional import, and the
      // analyzer reads its web stub, where a folder is a String. On every
      // platform this app is built for it is dart:io's Directory, which is
      // what this hands over.
      cacheFolder: cacheFolder as dynamic,
      fileCacheTtl: fileCacheTtl,
      // A map keeps its renderer while it is on screen and for
      // [BaseMapLayer.releaseGrace] after. Pressure recreates it with a smaller
      // budget, or drops it outright where it is not on screen; the map
      // camera remains in its parent either way.
      memoryTileCacheMaxSize:
          (_lowMemory
              ? 8
              : mobile
              ? 16
              : 48) *
          1024 *
          1024,
      memoryTileDataCacheMaxSize: _lowMemory
          ? 16
          : mobile
          ? 32
          : 80,
      // Show a coarser tile rather than nothing while the right one is
      // still being read or fetched; 3 is the most the library allows. It
      // reads this in its vector mode only, which this layer does not use.
      // Where there is no right tile at all -- a staggered download stops
      // at a shallower zoom outside the chosen region -- the archive's
      // provider cuts one out of the level above
      // ([PmTilesVectorTileProvider.levelsAbove], #503).
      maximumTileSubstitutionDifference: 3,
      concurrency: _lowMemory
          ? 1
          : mobile
          ? 2
          : _renderConcurrency,
    );
  }
}

/// Desktop render workers use half the available cores, bounded at 4–8.
/// Mobile uses two workers; after memory pressure all platforms use one.
int get _renderConcurrency => (Platform.numberOfProcessors ~/ 2).clamp(4, 8);

/// Whether the map is currently drawing from the archive.
///
/// One reading of the two providers, in one place: the layer needs it to
/// pick a source, the attribution to name it, and the map screen to say
/// so — and all three saying something different would be worse than any
/// one of them being wrong.
bool usesOfflineMap(WidgetRef ref) {
  if (ref.watch(mapSourceProvider) == MapSourcePreference.online) return false;
  return ref.watch(offlineMapProvider).value?.isReady ?? false;
}

/// The credit for whichever map is actually being shown.
///
/// Every source asks for it in its terms, and they are not the same
/// sentence: OpenFreeMap asks for its own, „OpenFreeMap © OpenMapTiles
/// Data from OpenStreetMap“, wherever its tiles are drawn (#424). An
/// archive names who served its tiles as well (#427): one downloaded from
/// OpenFreeMap gets OpenFreeMap's sentence, one from MapTiler the
/// „© MapTiler © OpenStreetMap contributors“ MapTiler's terms ask for,
/// and any other the OpenStreetMap and OpenMapTiles credit.
String baseMapCredit(AppLocalizations l10n, WidgetRef ref) {
  if (!usesOfflineMap(ref)) return l10n.mapAttributionOnline;
  return offlineMapCredit(l10n, ref.watch(offlineMapProvider).value?.credit);
}

/// The credit for a map drawn from the archive, on the screen or on paper.
String offlineMapCredit(AppLocalizations l10n, MapCredit? credit) =>
    switch (credit) {
      MapCredit.mapTiler => l10n.mapAttributionMapTiler,
      MapCredit.openFreeMap => l10n.mapAttributionOnline,
      MapCredit.openMapTiles || null => l10n.mapAttributionOffline,
    };

/// Credit for whichever map is actually being shown; see [baseMapCredit].
///
/// Still on flutter_map's `RichAttributionWidget`, which 8.4 deprecates for
/// `ExpandableAttributionLayer` (#441). The new layer opens by itself for
/// three seconds and labels its button in English, so moving over is a
/// change to how the credit looks, not part of the version update (#475);
/// the old widget stays until flutter_map's next major version.
class BaseMapAttribution extends ConsumerWidget {
  const BaseMapAttribution({
    super.key,
    required this.l10n,
    this.compact = false,
    // ignore: deprecated_member_use
    this.alignment = AttributionAlignment.bottomRight,
  });

  final AppLocalizations l10n;

  /// Bottom left where a screen keeps its own button bottom right.
  // ignore: deprecated_member_use
  final AttributionAlignment alignment;

  /// Written out small rather than behind a button, for a map that is
  /// only looked at: a preview has neither the room for the button's
  /// popup nor the gestures to open it, and a credit nobody can reach is
  /// no credit. Placed by the caller, outside the map (#427).
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final credit = baseMapCredit(l10n, ref);

    if (compact) {
      final theme = Theme.of(context);
      return DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(alpha: .85),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Text(
            credit,
            style: theme.textTheme.labelSmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    // ignore: deprecated_member_use
    return RichAttributionWidget(
      alignment: alignment,
      attributions: [
        // ignore: deprecated_member_use
        TextSourceAttribution(
          credit,
          // The strings carry their own „©“, in the places the sources
          // ask for it. The widget's default puts one more in front, which
          // made „© © OpenStreetMap contributors“ and would credit
          // OpenFreeMap with a copyright it does not claim.
          prependCopyright: false,
        ),
      ],
    );
  }
}

/// The one tile provider every online map shares, so the description is
/// read once and the connection kept, rather than per map on screen.
final onlineMapTilesProvider = Provider<OpenFreeMapTileProvider>((ref) {
  final client = TimeoutClient();
  ref.onDispose(client.close);
  return OpenFreeMapTileProvider(
    httpClient: client,
    // A server that refuses leaves an empty square and says nothing. On a
    // map that is mostly there, that reads as a bug in the app rather than
    // as a connection that did not hold — and whoever sees it goes looking
    // in the wrong place.
    onFailure: onlineTileFailures.report,
  );
});

/// How long a map without its description waits before asking again.
///
/// Shorter than [OnlineTileFailures.window], so the notice does not lapse
/// between two attempts that both fail.
const onlineMapRetry = Duration(seconds: 15);

/// Whether the online map has its description and can be drawn.
///
/// Until it has, no renderer is set up and the notice says that the tiles
/// did not arrive — once, rather than once per tile. While it fails it is
/// asked again every [onlineMapRetry], so a map left open while the
/// connection comes back fills in by itself; a renderer's failed tile only
/// comes back once it has been panned out of view. Only while an online
/// map is built: with none, or with the archive drawing, nothing is asked.
final onlineMapReadyProvider = FutureProvider.autoDispose<void>((ref) async {
  final tiles = ref.watch(onlineMapTilesProvider);
  try {
    await tiles.describe();
  } on Object {
    onlineTileFailures.report();
    final retry = Timer(onlineMapRetry, ref.invalidateSelf);
    ref.onDispose(retry.cancel);
    rethrow;
  }
});

/// When a tile last failed to arrive from the network.
///
/// A counter and not a state: there is no "it is fine again" event to
/// listen for, so what can honestly be said is "this was still happening
/// a moment ago". The map layer is deep inside a [FlutterMap], and the
/// sentence belongs outside it, which is why this is a listenable of its
/// own rather than something handed down.
class OnlineTileFailures extends ChangeNotifier {
  DateTime? _last;

  /// How long after the last failure the notice is still worth showing.
  ///
  /// Long enough to survive a screenful of tiles arriving one by one,
  /// short enough that a connection which has come back stops being
  /// accused of something it is no longer doing.
  static const window = Duration(seconds: 20);

  bool get recent {
    final last = _last;
    return last != null && DateTime.now().difference(last) < window;
  }

  void report() {
    final previous = _last;
    _last = DateTime.now();
    // Only when it is news. A failing screenful is dozens of these a
    // second, and every one of them would rebuild the notice.
    if (previous == null || DateTime.now().difference(previous) > window) {
      notifyListeners();
    }
  }

  /// Forgets what happened — used when the map changes source, where
  /// the old source's troubles are no longer the question.
  void clear() {
    if (_last == null) return;
    _last = null;
    notifyListeners();
  }
}

final onlineTileFailures = OnlineTileFailures();
