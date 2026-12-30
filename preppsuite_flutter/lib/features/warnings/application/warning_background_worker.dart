import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../../../core/notification_service.dart';
import '../../../core/notifications_provider.dart';
import '../../../core/local_database_encryption.dart';
import '../../../local_db/database.dart';
import '../../home/application/home_screen_widget.dart';
import 'bbk_client.dart';
import 'krisinformation_client.dart';
import 'stored_warnings.dart';
import 'warning_announcer.dart';
import 'warning_poll_service.dart';
import 'warning_poll_status_store.dart';
import 'warning_region_filter.dart';
import 'warning_region_store.dart';

/// Whether this platform has a background scheduler worth registering
/// with.
///
/// Android runs the poll on a real periodic schedule. iOS maps it to
/// BGAppRefreshTask, which the system runs when it judges the moment
/// right — that can be hours, so it is a bonus rather than a guarantee and
/// the app does not present it as one. Desktop has no scheduler at all and
/// does not need one: a desktop app that is running polls anyway, and one
/// that is closed cannot be woken.
bool get supportsBackgroundWarningPolling {
  if (kIsWeb) return false;
  return Platform.isAndroid || Platform.isIOS;
}

/// Task name registered with the platform scheduler.
const warningPollTaskName = 'preppsuite.warningPoll';

/// The task's unique name, which is what iOS knows it by (#345): the
/// plugin submits a BGAppRefreshTask under it, so `Info.plist` has to
/// permit it and `AppDelegate.swift` registers its launch handler under
/// it. A mismatch fails quietly -- the submit is refused and only logged,
/// and the poll never runs in the background.
const warningPollTaskUniqueName = 'preppsuite.warningPoll.periodic';

/// How often the platform is asked to run the poll.
///
/// Fifteen minutes is Android's floor for periodic work, not a preference —
/// WorkManager silently rounds anything shorter up to it. The system is
/// free to run it later than this, and on iOS it decides entirely on its
/// own.
const warningPollInterval = Duration(minutes: 15);

/// How long a run in the background has on iOS, from its first line to its
/// answer (#491).
///
/// A `BGAppRefreshTask` gets about thirty seconds, and the plugin does not
/// end the run when they are over: `workmanager_apple` 0.9.11 writes a line
/// into the log in its `expirationHandler` and never calls
/// `setTaskCompleted`, which iOS answers by ending the app, wherever the
/// run was. So the run has to be through before that, and what it did not
/// get to is the next one's. Android gives a worker ten minutes.
const iosWarningPollLimit = Duration(seconds: 24);

/// Until when such a run reads the texts of warnings, until when it waits
/// for the network at all, and how long for one answer. What is left
/// after that is for storing, announcing and the home screen.
const iosWarningDetailBudget = Duration(seconds: 12);
const iosWarningNetworkBudget = Duration(seconds: 19);
const iosWarningRequestTimeout = Duration(seconds: 8);

/// The poll a run in the background makes: on iOS one that keeps to the
/// time above, of which [spent] has gone already.
@visibleForTesting
WarningPollService backgroundWarningPollService(
  AppDatabase database, {
  required bool limited,
  Duration spent = Duration.zero,
}) => limited
    ? WarningPollService(
        database: database,
        bbkClient: BbkClient(requestTimeout: iosWarningRequestTimeout),
        krisinformationClient: KrisinformationClient(
          requestTimeout: iosWarningRequestTimeout,
        ),
        detailBudget: iosWarningDetailBudget - spent,
        networkBudget: iosWarningNetworkBudget - spent,
        showTimeout: const Duration(seconds: 3),
      )
    : WarningPollService(database: database);

/// Entry point for the background isolate.
///
/// Must be a top-level function annotated for AOT retention, or the
/// release build tree-shakes it away and the task silently never runs.
@pragma('vm:entry-point')
void warningCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) => runWarningBackgroundPoll());
}

/// Polls the warning feeds and notifies, without any of the app running.
///
/// This isolate has no Riverpod container, no widget tree and no household
/// fetched from anywhere — everything it needs comes from preferences and
/// the local database. It returns false only on failure, so the platform
/// can decide whether to retry.
///
/// From opening the key until its database is closed the run holds the
/// databases against the app's start, which would otherwise move a file
/// from aes256cbc to chacha20 under its connection (#419).
Future<bool> runWarningBackgroundPoll({
  AppDatabase? database,
  WarningRegionStore regionStore = const WarningRegionStore(),
  NotificationService? notifications,
  WarningPollService? pollService,
  Future<bool> Function()? initializeLocalData,

  /// When the run answers although it is not through; the platform's own
  /// limit when not given.
  Duration? limit,
}) {
  final run = _BackgroundRun();
  final polled = _pollInBackground(
    run,
    database: database,
    regionStore: regionStore,
    notifications: notifications,
    pollService: pollService,
    initializeLocalData: initializeLocalData,
  ).whenComplete(run.letGo);
  final within =
      limit ?? (!kIsWeb && Platform.isIOS ? iosWarningPollLimit : null);
  if (within == null) return polled;
  return polled.timeout(
    within,
    onTimeout: () async {
      // What is stored and announced by now stays. The answer ends the
      // engine the run is in, but not the app's process: a connection or a
      // lock left behind would be there when the app is opened next.
      await run.letGo().timeout(
        const Duration(seconds: 1),
        onTimeout: () {},
      );
      return true;
    },
  );
}

