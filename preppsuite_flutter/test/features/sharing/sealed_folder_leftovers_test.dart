import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/sharing/application/household_file.dart';
import 'package:preppsuite_flutter/features/sharing/application/shared_folder_sync_service.dart';
import 'package:preppsuite_flutter/features/sharing/application/snapshot_exchange.dart';
import 'package:preppsuite_flutter/local_db/database.dart';

import 'in_memory_sync_folder.dart';

/// What a sealed folder still says in plain text (#342).
///
/// The card said "only sealed files" while the file of a device that no
/// longer took part lay there readable, emergency cards included, and the
/// household's name stood in `household.json` in the clear.
void main() {
  const householdId = 'household-1';

  late InMemorySyncFolder folder;
  late AppDatabase phone;
  late FolderKey key;

  setUpAll(() async {
    key = await deriveFolderKey(
      'gemeinsames-kennwort',
      VaultParameters.testing,
    );
  });

  Future<HouseholdFile> sealedIdentity() async => HouseholdFile(
    householdId: householdId,
    name: 'Familie Muster',
    countryCode: 'DE',
    createdAt: DateTime.utc(2026),
    vault: VaultParameters.testing,
    check: await buildCheckValue(key),
  );

  setUp(() async {
    folder = InMemorySyncFolder()
      ..householdFile = (await sealedIdentity()).encode();
    phone = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() => phone.close());

  Future<SharedFolderSyncService> service({FolderKey? withKey}) async =>
      SharedFolderSyncService(
        database: phone,
        folder: folder,
        deviceId: 'phone',
        identity: await sealedIdentity(),
        key: withKey,
      );

  /// What a device writes: its household with one row, sealed or not.
  Future<String> deviceFile(String deviceId, {required bool sealed}) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.upsertInventoryItem(
      InventoryItemsCompanion.insert(
        clientId: 'water-$deviceId',
        householdId: householdId,
        name: 'Trinkwasser',
        category: 'water',
        quantity: 6,
        unit: 'Flasche',
        storageLocation: 'Keller',
        updatedAt: DateTime.utc(2026, 2, 1),
        dirty: const Value(true),
      ),
    );
    final plain = (await readHouseholdSnapshot(
      db,
      deviceId: deviceId,
      householdId: householdId,
    )).encode();
    return sealed ? encryptForFolder(plain, key) : plain;
  }

  group('device files in plain text', () {
    setUp(() async {
      folder.deviceFiles['old-phone'] = await deviceFile(
        'old-phone',
        sealed: false,
      );
      folder.deviceFiles['laptop'] = await deviceFile('laptop', sealed: true);
    });

    test('are named by the run, which reads none of them', () async {
      final result = await (await service(withKey: key)).sync();

      expect(result.error, isNull);
      expect(result.plainDevices, ['old-phone']);
      expect(
        [
          for (final item in await phone.inventoryItemsForSync(householdId))
            item.clientId,
        ],
        ['water-laptop'],
      );
    });

    test('this device\'s own is not among them: the run replaces it', () async {
      folder.deviceFiles['phone'] = await deviceFile('phone', sealed: false);

      final result = await (await service(withKey: key)).sync();

      expect(result.plainDevices, ['old-phone']);
      expect(looksEncrypted(folder.deviceFiles['phone']!), isTrue);
    });

    test('are deleted on request, and nothing sealed with them', () async {
      folder.deviceFiles['phone'] = await deviceFile('phone', sealed: false);

      expect(await deletePlainDeviceFiles(folder, ownDeviceId: 'phone'), 1);

      expect(folder.deviceFiles.keys, unorderedEquals(['laptop', 'phone']));
    });

    test('are left alone in a plain folder, where every file is', () async {
      folder.householdFile = HouseholdFile(
        householdId: householdId,
        name: 'Familie Muster',
        countryCode: 'DE',
        createdAt: DateTime.utc(2026),
      ).encode();
      folder.deviceFiles.remove('laptop');

      expect(await deletePlainDeviceFiles(folder, ownDeviceId: 'phone'), 0);
      expect(folder.deviceFiles.keys, ['old-phone']);
      expect((await (await service()).sync()).plainDevices, isEmpty);
    });
  });

  group('the household\'s name', () {
    test(
      'a sealed folder written before is sealed by a device with the key',
      () async {
        expect(folder.householdFile, contains('Familie Muster'));

        expect((await (await service(withKey: key)).sync()).error, isNull);

        final raw = folder.householdFile!;
        expect(raw, isNot(contains('Familie Muster')));
        final stored = HouseholdFile.decode(raw)!;
        expect(stored.nameIsSealed, isTrue);
        expect(await stored.nameWith(key), 'Familie Muster');
        expect(await stored.nameWith(null), isNull);
        // The same salt and check: every device keeps its key.
        expect(await checkFolderKey(key, stored.check!), isTrue);
        expect(
          (jsonDecode(raw) as Map)['vault'],
          (await sealedIdentity()).vault!.toJson(),
        );
        // A second run has nothing more to seal.
        await (await service(withKey: key)).sync();
        expect(folder.householdFile, raw);
      },
    );

    test('a device without the key leaves the file as it is', () async {
      final before = folder.householdFile;

      expect(
        (await (await service()).sync()).error,
        SharedFolderSyncError.locked,
      );
      expect(folder.householdFile, before);
    });

    test(
      'an older reader still finds a name in the file, an empty one',
      () async {
        final sealed = await (await sealedIdentity()).withNameSealed(key);
        final json = jsonDecode(sealed.encode()) as Map;

        expect(json['name'], '');
        expect(json['sealedName'], isA<String>());
      },
    );

    test('a plain name in an older file is still read', () async {
      final stored = HouseholdFile.decode(folder.householdFile!)!;

      expect(stored.nameIsSealed, isFalse);
      expect(await stored.nameWith(null), 'Familie Muster');
    });

    test('a plain folder keeps its name in the clear', () async {
      final plain = HouseholdFile(
        householdId: householdId,
        name: 'Familie Muster',
        countryCode: 'DE',
        createdAt: DateTime.utc(2026),
      );

      expect(await plain.withNameSealed(key), same(plain));
      expect(plain.encode(), contains('Familie Muster'));
    });
  });
}
