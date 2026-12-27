import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/compass.dart';
import '../../../core/error_text.dart';
import '../../../core/geolocation_service.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../maps/application/readable_position.dart';
import '../../maps/presentation/way_dialog.dart';
import '../../first_aid/application/defibrillators.dart'
    show compassOctant, distanceMetres;
import '../../../core/error_log.dart';
import '../../first_aid/presentation/defibrillator_screen.dart'
    show
        NearbySearchProblem,
        compassLabel,
        nearbyListDate,
        nearbyOutcome,
        nearbyPlaceLabel,
        nearbySearchProblemOf,
        nearbySearchProblemText,
        nearbyStaleWarning;
import '../application/emergency_points.dart';
import '../application/offline_nearby_points.dart' show OfflineNearbyPointStore;
import '../application/official_registers.dart';
import '../../warnings/presentation/address_dialog.dart';
import 'official_register_card.dart';

/// Emergency wells, help points and the nearest siren (#127, #128).
///
/// Searched once with a network and kept, like the defibrillators. The
/// siren comes first because it is the one answer that changes what a
/// household has to do: where no siren reaches, the warning app and the
/// radio are not a second channel but the only one.
class EmergencyPointsScreen extends ConsumerStatefulWidget {
  const EmergencyPointsScreen({
    super.key,
    this.client,
    this.geolocation,
    this.compass = const CompassService(),
    this.store = const EmergencyPointStore(),
    this.offlinePoints = const OfflineNearbyPointStore(),
  });

  /// Injectable for tests.
  final EmergencyPointClient? client;
  final GeolocationService? geolocation;
  final CompassService compass;
  final EmergencyPointStore store;

  /// The points kept with the offline map (#366).
  final OfflineNearbyPointStore offlinePoints;

  @override
  ConsumerState<EmergencyPointsScreen> createState() =>
      _EmergencyPointsScreenState();
}

class _EmergencyPointsScreenState extends ConsumerState<EmergencyPointsScreen> {
  late final EmergencyPointClient _client =
      widget.client ?? EmergencyPointClient();
  late final GeolocationService _geolocation =
      widget.geolocation ?? GeolocationService();

  EmergencyPointSearch? _search;

  /// The fix [_search] was measured from, where it was measured here and
  /// now; set together with it.
  ReadablePosition? _fix;

  /// The place asked about last, answered or not (#530): the authority's
  /// register is on the device and can say something about it while
  /// OpenStreetMap is still being asked, and when it does not answer.
  ({double latitude, double longitude, String? name, ReadablePosition? fix})?
  _asked;
  var _restoring = true;
  var _busy = false;

  /// Counts the searches, so that a late answer knows it is not the last.
  var _searches = 0;

  /// Why the last search brought nothing new, or null after one that did.
  NearbySearchProblem? _problem;

  @override
  void initState() {
    super.initState();
    unawaited(
      widget.store.load().then((kept) {
        if (!mounted) return;
        setState(() {
          _search = kept;
          _restoring = false;
        });
      }),
    );
  }

  @override
  void dispose() {
    if (widget.client == null) _client.close();
    if (widget.geolocation == null) _geolocation.close();
    super.dispose();
  }

