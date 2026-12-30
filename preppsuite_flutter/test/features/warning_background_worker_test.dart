import 'dart:async';
import 'dart:io';

import 'package:preppsuite_flutter/core/local_database_encryption.dart';
import 'package:preppsuite_flutter/core/private_preferences.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/notification_service.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_background_worker.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_service.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_status_store.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_store.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

class _MemoryKeys implements LocalDatabaseKeyStorage {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

/// A poll service that writes a fixed warning instead of going to the
/// network, so the worker's own behaviour is what is under test.
class _StubPollService extends WarningPollService {
  _StubPollService(this._db) : super(database: _db);

  final AppDatabase _db;
  int polls = 0;
  List<String> askedExtra = const [];

  @override
  Future<WarningPollResult> poll({
    required String countryCode,
    String? kreisSchluessel,
    Iterable<String> extraKreisSchluessel = const [],
    WarningRegionFilter? regions,
    Future<void> Function()? onStored,
  }) async {
    polls++;
    askedExtra = extraKreisSchluessel.toList();
    await _db.upsertWarning(
      WarningsCompanion.insert(
        source: 'bbk',
        externalId: 'severe-1',
        countryCode: countryCode,
        regionKey: const Value('05334'),
        severity: 'severe',
        eventType: 'Hochwasser',
        headline: 'Hochwasserwarnung',
        effective: DateTime.utc(2026),
        sent: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      ),
    );
    return const WarningPollResult(
      fetched: 1,
      newsworthy: [],
      retired: 0,
      complete: true,
    );
  }
}

/// Somebody deletes the household in the app while this one is out.
class _DeletedMeanwhilePollService extends _StubPollService {
  _DeletedMeanwhilePollService(super.db);

  @override
  Future<WarningPollResult> poll({
    required String countryCode,
    String? kreisSchluessel,
    Iterable<String> extraKreisSchluessel = const [],
    WarningRegionFilter? regions,
    Future<void> Function()? onStored,
  }) async {
    final result = await super.poll(countryCode: countryCode);
    await const WarningPollStatusStore().record(complete: true);
    await const WarningRegionStore().clear();
    // More comes in after that, and would ring for the old place (#553).
    await onStored!();
    return result;
  }
}

/// Stores its warning, says so, and never comes back.
class _HangingPollService extends _StubPollService {
  _HangingPollService(super.db);

  @override
  Future<WarningPollResult> poll({
    required String countryCode,
    String? kreisSchluessel,
    Iterable<String> extraKreisSchluessel = const [],
    WarningRegionFilter? regions,
    Future<void> Function()? onStored,
  }) async {
    await super.poll(countryCode: countryCode);
    await onStored!();
    return Completer<WarningPollResult>().future;
  }
}

/// Records what would have been shown, so the worker can be exercised
/// without a platform channel.
class _RecordingNotifications implements NotificationService {
  _RecordingNotifications({this.allowed = true});

  final bool allowed;
  final shown = <Warning>[];

  @override
  Future<bool> systemAllowsNotifications() async => allowed;

  @override
  Future<void> showLocalWarning(
    Warning warning, {
    String language = 'de',
  }) async => shown.add(warning);

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() => db.close());

  test('does nothing when no region has ever been stored', () async {
    // A fresh install that has not reached the household screen yet.
    // Polling anyway would mean traffic against a public API for warnings
    // nobody asked for.
    final notifications = _RecordingNotifications();

    final ok = await runWarningBackgroundPoll(
      database: db,
      notifications: notifications,
    );

    expect(ok, isTrue);
    expect(notifications.shown, isEmpty);
    expect(await db.watchAllWarnings().first, isEmpty);
  });

