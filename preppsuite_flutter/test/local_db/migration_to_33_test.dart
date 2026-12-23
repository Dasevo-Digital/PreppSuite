import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/local_db/tables/review_confirmations_table.dart';

/// Schema 33 adds when the household's own details were last found right
/// (#486): a new table, nothing to convert, and its index.
void main() {
  NativeDatabase schemaThirtyOneDatabase() => NativeDatabase.memory(
    setup: (raw) => raw.execute('PRAGMA user_version = 31'),
  );

  Future<Set<String>> indexes(AppDatabase db) async {
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          "AND name NOT LIKE 'sqlite_%'",
        )
        .get();
    return {for (final row in rows) row.read<String>('name')};
  }

  ReviewConfirmationsCompanion confirmation(
    String householdId, {
    String subject = 'contact',
    String state = 'a',
    DateTime? at,
  }) => ReviewConfirmationsCompanion.insert(
    clientId: reviewConfirmationId(householdId, subject),
    householdId: householdId,
    subject: subject,
    state: state,
    confirmedAt: at ?? DateTime.utc(2026, 12, 23),
    updatedAt: at ?? DateTime.utc(2026, 12, 23),
  );

  test('an upgrade has the table and its index', () async {
    final db = AppDatabase.forTesting(schemaThirtyOneDatabase());
    addTearDown(db.close);

    expect(await db.watchReviewConfirmations('household-1').first, isEmpty);
    expect(await indexes(db), contains('review_confirmations_household'));
  });

  test('a fresh install has the same index', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    expect(await indexes(db), contains('review_confirmations_household'));
  });

  test('a confirmation written after the upgrade reads back', () async {
    final db = AppDatabase.forTesting(schemaThirtyOneDatabase());
    addTearDown(db.close);

    await db.upsertReviewConfirmation(confirmation('household-1'));

    final row = (await db.watchReviewConfirmations('household-1').first).single;
    expect(row.subject, 'contact');
    expect(row.confirmedAt.toUtc(), DateTime.utc(2026, 12, 23));
  });

  test('moving into another household takes the confirmations along, and '
      'the later one stays', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.upsertReviewConfirmation(
      confirmation('old', state: 'mine', at: DateTime.utc(2026, 5)),
    );
    await db.upsertReviewConfirmation(
      confirmation('old', subject: 'kit', at: DateTime.utc(2026, 5)),
    );
    await db.upsertReviewConfirmation(
      confirmation('new', state: 'theirs', at: DateTime.utc(2026, 6)),
    );

    await db.adoptHouseholdId(from: 'old', to: 'new');

    expect(await db.watchReviewConfirmations('old').first, isEmpty);
    final rows = await db.watchReviewConfirmations('new').first;
    expect(
      {for (final row in rows) row.clientId: row.state},
      {'new/contact': 'theirs', 'new/kit': 'a'},
    );
  });

  test('deleting the household deletes them', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.upsertReviewConfirmation(confirmation('household-1'));

    await db.deleteHouseholdData('household-1');

    expect(await db.watchReviewConfirmations('household-1').first, isEmpty);
  });
}