  Future<void> _useLocation() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      final fix = await _geolocation.getCurrentFix();
      await _find(fix.latitude, fix.longitude, null, fix: fix);
    } on LocationUnavailableException catch (error) {
      _say(describeError(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _enterAddress() async {
    final l10n = AppLocalizations.of(context)!;
    final query = await askAddress(context, title: l10n.aedSearchAddress);
    if (query == null || query.trim().isEmpty || !mounted) return;

    setState(() => _busy = true);
    try {
      final found = await _geolocation.searchPlace(query.trim());
      if (found == null) {
        _say(l10n.heavyRainNotFound);
        return;
      }
      await _find(found.latitude, found.longitude, query.trim());
    } on Object catch (error) {
      _say(describeError(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _find(
    double latitude,
    double longitude,
    String? name, {
    ReadablePosition? fix,
  }) async {
    if (mounted) {
      setState(
        () => _asked = (
          latitude: latitude,
          longitude: longitude,
          name: name,
          fix: fix,
        ),
      );
    }
    // As on the defibrillator screen (#366): what the offline map brought
    // along as soon as it is read, the network's answer when it comes,
    // neither waiting for the other.
    final live = nearbyOutcome(_client.near(latitude, longitude));
    final search = ++_searches;
    var answered = false;
    unawaited(
      widget.offlinePoints.around(latitude, longitude).then((offline) {
        // An answer from the network is newer than anything kept, and a
        // later search is about another place: a slow read for this one
        // must not put its points over that one's.
        if (offline == null || answered || search != _searches || !mounted) {
          return;
        }
        setState(() {
          _search = EmergencyPointSearch(
            latitude: latitude,
            longitude: longitude,
            placeName: name,
            checkedAt: offline.kept.fetchedAt,
            found: offline.points,
            fromOfflineMap: true,
          );
          _fix = fix;
        });
      }),
    );

    final outcome = await live;
    final found = outcome.found;
    if (found == null) {
      final error = outcome.error!;
      final problem = nearbySearchProblemOf(error);
      if (problem == NearbySearchProblem.noAnswer) {
        ErrorLog.instance.record(
          error,
          outcome.stack,
          context: 'Notfallpunkte',
        );
      }
      if (!mounted) return;
      setState(() => _problem = problem);
      return;
    }
    answered = true;
    final result = EmergencyPointSearch(
      latitude: latitude,
      longitude: longitude,
      placeName: name,
      checkedAt: DateTime.now(),
      found: found,
    );
    await widget.store.save(result);
    if (!mounted) return;
    setState(() {
      _search = result;
      _fix = fix;
      _problem = null;
    });
  }

  Future<void> _openMap(double lat, double lon, String label) async {
    final query = Uri.encodeComponent(label);
    final Uri uri;
    if (!kIsWeb && Platform.isAndroid) {
      uri = Uri.parse('geo:$lat,$lon?q=$lat,$lon($query)');
    } else if (!kIsWeb && (Platform.isIOS || Platform.isMacOS)) {
      uri = Uri.parse('https://maps.apple.com/?ll=$lat,$lon&q=$query');
    } else {
      uri = Uri.parse(
        'https://www.openstreetmap.org/?mlat=$lat&mlon=$lon#map=19/$lat/$lon',
      );
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final search = _search;
    const register = OfficialRegister.swissMeetingPoints;
    final official = ref.watch(officialRegisterProvider(register)).value?.kept;
    final registerCard = OfficialRegisterCard(
      register: register,
      places: [
        if (_asked case final asked?) (asked.latitude, asked.longitude),
        if (search != null) (search.latitude, search.longitude),
      ],
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.emergencyPointsTitle)),
      body: _restoring
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(l10n.emergencyPointsIntro),
                const SizedBox(height: 12),
                if (_busy) const LinearProgressIndicator(),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _busy ? null : _useLocation,
                      icon: const Icon(Icons.my_location),
                      label: Text(l10n.aedUseLocation),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _enterAddress,
                      icon: const Icon(Icons.search),
                      label: Text(l10n.aedSearchAddress),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (official == null) registerCard,
                if (_problem case final problem?)
                  Text(
                    nearbySearchProblemText(
                      l10n,
                      problem,
                      keptAt: search?.checkedAt,
                      fromOfflineMap: search?.fromOfflineMap ?? false,
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                ..._officialAroundAsked(l10n, official),
                if (search != null) ..._results(l10n, search, official),
                const SizedBox(height: 16),
                if (official != null) registerCard,
                Text(
                  l10n.emergencyPointsIncomplete,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(l10n.aedSource, style: theme.textTheme.bodySmall),
              ],
            ),
    );
  }

  /// What the register has around the place asked about, for as long as
  /// the lists below are about another one: OpenStreetMap is still being
  /// asked, or has not answered. Says nothing about wells or sirens.
  List<Widget> _officialAroundAsked(
    AppLocalizations l10n,
    OfficialList? official,
  ) {
    final asked = _asked;
    final search = _search;
    if (asked == null || official == null) return const [];
    if (search != null &&
        search.latitude == asked.latitude &&
        search.longitude == asked.longitude) {
      return const [];
    }
    final near = nearestHelpPlaces(
      latitude: asked.latitude,
      longitude: asked.longitude,
      mapped: const [],
      official: official,
    );
    if (near.isEmpty) return const [];
    final theme = Theme.of(context);
    return [
      const SizedBox(height: 8),
      Text(
        l10n.officialMeetingPointsNear(
          nearbyPlaceLabel(l10n, placeName: asked.name, fix: asked.fix),
        ),
        style: theme.textTheme.titleMedium,
      ),
      if (nearbyStaleWarning(l10n, asked.fix) case final stale?)
        Text(
          stale,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
      const SizedBox(height: 8),
      for (final place in near)
        _helpTile(l10n, asked.latitude, asked.longitude, place),
      const SizedBox(height: 16),
    ];
  }

  List<Widget> _results(
    AppLocalizations l10n,
    EmergencyPointSearch search,
    OfficialList? official,
  ) {
    final theme = Theme.of(context);
    final date = nearbyListDate(l10n, search.checkedAt, search.fromOfflineMap);
    final wells = search.of(EmergencyPointKind.well);
    final helpPoints = nearestHelpPlaces(
      latitude: search.latitude,
      longitude: search.longitude,
      mapped: search.of(EmergencyPointKind.helpPoint),
      official: official,
    );
    final stale = nearbyStaleWarning(l10n, _fix);
    return [
      if (stale != null) ...[
        Text(
          stale,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
        const SizedBox(height: 8),
      ],
      Text(
        l10n.emergencyPointsPlace(
          nearbyPlaceLabel(l10n, placeName: search.placeName, fix: _fix),
          date,
        ),
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 8),
      _sirenCard(l10n, search),
      const SizedBox(height: 16),
      Text(l10n.emergencyWellsTitle, style: theme.textTheme.titleMedium),
      const SizedBox(height: 4),
      Text(l10n.emergencyWellsWater, style: theme.textTheme.bodySmall),
      const SizedBox(height: 8),
      if (wells.isEmpty)
        Text(l10n.emergencyWellsNone(EmergencyPointKind.well.radiusKm))
      else ...[
        Text(
          l10n.emergencyWellsFound(
            wells.length,
            EmergencyPointKind.well.radiusKm,
          ),
        ),
        for (final well in wells)
          _tile(l10n, search.latitude, search.longitude, well),
      ],
      const SizedBox(height: 16),
      Text(l10n.emergencyHelpPointsTitle, style: theme.textTheme.titleMedium),
      const SizedBox(height: 4),
      Text(l10n.emergencyHelpPointsHint, style: theme.textTheme.bodySmall),
      const SizedBox(height: 8),
      if (helpPoints.isEmpty)
        Text(
          l10n.emergencyHelpPointsNone(EmergencyPointKind.helpPoint.radiusKm),
        )
      else ...[
        Text(
          l10n.emergencyHelpPointsFound(
            helpPoints.length,
            EmergencyPointKind.helpPoint.radiusKm,
          ),
        ),
        for (final place in helpPoints)
          _helpTile(l10n, search.latitude, search.longitude, place),
      ],
    ];
  }

  Widget _sirenCard(AppLocalizations l10n, EmergencyPointSearch search) {
    final theme = Theme.of(context);
    // The siren the answer comes from, which is not always the nearest
    // (#404): one further away with a mapped range can reach here.
    final audible = search.audibleSiren;
    final reach = audible?.reach ?? SirenReach.none;
    final siren = audible?.siren;
    final where = siren == null ? null : _whereFrom(l10n, search, siren);
    final nearest = audible?.nearest ?? true;
    final text = switch (reach) {
      SirenReach.likely when !nearest => l10n.sirenLikelyFurther(
        where!.$1,
        where.$2,
      ),
      SirenReach.maybe when !nearest => l10n.sirenMaybeFurther(
        where!.$1,
        where.$2,
      ),
      SirenReach.likely => l10n.sirenLikely(where!.$1, where.$2),
      SirenReach.maybe => l10n.sirenMaybe(where!.$1, where.$2),
      SirenReach.unlikely => l10n.sirenUnlikely(where!.$1, where.$2),
      SirenReach.none => l10n.sirenNone(EmergencyPointKind.siren.radiusKm),
    };
    final colours = theme.colorScheme;
    final (background, foreground) = switch (reach) {
      SirenReach.likely => (
        colours.secondaryContainer,
        colours.onSecondaryContainer,
      ),
      SirenReach.maybe => (
        colours.tertiaryContainer,
        colours.onTertiaryContainer,
      ),
      _ => (colours.errorContainer, colours.onErrorContainer),
    };
    final range = siren?.sirenRangeMetres;
    return Card(
      color: background,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.campaign_outlined, color: foreground),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.sirenTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: foreground,
                    ),
                  ),
                ),
                if (siren != null)
                  IconButton(
                    tooltip: l10n.aedOpenMap,
                    color: foreground,
                    icon: const Icon(Icons.map_outlined),
                    onPressed: () => _openMap(
                      siren.latitude,
                      siren.longitude,
                      l10n.sirenUnnamed,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(text, style: TextStyle(color: foreground)),
            if (range != null) ...[
              const SizedBox(height: 4),
              Text(
                l10n.sirenRangeMapped(_distance(l10n, range.toDouble())),
                style: TextStyle(color: foreground),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              l10n.sirenRule,
              style: theme.textTheme.bodySmall?.copyWith(color: foreground),
            ),
          ],
        ),
      ),
    );
  }

  /// A help point, from OpenStreetMap or from the authority's register.
  Widget _helpTile(
    AppLocalizations l10n,
    double latitude,
    double longitude,
    HelpPlace place,
  ) {
    final official = place.official;
    if (official == null) {
      return _tile(l10n, latitude, longitude, place.mapped!);
    }
    final (distance, direction) = _where(
      l10n,
      latitude,
      longitude,
      official.latitude,
      official.longitude,
    );
    final label = official.name ?? l10n.officialMeetingPointUnnamed;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.info_outline),
        title: Text('$label · ${l10n.aedDistance(distance, direction)}'),
        subtitle: Text(
          [
            ?official.address,
            ?official.note,
            l10n.officialMeetingPointMark,
          ].join('\n'),
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (mayHaveCompass)
              WayButton(
                label: label,
                target: LatLng(official.latitude, official.longitude),
                geolocation: widget.geolocation,
                compass: widget.compass,
              ),
            IconButton(
              tooltip: l10n.aedOpenMap,
              icon: const Icon(Icons.map_outlined),
              onPressed: () =>
                  _openMap(official.latitude, official.longitude, label),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(
    AppLocalizations l10n,
    double latitude,
    double longitude,
    EmergencyPoint point,
  ) {
    final (distance, direction) = _where(
      l10n,
      latitude,
      longitude,
      point.latitude,
      point.longitude,
    );
    final unnamed = switch (point.kind) {
      EmergencyPointKind.well => l10n.emergencyWellUnnamed,
      EmergencyPointKind.helpPoint => l10n.emergencyHelpPointUnnamed,
      EmergencyPointKind.siren => l10n.sirenUnnamed,
    };
    final label = point.name ?? unnamed;
    final details = [
      ?point.address,
      if (point.ref case final ref? when point.kind == EmergencyPointKind.well)
        l10n.emergencyWellNumber(ref),
      if (point.openingHours case final hours?) l10n.aedOpeningHours(hours),
      if (point.outOfOrder) l10n.emergencyWellOutOfOrder,
    ];
    return Card(
      child: ListTile(
        leading: Icon(switch (point.kind) {
          EmergencyPointKind.well => Icons.water_drop_outlined,
          EmergencyPointKind.helpPoint => Icons.info_outline,
          EmergencyPointKind.siren => Icons.campaign_outlined,
        }, color: point.outOfOrder ? Theme.of(context).disabledColor : null),
        title: Text('$label · ${l10n.aedDistance(distance, direction)}'),
        subtitle: details.isEmpty ? null : Text(details.join('\n')),
        isThreeLine: details.length > 1,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (mayHaveCompass)
              WayButton(
                label: label,
                target: LatLng(point.latitude, point.longitude),
                geolocation: widget.geolocation,
                compass: widget.compass,
              ),
            IconButton(
              tooltip: l10n.aedOpenMap,
              icon: const Icon(Icons.map_outlined),
              onPressed: () => _openMap(point.latitude, point.longitude, label),
            ),
          ],
        ),
      ),
    );
  }

  (String, String) _whereFrom(
    AppLocalizations l10n,
    EmergencyPointSearch search,
    EmergencyPoint point,
  ) => _where(
    l10n,
    search.latitude,
    search.longitude,
    point.latitude,
    point.longitude,
  );

  (String, String) _where(
    AppLocalizations l10n,
    double fromLatitude,
    double fromLongitude,
    double latitude,
    double longitude,
  ) => (
    _distance(
      l10n,
      distanceMetres(fromLatitude, fromLongitude, latitude, longitude),
    ),
    compassLabel(
      l10n,
      compassOctant(fromLatitude, fromLongitude, latitude, longitude),
    ),
  );

  String _distance(AppLocalizations l10n, double metres) => metres < 1000
      ? '${(metres / 10).round() * 10} m'
      : '${NumberFormat('0.0', l10n.localeName).format(metres / 1000)} km';
}
