import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/checklists/application/checklist_controller.dart';
import 'package:preppsuite_flutter/features/checklists/application/checklist_seeder.dart';
import 'package:preppsuite_flutter/features/household/application/left_households.dart';
import 'package:preppsuite_flutter/features/sharing/application/snapshot_exchange.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/categories.dart';

/// Which households the setup offers when the profile is gone and the
/// entries are not (#480).
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> stock(
    String household,
    String name, {
    required DateTime changed,
    DateTime? deleted,
  }) => db.upsertInventoryItem(
    InventoryItemsCompanion.insert(
      clientId: '$household-$name',
      householdId: household,
      name: name,
      category: 'food',
      quantity: 2,
      unit: 'kg',
      storageLocation: 'Keller',
      updatedAt: changed,
      deletedAt: Value(deleted),
      dirty: const Value(true),
    ),
  );

  test('a new device has none', () async {
    expect(await findLeftHouseholds(db), isEmpty);
  });

  test('built-in lists nobody touched are no household', () async {
    await ChecklistSeeder(db).seed('only-lists');
    expect(await findLeftHouseholds(db), isEmpty);
  });

  test('deleted entries are none', () async {
    await stock(
      'gone',
      'rice',
      changed: DateTime.utc(2026, 5),
      deleted: DateTime.utc(2026, 6),
    );
    expect(await findLeftHouseholds(db), isEmpty);
  });

  test('the fullest comes first, then the one changed last', () async {
    await stock('small', 'rice', changed: DateTime.utc(2026, 12));
    await stock('old', 'rice', changed: DateTime.utc(2026));
    await stock('full', 'rice', changed: DateTime.utc(2026, 3));
    await stock('full', 'flour', changed: DateTime.utc(2026, 4, 2, 10));

    final left = await findLeftHouseholds(db);

    expect([for (final h in left) h.id], ['full', 'small', 'old']);
    expect([for (final h in left) h.entries], [2, 1, 1]);
    expect(left.first.lastChange.toUtc(), DateTime.utc(2026, 4, 2, 10));
  });

  test('it counts what the question about two households counts', () async {
    await ChecklistSeeder(db).seed('mine');
    await stock('mine', 'rice', changed: DateTime.utc(2026, 5));
    final controller = ChecklistController(db, 'mine');
    final line = (await db.watchAllChecklistItems('mine').first).first;
    await controller.toggleItem(line);
    await controller.createTemplate(
      title: 'Garten',
      category: ChecklistCategory.custom,
    );

    final left = await findLeftHouseholds(db);

    expect(left.single.entries, 3);
    expect(left.single.entries, await countOwnEntries(db, 'mine'));
  });
}
