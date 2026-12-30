import '../../../local_db/database.dart';
import '../../../model/categories.dart';
import '../../household/application/german_states.dart';
import '../../household/application/swedish_counties.dart';
import 'warning_region_filter.dart';
import 'warning_region_key.dart';
import 'warning_severity_l10n.dart';

/// The human-readable reason a warning is part of a household's view.
///
/// This is deliberately separate from [warningRelevanceRank]. The rank is
/// useful for ordering; this value is what lets the UI answer the important
/// question "why am I seeing this?" without exposing implementation details
/// such as ARS prefixes.
enum WarningRelevance {
  ownDistrict,
  followedDistrict,
  ownState,

  /// The county of a Swedish household (#531).
  ownCounty,
  followedState,
  nationwide,
  noPlacesSelected,
  otherRegion,
}

/// Classifies the regional relationship between [warning] and [filter].
WarningRelevance warningRelevance({
  required Warning warning,
  required WarningRegionFilter filter,
}) {
  final regionKey = warning.regionKey;
  if (regionKey == null) return WarningRelevance.nationwide;
  if (!filter.hasAnyRegion) return WarningRelevance.noPlacesSelected;

  if (filter.ownSwedishCounty case final county?) {
    return swedishRegionIncludes(regionKey, county)
        ? WarningRelevance.ownCounty
        : WarningRelevance.otherRegion;
  }

  // For several places at once it is as near as the nearest of them.
  var nearest = WarningRelevance.otherRegion;
  for (final key in regionKeysOf(regionKey)) {
    final relevance = _placeRelevance(key, filter);
    final nearer = _rank(relevance).compareTo(_rank(nearest));
    if (nearer > 0 || (nearer == 0 && relevance.index < nearest.index)) {
      nearest = relevance;
    }
  }
  return nearest;
}

/// The relationship between one German place, a district or a Land, and
/// [filter].
WarningRelevance _placeRelevance(String key, WarningRegionFilter filter) {
  final ownKreis = filter.ownKreisSchluessel;
  if (ownKreis != null) {
    if (key == ownKreis) return WarningRelevance.ownDistrict;
    final ownState = germanStateForKreisSchluessel(ownKreis);
    if (ownState != null &&
        (key == ownState.bbkCode || key.startsWith(ownState.arsPrefix))) {
      return WarningRelevance.ownState;
    }
  }

  for (final region in filter.extraRegions) {
    switch (region.kind) {
      case WarningRegionKind.kreis:
        if (key == region.value) return WarningRelevance.followedDistrict;
      case WarningRegionKind.bundesland:
        final state = germanStateByBbkCode(region.value);
        if (state != null &&
            (key == state.bbkCode || key.startsWith(state.arsPrefix))) {
          return WarningRelevance.followedState;
        }
    }
  }
  return WarningRelevance.otherRegion;
}

/// How closely a warning matches the regions a device follows — a rank
/// rather than a yes/no, so the UI can put closer matches first among
/// warnings that are all technically relevant. Higher is more relevant.
///
/// | rank | |
/// |---|---|
/// | 3 | a district this device follows, its own or an added one, or its own Swedish county |
/// | 2 | a Bundesland this device follows |
/// | 1 | no region on the warning at all: it concerns everyone |
/// | 0 | a region nobody here follows |
///
/// **Rank 1 exists because rank 0 used to mean two different things.** It
/// covered "concerns everyone" and "concerns somebody else" alike, which
/// was harmless while a server decided what reached the device — and
/// stopped being harmless once the app saw every warning in the country.
/// It showed on a telephone: a nationwide alert that was in force sat
/// below a local one that was over, because both counted as "rank 0" and
/// the sort could not tell them apart.
///
/// A warning without a region is not *more* relevant than one that names
/// the street outside, so it stays below both followed-region ranks. It
/// is simply no longer filed with the ones meant for somebody else.
int warningRelevanceRank({
  required Warning warning,
  required WarningRegionFilter filter,
}) {
  return _rank(warningRelevance(warning: warning, filter: filter));
}

int _rank(WarningRelevance relevance) => switch (relevance) {
  WarningRelevance.ownDistrict ||
  WarningRelevance.followedDistrict ||
  WarningRelevance.ownCounty => 3,
  WarningRelevance.ownState || WarningRelevance.followedState => 2,
  WarningRelevance.nationwide || WarningRelevance.noPlacesSelected => 1,
  WarningRelevance.otherRegion => 0,
};

/// Whether [warning] concerns this device at all.
///
/// Ported from the server's `WarningService.isWarningRelevant` when the app
/// took over fetching — the app now sees every warning in the country, so
/// this is what keeps a Bavarian flood alert from waking someone in
/// Cologne. A warning without a parseable region concerns everyone, which
/// is the safer reading for a civil-protection alert — [warningRelevanceRank]
/// says the same thing with its rank 1.
bool isWarningRelevant({
  required Warning warning,
  required WarningRegionFilter filter,
}) {
  if (warning.countryCode != filter.countryCode) return false;
  if (warning.regionKey == null) return true;
  if (!filter.hasAnyRegion) return true;

  return warningRelevanceRank(warning: warning, filter: filter) > 0;
}

/// What the app-wide banner shows, in the order it shows it (#11).
///
/// Narrower than [isWarningRelevant], which decides what the list and the
/// notifications carry. The banner sits across every tab and is read
/// without being looked for, so it holds what is happening *here*, *now*:
///
/// * **Here.** For a household that has named its district, a warning for
///   another district of the same Land is relevant enough for the list --
///   it may be where somebody works -- but the banner of a household in
///   Braunschweig is the wrong place for a storm in Emsland. It stays on
///   the banner only when extreme. A warning known only by its Land may
///   be for the whole Land or for any district in it, and stays when
///   severe or extreme; one for this district reaches it as such, because
///   the district's own dashboard narrows it (see `warning_ingest.dart`).
///   Followed districts and Länder, and warnings nobody could place, keep
///   their place.
/// * **Now.** A weather warning issued today for tomorrow afternoon is not
///   in force yet. It is in the list, and the banner leaves it there until
///   it begins.
///
/// Sorted by severity first -- an extreme warning for the Land outranks a
/// minor one next door -- and among the same severity by nearness.
List<Warning> bannerWarnings({
  required List<Warning> warnings,
  required WarningRegionFilter filter,
  required DateTime now,
}) {
  final shown = [
    for (final warning in warnings)
      if (isWarningRelevant(warning: warning, filter: filter) &&
          !warning.effective.isAfter(now) &&
          _hereEnough(warning, filter))
        warning,
  ];
  // By rank, not by index: a level not given counts as moderate (#308).
  int severity(Warning warning) =>
      warningSeverityRank(WarningSeverity.fromName(warning.severity));
  return shown..sort((a, b) {
    final bySeverity = severity(b).compareTo(severity(a));
    if (bySeverity != 0) return bySeverity;
    return warningRelevanceRank(
      warning: b,
      filter: filter,
    ).compareTo(warningRelevanceRank(warning: a, filter: filter));
  });
}

bool _hereEnough(Warning warning, WarningRegionFilter filter) {
  if (filter.ownKreisSchluessel == null) return true;
  if (warningRelevance(warning: warning, filter: filter) !=
      WarningRelevance.ownState) {
    return true;
  }
  final severity = WarningSeverity.fromName(warning.severity);
  final onlyTheLand = regionKeysOf(
    warning.regionKey,
  ).any((key) => germanStateByBbkCode(key) != null);
  return onlyTheLand
      ? warningSeverityRank(severity) >=
            warningSeverityRank(WarningSeverity.severe)
      : severity == WarningSeverity.extreme;
}
