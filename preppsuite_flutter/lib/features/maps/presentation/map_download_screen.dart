import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/progress_text.dart';
import '../../../core/error_text.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../downloads/application/byte_size.dart';
import '../application/continents.dart';
import '../application/map_area_download.dart';
import '../application/map_download_plan.dart';
import '../application/map_download_providers.dart';
import '../application/map_source_store.dart';
import '../application/place_search.dart';
import '../application/tile_download_limits.dart';
import '../application/tile_source.dart';
import 'base_map_layer.dart';
import 'map_zoom_buttons.dart';
import 'swipe_zoom.dart';

/// Overridden in tests so the screen can be driven against captured
/// geocoder answers instead of the live service.
final placeSearchProvider = Provider((ref) => PlaceSearchClient());

/// Picks an area on the map and builds an offline archive of it.
///
/// The area is the visible viewport rather than a list of regions: what
/// somebody needs offline is where they are, and no list of administrative
/// boundaries would name it.
class MapDownloadScreen extends ConsumerStatefulWidget {
  const MapDownloadScreen({super.key});

  @override
  ConsumerState<MapDownloadScreen> createState() => _MapDownloadScreenState();
}

class _MapDownloadScreenState extends ConsumerState<MapDownloadScreen> {
  final _controller = MapController();

  final _searchController = TextEditingController();

  double _zoom = 13;

  /// The place the area comes from, if one was searched for.
  ///
  /// A named place is a box of its own, not whatever happens to be on
  /// screen — which is the point: "Niedersachsen" is an area somebody can
  /// mean, and the visible rectangle around it is not.
  PlaceResult? _place;

  /// The rings around [_place], once the geocoder has been asked for
  /// them. Null while unknown; a place outside a federal country simply
  /// has no state.
  PlaceResult? _region;
  PlaceResult? _country;
  bool _resolvingRings = false;

  MapDownloadScope _scope = MapDownloadScope.place;

  List<PlaceResult>? _results;
  bool _searching = false;
  Object? _searchError;

  /// Until the slider is touched, the detail level follows the map.
  ///
  /// Opening on the whole country with the slider at 13 would mean six
  /// figures of tiles and a download button that is disabled before
  /// anyone has done anything — a screen that starts by saying no. Once
  /// a level has been chosen deliberately it stays chosen, even if that
  /// makes the area too large: that message is then an answer to
  /// something the user did.
  bool _zoomChosen = false;

  MapArea? _area;

