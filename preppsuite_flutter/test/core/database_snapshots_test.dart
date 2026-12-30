import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/database_snapshots.dart';
import 'package:preppsuite_flutter/core/local_database_encryption.dart';
import 'package:preppsuite_flutter/local_db/database.dart';

/// A copy of the database a day, for the day it breaks (#140).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late File live;
  late AppDatabase db;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('snapshots');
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
        updatedAt: DateTime.utc(2026, 10, 9),
        dirty: const Value(false),
      ),
    );
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  final day = DateTime.utc(2026, 10, 9, 8);

  test('one a day, the last seven kept, nothing half written left', () async {
    final snapshots = DatabaseSnapshots(live);
    final first = await snapshots.takeIfDue(db.snapshotTo, now: day);
    expect(first, isNotNull);
    expect(snapshots.takenAt(first!), day);
    // Opened again the same morning: nothing new.
    expect(
      await snapshots.takeIfDue(
        db.snapshotTo,
        now: day.add(const Duration(hours: 3)),
      ),
      isNull,
    );
    for (var i = 1; i <= 9; i++) {
      await snapshots.takeIfDue(
        db.snapshotTo,
        now: day.add(Duration(days: i)),
      );
    }
    final kept = await snapshots.list();
    expect(kept, hasLength(7));
    expect(snapshots.takenAt(kept.first), day.add(const Duration(days: 9)));
    expect(
      snapshots.folder.listSync().where((e) => e.path.endsWith('.part')),
      isEmpty,
    );
  });

  test('a copy opens and holds the household', () async {
    final copy = (await DatabaseSnapshots(
      live,
    ).takeIfDue(db.snapshotTo, now: day))!;
    expect(LocalDatabaseEncryption.instance.opensCleanly(copy), isTrue);
    final reopened = AppDatabase.forTesting(NativeDatabase(copy));
    addTearDown(reopened.close);
    final items = await reopened.watchInventoryItems('home').first;
    expect(items.single.name, 'Trinkwasser');
  });

  test('a damaged file is not called clean', () async {
    final junk = File('${dir.path}/kaputt.sqlite')
      ..writeAsBytesSync(Uint8List.fromList(List.filled(4096, 7)));
    expect(LocalDatabaseEncryption.instance.opensCleanly(junk), isFalse);
  });

  test(
    'restoring keeps the damaged file beside it, never deletes it',
    () async {
      final snapshots = DatabaseSnapshots(live);
      final copy = (await snapshots.takeIfDue(db.snapshotTo, now: day))!;
      await db.close();
      // What a flat battery in the middle of a write can leave.
      live.writeAsBytesSync(Uint8List.fromList(List.filled(8192, 3)));
      File('${live.path}-wal').writeAsStringSync('half a transaction');

      await snapshots.restore(copy, now: day.add(const Duration(days: 1)));

      final names = dir.listSync().map((e) => e.path.split('/').last).toSet();
      expect(names, contains('preppsuite.sqlite.damaged-20261010T080000'));
      expect(names, contains('preppsuite.sqlite.damaged-20261010T080000-wal'));
      expect(names, isNot(contains('preppsuite.sqlite-wal')));
      db = AppDatabase.forTesting(NativeDatabase(live));
      expect(
        (await db.watchInventoryItems('home').first).single.name,
        'Trinkwasser',
      );
    },
  );

  test('once the database is encrypted, readable copies go at once', () async {
    final snapshots = DatabaseSnapshots(live);
    final plain = (await snapshots.takeIfDue(db.snapshotTo, now: day))!;
    await db.close();
    // The database as an encrypted one looks from outside: no header.
    live.writeAsBytesSync(Uint8List.fromList(List.filled(4096, 9)));

    // Within the day, which alone would not take a new one.
    final fresh = await snapshots.takeIfDue(
      (path) async => File(path).writeAsBytesSync(List.filled(4096, 9)),
      now: day.add(const Duration(hours: 1)),
    );
    expect(fresh, isNotNull);
    expect(plain.existsSync(), isFalse);
    expect(await snapshots.list(), [
      isA<File>().having((f) => f.path, 'path', fresh!.path),
    ]);
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  test('a deleted household takes its copies with it', () async {
    final snapshots = DatabaseSnapshots(live);
    await snapshots.takeIfDue(db.snapshotTo, now: day);
    await snapshots.clear();
    expect(snapshots.folder.existsSync(), isFalse);
    expect(await snapshots.list(), isEmpty);
  });

  test('and the damaged one a restore set aside (#406)', () async {
    final snapshots = DatabaseSnapshots(live);
    final copy = (await snapshots.takeIfDue(db.snapshotTo, now: day))!;
    await db.close();
    File('${live.path}-journal').writeAsStringSync('half a transaction');
    await snapshots.restore(copy, now: day.add(const Duration(days: 1)));
    // Set aside by "start over", for a key that may turn up: not this
    // household's to delete.
    final locked = File('${live.path}.locked-2026-10-09T08-00-00.000Z')
      ..writeAsStringSync('gesperrt');
    db = AppDatabase.forTesting(NativeDatabase(live));
    await db.customSelect('SELECT 1').get();

    await snapshots.clear();

    final names = dir.listSync().map((e) => e.path.split('/').last).toList();
    expect(names.where((name) => name.contains('.damaged-')), isEmpty);
    expect(names, contains('preppsuite.sqlite'));
    expect(locked.existsSync(), isTrue);
  });

  test('a copy that fails leaves nothing half written (#406)', () async {
    final snapshots = DatabaseSnapshots(live);

    await expectLater(
      snapshots.takeIfDue((path) async {
        File(path).writeAsStringSync('halb');
        throw const FileSystemException('disk full');
      }, now: day),
      throwsA(isA<FileSystemException>()),
    );

    expect(snapshots.folder.listSync(), isEmpty);
  });

  test('what an earlier run left half written goes with the next copy '
      '(#406)', () async {
    final snapshots = DatabaseSnapshots(live);
    snapshots.folder.createSync();
    final stale =
        File('${snapshots.folder.path}/preppsuite-20261001T080000.sqlite.part')
          ..writeAsStringSync('abgebrochen')
          ..setLastModifiedSync(
            DateTime.now().subtract(const Duration(hours: 2)),
          );
    // Another window taking its copy right now.
    final running = File(
      '${snapshots.folder.path}/preppsuite-20261009T075959.sqlite.part',
    )..writeAsStringSync('läuft');

    await snapshots.takeIfDue(db.snapshotTo, now: day);

    expect(stale.existsSync(), isFalse);
    expect(running.existsSync(), isTrue);
    expect(await snapshots.list(), hasLength(1));
  });

  test('a copy stamped in the future neither blocks the next one nor '
      'stays for good (#474)', () async {
    final snapshots = DatabaseSnapshots(live);
    snapshots.folder.createSync();
    // Taken on a computer whose clock was years ahead.
    final ahead = File(
      '${snapshots.folder.path}/preppsuite-20300101T000000.sqlite',
    )..writeAsStringSync('aus der Zukunft');
    final now = DateTime.utc(2026, 12, 15, 8);

    final copy = await snapshots.takeIfDue(db.snapshotTo, now: now);

    expect(copy, isNotNull);
    expect(snapshots.takenAt(copy!), now);
    // The one taken now is the newer one, and the first to be offered.
    expect((await snapshots.list(now: now)).first.path, copy.path);
    expect(
      await snapshots.takeIfDue(
        db.snapshotTo,
        now: now.add(const Duration(hours: 3)),
      ),
      isNull,
    );

    for (var i = 1; i < snapshots.keep; i++) {
      expect(ahead.existsSync(), i < snapshots.keep, reason: 'day $i');
      await snapshots.takeIfDue(db.snapshotTo, now: now.add(Duration(days: i)));
    }
    expect(ahead.existsSync(), isFalse, reason: 'a week of others is there');
    expect(await snapshots.list(), hasLength(snapshots.keep));
  });

  test('a clock that falls back years costs one old copy a day, not all of '
      'them (#547)', () async {
    final snapshots = DatabaseSnapshots(live);
    for (var i = 0; i < snapshots.keep; i++) {
      await snapshots.takeIfDue(db.snapshotTo, now: day.add(Duration(days: i)));
    }
    final before = await snapshots.list(
      now: day.add(const Duration(days: 7)),
    );
    expect(before, hasLength(snapshots.keep));

    // A flat backup battery: the computer starts in 2020.
    final wrong = DateTime.utc(2020, 1, 1, 0, 5);
    final copy = await snapshots.takeIfDue(db.snapshotTo, now: wrong);
    expect(copy!.existsSync(), isTrue);
    expect(
      [for (final old in before) old.existsSync()],
      [true, true, true, true, true, true, false],
      reason: 'the new one takes the place of the oldest',
    );

    // The clock is right again, and the copy "from 2020" the oldest.
    await snapshots.takeIfDue(
      db.snapshotTo,
      now: day.add(const Duration(days: 8)),
    );
    expect(copy.existsSync(), isFalse);
    expect(
      await snapshots.list(now: day.add(const Duration(days: 8))),
      hasLength(snapshots.keep),
    );
  });

  test('a copy a few hours ahead still counts as today\'s (#474)', () async {
    final snapshots = DatabaseSnapshots(live);
    final now = DateTime.utc(2026, 12, 15, 8);
    final first = await snapshots.takeIfDue(
      db.snapshotTo,
      now: now.add(const Duration(hours: 5)),
    );
    expect(
      await snapshots.takeIfDue(db.snapshotTo, now: now),
      isNull,
    );
    expect(first!.existsSync(), isTrue);
  });

  // It used to make room first and copy afterwards. A copy that failed left
  // nothing under the database's name, and the next attempt to open it
  // created an empty household there.
  group('a restore that does not get through (#497)', () {
    final later = day.add(const Duration(days: 1));
    const stamp = '20261010T080000';
    late File copy;

    /// Everything beside the database, by name and contents.
    Map<String, List<int>> folder() => {
      for (final entry in dir.listSync())
        if (entry is File) entry.path.split('/').last: entry.readAsBytesSync(),
    };

    setUp(() async {
      copy = (await DatabaseSnapshots(
        live,
      ).takeIfDue(db.snapshotTo, now: day))!;
      await db.close();
      db = AppDatabase.forTesting(NativeDatabase.memory());
      live.writeAsBytesSync(Uint8List.fromList(List.filled(8192, 3)));
      File('${live.path}-journal').writeAsStringSync('half a transaction');
    });

    const full = FileSystemException(
      'write failed',
      '',
      OSError('No space left on device', 28),
    );

    test('for want of room leaves everything as it was', () async {
      final before = folder();
      final snapshots = DatabaseSnapshots(
        live,
        copyFile: (from, to) async {
          File(to).writeAsBytesSync(List.filled(100, 1));
          throw full;
        },
      );

      await expectLater(snapshots.restore(copy, now: later), throwsA(full));

      expect(folder(), before);
    });

    test('for a copy that arrived damaged leaves everything as it '
        'was', () async {
      final before = folder();
      final snapshots = DatabaseSnapshots(
        live,
        opensCleanly: LocalDatabaseEncryption.instance.opensCleanly,
        copyFile: (from, to) async {
          final bytes = from.readAsBytesSync();
          bytes.fillRange(4096, 8192, 7);
          File(to).writeAsBytesSync(bytes);
        },
      );

      await expectLater(
        snapshots.restore(copy, now: later),
        throwsA(isA<FileSystemException>()),
      );

      expect(folder(), before);
    });

    test('for a copy that was cut short leaves everything as it was', () async {
      final before = folder();
      final snapshots = DatabaseSnapshots(
        live,
        copyFile: (from, to) async => File(to).writeAsBytesSync(
          from.readAsBytesSync().sublist(0, 5000),
        ),
      );

      await expectLater(
        snapshots.restore(copy, now: later),
        throwsA(isA<FileSystemException>()),
      );

      expect(folder(), before);
    });

    // The renames: the database, its journal, the copy.
    for (var failing = 1; failing <= 3; failing++) {
      test('at rename $failing puts back what was moved', () async {
        final before = folder();
        var renames = 0;
        final snapshots = DatabaseSnapshots(
          live,
          rename: (from, to) async {
            if (++renames == failing) throw full;
            await from.rename(to);
          },
        );

        await expectLater(snapshots.restore(copy, now: later), throwsA(full));

        expect(folder(), before);
        // And it can be asked for again.
        await DatabaseSnapshots(live).restore(copy, now: later);
        expect(LocalDatabaseEncryption.instance.opensCleanly(live), isTrue);
      });

      test('because the app is stopped before rename $failing is put right '
          'by the next start', () async {
        final before = folder();
        var renames = 0;
        final reached = Completer<void>();
        final snapshots = DatabaseSnapshots(
          live,
          rename: (from, to) async {
            if (++renames == failing) {
              reached.complete();
              // Never comes back, like a process that ended here.
              await Completer<void>().future;
            }
            await from.rename(to);
          },
        );
        unawaited(snapshots.restore(copy, now: later));
        await reached.future;
        // What the copy was written into is still there; the database's
        // name is free from the second rename on.
        expect(File('${live.path}.restoring').existsSync(), isTrue);
        expect(live.existsSync(), failing == 1);
        expect(
          strandedDamagedDatabase(live),
          failing == 1 ? isNull : stamp,
        );

        expect(putBackDamagedDatabase(live), isTrue);

        expect(folder()..remove('preppsuite.sqlite.restoring'), before);
        // The leftover does not stand in the way of the next attempt.
        await DatabaseSnapshots(live).restore(copy, now: later);
        expect(LocalDatabaseEncryption.instance.opensCleanly(live), isTrue);
        expect(File('${live.path}.restoring').existsSync(), isFalse);
        expect(File('${live.path}-journal').existsSync(), isFalse);
      });
    }

    test('the newest of several set aside is the household', () {
      live.deleteSync();
      File('${live.path}-journal').deleteSync();
      File('${live.path}.damaged-20260101T080000').writeAsStringSync('alt');
      File('${live.path}.damaged-$stamp').writeAsStringSync('neu');
      File('${live.path}.damaged-$stamp-wal').writeAsStringSync('dazu');
      // Set aside by "start over": not a household to come back to.
      File(
        '${live.path}.damaged-20261111T080000.locked-2026-11-11T09-00-00.000Z',
      ).writeAsStringSync('beiseite');

      expect(putBackDamagedDatabase(live), isTrue);

      expect(live.readAsStringSync(), 'neu');
      expect(File('${live.path}-wal').readAsStringSync(), 'dazu');
      expect(
        File('${live.path}.damaged-20260101T080000').existsSync(),
        isTrue,
      );
    });

    test('a leftover copy goes with the household', () async {
      File('${live.path}.restoring').writeAsStringSync('halb');

      await DatabaseSnapshots(live).clear();

      expect(File('${live.path}.restoring').existsSync(), isFalse);
      expect(live.existsSync(), isTrue);
    });
  });
}
