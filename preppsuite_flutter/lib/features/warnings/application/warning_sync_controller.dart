import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_database_providers.dart';
import '../../../core/notification_service.dart';
import '../../../core/notifications_provider.dart';
import 'stored_warnings.dart';
import 'warning_announcer.dart';
import 'warning_background_worker.dart';
import 'warning_poll_service.dart';
import 'warning_poll_status_store.dart';
import 'warning_region_filter.dart';
import 'warning_region_store.dart';
import 'warning_freshness.dart';

final warningPollServiceProvider = Provider<WarningPollService>((ref) {
  return WarningPollService(database: ref.watch(appDatabaseProvider));
});

/// How often the feeds are asked while the app is open.
///
/// The same fifteen minutes the warnings screen promises and the
/// background worker keeps on Android.
const warningForegroundPollInterval = Duration(minutes: 15);

/// Fetches the warning feeds while a screen is open, and keeps the
/// background worker's view of the world current.
///
/// There is no push or pull any more — the app talks to BBK and MeteoAlarm
/// directly. This runs the same [WarningPollService] the background worker
/// runs; the difference is only who scheduled it.
///
/// It used to ask once, when the app started, and never again while it
/// stayed open. Only Android and iOS have a background worker, so a Mac,
/// a Linux or a Windows machine left running all day showed the morning's
/// warnings in the evening, under a notice saying they were stale. Now it
/// asks every [warningForegroundPollInterval], and [syncNow] is what the
/// warnings screen's button calls (#178).
class WarningSyncController extends Notifier<AsyncValue<void>> {
  WarningSyncController(this.filter);

  /// What the household follows, and all this needs of it.
  final WarningRegionFilter filter;

  Future<WarningPollResult?>? _running;

  @override
  AsyncValue<void> build() {
    final timer = Timer.periodic(
      warningForegroundPollInterval,
      (_) => syncNow(),
    );
    AppLifecycleListener? lifecycle;
    try {
      lifecycle = AppLifecycleListener(onResume: () => unawaited(resumed()));
    } on Object {
      // No binding, as in a plain unit test: nothing comes to the front.
    }
    ref.onDispose(() {
      timer.cancel();
      lifecycle?.dispose();
    });

    // Registering and cancelling both have to follow the switch, not just
    // its first value — see `ensureLoaded` for why that first value lies
    // for one turn of the event loop.
    // Not waited for: this follows the switch from outside any screen, so
    // a registration the system refuses has nowhere to be said and reaches
    // the error log.
    ref.listen(notificationsEnabledProvider, (_, enabled) {
      unawaited(_applyBackgroundSchedule(enabled));
    });
    unawaited(
      Future.microtask(() async {
        await ref.read(notificationsEnabledProvider.notifier).ensureLoaded();
        if (!ref.mounted) return;
        await _applyBackgroundSchedule(ref.read(notificationsEnabledProvider));
      }),
    );

    unawaited(Future.microtask(syncNow));
    return const AsyncData(null);
  }

  /// The app is back in front.
  ///
  /// That is when somebody looks at what the background worker stored
  /// while they were away (#332), and at how old it is: the status is read
  /// again, the background run's stamp included (#396). And it polls when
  /// the last attempt, here or in the background, is older than
  /// [warningForegroundPollInterval]. The timer does not run while the
  /// device sleeps: a laptop opened at seven after a last poll at eleven
  /// the night before showed the night's ended warnings in the banner and
  /// none of the new ones until the next tick, up to fifteen minutes on.
  Future<void> resumed() async {
    ref.read(appDatabaseProvider).refreshWarningWatchers();
    ref.invalidate(warningPollStatusProvider);
    final last = (await const WarningPollStatusStore().load()).lastAttempt;
    if (!ref.mounted) return;
    if (last != null) {
      final age = DateTime.now().toUtc().difference(last);
      // A last attempt in the future is a clock that was set back, and
      // says nothing about how old the warnings are.
      if (!age.isNegative && age < warningForegroundPollInterval) return;
    }
    await syncNow();
  }

