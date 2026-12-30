import '../../../core/app_language.dart';
import '../../../core/notification_service.dart';
import '../../../local_db/database.dart' show Warning;
import '../../../model/categories.dart' show WarningSeverity;
import 'warning_notification_scope.dart';
import 'warning_poll_service.dart';
import 'warning_region_filter.dart';

/// Announces what is stored, concerns [filter] and has not been told yet.
///
/// The one way a warning becomes a notification, for the open app and the
/// background worker alike. Both call it while a poll is under way, as
/// soon as something is stored, and once more at its end (#491).
///
/// What of it rings is the device's [WarningNotificationScope] (#546),
/// read here and not handed in, so that both go by the same one. What it
/// leaves out is not booked as told: it stays in the list, and rings if
/// its level rises to the one chosen while it is in force.
Future<void> announcePendingWarnings({
  required WarningPollService service,
  required WarningRegionFilter filter,
  required NotificationService notifications,
}) async {
  final pending = await _pendingUnder(
    await const WarningNotificationScopeStore().load(),
    service: service,
    filter: filter,
  );
  if (pending.isEmpty) return;

  // Without the system's permission `show` does nothing and says nothing,
  // and the warning would be booked as told (#333). Left unmarked, it is
  // announced by the first poll after permission comes back, as long as it
  // is still in force.
  if (!await notifications.systemAllowsNotifications()) return;

  final language = (await appLocaleWithoutContext()).languageCode;
  // One per message: a MeteoAlarm message is a row per area (#395).
  // Claimed before shown, because the open app and the background worker
  // may be polling at the same moment (#463).
  await service.announce(
    pending,
    filter: filter,
    show: (warning) =>
        notifications.showLocalWarning(warning, language: language),
  );
}

/// Books as told what is in the app already and would ring only because
/// [after] is wider than [before] (#557).
///
/// Whoever goes from "severe" to "minor" wants to hear of the next minor
/// one. The ones in force are in the list they are looking at, and all of
/// them used to ring at the next poll, dozens at a time. What was going to
/// ring under [before] still does, and what rises to a higher level rings
/// again.
Future<void> keepQuietAboutKnownWarnings({
  required WarningPollService service,
  required WarningRegionFilter filter,
  required WarningNotificationScope before,
  required WarningNotificationScope after,
}) async {
  Future<List<Warning>> under(WarningNotificationScope scope) =>
      _pendingUnder(scope, service: service, filter: filter);
  final due = {
    for (final warning in await under(before))
      (warning.source, warning.externalId),
  };
  final known = [
    for (final warning in await under(after))
      if (!due.contains((warning.source, warning.externalId))) warning,
  ];
  if (known.isNotEmpty) await service.markNotified(known);
}

/// What is stored, rings under [scope] and has not been told yet.
Future<List<Warning>> _pendingUnder(
  WarningNotificationScope scope, {
  required WarningPollService service,
  required WarningRegionFilter filter,
}) async {
  final districtReadAt = await service.ownDistrictReadAt(
    filter.ownKreisSchluessel,
  );
  return service.pendingNotifications(
    // The level is the scope's to weigh, which has an exception (#556).
    floor: WarningSeverity.minor,
    isRelevant: (warning) => scope.rings(
      warning,
      filter: filter,
      districtReadAt: districtReadAt,
    ),
  );
}
