import 'package:shared_preferences/shared_preferences.dart';

import '../../../local_db/database.dart';
import '../../../model/categories.dart';
import '../../household/application/german_states.dart';
import 'german_district_keys.dart';
import 'warning_ingest.dart' show bbkIsDwd, bbkRegionFromId;
import 'warning_poll_service.dart';
import 'warning_region_filter.dart';
import 'warning_region_key.dart';
import 'warning_relevance.dart';
import 'warning_severity_l10n.dart';
import 'warning_translations.dart' show WarningLanguages;

/// Which of the warnings a household sees also become a notification
/// (#546).
///
/// Until then the two were the same: whatever the list carried from
/// "moderate" up rang, and a household in Braunschweig was told about
/// every storm in Emsland because both are in Niedersachsen. The list and
/// the banner stay as they are; this narrows only what interrupts.
///
/// The defaults are what the app did before. Announcing less is a
/// decision about being warned, and nobody's update makes it for them. The
/// one that announces more is [ownHazards].
class WarningNotificationScope {
  const WarningNotificationScope({
    this.minimum = WarningPollService.notifySeverityFloor,
    this.ownState = true,
    this.followedPlaces = true,
    this.ownHazards = true,
  });

  /// The lowest level that rings. One of [levels].
  final WarningSeverity minimum;

  /// Whether a warning for another district of the household's own Land
  /// rings, or only one for its own district.
  final bool ownState;

  /// Whether warnings for the places followed beside the own one ring.
  final bool followedPlaces;

  /// Whether a civil-protection message for the own district rings below
  /// [minimum], too (#556). Contaminated drinking water is sent as
  /// "minor", the level of a frost warning, and lowering [minimum] for its
  /// sake would bring every frost warning with it.
  final bool ownHazards;

  /// What [minimum] can be chosen from. Not `unknown`, which is a warning
  /// without a level and counts as moderate (#308).
  static const levels = [
    WarningSeverity.minor,
    WarningSeverity.moderate,
    WarningSeverity.severe,
    WarningSeverity.extreme,
  ];

  WarningNotificationScope copyWith({
    WarningSeverity? minimum,
    bool? ownState,
    bool? followedPlaces,
    bool? ownHazards,
  }) => WarningNotificationScope(
    minimum: minimum ?? this.minimum,
    ownState: ownState ?? this.ownState,
    followedPlaces: followedPlaces ?? this.followedPlaces,
    ownHazards: ownHazards ?? this.ownHazards,
  );

  @override
  bool operator ==(Object other) =>
      other is WarningNotificationScope &&
      other.minimum == minimum &&
      other.ownState == ownState &&
      other.followedPlaces == followedPlaces &&
      other.ownHazards == ownHazards;

  @override
  int get hashCode =>
      Object.hash(minimum, ownState, followedPlaces, ownHazards);

  /// Whether [warning] rings in a household that follows [filter]: by its
  /// level and its place, or as a hazard at home. [districtReadAt] as for
  /// [concerns].
  bool rings(
    Warning warning, {
    required WarningRegionFilter filter,
    required DateTime? districtReadAt,
  }) =>
      (ownHazards && isHazardAtHome(warning, filter: filter)) ||
      (warningSeverityRank(warningSeverityFromName(warning.severity)) >=
              warningSeverityRank(minimum) &&
          concerns(warning, filter: filter, districtReadAt: districtReadAt));

  /// Whether [warning] is a message of the civil protection for the own
  /// district (#556): neither weather nor the flood centres' standing
  /// reports on a river, which come at every level, and not the end of
  /// one.
  ///
  /// Only where the district is known. One known by its Land alone may be
  /// for anywhere in it, and is not worth an exception from the level.
  static bool isHazardAtHome(
    Warning warning, {
    required WarningRegionFilter filter,
  }) {
    final own = filter.ownKreisSchluessel;
    if (own == null || filter.countryCode != 'DE') return false;
    if (warning.source != WarningSource.bbk.name ||
        bbkIsDwd(warning.externalId) ||
        warning.externalId.startsWith('lhp.') ||
        warning.isAllClear) {
      return false;
    }
    final keys = regionKeysOf(warning.regionKey);
    return keys.contains(own) ||
        (districtIsItsState(own) &&
            keys.contains(germanStateForKreisSchluessel(own)?.bbkCode));
  }