  /// Polls now, or joins the poll already under way.
  ///
  /// One at a time: a tap on the button while the timer's run is still
  /// out must not send every request twice. Null when the poll failed
  /// outright; the state then holds the error.
  Future<WarningPollResult?> syncNow() {
    return _running ??= _poll().whenComplete(() => _running = null);
  }

  Future<WarningPollResult?> _poll() async {
    // Started as the household went: it would write the region back for the
    // background worker, which then polls for nobody (#535).
    if (!ref.mounted) return null;
    state = const AsyncLoading();
    // Now, while there is a ref to ask: see the end.
    final database = ref.read(appDatabaseProvider);
    try {
      // Written on every pass, so the background isolate — which cannot
      // ask anyone anything — always polls for the region the user most
      // recently had.
      await const WarningRegionStore().save(filter);

      final service = ref.read(warningPollServiceProvider);
      final result = await service.poll(
        countryCode: filter.countryCode,
        kreisSchluessel: filter.ownKreisSchluessel,
        extraKreisSchluessel: [
          // Only districts that exist: a postcode stored before the form
          // checked cost a request every poll, answered 404 (#367).
          for (final region in filter.extraRegions)
            if (region.kind == WarningRegionKind.kreis && region.isPlaced)
              region.value,
        ],
        regions: filter,
        onStored: () => _notifyIfEnabled(service),
      );
      await _notifyIfEnabled(service);
      if (ref.mounted) state = const AsyncData(null);
      return result;
    } catch (error, stackTrace) {
      if (ref.mounted) state = AsyncError(error, stackTrace);
      return null;
    } finally {
      // The household may have been deleted meanwhile, and what this poll
      // stored since would be all that is left of it (#535).
      try {
        await forgetWarningsOfDeletedHousehold(database);
      } on Object {
        // A database closed under the poll holds nothing new either.
      }
      // Every attempt, answered or not, moves how old the warnings are
      // (#138).
      if (ref.mounted) {
        ref.invalidate(warningPollStatusProvider);
        // And a row the background worker wrote is unchanged to this poll,
        // so nothing else would show it (#332).
        ref.read(appDatabaseProvider).refreshWarningWatchers();
      }
    }
  }

  /// Announces only warnings that concern this household's region — the
  /// same relevance rule the list view sorts by, and the same one the
  /// background worker applies.
  Future<void> _notifyIfEnabled(WarningPollService service) async {
    // Called while the poll is under way, too, which may outlive this.
    if (!ref.mounted || !ref.read(notificationsEnabledProvider)) return;
    await announcePendingWarnings(
      service: service,
      filter: filter,
      notifications: NotificationService.instance,
    );
  }

  /// Keeps the periodic background poll in step with the setting. Polling
  /// on a schedule whose results nobody will see is just battery.
  Future<void> _applyBackgroundSchedule(bool enabled) async {
    if (!supportsBackgroundWarningPolling) return;
    if (enabled) {
      await scheduleWarningPolling();
    } else {
      await cancelWarningPolling();
    }
  }
}

/// Keyed by what the household follows (`profile.warningFilter`), and
/// disposed with it.
///
/// Another country or region, or a place to watch added or taken away,
/// is a new filter and so a new key. Kept alive, the controller for the
/// old key went on running its timer: it polled the old region every
/// fifteen minutes, wrote it back into [WarningRegionStore] for the
/// background worker and announced that region's warnings, one more
/// poller for every change (#249). Disposed, its timer ends with it, and
/// the new key polls the new region at once.
///
/// Nothing else is a new key. It used to be the whole household profile,
/// which compares by identity: every tap on the number of adults,
/// children, dogs or cats was a new profile, so a new controller that
/// polled at once while the old one's poll ran on, and three taps were
/// three full polls at the same time (#452). The filter compares by value
/// and holds none of that, nor a place's name.
final warningSyncControllerProvider = NotifierProvider.autoDispose
    .family<WarningSyncController, AsyncValue<void>, WarningRegionFilter>(
      WarningSyncController.new,
    );