  test('does nothing when notifications are switched off', () async {
    // The switch has to bind the background worker too — it cannot read
    // the Riverpod provider, so it reads the same preference directly.
    // Order matters: setMockInitialValues replaces the whole backing map,
    // so setting it after saving would wipe the region and make this pass
    // for the wrong reason.
    SharedPreferences.setMockInitialValues({'notificationsEnabled': false});
    await const WarningRegionStore().save(
      const WarningRegionFilter(countryCode: 'DE'),
    );
    expect(await const WarningRegionStore().load(), isNotNull);

    final notifications = _RecordingNotifications();

    await runWarningBackgroundPoll(
      database: db,
      notifications: notifications,
    );

    expect(notifications.shown, isEmpty);
    expect(
      await db.watchAllWarnings().first,
      isEmpty,
      reason: 'it must not even poll',
    );
  });

  test('polls and announces a relevant warning', () async {
    SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
    await const WarningRegionStore().save(
      const WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '053340000000',
      ),
    );
    final notifications = _RecordingNotifications();
    final poller = _StubPollService(db);

    final ok = await runWarningBackgroundPoll(
      database: db,
      notifications: notifications,
      pollService: poller,
    );

    expect(ok, isTrue);
    expect(poller.polls, 1);
    expect(notifications.shown.map((w) => w.externalId), ['severe-1']);
  });

  test('goes by the level chosen on the settings screen (#546)', () async {
    SharedPreferences.setMockInitialValues({
      'notificationsEnabled': true,
      'warningNotifyMinimum': 'extreme',
      'warningNotifyOwnHazards': false,
    });
    await const WarningRegionStore().save(
      const WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '053340000000',
      ),
    );
    final notifications = _RecordingNotifications();

    await runWarningBackgroundPoll(
      database: db,
      notifications: notifications,
      pollService: _StubPollService(db),
    );

    expect(notifications.shown, isEmpty);
    expect(await db.watchAllWarnings().first, hasLength(1));
  });

  test('a household deleted while the run was out: nothing is told and '
      'nothing is kept (#535)', () async {
    SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
    await const WarningRegionStore().save(
      const WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '053340000000',
      ),
    );
    final notifications = _RecordingNotifications();

    final ok = await runWarningBackgroundPoll(
      database: db,
      notifications: notifications,
      pollService: _DeletedMeanwhilePollService(db),
    );

    expect(ok, isTrue);
    expect(notifications.shown, isEmpty);
    expect(await db.watchAllWarnings().first, isEmpty);
    expect(
      (await const WarningPollStatusStore().load()).lastComplete,
      isNull,
    );
  });

  test('a followed postcode is not asked for (#367)', () async {
    SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
    await const WarningRegionStore().save(
      const WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '053340000000',
        extraRegions: [
          WarningRegion(kind: WarningRegionKind.kreis, value: '04109'),
          WarningRegion(kind: WarningRegionKind.kreis, value: '03101'),
        ],
      ),
    );
    final poller = _StubPollService(db);

    await runWarningBackgroundPoll(
      database: db,
      notifications: _RecordingNotifications(),
      pollService: poller,
    );

    expect(poller.askedExtra, ['03101']);
  });

  test('what the system would not show is not booked as told', () async {
    // Permission taken away in the system settings, or never given on a
    // device set up from a backup (#333).
    SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
    await const WarningRegionStore().save(
      const WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '053340000000',
      ),
    );

    final blocked = _RecordingNotifications(allowed: false);
    final ok = await runWarningBackgroundPoll(
      database: db,
      notifications: blocked,
      pollService: _StubPollService(db),
    );
    expect(ok, isTrue);
    expect(blocked.shown, isEmpty);

    final allowedAgain = _RecordingNotifications();
    await runWarningBackgroundPoll(
      database: db,
      notifications: allowedAgain,
      pollService: _StubPollService(db),
    );
    expect(allowedAgain.shown.map((w) => w.externalId), ['severe-1']);
  });

  test('a run that is not through in time answers all the same, and what it '
      'had is announced (#491)', () async {
    SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
    await const WarningRegionStore().save(
      const WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '053340000000',
      ),
    );
    final notifications = _RecordingNotifications();
    final clock = Stopwatch()..start();

    // MeteoAlarm, say, never answers.
    final ok = await runWarningBackgroundPoll(
      database: db,
      notifications: notifications,
      pollService: _HangingPollService(db),
      limit: const Duration(milliseconds: 500),
    );

    expect(ok, isTrue);
    expect(clock.elapsed, lessThan(const Duration(seconds: 5)));
    expect(notifications.shown.map((w) => w.externalId), ['severe-1']);
    final row = (await db.warningsBySource('bbk'))['severe-1']!;
    expect(row.notified, isTrue);
  });

  test('a second run does not announce the same warning again', () async {
    // The flag survives the isolate ending, which is the whole point:
    // every background run starts from nothing but the database.
    SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
    await const WarningRegionStore().save(
      const WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '053340000000',
      ),
    );

    await runWarningBackgroundPoll(
      database: db,
      notifications: _RecordingNotifications(),
      pollService: _StubPollService(db),
    );
    final second = _RecordingNotifications();
    await runWarningBackgroundPoll(
      database: db,
      notifications: second,
      pollService: _StubPollService(db),
    );

    expect(second.shown, isEmpty);
  });

  test('a warning for another region is fetched but not announced', () async {
    SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
    await const WarningRegionStore().save(
      // Munich, while the stub warning is for Aachen.
      const WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '091620000000',
      ),
    );
    final notifications = _RecordingNotifications();

    await runWarningBackgroundPoll(
      database: db,
      notifications: notifications,
      pollService: _StubPollService(db),
    );

    expect(await db.watchAllWarnings().first, hasLength(1));
    expect(notifications.shown, isEmpty);
  });

  test(
    'a cold worker initializes the key before reading its encrypted region',
    () async {
      final directory = await Directory.systemTemp.createTemp('cold-warning-');
      final keys = _MemoryKeys();
      final previous = LocalDatabaseEncryption.instance;
      addTearDown(() async {
        LocalDatabaseEncryption.instance = previous;
        PrivatePreferences.forgetDerivedKey();
        await directory.delete(recursive: true);
      });
      SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
      final foreground = LocalDatabaseEncryption(storage: keys);
      await foreground.initialize(directory: directory);
      LocalDatabaseEncryption.instance = foreground;
      await const WarningRegionStore().save(
        const WarningRegionFilter(countryCode: 'DE', ownRegionKey: '05334'),
      );
      final cold = LocalDatabaseEncryption(storage: keys);
      LocalDatabaseEncryption.instance = cold;
      final poller = _StubPollService(db);
      final ok = await runWarningBackgroundPoll(
        database: db,
        pollService: poller,
        notifications: _RecordingNotifications(),
        initializeLocalData: () async {
          await cold.initialize(directory: directory);
          return cold.mode != LocalDatabaseEncryptionMode.recoveryRequired;
        },
      );
      expect(ok, isTrue);
      expect(poller.polls, 1);
    },
    skip: !LocalDatabaseEncryption.cipherAvailable,
  );

  test(
    'a run lets go of the databases when it ends (#419)',
    () async {
      // It holds them against the app's start, which moves a file from
      // aes256cbc to chacha20 only while nothing else has it open. Kept
      // past the run, every later start would leave the file as it is.
      final directory = await Directory.systemTemp.createTemp('run-hold-');
      final keys = _MemoryKeys();
      final previous = LocalDatabaseEncryption.instance;
      addTearDown(() async {
        LocalDatabaseEncryption.instance = previous;
        PrivatePreferences.forgetDerivedKey();
        await directory.delete(recursive: true);
      });
      SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
      final foreground = LocalDatabaseEncryption(storage: keys);
      await foreground.initialize(directory: directory);
      LocalDatabaseEncryption.instance = foreground;
      await const WarningRegionStore().save(
        const WarningRegionFilter(countryCode: 'DE', ownRegionKey: '05334'),
      );
      final household = '${directory.path}/preppsuite.sqlite';
      sqlite3.open(household)
        ..execute("PRAGMA cipher = 'aes256cbc'")
        ..execute(
          "PRAGMA key = '${keys.values['preppsuite.localDatabaseEncryption.key.v1']}'",
        )
        ..execute('CREATE TABLE household (name TEXT)')
        ..close();

      final background = LocalDatabaseEncryption(storage: keys);
      LocalDatabaseEncryption.instance = background;
      final ok = await runWarningBackgroundPoll(
        database: db,
        pollService: _StubPollService(db),
        notifications: _RecordingNotifications(),
        initializeLocalData: () async {
          await background.initialize(
            directory: directory,
            repairInterruptedMigration: false,
          );
          return true;
        },
      );
      expect(ok, isTrue);

      await LocalDatabaseEncryption(storage: keys).initialize(
        directory: directory,
      );
      final header = File(household).readAsBytesSync();
      expect(header[20], 32, reason: 'moved to chacha20');
    },
    skip: !LocalDatabaseEncryption.cipherAvailable,
  );

  test(
    'a configured region with an unavailable key records a blocked run',
    () async {
      SharedPreferences.setMockInitialValues({
        'notificationsEnabled': true,
        'warningCountryCode': 'configured',
      });
      final poller = _StubPollService(db);
      expect(
        await runWarningBackgroundPoll(
          database: db,
          pollService: poller,
          initializeLocalData: () async => false,
        ),
        isFalse,
      );
      expect(poller.polls, 0);
      expect((await const WarningPollStatusStore().load()).isBlocked, isTrue);
    },
  );

  test('reports failure when the local data cannot be opened', () async {
    // No injected database, so the worker has to open its own -- which in
    // this isolate means asking for the device key and not getting one.
    // That is the shape of an Android device that has rebooted and not yet
    // been unlocked.
    SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
    await const WarningRegionStore().save(
      const WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '053340000000',
      ),
    );

    final ok = await runWarningBackgroundPoll();

    // False, not true: a run that never reached the feeds must not be
    // filed as a completed one, or the device stops warning in silence.
    expect(ok, isFalse);
    final status = await const WarningPollStatusStore().load();
    expect(status.isBlocked, isTrue);
  });

  test('a MeteoAlarm message for several districts is one notification, '
      'and all of them are told (#395)', () async {
    SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
    // Ravensburg, whose Land the message's other district is in.
    await const WarningRegionStore().save(
      const WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '084360000000',
      ),
    );
    final notifications = _RecordingNotifications();

    await runWarningBackgroundPoll(
      database: db,
      notifications: notifications,
      pollService: _MessagePollService(db, {
        'DE271': '08435',
        'DE344': '08436',
      }),
    );

    expect(notifications.shown.map((w) => w.regionKey), ['08436']);
    final rows = await db.warningsBySource('meteoalarm');
    expect(rows, hasLength(2));
    expect(rows.values.every((w) => w.notified), isTrue);
  });
}

