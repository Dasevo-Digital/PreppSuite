import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error_log.dart';
import '../../../core/settings_arrival.dart';
import '../../household/application/household_providers.dart';
import 'warning_announcer.dart';
import 'warning_notification_scope.dart';
import 'warning_poll_service.dart' show announcementsFor;
import 'warning_poll_status_store.dart';
import 'warning_providers.dart';
import 'warning_relevance.dart';
import 'warning_region_filter.dart';
import 'warning_sync_controller.dart';
import 'warning_translations.dart' show WarningLanguages;

/// The [WarningNotificationScope] for the settings screen.
///
/// Only for showing and changing it. What announces a warning reads the
/// store itself, so that the open app and the background worker cannot go
/// by two different answers.
class WarningNotificationScopeController
    extends Notifier<WarningNotificationScope> {
  /// The choices made here, one after the other: each compares itself with
  /// the one before.
  var _saving = Future<void>.value();

  /// Counts the choices made here, so that a slow read that began before
  /// one does not put the old value back on the screen.
  var _choices = 0;

  @override
  WarningNotificationScope build() {
    ref.listen(settingsArrivalProvider, (_, _) => unawaited(_load()));
    unawaited(_load());
    return const WarningNotificationScope();
  }

  Future<void> _load() async {
    final before = _choices;
    final stored = await const WarningNotificationScopeStore().load();
    if (!ref.mounted || before != _choices) return;
    state = stored;
  }

  /// Keeps [scope]. What is in the app already does not ring because of it
  /// (#557), only what comes in from now on.
  Future<void> choose(WarningNotificationScope scope) {
    _choices++;
    state = scope;
    final filter = ref.read(householdProfileProvider).value?.warningFilter;
    final service = ref.read(warningPollServiceProvider);
    return _saving = _saving.then((_) async {
      const store = WarningNotificationScopeStore();
      if (filter != null) {
        try {
          await keepQuietAboutKnownWarnings(
            service: service,
            filter: filter,
            before: await store.load(),
            after: scope,
          );
        } on Object catch (error, stack) {
          // The choice counts for more than the quiet.
          ErrorLog.instance.record(error, stack, context: 'Warnauswahl');
        }
      }
      await store.save(scope);
    });
  }
}

final warningNotificationScopeProvider =
    NotifierProvider<
      WarningNotificationScopeController,
      WarningNotificationScope
    >(WarningNotificationScopeController.new);

/// How many of the warnings in force that concern a household ring under
/// the scope chosen (#557), whether they have rung already or not.
///
/// By message, as they are announced: one of MeteoAlarm is a row for every
/// area it names. All-clears are neither running nor counted.
typedef RingingWarnings = ({int running, int ringing});

final ringingWarningsProvider = FutureProvider.autoDispose
    .family<RingingWarnings, WarningRegionFilter>((ref, filter) async {
      final scope = ref.watch(warningNotificationScopeProvider);
      final active = await ref.watch(activeWarningsProvider.future);
      final own = filter.ownKreisSchluessel;
      final districtReadAt = own == null
          ? null
          : await const WarningPollStatusStore().ownDistrictReadAt(own);
      final running = [
        for (final warning in active)
          if (!warning.isAllClear &&
              isWarningRelevant(warning: warning, filter: filter))
            warning,
      ];
      final ringing = [
        for (final warning in running)
          if (scope.rings(
            warning,
            filter: filter,
            districtReadAt: districtReadAt,
          ))
            warning,
      ];
      return (
        running: announcementsFor(running, filter: filter).length,
        ringing: announcementsFor(ringing, filter: filter).length,
      );
    });