  /// Whether [warning] rings in a household that follows [filter], as far
  /// as its place goes. Its level is [minimum]'s to decide.
  ///
  /// Never more than [isWarningRelevant] lets through, and all of that
  /// where there is nothing to narrow to: outside Germany, and without a
  /// district of one's own. A warning without a place concerns everyone,
  /// here as everywhere.
  ///
  /// [districtReadAt] is when the own district's dashboard last answered.
  /// The nationwide list knows a civil-protection warning only by its
  /// Land; that it is for this district is what the dashboard adds. As
  /// long as the dashboard answers, one it does not list is for somewhere
  /// else in the Land. When it has not answered since the warning was
  /// stored, nobody knows, and "only my city" must not turn an outage of
  /// one address into silence: it rings. At once, not at a later poll
  /// (#550). On an iPhone that can be hours away, and a warning whose text
  /// is corrected every quarter of an hour would have waited for as long as
  /// the outage lasted. The poll has asked the dashboard twice by then.
  ///
  /// Nor may a followed place take a warning away: where its dashboard
  /// lists one, the row says that district and no longer the Land, which
  /// says nothing about the own one.
  ///
  /// None of this for the DWD's, which the nationwide map keeps under ids
  /// of their own that no dashboard lists, and which MeteoAlarm brings by
  /// district.
  bool concerns(
    Warning warning, {
    required WarningRegionFilter filter,
    required DateTime? districtReadAt,
  }) {
    if (!isWarningRelevant(warning: warning, filter: filter)) return false;
    final keys = regionKeysOf(warning.regionKey);
    final own = filter.ownKreisSchluessel;
    if (keys.isEmpty || own == null || filter.countryCode != 'DE') return true;
    if (keys.contains(own)) return true;

    if (followedPlaces) {
      final followed = WarningRegionFilter(
        countryCode: filter.countryCode,
        extraRegions: filter.extraRegions,
      );
      if (followed.hasAnyRegion &&
          isWarningRelevant(warning: warning, filter: followed)) {
        return true;
      }
    }

    final state = germanStateForKreisSchluessel(own);
    if (state == null) return true;
    final civilProtection =
        warning.source == WarningSource.bbk.name &&
        !bbkIsDwd(warning.externalId);
    final onlyTheLand = keys.contains(state.bbkCode);
    final inTheLand =
        onlyTheLand ||
        keys.any((key) => key.startsWith(state.arsPrefix)) ||
        (civilProtection &&
            bbkRegionFromId(warning.externalId) == state.bbkCode);
    if (!inTheLand) return false;
    if (ownState || (onlyTheLand && districtIsItsState(own))) return true;

    return civilProtection &&
        (districtReadAt == null || districtReadAt.isBefore(warning.updatedAt));
  }

  /// Whether the Land of [kreisSchluessel] is that one district: Berlin
  /// and Hamburg, where the city and the Land are the same place.
  static bool districtIsItsState(String kreisSchluessel) {
    final prefix = kreisSchluessel.substring(0, 2);
    return germanDistrictKeys.where((key) => key.startsWith(prefix)).length ==
        1;
  }
}

/// Keeps the [WarningNotificationScope] on this device.
///
/// Plain preferences, read without Riverpod: the background worker decides
/// by it in an isolate of its own. A matter of the device like the switch
/// above it, and carried once when a device is set up from another.
class WarningNotificationScopeStore {
  const WarningNotificationScopeStore();

  static const _minimumKey = 'warningNotifyMinimum';
  static const _ownStateKey = 'warningNotifyOwnState';
  static const _followedKey = 'warningNotifyFollowedPlaces';
  static const _ownHazardsKey = 'warningNotifyOwnHazards';

  static const keys = [
    _minimumKey,
    _ownStateKey,
    _followedKey,
    _ownHazardsKey,
  ];

  /// Whatever is missing or cannot be read is the default, which rings
  /// for more and not for less.
  Future<WarningNotificationScope> load() async {
    const usual = WarningNotificationScope();
    final prefs = await SharedPreferences.getInstance();
    final minimum = WarningSeverity.values
        .asNameMap()[prefs.getString(_minimumKey)];
    return WarningNotificationScope(
      minimum: WarningNotificationScope.levels.contains(minimum)
          ? minimum!
          : usual.minimum,
      ownState: prefs.getBool(_ownStateKey) ?? usual.ownState,
      followedPlaces: prefs.getBool(_followedKey) ?? usual.followedPlaces,
      ownHazards: prefs.getBool(_ownHazardsKey) ?? usual.ownHazards,
    );
  }

  Future<void> save(WarningNotificationScope scope) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_minimumKey, scope.minimum.name);
    await prefs.setBool(_ownStateKey, scope.ownState);
    await prefs.setBool(_followedKey, scope.followedPlaces);
    await prefs.setBool(_ownHazardsKey, scope.ownHazards);
  }
}
