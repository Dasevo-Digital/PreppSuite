import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/sharing/application/household_file.dart';
import 'package:preppsuite_flutter/features/sharing/application/shared_folder_sync_service.dart';
import 'package:preppsuite_flutter/features/sharing/application/snapshot_exchange.dart';
import 'package:preppsuite_flutter/local_db/database.dart';

import 'in_memory_sync_folder.dart';

/// Rows that come in by another road reach the folder too (#341).
///
/// A snapshot decodes clean, and rows a handover, a QR chain or a backup
/// brought in stayed clean. With A and B in one folder and C handing over
/// to B, B's next run found nothing unpublished and wrote nothing: A heard
/// of C's rows only once B changed something of its own.
void main() {
  const householdId = 'household-1';

  late InMemorySyncFolder folder;
  late AppDatabase a;
  late AppDatabase b;
  late AppDatabase c;

  final identity = HouseholdFile(
    householdId: householdId,
    name: 'Familie',
    countryCode: 'DE',
    createdAt: DateTime.utc(2026),
  );

  setUp(() {
    folder = InMemorySyncFolder()..householdFile = identity.encode();
    a = AppDatabase.forTesting(NativeDatabase.memory());
    b = AppDatabase.forTesting(NativeDatabase.memory());
    c = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await a.close();
    await b.close();
    await c.close();
  });

  SharedFolderSyncService service(AppDatabase db, String deviceId) =>
      SharedFolderSyncService(
        database: db,
        folder: folder,
        deviceId: deviceId,
        identity: identity,
      );

  Future<void> put(AppDatabase db, String clientId, String name) =>
      db.upsertInventoryItem(
        InventoryItemsCompanion.insert(
          clientId: clientId,
          householdId: householdId,
          name: name,
          category: 'food',
          quantity: 1,
          unit: 'Stk',
          storageLocation: 'Keller',
          updatedAt: DateTime.utc(2026, 11, 1),
          dirty: const Value(true),
        ),
      );

  Future<List<String>> names(AppDatabase db) async => [
    for (final item in await db.watchInventoryItems(householdId).first)
      item.name,
  ];

  test('rows C hands over to B reach A on the next runs', () async {
    await put(a, 'water', 'Wasser');
    await put(b, 'rice', 'Reis');
    await service(a, 'a').sync();
    await service(b, 'b').sync();
    await service(a, 'a').sync();
    expect(await names(a), unorderedEquals(['Wasser', 'Reis']));
    // Both quiet now: nothing left to say.
    expect((await service(b, 'b').sync()).published, isFalse);

    await put(c, 'candles', 'Kerzen');
    final fromC = await readHouseholdSnapshot(
      c,
      deviceId: 'c',
      householdId: householdId,
    );
    // The handover's merge, as the QR chain and a backup do it too.
    expect(await applyHouseholdSnapshot(b, fromC), 1);

    expect((await service(b, 'b').sync()).published, isTrue);
    await service(a, 'a').sync();

    expect(await names(a), unorderedEquals(['Wasser', 'Reis', 'Kerzen']));
  });

  test('what the folder itself brings stays clean', () async {
    await put(a, 'water', 'Wasser');
    await service(a, 'a').sync();

    final result = await service(b, 'b').sync();

    expect(result.received, 1);
    // Published once, as a run that learned something does, and nothing
    // left over to publish again.
    expect(await b.dirtyInventoryItems(householdId), isEmpty);
    expect((await service(b, 'b').sync()).published, isFalse);
  });
}
