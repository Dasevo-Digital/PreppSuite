import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:preppsuite_flutter/local_db/database.dart';

/// Schema 32 adds when a poll set out to announce a warning (#479). Null
/// after the upgrade; what was announced before stays announced.
void main() {
  /// A database as schema 31 left it: the warnings table without the
  /// column, one warning announced, one not, and version 31 recorded.
  Future<File> schemaThirtyOneDatabase() async {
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
          regionKey: const Value('03101'),
          severity: 'severe',
          eventType: 'Trinkwasser',
          headline: 'Trinkwasserwarnung $id',
          effective: DateTime.utc(2026, 12),
          sent: DateTime.utc(2026, 12),
          updatedAt: DateTime.utc(2026, 12),
          notified: Value(notified),
        ),
      );
    }
    await fresh.customStatement('ALTER TABLE warnings DROP COLUMN claimed_at');
    await fresh.customStatement('PRAGMA user_version = 31');
    await fresh.close();
    return file;
  }

  Future<Set<String>> columns(AppDatabase db) async => {
    for (final row
        in await db.customSelect('PRAGMA table_info(warnings)').get())
      row.read<String>('name'),
  };

  test('an upgrade from schema 31 keeps what was announced', () async {
    final file = await schemaThirtyOneDatabase();
    final db = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(db.close);

    expect(await columns(db), contains('claimed_at'));
    final told = await db.findWarning('bbk', 'told');
    expect(told!.headline, 'Trinkwasserwarnung told');
    expect(told.notified, isTrue);
    expect(told.claimedAt, isNull);
    expect((await db.unnotifiedWarnings()).map((w) => w.externalId), [
      'pending',
    ]);
  });

  test('an upgrade replayed over its own result steps over it', () async {
    final file = await schemaThirtyOneDatabase();
    final first = AppDatabase.forTesting(NativeDatabase(file));
    expect(await columns(first), contains('claimed_at'));
    // What an interrupted upgrade leaves: the column added, the version
    // not yet recorded.
    await first.customStatement('PRAGMA user_version = 31');
    await first.close();

    final again = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(again.close);
    expect(await again.unnotifiedWarnings(), hasLength(1));
  });

  test('a fresh install has the same columns', () async {
    final file = await schemaThirtyOneDatabase();
    final upgraded = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(upgraded.close);
    final fresh = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(fresh.close);
    expect(await columns(upgraded), await columns(fresh));
  });
}