/// What a run in the background holds, so that it can be taken from it.
class _BackgroundRun {
  AppDatabase? _database;

  /// Whether the run has been told to stop; it opens nothing after that.
  bool get isOver => _over;
  var _over = false;

  AppDatabase open() => _database = AppDatabase();

  Future<void> letGo() async {
    _over = true;
    final database = _database;
    _database = null;
    try {
      await database?.close();
    } finally {
      LocalDatabaseEncryption.instance.finishBackgroundRun();
    }
  }
}

Future<bool> _pollInBackground(
  _BackgroundRun run, {
  required AppDatabase? database,
  required WarningRegionStore regionStore,
  required NotificationService? notifications,
  required WarningPollService? pollService,
  required Future<bool> Function()? initializeLocalData,
}) async {
  final clock = Stopwatch()..start();
  // The isolate starts bare; plugins are unusable until this runs.
  WidgetsFlutterBinding.ensureInitialized();

  if (!await const NotificationsEnabledStore().isEnabled()) return true;
  if (!await regionStore.isConfigured()) return true;

  // The region is private data too. On a cold isolate its key must be
  // loaded before reading it, or an encrypted value looks unconfigured.
  // An injected database is already initialized by its owner in tests.
  if ((database == null || initializeLocalData != null) &&
      !await (initializeLocalData ?? _localDatabaseIsOpenable)()) {
    await const WarningPollStatusStore().recordBlocked();
    return false;
  }
  final filter = await regionStore.load();
  if (filter == null) {
    await const WarningPollStatusStore().recordBlocked();
    return false;
  }

  // Opened here rather than shared with the UI isolate: when the app is
  // closed there is nothing to share with, and when it is open SQLite's
  // own locking keeps the two consistent. The open app does not see these
  // writes by itself; `refreshWarningWatchers` is how it comes to (#332).
  if (run.isOver) return true;
  final db = database ?? run.open();
  final service =
      pollService ??
      backgroundWarningPollService(
        db,
        limited: !kIsWeb && Platform.isIOS,
        spent: clock.elapsed,
      );
  Future<void> announce() async {
    // Asked each time: this run knows the place as it was when it began,
    // and the household may have been deleted in the app since (#553).
    if (!await regionStore.isStillConfigured()) return;
    await announcePendingWarnings(
      service: service,
      filter: filter,
      notifications: notifications ?? NotificationService.instance,
    );
  }

  try {
    await service.poll(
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
      onStored: announce,
    );
    // Deleted in the app while this run was out (#535): nothing to tell
    // anybody, and nothing to keep.
    if (await forgetWarningsOfDeletedHousehold(db, regionStore: regionStore)) {
      await HomeWidgetPublisher().clear();
      return true;
    }
    try {
      await announce();
    } finally {
      // The widget is right about what is stored, whatever became of the
      // notifications.
      await publishHomeWidgetSituation(database: db, filter: filter);
    }
    return true;
  } catch (_) {
    // A failed poll is not worth a retry storm: the next scheduled run is
    // at most fifteen minutes away, and the feeds are frequently briefly
    // unreachable.
    return true;
  }
}

/// Whether this isolate can open the local databases at all.
///
/// Two ways it cannot: the key store is unreachable right now, or this
/// installation has lost its key and is waiting to be restored from a
/// backup. Neither is something a background task can fix, and neither
/// should be reported as a poll that had nothing to do.
Future<bool> _localDatabaseIsOpenable() async {
  try {
    // Never the repair: to this isolate a migration in progress looks
    // like an interrupted one (#334).
    await LocalDatabaseEncryption.instance.initialize(
      repairInterruptedMigration: false,
    );
  } on Object {
    return false;
  }
  return LocalDatabaseEncryption.instance.mode !=
      LocalDatabaseEncryptionMode.recoveryRequired;
}

/// Registers the periodic poll, replacing any earlier registration.
///
/// Idempotent, so it is safe to call on every launch — which is what keeps
/// the schedule alive after a reinstall or an OS update that cleared it.
Future<void> scheduleWarningPolling() async {
  await Workmanager().initialize(warningCallbackDispatcher);
  await Workmanager().registerPeriodicTask(
    warningPollTaskUniqueName,
    warningPollTaskName,
    frequency: warningPollInterval,
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    constraints: Constraints(networkType: NetworkType.connected),
  );
}

/// Stops the periodic poll — called when the user switches notifications
/// off, so the app stops spending battery on something nobody will see.
Future<void> cancelWarningPolling() async {
  await Workmanager().cancelByUniqueName(warningPollTaskUniqueName);
}
