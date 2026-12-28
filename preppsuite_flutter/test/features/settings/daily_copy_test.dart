import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/app_database_providers.dart';
import 'package:preppsuite_flutter/core/database_snapshots.dart';
import 'package:preppsuite_flutter/core/error_log.dart';
import 'package:preppsuite_flutter/features/settings/application/daily_copy.dart';
import 'package:preppsuite_flutter/local_db/database.dart';

/// The day's copy, day after day, and what becomes of one that fails (#544).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late File live;
  late AppDatabase db;
  late ProviderContainer container;
  late DatabaseSnapshots snapshots;

  setUp(() async {
    await ErrorLog.instance.clear();
    dir = await Directory.systemTemp.createTemp('daily-copy');
    live = File('${dir.path}/preppsuite.sqlite');
    db = AppDatabase.forTesting(NativeDatabase(live));
    await db.upsertInventoryItem(
      InventoryItemsCompanion.insert(
        clientId: 'water',
        householdId: 'home',
        name: 'Trinkwasser',
        category: 'water',
        quantity: 12,
        unit: 'l',
        storageLocation: 'Keller',
        updatedAt: DateTime.utc(2026, 12, 28),
        dirty: const Value(false),
      ),
    );
    snapshots = DatabaseSnapshots(live);
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        databaseSnapshotsProvider.overrideWithValue(snapshots),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
    await dir.delete(recursive: true);
    await ErrorLog.instance.clear();
  });

  final day = DateTime.utc(2026, 12, 20, 8);
  Future<DailyCopyStatus> ask(DateTime at) async {
    await container.read(dailyCopyProvider.notifier).takeIfDue(now: at);
    return container.read(dailyCopyProvider);
  }

  /// A file where the folder belongs: nothing can be written into it.
  File blocked() => File(snapshots.folder.path)..writeAsStringSync('');

  test('an app left open takes one every day', () async {
    for (var hour = 0; hour < 72; hour++) {
      await ask(day.add(Duration(hours: hour)));
    }
    final copies = [
      for (final copy in await snapshots.list()) snapshots.takenAt(copy),
    ];
    // At 0, 20, 40 and 60 hours: a day apart, give or take.
    expect(copies, hasLength(4));
    final status = container.read(dailyCopyProvider);
    expect(status.newest, copies.first);
    expect(status.error, isNull);
  });

  test('one that failed is taken at the next try', () async {
    final obstacle = blocked();
    var status = await ask(day);
    expect(status.error, isNotNull);
    expect(status.newest, isNull);
    expect(status.stopped(now: day), isTrue, reason: 'there is none at all');

    obstacle.deleteSync();
    final later = day.add(const Duration(hours: 1));
    status = await ask(later);
    expect(status.error, isNull);
    expect(status.newest, later);
    expect(status.stopped(now: later), isFalse);
  });

  test('is said to have stopped only after some days', () async {
    await ask(day);
    // The folder refuses from now on; the copy of the first day stays.
    var fails = true;
    final refusing = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        databaseSnapshotsProvider.overrideWithValue(
          _Refusing(live, () => fails),
        ),
      ],
    );
    addTearDown(refusing.dispose);
    Future<DailyCopyStatus> askThem(DateTime at) async {
      await refusing.read(dailyCopyProvider.notifier).takeIfDue(now: at);
      return refusing.read(dailyCopyProvider);
    }

    for (final (days, stopped) in [(1, false), (2, false), (3, true)]) {
      final at = day.add(Duration(days: days));
      final status = await askThem(at);
      expect(status.error, isNotNull);
      expect(status.newest, day);
      expect(status.stopped(now: at), stopped, reason: '$days days');
    }
    expect(await ErrorLog.instance.count(), 1, reason: 'once, not each time');

    fails = false;
    final at = day.add(const Duration(days: 3, hours: 1));
    expect((await askThem(at)).stopped(now: at), isFalse);
    // And a failure after that is a new one.
    fails = true;
    await askThem(day.add(const Duration(days: 5)));
    expect(await ErrorLog.instance.count(), 2);
  });

  test('a device that lay in a drawer has nothing wrong with it', () {
    final status = DailyCopyStatus(newest: day, looked: true);
    expect(status.stopped(now: day.add(const Duration(days: 90))), isFalse);
  });

  test('two that ask at once take one', () async {
    await Future.wait([ask(day), ask(day)]);
    expect(await snapshots.list(), hasLength(1));
  });

  test('knows the copies of earlier starts, but not one from a wrong '
      'clock', () async {
    snapshots.folder.createSync();
    for (final name in ['20261227T080000', '20991231T235959']) {
      File(
        '${snapshots.folder.path}/preppsuite-$name.sqlite',
      ).writeAsStringSync('');
    }
    container.read(dailyCopyProvider);
    for (var i = 0; i < 100; i++) {
      if (container.read(dailyCopyProvider).looked) break;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    final status = container.read(dailyCopyProvider);
    expect(status.looked, isTrue);
    expect(status.newest, DateTime.utc(2026, 12, 27, 8));
  });
}

/// A folder on a disk that is full while [fails] says so.
class _Refusing extends DatabaseSnapshots {
  _Refusing(super.databaseFile, this.fails);

  final bool Function() fails;

  @override
  Future<File?> takeIfDue(
    Future<void> Function(String path) write, {
    DateTime? now,
  }) => super.takeIfDue(
    (path) async => fails()
        ? throw FileSystemException(
            'write failed',
            path,
            const OSError('No space left on device', 28),
          )
        : await write(path),
    now: now,
  );
}