/// Writes one MeteoAlarm message with a row for each of [areas], code to
/// district, as the ingest stores it.
class _MessagePollService extends WarningPollService {
  _MessagePollService(this._db, this.areas) : super(database: _db);

  final AppDatabase _db;
  final Map<String, String> areas;

  @override
  Future<WarningPollResult> poll({
    required String countryCode,
    String? kreisSchluessel,
    Iterable<String> extraKreisSchluessel = const [],
    WarningRegionFilter? regions,
    Future<void> Function()? onStored,
  }) async {
    final now = DateTime.now().toUtc();
    for (final MapEntry(key: code, value: district) in areas.entries) {
      await _db.upsertWarning(
        WarningsCompanion.insert(
          source: 'meteoalarm',
          externalId: '2.49.0.0.276.0.DWD.PVW.1795681980000.6eaf5b45.MUL#$code',
          countryCode: countryCode,
          regionKey: Value(district),
          severity: 'moderate',
          eventType: 'icy surfaces',
          headline: 'Orange Icy Surfaces Warning - $code',
          areaDescription: Value(code),
          effective: now,
          expires: Value(now.add(const Duration(hours: 6))),
          sent: now,
          updatedAt: now,
        ),
      );
    }
    return const WarningPollResult(
      fetched: 2,
      newsworthy: [],
      retired: 0,
      complete: true,
    );
  }
}
