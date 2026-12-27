import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/geolocation_service.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/offline_map_providers.dart';
import '../application/personal_place.dart';
import 'base_map_layer.dart';
import 'map_download_screen.dart';
import 'map_source_bar.dart';
import 'map_zoom_buttons.dart';
import 'nearby_screen.dart';
import 'paper_map_screen.dart';
import 'personal_places_screen.dart';
import 'swipe_zoom.dart';
import '../application/readable_position.dart';
import 'my_position_screen.dart';
import '../../emergency_points/application/emergency_points.dart';
import '../../emergency_points/application/official_registers.dart';
import '../../emergency_points/presentation/official_places_layer.dart';
import '../../first_aid/application/defibrillators.dart';
import '../../../core/error_text.dart';
import '../../../core/feature_activity.dart';

/// Roughly the centre of Germany, so the map opens on something before a
/// position or a search has resolved.
const _germanyCentre = LatLng(51.1657, 10.4515);

/// The map as a place of its own.
///
/// It used to exist only 260 pixels high inside the shelter search, with
/// the download hidden in the settings — which is a strange place for the
/// one feature that keeps working when nothing else does. Here it gets
/// the whole window, and the choice between the archive and the network
/// is a control rather than a consequence.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key, this.focus, this.focusLabel});

  /// A point the map should open on, rather than the whole country.
  ///
  /// Used by the nearby search: a list saying "Trinkwasser, 400 m
  /// nordwestlich" answers how far, not which way round the corner. The
  /// point is drawn with the same labelled marker a place search uses, so
  /// there is one way a found place looks.
  final LatLng? focus;
  final String? focusLabel;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _mapController = MapController();
  final _searchController = TextEditingController();
  final _geolocation = GeolocationService();

  LatLng? _position;

  /// The fix behind [_position], with its accuracy and the moment it was
  /// taken. "My position" is handed this rather than the bare point
  /// (#292): it did not measure again when given one, and showed a fix
  /// from the morning, or the device's last known one, as where somebody
  /// stood now -- on the page made for reading a position out.
  ReadablePosition? _fix;
  LatLng? _searchPosition;
  String? _searchLabel;
  bool _locating = false;
  int _lookupGeneration = 0;
  List<PersonalPlace> _personalPlaces = const [];

  /// The defibrillators the last search found (#117), drawn on the map
  /// because the downloaded archive has no layer for them.
  List<Defibrillator> _defibrillators = const [];
  var _showDefibrillators = true;

  /// Emergency wells, help points and sirens from the last search (#127),
  /// for the same reason.
  List<EmergencyPoint> _emergencyPoints = const [];
  var _showEmergencyPoints = true;

  @override
  void initState() {
    super.initState();
    _searchPosition = widget.focus;
    _searchLabel = widget.focusLabel;
    unawaited(_loadPersonalPlaces());
    unawaited(_loadDefibrillators());
    unawaited(_loadEmergencyPoints());
    // A file handed to the app brings places in from beside the map (#533).
    PersonalPlaceStore.revision.addListener(_loadPersonalPlaces);
  }

  /// Whether the tab was being looked at, last time anybody asked.
  bool? _active;

  /// Reads the stored searches again each time the tab comes back (#292).
  ///
  /// The map is a tab that stays alive, and it read them in [initState]
  /// only: defibrillators or emergency points found later, on their own
  /// screens, reached the map after the next start. The same for places
  /// saved elsewhere. Coming back is the moment they can have changed.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = FeatureActivity.of(context);
    if (active && _active == false) {
      unawaited(_loadPersonalPlaces());
      unawaited(_loadDefibrillators());
      unawaited(_loadEmergencyPoints());
    }
    _active = active;
  }

  Future<void> _loadEmergencyPoints() async {
    final search = await const EmergencyPointStore().load();
    if (mounted && search != null) {
      setState(() => _emergencyPoints = search.found);
    }
  }

  void _describePoint(EmergencyPoint point, AppLocalizations l10n) {
    final details = [
      point.name ??
          switch (point.kind) {
            EmergencyPointKind.well => l10n.emergencyWellUnnamed,
            EmergencyPointKind.helpPoint => l10n.emergencyHelpPointUnnamed,
            EmergencyPointKind.siren => l10n.sirenUnnamed,
          },
      ?point.address,
      if (point.openingHours case final hours?) l10n.aedOpeningHours(hours),
      if (point.outOfOrder) l10n.emergencyWellOutOfOrder,
    ];
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(details.join('\n'))));
  }

  /// A meeting point of the authority's register (#530), with where it
  /// comes from: the map around it is somebody else's.
  void _describeOfficial(OfficialPlace place, AppLocalizations l10n) {
    final details = [
      place.name ?? l10n.officialMeetingPointUnnamed,
      ?place.address,
      ?place.note,
      l10n.officialMeetingPointMark,
    ];
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(details.join('\n'))));
  }

  Future<void> _loadDefibrillators() async {
    final search = await const DefibrillatorStore().load();
    if (mounted && search != null) {
      setState(() => _defibrillators = search.found);
    }
  }

  void _describe(Defibrillator aed, AppLocalizations l10n) {
    final details = [
      aed.name ?? l10n.aedUnnamed,
      ?aed.locationIn(l10n.localeName.split('_').first),
      if (aed.level case final level?) l10n.aedLevel(level),
      if (aed.openingHours case final hours?) l10n.aedOpeningHours(hours),
      if (aed.restricted) l10n.aedRestricted,
    ];
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(details.join('\n'))));
  }

  @override
  void dispose() {
    PersonalPlaceStore.revision.removeListener(_loadPersonalPlaces);
    _searchController.dispose();
    _lookupGeneration++;
    _geolocation.close();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _goToMyLocation(AppLocalizations l10n) async {
    final generation = ++_lookupGeneration;
    setState(() => _locating = true);
    try {
      final fix = await _geolocation.getCurrentFix();
      if (!mounted || generation != _lookupGeneration) return;
      final position = LatLng(fix.latitude, fix.longitude);
      setState(() {
        _fix = fix;
        _position = position;
      });
      _mapController.move(position, 13);
    } on LocationUnavailableException catch (error) {
      if (mounted && generation == _lookupGeneration) {
        _say(describeError(l10n, error));
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _search(AppLocalizations l10n) async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    final generation = ++_lookupGeneration;
    try {
      final result = await _geolocation.searchPlace(query);
      if (!mounted || generation != _lookupGeneration) return;
      if (result == null) {
        _say(l10n.shelterSearchNoResult);
        return;
      }
      setState(() {
        _searchPosition = result;
        _searchLabel = query;
      });
      _mapController.move(result, 12);
    } catch (_) {
      if (mounted && generation == _lookupGeneration) {
        _say(l10n.searchUnavailable);
      }
    }
  }

  void _say(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _loadPersonalPlaces() async {
    final places = await const PersonalPlaceStore().load();
    if (mounted) setState(() => _personalPlaces = places);
  }

  Future<void> _openPersonalPlaces(AppLocalizations l10n) async {
    final changed = await Navigator.of(context).push<List<PersonalPlace>>(
      MaterialPageRoute(
        builder: (_) => PersonalPlacesScreen(places: _personalPlaces),
      ),
    );
    if (changed != null && mounted) {
      setState(() => _personalPlaces = changed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final offlineState = ref.watch(offlineMapProvider).value;
    final official =
        ref
            .watch(
              officialRegisterProvider(OfficialRegister.swissMeetingPoints),
            )
            .value
            ?.kept
            ?.places ??
        const <OfficialPlace>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navMap),
        // Six buttons and the title on a narrow phone.
        titleSpacing: 8,
        actions: [
          // From here rather than from a position lookup: the map's
          // centre is already the place being looked at, it costs no
          // permission and no network, and panning is how somebody says
          // "over there" without having to be there.
          IconButton(
            icon: const Icon(Icons.travel_explore_outlined),
            tooltip: l10n.nearbyTitle,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => NearbyScreen(
                  centre: _mapController.camera.center,
                  centreLabel: l10n.nearbyMapCentre,
                ),
              ),
            ),
          ),
          if (_defibrillators.isNotEmpty)
            IconButton(
              isSelected: _showDefibrillators,
              icon: const Icon(Icons.monitor_heart_outlined),
              selectedIcon: const Icon(Icons.monitor_heart),
              tooltip: _showDefibrillators
                  ? l10n.mapHideAeds
                  : l10n.mapShowAeds,
              onPressed: () => setState(
                () => _showDefibrillators = !_showDefibrillators,
              ),
            ),
          if (_emergencyPoints.isNotEmpty || official.isNotEmpty)
            IconButton(
              isSelected: _showEmergencyPoints,
              icon: const Icon(Icons.water_drop_outlined),
              selectedIcon: const Icon(Icons.water_drop),
              tooltip: _showEmergencyPoints
                  ? l10n.mapHideEmergencyPoints
                  : l10n.mapShowEmergencyPoints,
              onPressed: () => setState(
                () => _showEmergencyPoints = !_showEmergencyPoints,
              ),
            ),
          IconButton(
            icon: const Icon(Icons.bookmark_outline),
            tooltip: l10n.mapPlacesTitle,
            onPressed: () => _openPersonalPlaces(l10n),
          ),
          IconButton(
            icon: const Icon(Icons.print_outlined),
            tooltip: l10n.paperMapTitle,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) =>
                    PaperMapScreen(centre: _mapController.camera.center),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.cloud_download_outlined),
            tooltip: l10n.mapDownloadAction,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => const MapDownloadScreen(),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: l10n.mapDownloadSearchHint,
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _search(l10n),
                  ),
                ),
                const SizedBox(width: 8),
                // Beside the dot and not inside it: finding yourself on
                // the map and being able to say where that is are two
                // different jobs, and the second one is done on the
                // telephone.
                IconButton.filledTonal(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MyPositionScreen(initial: _fix),
                    ),
                  ),
                  // Not "my location": that button is next to it and
                  // does something else. One centres the map, the other
                  // tells you what to say on the telephone.
                  tooltip: l10n.myPositionAction,
                  icon: const Icon(Icons.share_location_outlined),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: _locating ? null : () => _goToMyLocation(l10n),
                  tooltip: l10n.mapMyLocationAction,
                  icon: _locating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                ),
              ],
            ),
          ),
          Expanded(
            child: SwipeZoom(
              // A Magic Mouse has no wheel; see swipe_zoom.dart.
              controller: _mapController,
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: widget.focus ?? _germanyCentre,
                  // Close enough to see which side of the street it is on.
                  // The country-wide view is what the map opens on with
                  // nothing to show; arriving there after tapping a point
                  // 400 m away would be an answer to a different question.
                  initialZoom: widget.focus == null ? 5.5 : 16,
                ),
                children: [
                  const BaseMapLayer(),
                  if (_position case final position?)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: position,
                          width: 20,
                          height: 20,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: theme.colorScheme.primary,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (_searchPosition case final position?)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: position,
                          width: 180,
                          height: 48,
                          alignment: Alignment.bottomCenter,
                          child: Semantics(
                            label: _searchLabel,
                            child: Card(
                              color: theme.colorScheme.surfaceContainerHigh,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                child: Text(
                                  _searchLabel!,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelLarge,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (_personalPlaces.isNotEmpty)
                    MarkerLayer(
                      markers: [
                        for (final place in _personalPlaces)
                          Marker(
                            point: LatLng(place.latitude, place.longitude),
                            width: 160,
                            height: 42,
                            alignment: Alignment.bottomCenter,
                            child: Semantics(
                              label: place.note == null
                                  ? place.label
                                  : '${place.label}: ${place.note}',
                              child: Card(
                                color: theme.colorScheme.secondaryContainer,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 5,
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.place, size: 16),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          place.label,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelLarge,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  if (_showEmergencyPoints && _emergencyPoints.isNotEmpty)
                    MarkerLayer(
                      markers: [
                        for (final point in _emergencyPoints)
                          // The authority's own mark stands there.
                          if (point.kind != EmergencyPointKind.helpPoint ||
                              !isOfficialPlace(
                                official,
                                point.latitude,
                                point.longitude,
                              ))
                            Marker(
                              point: LatLng(point.latitude, point.longitude),
                              width: 30,
                              height: 30,
                              child: Semantics(
                                button: true,
                                label: point.name ?? point.address,
                                child: GestureDetector(
                                  onTap: () => _describePoint(point, l10n),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: switch (point.kind) {
                                        EmergencyPointKind.well => const Color(
                                          0xFF1565C0,
                                        ),
                                        EmergencyPointKind.helpPoint =>
                                          const Color(0xFFEF6C00),
                                        EmergencyPointKind.siren => const Color(
                                          0xFF6A1B9A,
                                        ),
                                      },
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      switch (point.kind) {
                                        EmergencyPointKind.well =>
                                          Icons.water_drop,
                                        EmergencyPointKind.helpPoint =>
                                          Icons.info,
                                        EmergencyPointKind.siren =>
                                          Icons.campaign,
                                      },
                                      size: 17,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                      ],
                    ),
                  if (_showEmergencyPoints && official.isNotEmpty)
                    OfficialPlacesLayer(
                      places: official,
                      onTap: (place) => _describeOfficial(place, l10n),
                    ),
                  if (_showDefibrillators && _defibrillators.isNotEmpty)
                    MarkerLayer(
                      markers: [
                        for (final aed in _defibrillators)
                          Marker(
                            point: LatLng(aed.latitude, aed.longitude),
                            width: 32,
                            height: 32,
                            child: Semantics(
                              button: true,
                              label:
                                  aed.locationIn(
                                    l10n.localeName.split('_').first,
                                  ) ??
                                  l10n.aedUnnamed,
                              child: GestureDetector(
                                onTap: () => _describe(aed, l10n),
                                child: const DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Color(0xFFC62828),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.favorite,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  MapZoomButtons(controller: _mapController),
                  BaseMapAttribution(l10n: l10n),
                ],
              ),
            ),
          ),
          MapSourceBar(state: offlineState, l10n: l10n),
        ],
      ),
    );
  }
}
