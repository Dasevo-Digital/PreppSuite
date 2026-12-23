import '../../../core/app_language.dart';
import '../../../core/notification_service.dart';
import 'warning_poll_service.dart';
import 'warning_region_filter.dart';
import 'warning_relevance.dart';

/// Announces what is stored, concerns [filter] and has not been told yet.
///
/// The one way a warning becomes a notification, for the open app and the
/// background worker alike. Both call it while a poll is under way, as
/// soon as something is stored, and once more at its end (#491).
Future<void> announcePendingWarnings({
  required WarningPollService service,
  required WarningRegionFilter filter,
  required NotificationService notifications,
}) async {
  final pending = await service.pendingNotifications(
    isRelevant: (warning) =>
        isWarningRelevant(warning: warning, filter: filter),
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
