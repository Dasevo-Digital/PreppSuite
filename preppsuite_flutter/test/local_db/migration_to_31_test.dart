import 'dart:io';

import 'package:drift/drift.dart' show Value, Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:preppsuite_flutter/local_db/database.dart';

/// Schema 31 adds indexes on when a warning ends and when it was sent
/// (#301): nothing to convert, the rows stay as they are.
void main() {
  const added = {'warnings_expires', 'warnings_sent'};

  Future<Set<String>> indexes(AppDatabase db) async {
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          "AND tbl_name = 'warnings' AND name NOT LIKE 'sqlite_%'",
        )
        .get();
    return {for (final row in rows) row.read<String>('name')};
  }

  /// A database as schema 30 left it: today's tables, the warnings table
  /// without the new indexes, a warning in it, and version 30 recorded.
  Future<File> schemaThirtyDatabase() async {
    final directory = await Directory.systemTemp.createTemp('preppsuite-db');
    addTearDown(() => directory.delete(recursive: true));
    final file = File(p.join(directory.path, 'preppsuite.sqlite'));

    final fresh = AppDatabase.forTesting(NativeDatabase(file));
    await fresh.upsertWarning(
      WarningsCompanion.insert(
        source: 'bbk',
        externalId: 'mow.DE-NI-BS-W001-20261201-001',
        countryCode: 'DE',
        regionKey: const Value('03101'),
        severity: 'severe',
        eventType: 'Trinkwasser',
        headline: 'Trinkwasserwarnung',
        effective: DateTime.utc(2026, 12),
        sent: DateTime.utc(2026, 12),
        updatedAt: DateTime.utc(2026, 12),
        notified: const Value(true),
      ),
    );
    for (final name in added) {
      await fresh.customStatement('DROP INDEX $name');
    }
    await fresh.customStatement('PRAGMA user_version = 30');
    await fresh.close();
    return file;
  }

  test(
    'an upgrade from schema 30 has the indexes and keeps the rows',
    () async {
      final file = await schemaThirtyDatabase();

      final db = AppDatabase.forTesting(NativeDatabase(file));
      addTearDown(db.close);

      expect(await indexes(db), containsAll(added));
      final kept = await db.findWarning(
        'bbk',
        'mow.DE-NI-BS-W001-20261201-001',
      );
      expect(kept!.headline, 'Trinkwasserwarnung');
      expect(kept.notified, isTrue);
    },
  );

  test('a fresh install has the same indexes', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    expect(await indexes(db), added);
  });

  test('an upgrade replayed over its own result steps over them', () async {
    final file = await schemaThirtyDatabase();
    final first = AppDatabase.forTesting(NativeDatabase(file));
    expect(await indexes(first), containsAll(added));
    // What an interrupted upgrade leaves: the indexes made, the version
    // not yet recorded.
    await first.customStatement('PRAGMA user_version = 30');
    await first.close();

    final again = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(again.close);
    expect(await indexes(again), containsAll(added));
  });

  test('ended warnings are found by the index', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final plan = await db
        .customSelect(
          'EXPLAIN QUERY PLAN SELECT * FROM warnings WHERE expires < ?',
          variables: [Variable<int>(0)],
        )
        .get();
    expect(
      plan.map((row) => row.read<String>('detail')).join('\n'),
      contains('warnings_expires'),
    );
  });
}