  @override
  void dispose() {
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  static const _minDetail = MapAreaDownloader.leastUsefulZoom + 0.0;
  static const _maxDetail = 14.0;

  /// The provider new downloads come from. OpenFreeMap, the free
  /// default, until the stored choice has been read.
  MapTileProvider get _provider =>
      ref.read(mapSourceProvider).value?.provider ??
      MapTileProvider.openFreeMap;

  /// What a plan has to fit for [_provider] (#427).
  TileDownloadLimits get _limits => _provider.downloadLimits;

  void _updateArea() {
    final place = _place;
    final bounds = _controller.camera.visibleBounds;

    MapArea areaAt(int detail) =>
        place?.areaAt(detail) ??
        MapArea(
          minLongitude: bounds.west,
          minLatitude: bounds.south,
          maxLongitude: bounds.east,
          maxLatitude: bounds.north,
          maxZoom: detail,
        );

    if (!_zoomChosen) {
      // The deepest level this area still fits in, so the screen opens —
      // and a searched place lands — on something downloadable.
      _zoom =
          (deepestDetailWithin(
                    areaAt(_maxDetail.round()),
                    limits: _limits,
                    lowest: _minDetail.round(),
                    highest: _maxDetail.round(),
                  ) ??
                  _minDetail.round())
              .toDouble();
    }

    setState(() => _area = areaAt(_zoom.round()));
  }

  /// Four tiles in flight at a time, each a couple of hundred
  /// milliseconds. Rounded up to a full minute: this is a figure to
  /// decide by, not to plan around.
  static int _minutesFor(int tiles) {
    final seconds = tiles * 0.2 / 4;
    return (seconds / 60).ceil().clamp(1, 100000);
  }

  Future<void> _search(AppLocalizations l10n) async {
    setState(() {
      _searching = true;
      _searchError = null;
      _results = null;
    });

    try {
      final results = await ref
          .read(placeSearchProvider)
          .search(
            _searchController.text,
            language: Localizations.localeOf(context).languageCode,
          );
      if (!mounted) return;
      setState(() {
        _results = results;
        _searching = false;
      });
      if (results.isNotEmpty) await _offerResults(results, l10n);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _searchError = error;
        _searching = false;
      });
    }
  }

  Future<void> _offerResults(
    List<PlaceResult> results,
    AppLocalizations l10n,
  ) async {
    final chosen = await showModalBottomSheet<PlaceResult>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final result in results)
              ListTile(
                title: Text(result.name),
                subtitle: Text(
                  result.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  '${result.areaAt(_maxDetail.round()).tileCount}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () => Navigator.of(context).pop(result),
              ),
          ],
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    _usePlace(chosen);
  }

  /// The continent the chosen place sits on, if it sits on one.
  ///
  /// Read from a table rather than the geocoder — see continents.dart.
  Continent? get _continent {
    final place = _place;
    if (place == null) return null;
    // A place is a box here, not a point; its middle is what decides.
    return continentFor(
      (place.minLatitude + place.maxLatitude) / 2,
      (place.minLongitude + place.maxLongitude) / 2,
    );
  }

  String _continentLabel(Continent continent) {
    final l10n = AppLocalizations.of(context)!;
    return switch (continent) {
      Continent.europe => l10n.mapContinentEurope,
      Continent.africa => l10n.mapContinentAfrica,
      Continent.asia => l10n.mapContinentAsia,
      Continent.northAmerica => l10n.mapContinentNorthAmerica,
      Continent.southAmerica => l10n.mapContinentSouthAmerica,
      Continent.oceania => l10n.mapContinentOceania,
    };
  }

  /// The rings the chosen scope asks for, outermost first.
  List<MapDownloadRing> _rings() {
    final place = _place;
    if (place == null) return const [];

    final rings = <MapDownloadRing>[];
    if (_scope == MapDownloadScope.continent && _continent != null) {
      rings.add(
        MapDownloadRing(
          label: _continentLabel(_continent!),
          box: _continent!.areaAt(14),
        ),
      );
    }
    if (_scope.index >= MapDownloadScope.country.index && _country != null) {
      rings.add(
        MapDownloadRing(label: _country!.name, box: _country!.areaAt(14)),
      );
    }
    if (_scope != MapDownloadScope.place && _region != null) {
      rings.add(
        MapDownloadRing(label: _region!.name, box: _region!.areaAt(14)),
      );
    }
    rings.add(MapDownloadRing(label: place.name, box: place.areaAt(14)));
    return rings;
  }

  MapDownloadPlan? _plan({TileDownloadLimits? limits}) {
    final place = _place;
    if (place == null) {
      final area = _area;
      return area == null ? null : MapDownloadPlan.single(area);
    }
    return staggeredPlan(
      rings: _rings(),
      limits: limits ?? _limits,
      worldLabel: AppLocalizations.of(context)!.mapDownloadWorldBase,
    );
  }

  /// Asks the geocoder for the state and the country the place sits in.
  ///
  /// Two more requests, a second apart, because Nominatim asks for no
  /// more than one a second — and because its address breakdown gives
  /// names, not boxes.
  Future<void> _resolveRings(PlaceResult place) async {
    setState(() {
      _region = null;
      _country = null;
      _resolvingRings = true;
    });

    final client = ref.read(placeSearchProvider);
    final language = Localizations.localeOf(context).languageCode;

    PlaceResult? region;
    PlaceResult? country;
    try {
      final stateName = place.stateName;
      if (stateName != null && stateName != place.name) {
        region = await client.resolve(stateName, language: language);
        await Future<void>.delayed(const Duration(milliseconds: 1100));
      }
      final countryName = place.countryName;
      if (countryName != null && countryName != place.name) {
        country = await client.resolve(countryName, language: language);
      }
    } on Object {
      // The place itself is still downloadable; only the outer rings are
      // not on offer.
    }

    if (!mounted) return;
    setState(() {
      _region = region;
      _country = country;
      _resolvingRings = false;
    });
  }

  void _usePlace(PlaceResult place) {
    _place = place;
    _scope = MapDownloadScope.place;
    // The level was chosen for the last area; this one gets its own.
    _zoomChosen = false;

    _controller.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds(
          LatLng(place.minLatitude, place.minLongitude),
          LatLng(place.maxLatitude, place.maxLongitude),
        ),
        padding: const EdgeInsets.all(24),
      ),
    );
    _updateArea();
    unawaited(_resolveRings(place));
  }

  /// The tiles of [plan] below the levels the world is fetched to with the
  /// user's own key. Compared by all its tiles, that key would seem to add
  /// detail to every town, and it is only the deeper world base (#503).
  static int _tilesOfPlace(MapDownloadPlan? plan) {
    const from = MapArea.worldBaseZoom + 1;
    var tiles = 0;
    for (final MapDownloadStep(:area) in plan?.steps ?? const []) {
      if (area.maxZoom < from) continue;
      tiles += area.band(math.max(area.minZoom, from), area.maxZoom).tileCount;
    }
    return tiles;
  }

  Future<void> _start(AppLocalizations l10n) async {
    final plan = _plan();
    if (plan == null) return;

    final place = _place;
    await ref
        .read(mapDownloadProvider.notifier)
        .start(
          plan: plan,
          label: place == null
              ? l10n.mapDownloadLabel('${plan.maxZoom}')
              : '${place.name} (${plan.maxZoom})',
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final download = ref.watch(mapDownloadProvider);

    // Another provider allows another plan; an area whose level was not
    // chosen by hand gets the deepest the new one allows.
    ref.watch(mapSourceProvider);
    ref.listen(mapSourceProvider, (_, _) {
      if (_area != null) _updateArea();
    });

    return Scaffold(
      appBar: AppBar(title: Text(l10n.mapDownloadTitle)),
      body: LayoutBuilder(
        builder: (context, room) => Column(
          children: [
            Expanded(
              child: SwipeZoom(
                // A Magic Mouse has no wheel; see swipe_zoom.dart.
                controller: _controller,
                child: FlutterMap(
                  mapController: _controller,
                  options: MapOptions(
                    initialCenter: const LatLng(51.16, 10.45),
                    initialZoom: 6,
                    onMapReady: _updateArea,
                    onPositionChanged: (_, hasGesture) {
                      // Moving the map by hand means the area is whatever is
                      // on screen again; moving it to fit a searched place
                      // does not, which is what `hasGesture` separates.
                      if (hasGesture) _place = null;
                      _updateArea();
                    },
                  ),
                  children: [
                    const BaseMapLayer(),
                    MapZoomButtons(controller: _controller),
                    BaseMapAttribution(l10n: l10n),
                  ],
                ),
              ),
            ),
            Material(
              elevation: 8,
              child: SafeArea(
                top: false,
                // The panel is tall — search, scope, source, the plan ring
                // by ring — and on a phone it would take the whole screen
                // and leave the map a strip. Capped and scrollable instead,
                // so the map always keeps most of the height. With the
                // keyboard up less than that is left, and the panel takes
                // what there is.
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: math.min(
                      MediaQuery.sizeOf(context).height * 0.55,
                      math.max(
                        0,
                        room.maxHeight - MediaQuery.paddingOf(context).bottom,
                      ),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (download.running)
                            _Running(l10n: l10n, state: download)
                          else if (download.isIdle) ...[
                            const _Unfinished(),
                            ..._chooser(l10n, theme),
                          ] else if (download.finishedPath != null)
                            _Finished(l10n: l10n, state: download)
                          else if (download.error != null)
                            _Failed(l10n: l10n, error: download.error!),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _chooser(AppLocalizations l10n, ThemeData theme) {
    final area = _area;
    final tiles = area?.tileCount ?? 0;
    final limits = _limits;
    final bytes = area?.estimatedBytes ?? 0;
    final tooLarge = !limits.fits(tileCount: tiles, estimatedBytes: bytes);

    final place = _place;
    final plan = _plan();
    final deepest = area == null
        ? null
        : deepestDetailWithin(
            area,
            limits: limits,
            lowest: _minDetail.round(),
            highest: _maxDetail.round(),
          );

    // What the same choice would come to without OpenFreeMap's limit, so
    // the screen can say what the user's own key would add (#427).
    final ownKeyLimits = MapTileProvider.mapTiler.downloadLimits;
    final int? ownKeyTiles;
    if (_provider == MapTileProvider.mapTiler) {
      ownKeyTiles = null;
    } else if (place == null) {
      final ownKeyDeepest = area == null
          ? null
          : deepestDetailWithin(
              area,
              limits: ownKeyLimits,
              lowest: _minDetail.round(),
              highest: _maxDetail.round(),
            );
      ownKeyTiles = ownKeyDeepest == null || ownKeyDeepest <= (deepest ?? 0)
          ? null
          : area!.withDetail(ownKeyDeepest).tileCount;
    } else {
      final ownKeyPlan = _plan(limits: ownKeyLimits);
      ownKeyTiles = _tilesOfPlace(ownKeyPlan) <= _tilesOfPlace(plan)
          ? null
          : ownKeyPlan!.tileCount;
    }
    final tileFormat = NumberFormat.decimalPattern(l10n.localeName);

    return [
      TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          labelText: l10n.mapDownloadSearchHint,
          prefixIcon: const Icon(Icons.search),
          border: const OutlineInputBorder(),
          isDense: true,
          suffixIcon: _searching
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  // An arrow says nothing on its own, and a screen reader
                  // reads an IconButton by its tooltip.
                  tooltip: l10n.mapDownloadSearchAction,
                  onPressed: () => _search(l10n),
                ),
        ),
        onSubmitted: (_) => _search(l10n),
      ),
      if (_searchError != null) ...[
        const SizedBox(height: 4),
        Text(
          // In words, not the exception's own English (#344).
          l10n.mapDownloadSearchFailed(describeError(l10n, _searchError!)),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
      ] else if (_results != null && _results!.isEmpty) ...[
        const SizedBox(height: 4),
        Text(l10n.mapDownloadSearchNoResults, style: theme.textTheme.bodySmall),
      ],
      const SizedBox(height: 8),
      Row(
        children: [
          Icon(
            place == null ? Icons.crop_free : Icons.place_outlined,
            size: 18,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              place == null
                  ? l10n.mapDownloadAreaViewport
                  : l10n.mapDownloadAreaPlace(place.name, place.kind),
              style: theme.textTheme.titleSmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      if (place != null) ...[
        const SizedBox(height: 8),
        SegmentedButton<MapDownloadScope>(
          segments: [
            ButtonSegment(
              value: MapDownloadScope.place,
              label: Text(l10n.mapDownloadScopePlace),
            ),
            if (_region != null)
              ButtonSegment(
                value: MapDownloadScope.region,
                label: Text(l10n.mapDownloadScopeRegion),
              ),
            if (_country != null)
              ButtonSegment(
                value: MapDownloadScope.country,
                label: Text(l10n.mapDownloadScopeCountry),
              ),
            if (_country != null && _continent != null)
              ButtonSegment(
                value: MapDownloadScope.continent,
                label: Text(l10n.mapDownloadScopeContinent),
              ),
          ],
          selected: {_scope},
          showSelectedIcon: false,
          onSelectionChanged: (selection) =>
              setState(() => _scope = selection.first),
        ),
        if (_resolvingRings) ...[
          const SizedBox(height: 4),
          Text(l10n.mapDownloadResolving, style: theme.textTheme.bodySmall),
        ],
      ],
      const SizedBox(height: 4),
      const _SourcePicker(),
      if (_provider == MapTileProvider.openFreeMap) ...[
        const SizedBox(height: 4),
        Text(
          openFreeMapLimitText(l10n),
          style: theme.textTheme.bodySmall,
        ),
      ],
      const SizedBox(height: 8),
      // With a place chosen the plan decides the levels ring by ring, so
      // a single slider would be describing something that no longer
      // exists. The viewport keeps it.
      if (place == null) ...[
        Row(
          children: [
            Text(l10n.mapDownloadZoomLabel, style: theme.textTheme.labelLarge),
            Expanded(
              child: Slider(
                value: _zoom,
                min: _minDetail,
                max: _maxDetail,
                divisions: (_maxDetail - _minDetail).round(),
                label: '${_zoom.round()}',
                onChanged: (value) {
                  setState(() {
                    _zoom = value;
                    _zoomChosen = true;
                  });
                  _updateArea();
                },
              ),
            ),
            Text('${_zoom.round()}', style: theme.textTheme.labelLarge),
          ],
        ),
        Text(
          _zoomChosen ? l10n.mapDownloadZoomHint : l10n.mapDownloadDetailAuto,
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Text(
          tooLarge
              ? l10n.mapDownloadTooLarge('$tiles', formatByteSize(bytes))
              // Rough on purpose: a tile of a city centre is many times
              // the size of one of a field, and neither is known before
              // it is fetched.
              : l10n.mapDownloadTileCount(
                  '$tiles',
                  formatByteSize(bytes),
                ),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: tooLarge ? theme.colorScheme.error : null,
          ),
        ),
        // Says where the ceiling is, not only that one was hit: the
        // levels differ by a factor of four, so "too many" on its own is
        // no guidance at all.
        if (area != null &&
            deepest != null &&
            deepest < _maxDetail.round()) ...[
          const SizedBox(height: 4),
          Text(
            l10n.mapDownloadDeepestPossible(
              '${area.withDetail(_maxDetail.round()).tileCount}',
              '$deepest',
            ),
            style: theme.textTheme.bodySmall,
          ),
        ],
        if (ownKeyTiles != null) ...[
          const SizedBox(height: 4),
          Text(
            l10n.mapDownloadOwnKeyWouldGive(tileFormat.format(ownKeyTiles)),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ] else if (plan == null) ...[
        Text(
          l10n.mapDownloadNoPlan,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
        if (ownKeyTiles != null) ...[
          const SizedBox(height: 4),
          Text(
            l10n.mapDownloadOwnKeyWouldGive(tileFormat.format(ownKeyTiles)),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ] else ...[
        if (plan.steps.length > 1) ...[
          Text(l10n.mapDownloadStaggered, style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
        ],
        for (final step in plan.steps)
          Text(
            l10n.mapDownloadStep(
              step.label,
              '${step.area.minZoom}',
              '${step.area.maxZoom}',
              '${step.tileCount}',
            ),
            style: theme.textTheme.bodySmall,
          ),
        const SizedBox(height: 6),
        Text(
          l10n.mapDownloadTileCount(
            '${plan.tileCount}',
            formatByteSize(plan.estimatedBytes),
          ),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 2),
        Text(
          l10n.mapDownloadEstimatedTime('${_minutesFor(plan.tileCount)}'),
          style: theme.textTheme.bodySmall,
        ),
        if (ownKeyTiles != null) ...[
          const SizedBox(height: 4),
          Text(
            l10n.mapDownloadOwnKeyWouldGive(tileFormat.format(ownKeyTiles)),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
      const SizedBox(height: 4),
      Text(l10n.mapDownloadPolite, style: theme.textTheme.bodySmall),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: plan == null || plan.tileCount == 0
            ? null
            : () => _start(l10n),
        icon: const Icon(Icons.download_outlined),
        label: Text(l10n.mapDownloadAction),
      ),
    ];
  }
}

/// Offers to pick up a download a previous run left behind.
///
/// Shown above the chooser rather than instead of it: starting something
/// else has to stay possible, and that is what discarding is for.
class _Unfinished extends ConsumerWidget {
  const _Unfinished();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final unfinished = ref.watch(unfinishedDownloadProvider).value;
    if (unfinished == null) return const SizedBox.shrink();

    final session = unfinished.session;
    // A download begun before OpenFreeMap's limits (#427) may be larger
    // than they allow. Resuming it would only be refused; the card says
    // why instead of offering it.
    final provider =
        ref.watch(mapSourceProvider).value?.provider ??
        MapTileProvider.openFreeMap;
    final overLimit = session.plan.tileCount > provider.downloadLimits.tiles;
    return Card(
      color: theme.colorScheme.secondaryContainer,
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.mapDownloadUnfinishedTitle,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 2),
            Text(
              l10n.mapDownloadUnfinishedBody(
                session.label,
                '${unfinished.stored}',
                '${session.plan.tileCount}',
              ),
              style: theme.textTheme.bodySmall,
            ),
            if (overLimit) ...[
              const SizedBox(height: 4),
              Text(
                describeError(
                  l10n,
                  MapDownloadOverLimit(
                    limit: MapDownloadLimit.tiles,
                    provider: provider,
                    limits: provider.downloadLimits,
                  ),
                ),
                style: theme.textTheme.bodySmall,
              ),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () =>
                      ref.read(mapDownloadProvider.notifier).discard(),
                  child: Text(l10n.mapDownloadDiscardAction),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: overLimit
                      ? null
                      : () => ref
                            .read(mapDownloadProvider.notifier)
                            .resumeSession(session),
                  child: Text(l10n.mapDownloadResumeAction),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Running extends ConsumerWidget {
  const _Running({required this.l10n, required this.state});

  final AppLocalizations l10n;
  final MapDownloadState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = state.progress;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.mapDownloadRunning(
            '${progress?.done ?? 0}',
            '${progress?.total ?? 0}',
            formatByteSize(progress?.bytes ?? 0),
          ),
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: progress?.fraction,
          semanticsValue: percentValue(l10n, progress?.fraction),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => ref.read(mapDownloadProvider.notifier).cancel(),
          child: Text(l10n.downloadCancelAction),
        ),
      ],
    );
  }
}

class _Finished extends ConsumerWidget {
  const _Finished({required this.l10n, required this.state});

  final AppLocalizations l10n;
  final MapDownloadState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          switch (state.shortened) {
            null => l10n.mapDownloadFinished,
            (:final to, :final planned) => l10n.mapDownloadShortened(
              '$to',
              '$planned',
              formatByteSize(
                OpenFreeMapTerms.bytesPerDownload,
                locale: l10n.localeName,
              ),
            ),
          },
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: () {
            ref.read(mapDownloadProvider.notifier).dismiss();
            Navigator.of(context).pop();
          },
          child: Text(l10n.downloadDismissAction),
        ),
      ],
    );
  }
}

class _Failed extends ConsumerWidget {
  const _Failed({required this.l10n, required this.error});

  final AppLocalizations l10n;
  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          describeError(l10n, error),
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => ref.read(mapDownloadProvider.notifier).dismiss(),
          child: Text(l10n.downloadRetryAction),
        ),
      ],
    );
  }
}

/// Which provider the tiles come from, and the key for the one that needs
/// one.
class _SourcePicker extends ConsumerStatefulWidget {
  const _SourcePicker();

  @override
  ConsumerState<_SourcePicker> createState() => _SourcePickerState();
}

class _SourcePickerState extends ConsumerState<_SourcePicker> {
  final _keyController = TextEditingController();
  bool _keyLoaded = false;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  /// Stores a choice, then has the screen and the next download read it.
  ///
  /// Through the container taken before the wait, not through `ref` after
  /// it (#436): the screen can be closed before the store has written, and
  /// [mapSourceProvider] lives on without it. The closed screen's `ref`
  /// threw, and an invalidation skipped would leave every download with
  /// the old provider and key until the next start.
  Future<void> _store(Future<void> Function(MapSourceStore store) write) async {
    final providers = ProviderScope.containerOf(context, listen: false);
    await write(const MapSourceStore());
    providers.invalidate(mapSourceProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // The protected key store is asynchronous. The key-less source is the
    // safe default, so show the picker immediately instead of leaving a
    // blank gap while a platform credential store wakes up.
    final sourceValue = ref.watch(mapSourceProvider);
    final source = sourceValue is AsyncData
        ? sourceValue.requireValue
        : (provider: MapTileProvider.openFreeMap, apiKey: null);
    final provider = source.provider;
    if (!_keyLoaded) {
      _keyController.text = source.apiKey ?? '';
      _keyLoaded = true;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<MapTileProvider>(
          key: ValueKey(provider),
          initialValue: provider,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.mapDownloadSourceLabel,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          items: [
            DropdownMenuItem(
              value: MapTileProvider.openFreeMap,
              child: Text(l10n.mapDownloadSourceOpenFreeMap),
            ),
            DropdownMenuItem(
              value: MapTileProvider.mapTiler,
              child: Text(l10n.mapDownloadSourceMapTiler),
            ),
          ],
          onChanged: (value) async {
            if (value == null) return;
            await _store((store) => store.useProvider(value));
          },
        ),
        if (provider == MapTileProvider.mapTiler) ...[
          const SizedBox(height: 8),
          TextField(
            controller: _keyController,
            decoration: InputDecoration(
              labelText: l10n.mapDownloadApiKeyLabel,
              helperText: l10n.mapDownloadApiKeyHint,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onSubmitted: (value) async {
              await _store((store) => store.saveApiKey(value));
            },
          ),
        ],
      ],
    );
  }
}

/// What OpenFreeMap allows one download (#427): said where the area is
/// chosen.
String openFreeMapLimitText(AppLocalizations l10n) {
  const limits = TileDownloadLimits.openFreeMap;
  final numbers = NumberFormat.decimalPattern(l10n.localeName);
  return l10n.mapDownloadOpenFreeMapLimit(
    DateFormat.yMd(l10n.localeName).format(OpenFreeMapTerms.updated),
    numbers.format(limits.tiles),
    formatByteSize(limits.bytes!, locale: l10n.localeName),
  );
}
