import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/sharing/application/household_file.dart';
import 'package:preppsuite_flutter/features/sharing/application/shared_folder_sync_service.dart';
import 'package:preppsuite_flutter/local_db/database.dart';

import 'in_memory_sync_folder.dart';

const householdId = 'shared-household';
final time = DateTime.utc(2026, 1, 1);
final identity = HouseholdFile(
  householdId: householdId,
  name: 'Test',
  countryCode: 'DE',
  createdAt: time,
);

Future<void> writeAll(AppDatabase db, String label, DateTime version) async {
  await db.upsertInventoryItem(
    InventoryItemsCompanion.insert(
      clientId: 'inventory',
      householdId: householdId,
      name: label,
      category: 'water',
      quantity: 1,
      unit: 'L',
      storageLocation: '',
      updatedAt: version,
      dirty: const Value(true),
    ),
  );
  await db.upsertChecklistTemplate(
    ChecklistTemplatesCompanion.insert(
      clientId: 'template',
      householdId: const Value(householdId),
      title: label,
      category: 'water',
      updatedAt: version,
      dirty: const Value(true),
    ),
  );
  await db.upsertChecklistItem(
    ChecklistItemsCompanion.insert(
      clientId: 'item',
      householdId: const Value(householdId),
      templateClientId: 'template',
      title: label,
      updatedAt: version,
      dirty: const Value(true),
    ),
  );
  await db.upsertBudgetEntry(
    BudgetEntriesCompanion.insert(
      clientId: 'budget',
      householdId: householdId,
      label: label,
      amountCents: 100,
      currency: 'EUR',
      category: 'water',
      updatedAt: version,
      dirty: const Value(true),
    ),
  );
  await db.upsertHouseholdPlan(
    HouseholdPlansCompanion.insert(
      clientId: householdId,
      householdId: householdId,
      notes: Value(label),
      updatedAt: version,
      dirty: const Value(true),
    ),
  );
  await db.upsertHouseholdMember(
    HouseholdMembersCompanion.insert(
      clientId: 'member',
      householdId: householdId,
      name: label,
      updatedAt: version,
      dirty: const Value(true),
    ),
  );
}

/// Every table holds [label] and was published. In a folder in the clear
/// the emergency card does not travel (#428): it holds [ownCard], this
/// device's own, still waiting to be published, or none at all where
/// [hasCard] is false.
Future<void> expectAll(
  AppDatabase db,
  String label, {
  String? ownCard,
  bool hasCard = true,
}) async {
  if (!hasCard) {
    expect(await db.watchHouseholdMembers(householdId).first, isEmpty);
  }
  for (final (table, column) in [
    ('inventory_items', 'name'),
    ('checklist_templates', 'title'),
    ('checklist_items', 'title'),
    ('budget_entries', 'label'),
    ('household_plans', 'notes'),
    if (hasCard) ('household_members', 'name'),
  ]) {
    final row = await db
        .customSelect('SELECT $column, dirty FROM $table')
        .getSingle();
    final waits = ownCard != null && table == 'household_members';
    expect(row.read<String>(column), waits ? ownCard : label, reason: table);
    expect(row.read<bool>('dirty'), waits, reason: '$table was published');
  }
}

void main() {
  late AppDatabase left;
  late AppDatabase right;
  late InMemorySyncFolder folder;
  late FolderKey key;
  late HouseholdFile sealedIdentity;

  setUpAll(() async {
    key = await deriveFolderKey(
      'gemeinsames-kennwort',
      VaultParameters.testing,
    );
    sealedIdentity = HouseholdFile(
      householdId: householdId,
      name: 'Test',
      countryCode: 'DE',
      createdAt: time,
      vault: VaultParameters.testing,
      check: await buildCheckValue(key),
    );
  });

  for (final sealed in [true, false]) {
    final kind = sealed ? 'a sealed folder' : 'a folder in the clear';

    group(kind, () {
      setUp(() {
        left = AppDatabase.forTesting(NativeDatabase.memory());
        right = AppDatabase.forTesting(NativeDatabase.memory());
        folder = InMemorySyncFolder()
          ..householdFile = (sealed ? sealedIdentity : identity).encode();
      });
      tearDown(() async {
        await left.close();
        await right.close();
      });
      Future<void> sync(AppDatabase db, String device) async {
        final result = await SharedFolderSyncService(
          database: db,
          folder: folder,
          deviceId: device,
          identity: sealed ? sealedIdentity : identity,
          key: sealed ? key : null,
        ).sync();
        expect(result.succeeded, isTrue);
      }

      for (final higherFirst in [false, true]) {
        test(
          'all six tables converge on ties, higher first: $higherFirst',
          () async {
            final (onLeft, onRight) = higherFirst ? ('Z', 'A') : ('A', 'Z');
            await writeAll(left, onLeft, time);
            await writeAll(right, onRight, time);
            for (var i = 0; i < 3; i++) {
              await sync(left, 'left');
              await sync(right, 'right');
            }
            await expectAll(left, 'Z', ownCard: sealed ? null : onLeft);
            await expectAll(right, 'Z', ownCard: sealed ? null : onRight);
            final writes = folder.deviceWrites;
            await sync(left, 'left');
            await sync(right, 'right');
            expect(
              folder.deviceWrites,
              writes,
              reason: 'identical replay must be quiet',
            );
          },
        );
      }

      test(
        'all six tables advance local versions within one second',
        () async {
          await writeAll(left, 'Z', time);
          await sync(left, 'left');
          await sync(right, 'right');
          // A sorts before Z, so only an increased version can make this
          // win.
          await writeAll(
            left,
            'A',
            time.add(const Duration(milliseconds: 100)),
          );
          await sync(left, 'left');
          await sync(right, 'right');
          await expectAll(left, 'A', ownCard: sealed ? null : 'A');
          // In the clear the card never reaches the right, which has none.
          await expectAll(right, 'A', hasCard: sealed);
        },
      );
    });
  }
}
