import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:preppsuite_flutter/core/app_database_providers.dart';
import 'package:preppsuite_flutter/core/platform_storage.dart';
import 'package:preppsuite_flutter/features/household/application/household_providers.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_key_store.dart';
import 'package:preppsuite_flutter/features/sharing/application/household_file.dart';
import 'package:preppsuite_flutter/features/sharing/application/sharing_providers.dart';
import 'package:preppsuite_flutter/features/sharing/application/snapshot_exchange.dart';
import 'package:preppsuite_flutter/features/sharing/application/sync_folder.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:preppsuite_flutter/model/household_profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Moving this device into another household.
///
/// Every road in — a shared folder, a QR chain, a local handover — goes
/// through `HouseholdProfileController.moveInto`. The copies it replaced
/// drifted apart: the folder's left the children and the pets behind, and
/// "replace" deleted this device's rows before anything had arrived, so a
/// join or a handover that then failed left the device with nothing.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const mine = HouseholdProfile(
    id: 'mine',
    name: 'Wohnung',
    countryCode: 'DE',
    regionKey: '03101',
    personCount: 2,
    children: 2,
    dogs: 1,
    cats: 3,
  );

  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await const HouseholdProfileStore().save(mine);
    db = AppDatabase.forTesting(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    await container.read(householdProfileProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> addWater() => db.upsertInventoryItem(
    InventoryItemsCompanion.insert(
      clientId: 'water',
      householdId: mine.id,
      name: 'Trinkwasser',
      category: 'water',
      quantity: 6,
      unit: 'Flasche',
      storageLocation: 'Keller',
      updatedAt: DateTime.utc(2026, 2, 1),
      dirty: const Value(true),
    ),
  );

  Future<List<String>> names(String householdId) async => [
    for (final item in await db.watchInventoryItems(householdId).first)
      item.name,
  ];

  HouseholdProfileController profiles() =>
      container.read(householdProfileProvider.notifier);

  group('moveInto', () {
    test('keeps whom this device plans for', () async {
      final moved = await profiles().moveInto(
        mine,
        'theirs',
        name: 'Familie',
        countryCode: 'AT',
      );

      for (final profile in [
        moved,
        (await const HouseholdProfileStore().load())!,
      ]) {
        expect(profile.id, 'theirs');
        expect(profile.name, 'Familie');
        expect(profile.countryCode, 'AT');
        expect(profile.regionKey, '03101');
        expect(profile.personCount, 2);
        expect(profile.children, 2);
        expect(profile.dogs, 1);
        expect(profile.cats, 3);
      }
      expect(container.read(householdProfileProvider).value?.id, 'theirs');
    });

    test('re-stamps this device\'s rows onto the new id', () async {
      await addWater();

      await profiles().moveInto(mine, 'theirs');

      expect(await names('theirs'), ['Trinkwasser']);
      expect(await names(mine.id), isEmpty);
    });

    test('discards them instead when asked to', () async {
      await addWater();

      await profiles().moveInto(mine, 'theirs', discardOwnRows: true);

      expect(await names('theirs'), isEmpty);
      expect(await names(mine.id), isEmpty);
    });

    test('leaves rows already under the new id alone', () async {
      // What a replacing handover relies on: the other device's rows are
      // applied first, under its id, and only then are this device's own
      // discarded.
      await addWater();
      await db.upsertInventoryItem(
        InventoryItemsCompanion.insert(
          clientId: 'rice',
          householdId: 'theirs',
          name: 'Reis',
          category: 'food',
          quantity: 2,
          unit: 'kg',
          storageLocation: 'Keller',
          updatedAt: DateTime.utc(2026, 2, 1),
          dirty: const Value(true),
        ),
      );

      await profiles().moveInto(mine, 'theirs', discardOwnRows: true);

      expect(await names('theirs'), ['Reis']);
    });
  });

  group('joining a folder that holds another household', () {
    late Directory root;

    setUp(() {
      root = Directory.systemTemp.createTempSync('preppsuite-move');
    });

    tearDown(() => root.deleteSync(recursive: true));

    PickedStorage location() =>
        PickedStorage(value: root.path, label: 'Ordner');

    Future<void> seedFolder(String contents) =>
        IoSyncFolder(root.path).writeHouseholdFile(contents);

    final theirs = HouseholdFile(
      householdId: 'theirs',
      name: 'Familie',
      countryCode: 'DE',
      createdAt: DateTime.utc(2026),
    );

    test('brings the children and the pets along', () async {
      await seedFolder(theirs.encode());

      final error = await container
          .read(sharedFolderProvider.notifier)
          .joinFolder(location(), profile: mine);

      expect(error, isNull);
      final profile = container.read(householdProfileProvider).value!;
      expect(profile.id, 'theirs');
      expect(profile.name, 'Familie');
      expect(profile.personCount, 2);
      expect(profile.children, 2);
      expect(profile.dogs, 1);
      expect(profile.cats, 3);
    });

    test('replacing discards this device\'s rows once it is in', () async {
      await addWater();
      await seedFolder(theirs.encode());

      await container
          .read(sharedFolderProvider.notifier)
          .joinFolder(location(), profile: mine, discardOwnRows: true);

      expect(await names('theirs'), isEmpty);
      expect(await names(mine.id), isEmpty);
    });

    test('replacing deletes nothing when the join fails', () async {
      await addWater();
      await seedFolder('{"version": 99}');

      final error = await container
          .read(sharedFolderProvider.notifier)
          .joinFolder(location(), profile: mine, discardOwnRows: true);

      expect(error, SharedFolderJoinError.unreadable);
      expect(await names(mine.id), ['Trinkwasser']);
      expect(container.read(householdProfileProvider).value?.id, mine.id);
    });

    // An identity file that cannot be read is not an empty folder. A new one
    // over it strands every other device, and takes the salt of a sealed
    // folder with it (#312).
    group('whose identity file cannot be read', () {
      File householdFile() =>
          File(p.join(root.path, preppSuiteFolderName, 'household.json'));

      test('leaves it alone when it is there', () async {
        await seedFolder(theirs.encode());
        final damaged = [0xff, 0xfe, 0x00, 0x7b];
        householdFile().writeAsBytesSync(damaged);

        final error = await container
            .read(sharedFolderProvider.notifier)
            .joinFolder(location(), profile: mine, discardOwnRows: true);

        expect(error, SharedFolderJoinError.incomplete);
        expect(householdFile().readAsBytesSync(), damaged);
        expect(container.read(householdProfileProvider).value?.id, mine.id);
        expect(container.read(sharedFolderProvider).value?.folder, isNull);
      });

      test('founds nothing where devices have written', () async {
        await seedFolder(theirs.encode());
        await IoSyncFolder(root.path).writeDeviceFile('other', '{}');
        householdFile().deleteSync();

        final error = await container
            .read(sharedFolderProvider.notifier)
            .joinFolder(location(), profile: mine);

        expect(error, SharedFolderJoinError.incomplete);
        expect(householdFile().existsSync(), isFalse);
      });
    });
  });

  // "Replace" with a sealed folder deleted this device's rows in the move,
  // before the folder was opened; the first run then stopped at `locked`,
  // and whoever did not know the password had neither household (#313).
  group('replacing by a sealed folder (#313)', () {
    late Directory root;
    late FolderKey key;
    const password = 'einhaushaltmitvorrat';

    setUpAll(() async {
      key = await deriveFolderKey(password, VaultParameters.testing);
    });

    setUp(() async {
      root = Directory.systemTemp.createTempSync('preppsuite-replace');
      await IoSyncFolder(root.path).writeHouseholdFile(
        HouseholdFile(
          householdId: 'theirs',
          name: 'Familie',
          countryCode: 'DE',
          createdAt: DateTime.utc(2026),
          vault: VaultParameters.testing,
          check: await buildCheckValue(key),
        ).encode(),
      );
    });

    tearDown(() => root.deleteSync(recursive: true));

    PickedStorage location() =>
        PickedStorage(value: root.path, label: 'Ordner');

    /// Another device's file in the folder, holding rice.
    Future<void> theirFile({FolderKey? sealedWith}) async {
      final other = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(other.close);
      await other.upsertInventoryItem(
        InventoryItemsCompanion.insert(
          clientId: 'rice',
          householdId: 'theirs',
          name: 'Reis',
          category: 'food',
          quantity: 2,
          unit: 'kg',
          storageLocation: 'Keller',
          updatedAt: DateTime.utc(2026, 2, 1),
          dirty: const Value(true),
        ),
      );
      final snapshot = (await readHouseholdSnapshot(
        other,
        deviceId: 'tablet',
        householdId: 'theirs',
      )).encode();
      await IoSyncFolder(root.path).writeDeviceFile(
        'tablet',
        sealedWith == null
            ? snapshot
            : await encryptForFolder(snapshot, sealedWith),
      );
    }

    Future<SharedFolderJoinError?> replace({String? passphrase}) => container
        .read(sharedFolderProvider.notifier)
        .joinFolder(
          location(),
          profile: mine,
          discardOwnRows: true,
          passphrase: passphrase,
        );

    void expectNothingChanged() {
      expect(container.read(householdProfileProvider).value?.id, mine.id);
      expect(container.read(sharedFolderProvider).value?.folder, isNull);
    }

    test('asks for the password first and deletes nothing', () async {
      await addWater();
      await theirFile(sealedWith: key);

      expect(await replace(), SharedFolderJoinError.needsUnlock);

      expect(await names(mine.id), ['Trinkwasser']);
      expectNothingChanged();
    });

    test('deletes nothing for a wrong password', () async {
      await addWater();
      await theirFile(sealedWith: key);

      expect(
        await replace(passphrase: 'nichtdaskennwortdashier'),
        SharedFolderJoinError.wrongPassphrase,
      );

      expect(await names(mine.id), ['Trinkwasser']);
      expect(await const FolderKeyStore().read('theirs'), isNull);
      expectNothingChanged();
    });

    test('deletes nothing when no file in it opens', () async {
      await addWater();
      // Sealed under another key: a device of somebody else's folder, or a
      // file damaged on the way.
      await theirFile(
        sealedWith: await deriveFolderKey(
          'ganzanderesgeheimnis',
          VaultParameters.testing,
        ),
      );

      expect(
        await replace(passphrase: password),
        SharedFolderJoinError.nothingReadable,
      );

      expect(await names(mine.id), ['Trinkwasser']);
      expectNothingChanged();
    });

    test('a plain file in it is no state of the household', () async {
      await addWater();
      await theirFile();

      expect(
        await replace(passphrase: password),
        SharedFolderJoinError.nothingReadable,
      );
      expect(await names(mine.id), ['Trinkwasser']);
    });

    test(
      'with the password, replaces this household by the folder\'s',
      () async {
        await addWater();
        await theirFile(sealedWith: key);

        expect(await replace(passphrase: password), isNull);

        expect(container.read(householdProfileProvider).value?.id, 'theirs');
        expect(await names(mine.id), isEmpty);
        expect(await names('theirs'), ['Reis']);
        expect(await const FolderKeyStore().read('theirs'), isNotNull);
      },
    );

    test('a key already held here needs no password', () async {
      await addWater();
      await theirFile(sealedWith: key);
      await const FolderKeyStore().write('theirs', key);

      expect(await replace(), isNull);

      expect(await names(mine.id), isEmpty);
      expect(await names('theirs'), ['Reis']);
    });

    test(
      'merging still joins without the password and loses nothing',
      () async {
        await addWater();
        await theirFile(sealedWith: key);

        final error = await container
            .read(sharedFolderProvider.notifier)
            .joinFolder(location(), profile: mine);

        expect(error, isNull);
        expect(await names('theirs'), ['Trinkwasser']);
      },
    );
  });

  test('replacing by a plain folder whose files do not open deletes nothing '
      '(#313)', () async {
    final root = Directory.systemTemp.createTempSync('preppsuite-unreadable');
    addTearDown(() => root.deleteSync(recursive: true));
    await IoSyncFolder(root.path).writeHouseholdFile(
      HouseholdFile(
        householdId: 'theirs',
        name: 'Familie',
        countryCode: 'DE',
        createdAt: DateTime.utc(2026),
      ).encode(),
    );
    await IoSyncFolder(root.path).writeDeviceFile('tablet', '{"version": 99}');
    await addWater();

    final error = await container
        .read(sharedFolderProvider.notifier)
        .joinFolder(
          PickedStorage(value: root.path, label: 'Ordner'),
          profile: mine,
          discardOwnRows: true,
        );

    expect(error, SharedFolderJoinError.nothingReadable);
    expect(await names(mine.id), ['Trinkwasser']);
  });

  group('a household shared encrypted before (#214)', () {
    late Directory root;

    setUp(() async {
      root = Directory.systemTemp.createTempSync('preppsuite-sealed');
      await const FolderKeyStore().rememberEncryption(mine.id);
    });

    tearDown(() => root.deleteSync(recursive: true));

    PickedStorage location() =>
        PickedStorage(value: root.path, label: 'Ordner');

    Future<HouseholdFile?> stored() async {
      final raw = await IoSyncFolder(root.path).readHouseholdFile();
      return raw == null ? null : HouseholdFile.decode(raw);
    }

    test('asks for a password for an empty folder, not "unreadable"', () async {
      final error = await container
          .read(sharedFolderProvider.notifier)
          .joinFolder(location(), profile: mine);

      expect(error, SharedFolderJoinError.needsPassphrase);
      expect(await stored(), isNull, reason: 'nothing founded in the clear');
      expect(container.read(sharedFolderProvider).value?.folder, isNull);
    });

    test('founds it sealed with the password and joins', () async {
      final error = await container
          .read(sharedFolderProvider.notifier)
          .joinFolder(
            location(),
            profile: mine,
            passphrase: 'einhaushaltmitvorrat',
          );

      expect(error, isNull);
      final file = await stored();
      expect(file?.householdId, mine.id);
      expect(file?.isEncrypted, isTrue);
      expect(await const FolderKeyStore().read(mine.id), isNotNull);
      expect(container.read(sharedFolderProvider).value?.folder, isNotNull);
    });

    test('turns down a folder that holds it in the clear', () async {
      await IoSyncFolder(root.path).writeHouseholdFile(
        HouseholdFile(
          householdId: mine.id,
          name: mine.name,
          countryCode: 'DE',
          createdAt: DateTime.utc(2026),
        ).encode(),
      );

      final error = await container
          .read(sharedFolderProvider.notifier)
          .joinFolder(location(), profile: mine);

      expect(error, SharedFolderJoinError.notEncrypted);
    });
  });
}
