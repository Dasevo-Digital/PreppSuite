import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/sharing/application/device_snapshot.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/sharing/application/health_data.dart';
import 'package:preppsuite_flutter/features/sharing/application/household_file.dart';
import 'package:preppsuite_flutter/features/sharing/application/shared_folder_sync_service.dart';
import 'package:preppsuite_flutter/features/sharing/application/snapshot_exchange.dart';
import 'package:preppsuite_flutter/local_db/database.dart';

import 'in_memory_sync_folder.dart';

/// Health data goes through a sealed folder only (#428).
///
/// A folder in the clear lies wherever the household put it, iCloud Drive
/// included, and Apple's guideline 5.1.3(ii) allows no personal health
/// information there. Until #428 the emergency cards and the medicines in
/// use went into it in plain text like every other row.
void main() {
  const householdId = 'household-1';

  late InMemorySyncFolder folder;
  late AppDatabase phone;
  late AppDatabase laptop;
  late FolderKey key;

  final parameters = VaultParameters.testing;

  setUpAll(() async {
    key = await deriveFolderKey('gemeinsames-kennwort', parameters);
  });

  final plainIdentity = HouseholdFile(
    householdId: householdId,
    name: 'Familie',
    countryCode: 'DE',
    createdAt: DateTime.utc(2026),
  );

  Future<HouseholdFile> sealedIdentity() async => HouseholdFile(
    householdId: householdId,
    name: 'Familie',
    countryCode: 'DE',
    createdAt: DateTime.utc(2026),
    vault: parameters,
    check: await buildCheckValue(key),
  );

  setUp(() {
    folder = InMemorySyncFolder()..householdFile = plainIdentity.encode();
    phone = AppDatabase.forTesting(NativeDatabase.memory());
    laptop = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await phone.close();
    await laptop.close();
  });

  /// A run in the folder as it is now: sealed runs hold the key.
  Future<SharedFolderSyncResult> sync(
    AppDatabase db,
    String deviceId, {
    bool republish = false,
  }) async {
    final sealed = HouseholdFile.decode(folder.householdFile!)!.isEncrypted;
    final result = await SharedFolderSyncService(
      database: db,
      folder: folder,
      deviceId: deviceId,
      identity: sealed ? await sealedIdentity() : plainIdentity,
      key: sealed ? key : null,
      republish: republish,
    ).sync();
    expect(result.error, isNull, reason: '$deviceId ran');
    return result;
  }

  Future<void> seal() async =>
      folder.householdFile = (await sealedIdentity()).encode();

  Future<void> writeCard(
    AppDatabase db, {
    String clientId = 'lena',
    String name = 'Lena',
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) => db.upsertHouseholdMember(
    HouseholdMembersCompanion.insert(
      clientId: clientId,
      householdId: householdId,
      name: name,
      bloodType: const Value('AB-'),
      allergies: const Value('Penicillin'),
      conditions: const Value('Asthma bronchiale'),
      updatedAt: updatedAt ?? DateTime.utc(2026, 3, 1),
      deletedAt: Value(deletedAt),
      dirty: const Value(true),
    ),
  );

  Future<void> writeStock(
    AppDatabase db, {
    required String clientId,
    required String name,
    String category = 'medical',
    double quantity = 30,
    double? dailyDose,
    String? memberId,
    int? refillLeadDays,
    DateTime? updatedAt,
  }) => db.upsertInventoryItem(
    InventoryItemsCompanion.insert(
      clientId: clientId,
      householdId: householdId,
      name: name,
      category: category,
      quantity: quantity,
      unit: 'Tabletten',
      storageLocation: 'Bad',
      dailyDose: Value(dailyDose),
      memberId: Value(memberId),
      refillLeadDays: Value(refillLeadDays),
      updatedAt: updatedAt ?? DateTime.utc(2026, 3, 1),
      dirty: const Value(true),
    ),
  );

  /// The household of the examples: a card, three medicines somebody
  /// takes (by dose, by card, by reminder), a painkiller for whenever and
  /// water.
  Future<void> writeHousehold(AppDatabase db) async {
    await writeCard(db);
    await writeStock(
      db,
      clientId: 'metformin',
      name: 'Metformin',
      dailyDose: 2,
    );
    await writeStock(
      db,
      clientId: 'salbutamol',
      name: 'Salbutamol-Spray',
      memberId: 'lena',
    );
    await writeStock(
      db,
      clientId: 'ramipril',
      name: 'Ramipril 5 mg',
      dailyDose: 1,
      refillLeadDays: 14,
    );
    await writeStock(db, clientId: 'ibuprofen', name: 'Ibuprofen 400');
    await writeStock(
      db,
      clientId: 'water',
      name: 'Trinkwasser',
      category: 'water',
      quantity: 12,
    );
  }

  Future<List<String>> stockNames(AppDatabase db) async => [
    for (final row in await db.watchInventoryItems(householdId).first) row.name,
  ]..sort();

  group('which rows are health data', () {
    bool taken({
      Object? category = 'medical',
      Object? dailyDose,
      Object? memberId,
      Object? refillLeadDays,
    }) => medicineIsTaken(
      category: category,
      dailyDose: dailyDose,
      memberId: memberId,
      refillLeadDays: refillLeadDays,
    );

    test('a medicine somebody takes, by any one of the three', () {
      expect(taken(dailyDose: 2), isTrue);
      expect(taken(memberId: 'lena'), isTrue);
      expect(taken(refillLeadDays: 14), isTrue);
    });

    test('a medicine kept for whenever is stock', () {
      expect(taken(), isFalse);
      expect(taken(dailyDose: 0), isFalse, reason: 'nought is not taken');
      expect(taken(memberId: ''), isFalse, reason: 'nobody in particular');
    });

    test('only a medicine', () {
      // Pet food has a daily amount and an animal's card as well (#151).
      expect(
        taken(category: 'petFood', dailyDose: 300, memberId: 'bello'),
        isFalse,
      );
      expect(taken(category: 'food', dailyDose: 2), isFalse);
    });

    test('a row in a file is read as the decoder reads it', () {
      expect(
        inventoryJsonIsHealthData({
          'category': 'other',
          'exactCategory': 'medical',
          'dailyDose': 1,
        }),
        isTrue,
      );
      expect(
        inventoryJsonIsHealthData({'category': 'medical', 'memberId': null}),
        isFalse,
      );
    });
  });

  group('a folder in the clear', () {
    test('holds no emergency card and no medicine somebody takes', () async {
      await writeHousehold(phone);
      await sync(phone, 'phone');

      final written = folder.deviceFiles['phone']!;
      expect(looksEncrypted(written), isFalse);
      for (final health in [
        'Lena',
        'AB-',
        'Penicillin',
        'Asthma',
        'Metformin',
        'Salbutamol',
        'Ramipril',
        'refillLeadDays": 14',
      ]) {
        expect(written, isNot(contains(health)), reason: health);
      }
      final file = DeviceSnapshot.decode(written)!;
      expect(file.householdMembers, isEmpty);
      expect([for (final row in file.inventoryItems) row['name']]..sort(), [
        'Ibuprofen 400',
        'Trinkwasser',
      ]);
    });

    test('leaves the health data waiting, and quiet', () async {
      await writeHousehold(phone);
      await sync(phone, 'phone');

      // Not written, so not acknowledged: the first sealed run takes them.
      expect(await phone.dirtyHouseholdMembers(householdId), hasLength(1));
      expect(
        [
          for (final row in await phone.dirtyInventoryItems(householdId))
            row.name,
        ]..sort(),
        ['Metformin', 'Ramipril 5 mg', 'Salbutamol-Spray'],
      );

      // And waiting is not news: counted, it would write the same file
      // again every two minutes and wake every other device each time.
      final writes = folder.deviceWrites;
      final again = await sync(phone, 'phone');
      expect(again.published, isFalse);
      expect(folder.deviceWrites, writes);
    });

    test('takes nothing away from another device by leaving it out', () async {
      // Both hold the card and a medicine in use, as every device did
      // before #428. The phone's file now says nothing about them.
      await writeHousehold(phone);
      await writeHousehold(laptop);
      await sync(phone, 'phone');
      await sync(laptop, 'laptop');
      await sync(phone, 'phone');

      for (final db in [phone, laptop]) {
        final card = (await db.watchHouseholdMembers(householdId).first).single;
        expect(card.allergies, 'Penicillin');
        expect(await stockNames(db), contains('Ramipril 5 mg'));
      }
    });

    test('carries no deletion of a card either', () async {
      // A tombstone names the card and carries what was on it.
      await writeCard(phone);
      await writeCard(laptop);
      await sync(phone, 'phone');
      await sync(laptop, 'laptop');

      await writeCard(
        phone,
        updatedAt: DateTime.utc(2026, 5, 1),
        deletedAt: DateTime.utc(2026, 5, 1),
      );
      await sync(phone, 'phone');
      await sync(laptop, 'laptop');

      expect(folder.deviceFiles['phone'], isNot(contains('Penicillin')));
      expect(
        await laptop.watchHouseholdMembers(householdId).first,
        hasLength(1),
      );
    });

    test('lets no stale copy switch off a medicine taken here', () async {
      // The pack went round as stock. Then the phone set a dose and a
      // reminder, which the laptop never saw, and the laptop counted its
      // stock copy later.
      await writeStock(phone, clientId: 'ramipril', name: 'Ramipril 5 mg');
      await sync(phone, 'phone');
      await sync(laptop, 'laptop');
      expect(await stockNames(laptop), ['Ramipril 5 mg']);

      await writeStock(
        phone,
        clientId: 'ramipril',
        name: 'Ramipril 5 mg',
        dailyDose: 1,
        refillLeadDays: 14,
        updatedAt: DateTime.utc(2026, 4, 1),
      );
      await writeStock(
        laptop,
        clientId: 'ramipril',
        name: 'Ramipril 5 mg',
        quantity: 28,
        updatedAt: DateTime.utc(2026, 4, 2),
      );
      await sync(laptop, 'laptop');
      await sync(phone, 'phone');

      final kept = (await phone.watchInventoryItems(householdId).first).single;
      expect(kept.dailyDose, 1);
      expect(kept.refillLeadDays, 14);
      expect(kept.quantity, 30);
    });

    test('takes its own file back from what a version before wrote', () async {
      // The phone has run here before the update: its file holds the
      // card in plain text, and every row is clean. Nothing else would
      // make it write the file again.
      await writeHousehold(phone);
      await sync(phone, 'phone');
      folder.deviceFiles['phone'] = (await readHouseholdSnapshot(
        phone,
        deviceId: 'phone',
        householdId: householdId,
      )).encode();
      expect(folder.deviceFiles['phone'], contains('Penicillin'));

      final first = await sync(phone, 'phone');

      expect(first.published, isTrue);
      expect(folder.deviceFiles['phone'], isNot(contains('Penicillin')));
      expect(folder.deviceFiles['phone'], isNot(contains('Ramipril')));
      expect(folder.deviceFiles['phone'], contains('Trinkwasser'));
      // Once is enough.
      expect((await sync(phone, 'phone')).published, isFalse);
    });

    test('ignores the health data an older version still writes', () async {
      // An app before #428 writes everything into the folder, plain.
      final older = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(older.close);
      await writeHousehold(older);
      folder.deviceFiles['older'] = (await readHouseholdSnapshot(
        older,
        deviceId: 'older',
        householdId: householdId,
      )).encode();
      expect(folder.deviceFiles['older'], contains('Penicillin'));

      await sync(laptop, 'laptop');

      expect(await laptop.watchHouseholdMembers(householdId).first, isEmpty);
      expect(await stockNames(laptop), ['Ibuprofen 400', 'Trinkwasser']);
      // Nor does it go on from here.
      expect(folder.deviceFiles['laptop'], isNot(contains('Penicillin')));
    });
  });

  group('a sealed folder', () {
    test('carries the cards and the medicines as before', () async {
      await seal();
      await writeHousehold(phone);
      await sync(phone, 'phone');
      await sync(laptop, 'laptop');

      final card =
          (await laptop.watchHouseholdMembers(householdId).first).single;
      expect(card.bloodType, 'AB-');
      expect(card.allergies, 'Penicillin');
      expect(await stockNames(laptop), [
        'Ibuprofen 400',
        'Metformin',
        'Ramipril 5 mg',
        'Salbutamol-Spray',
        'Trinkwasser',
      ]);
      final ramipril =
          (await laptop
                  .watchInventoryItems(
                    householdId,
                  )
                  .first)
              .singleWhere((row) => row.clientId == 'ramipril');
      expect(ramipril.refillLeadDays, 14);
      expect(await phone.dirtyHouseholdMembers(householdId), isEmpty);
    });

    test('takes in, on its next run, what waited while it was open', () async {
      // Each device has a card of its own that the open folder kept back.
      await writeHousehold(phone);
      await writeCard(laptop, clientId: 'anton', name: 'Anton');
      await sync(phone, 'phone');
      await sync(laptop, 'laptop');
      await sync(phone, 'phone');
      expect(
        await laptop.watchHouseholdMembers(householdId).first,
        hasLength(1),
      );
      expect(
        await phone.watchHouseholdMembers(householdId).first,
        hasLength(1),
      );

      // The phone seals the folder and republishes, as the card does.
      await seal();
      await sync(phone, 'phone', republish: true);
      // The laptop is given the password: its file is plain, which is
      // reason enough to write, with what it kept back.
      await sync(laptop, 'laptop');
      await sync(phone, 'phone');

      for (final db in [phone, laptop]) {
        final names = [
          for (final card in await db.watchHouseholdMembers(householdId).first)
            card.name,
        ]..sort();
        expect(names, ['Anton', 'Lena']);
      }
      expect(await stockNames(laptop), contains('Ramipril 5 mg'));
      expect(await phone.dirtyHouseholdMembers(householdId), isEmpty);
      expect(await laptop.dirtyHouseholdMembers(householdId), isEmpty);
    });
  });
}
