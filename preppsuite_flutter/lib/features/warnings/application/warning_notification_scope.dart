import 'package:shared_preferences/shared_preferences.dart';

import '../../../local_db/database.dart';
import '../../../model/categories.dart';
import '../../household/application/german_states.dart';
import 'german_district_keys.dart';
import 'warning_ingest.dart' show bbkIsDwd;
import 'warning_poll_service.dart';
import 'warning_region_filter.dart';
import 'warning_region_key.dart';
import 'warning_relevance.dart';

/// Which of the warnings a household sees also become a notification
/// (#546).
///
/// Until then the two were the same: whatever the list carried from
/// "moderate" up rang, and a household in Braunschweig was told about
/// every storm in Emsland because both are in Niedersachsen. The list and
/// the banner stay as they are; this narrows only what interrupts.
///
/// The defaults are what the app did before. Announcing less is a
/// decision about being warned, and nobody's update makes it for them.
class WarningNotificationScope {
  const WarningNotificationScope({
    this.minimum = WarningPollService.notifySeverityFloor,
    this.ownState = true,
    this.followedPlaces = true,
  });

  /// The lowest level that rings. One of [levels].
  final WarningSeverity minimum;

  /// Whether a warning for another district of the household's own Land
  /// rings, or only one for its own district.
  final bool ownState;

  /// Whether warnings for the places followed beside the own one ring.
  final bool followedPlaces;

  /// What [minimum] can be chosen from. Not `unknown`, which is a warning
  /// without a level and counts as moderate (#308).
  static const levels = [
    WarningSeverity.minor,
    WarningSeverity.moderate,
    WarningSeverity.severe,
    WarningSeverity.extreme,
  ];

  /// How long a warning known only by its Land waits for the own
  /// district's dashboard to say whether it is for here, before it rings
  /// without that answer. Shorter than two polls are apart, so that it is
  /// the next poll that decides.
  static const districtAnswerWait = Duration(minutes: 10);

  WarningNotificationScope copyWith({
    WarningSeverity? minimum,
    bool? ownState,
    bool? followedPlaces,
  }) => WarningNotificationScope(
    minimum: minimum ?? this.minimum,
    ownState: ownState ?? this.ownState,
    followedPlaces: followedPlaces ?? this.followedPlaces,
  );

  @override
  bool operator ==(Object other) =>
      other is WarningNotificationScope &&
      other.minimum == minimum &&
      other.ownState == ownState &&
      other.followedPlaces == followedPlaces;

  @override
  int get hashCode => Object.hash(minimum, ownState, followedPlaces);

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
  /// one address into silence: after [districtAnswerWait] it rings. Not
  /// the DWD's, which the nationwide map keeps under ids of their own that
  /// no dashboard lists, and which MeteoAlarm brings by district.
  bool concerns(
    Warning warning, {
    required WarningRegionFilter filter,
    required DateTime? districtReadAt,
    required DateTime now,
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
    final onlyTheLand = keys.contains(state.bbkCode);
    if (!onlyTheLand && !keys.any((key) => key.startsWith(state.arsPrefix))) {
      return false;
    }
    if (ownState || (onlyTheLand && districtIsItsState(own))) return true;

    if (!onlyTheLand ||
        warning.source != WarningSource.bbk.name ||
        bbkIsDwd(warning.externalId)) {
      return false;
    }
    final storedAt = warning.updatedAt;
    if (districtReadAt != null && !districtReadAt.isBefore(storedAt)) {
      return false;
    }
    final waited = now.difference(storedAt);
    // Stored "in the future" is a clock that was set back, and no reason
    // to wait until it has caught up.
    return waited.isNegative || waited >= districtAnswerWait;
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

  static const keys = [_minimumKey, _ownStateKey, _followedKey];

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
    );
  }

  Future<void> save(WarningNotificationScope scope) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_minimumKey, scope.minimum.name);
    await prefs.setBool(_ownStateKey, scope.ownState);
    await prefs.setBool(_followedKey, scope.followedPlaces);
  }
}
