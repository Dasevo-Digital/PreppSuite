import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:preppsuite_flutter/local_db/database.dart';

/// Schema 35 adds what a warning updates or ends (#555). Null after the
/// upgrade: an all-clear that was here before does not ring because of it.
void main() {
  /// A database as schema 34 left it: the warnings table without the
  /// column, one warning announced, one not, and version 34 recorded.
  Future<File> schemaThirtyFourDatabase() async {
    final directory = await Directory.systemTemp.createTemp('preppsuite-db');
    addTearDown(() => directory.delete(recursive: true));
    final file = File(p.join(directory.path, 'preppsuite.sqlite'));

    final fresh = AppDatabase.forTesting(NativeDatabase(file));
    for (final (id, notified) in [('told', true), ('pending', false)]) {
      await fresh.upsertWarning(
        WarningsCompanion.insert(
          source: 'bbk',
          externalId: id,
          countryCode: 'DE',
          regionKey: const Value('01055'),
          severity: 'minor',
          eventType: 'Feuerwehreinsatz',
          headline: 'Feuerwehreinsatz $id',
          messageType: const Value('Alert'),
          effective: DateTime.utc(2026, 12),
          sent: DateTime.utc(2026, 12),
          updatedAt: DateTime.utc(2026, 12),
          notified: Value(notified),
        ),
      );
    }
    await fresh.customStatement(
      'ALTER TABLE warnings DROP COLUMN predecessors',
    );
    await fresh.customStatement('PRAGMA user_version = 34');
    await fresh.close();
    return file;
  }

  Future<Set<String>> columns(AppDatabase db) async => {
    for (final row
        in await db.customSelect('PRAGMA table_info(warnings)').get())
      row.read<String>('name'),
  };

  test('an upgrade from schema 34 keeps the warnings', () async {
    final file = await schemaThirtyFourDatabase();
    final db = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(db.close);

    expect(await columns(db), contains('predecessors'));
    final told = await db.findWarning('bbk', 'told');
    expect(told!.headline, 'Feuerwehreinsatz told');
    expect(told.messageType, 'Alert');
    expect(told.notified, isTrue);
    expect(told.predecessors, isNull);
    expect((await db.unnotifiedWarnings()).map((w) => w.externalId), [
      'pending',
    ]);
  });

  test('an upgrade replayed over its own result steps over it', () async {
    final file = await schemaThirtyFourDatabase();
    final first = AppDatabase.forTesting(NativeDatabase(file));
    expect(await columns(first), contains('predecessors'));
    // What an interrupted upgrade leaves: the column added, the version
    // not yet recorded.
    await first.customStatement('PRAGMA user_version = 34');
    await first.close();

    final again = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(again.close);
    expect(await again.unnotifiedWarnings(), hasLength(1));
  });

  test('a fresh install has the same columns', () async {
    final file = await schemaThirtyFourDatabase();
    final upgraded = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(upgraded.close);
    final fresh = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(fresh.close);
    expect(await columns(upgraded), await columns(fresh));
  });
}
