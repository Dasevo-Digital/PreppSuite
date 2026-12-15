import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:preppsuite_flutter/core/app_database_providers.dart';
import 'package:preppsuite_flutter/core/platform_storage.dart';
import 'package:preppsuite_flutter/core/private_preferences.dart';
import 'package:preppsuite_flutter/features/household/application/household_providers.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_key_store.dart';
import 'package:preppsuite_flutter/features/sharing/application/household_file.dart';
import 'package:preppsuite_flutter/features/sharing/application/settings_sync.dart';
import 'package:preppsuite_flutter/features/sharing/application/settings_sync_store.dart';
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

    // The name is sealed in the folder (#342): it opens with the password,
    // and without one this device keeps its own name for the household.
    group('whose name is sealed', () {
      setUp(() async {
        final file = HouseholdFile.decode(
          (await IoSyncFolder(root.path).readHouseholdFile())!,
        )!;
        await IoSyncFolder(
          root.path,
        ).writeHouseholdFile((await file.withNameSealed(key)).encode());
      });

      test('takes the name once the password has opened it', () async {
        await theirFile(sealedWith: key);

        expect(await replace(passphrase: password), isNull);

        expect(container.read(householdProfileProvider).value?.name, 'Familie');
      });

      test('keeps its own name when joined without the password', () async {
        await container
            .read(sharedFolderProvider.notifier)
            .joinFolder(location(), profile: mine);

        final profile = container.read(householdProfileProvider).value!;
        expect(profile.id, 'theirs');
        expect(profile.name, 'Wohnung');
      });
    });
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

  // The settings stayed as they were in a move, stamps and all, and the
  // first exchange let the later stamp win: the energy plan, the check-in
  // contacts and a stopped blackout clock of the household left replaced
  // the other household's on all its devices, after "discard my own data"
  // too (#313).
  group('the household settings in a move (#313)', () {
    final lastWeek = DateTime.utc(2026, 11, 24);
    final today = DateTime.utc(2026, 12, 1);

    /// The other household's settings as they arrive: set up a month
    /// ago, and a blackout clock running since the twentieth.
    final theirs = <String, StampedSetting>{
      'energyDraws': (
        value: '[{"n":"Kühlschrank"}]',
        at: DateTime.utc(2026, 11),
      ),
      'checkInContacts.v1': (
        value: '[{"name":"Oma"}]',
        at: DateTime.utc(2026, 11),
      ),
      'outageStartedAt': (
        value: '2026-11-20T06:00:00.000Z',
        at: DateTime.utc(2026, 11, 20),
      ),
    };

    /// This device's own, changed last week in the household it leaves and
    /// sent from there: another plan, another contact, a clock it stopped,
    /// and radio frequencies the other household has never set.
    Future<SharedPreferences> settingsOfTheHouseholdLeft() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('energyDraws', '[{"n":"Gefriertruhe"}]');
      await const PrivatePreferences().setString(
        'checkInContacts.v1',
        '[{"name":"Nachbar"}]',
      );
      await prefs.setString('outageStartedAt', '2026-11-22T06:00:00.000Z');
      await prefs.setString('radioFrequencies', '{"NDR 2":87.6}');
      await readSyncedSettings(now: DateTime.utc(2026, 11, 2));
      await prefs.setString('energyDraws', '[{"n":"Gefriertruhe","w":90}]');
      await const PrivatePreferences().setString(
        'checkInContacts.v1',
        '[{"name":"Nachbar"},{"name":"Schwester"}]',
      );
      await prefs.remove('outageStartedAt');
      final sent = await readSyncedSettings(now: lastWeek);
      expect(sent['energyDraws']!.at, lastWeek);
      expect(sent['outageStartedAt']!.value, isNull);
      return prefs;
    }

    Future<Map<String, Object?>> held(SharedPreferences prefs) async => {
      'energyDraws': prefs.getString('energyDraws'),
      'checkInContacts.v1': await const PrivatePreferences().getString(
        'checkInContacts.v1',
      ),
      'outageStartedAt': prefs.getString('outageStartedAt'),
      'radioFrequencies': prefs.getString('radioFrequencies'),
    };

    test('"discard my own data" forgets them, and the other household\'s '
        'come in whole', () async {
      final prefs = await settingsOfTheHouseholdLeft();

      await profiles().moveInto(mine, 'theirs', discardOwnRows: true);
      expect(await held(prefs), {
        'energyDraws': null,
        'checkInContacts.v1': null,
        'outageStartedAt': null,
        'radioFrequencies': null,
      });

      await applySyncedSettings(theirs, now: today);

      expect(await held(prefs), {
        'energyDraws': theirs['energyDraws']!.value,
        'checkInContacts.v1': theirs['checkInContacts.v1']!.value,
        'outageStartedAt': theirs['outageStartedAt']!.value,
        'radioFrequencies': null,
      });
      // And nothing of the household left goes out to the other devices.
      final out = await readSyncedSettings(now: today);
      expect(out.keys, unorderedEquals(theirs.keys));
      for (final key in theirs.keys) {
        expect(out[key]!.value, theirs[key]!.value, reason: key);
        expect(out[key]!.at, theirs[key]!.at, reason: key);
      }
    });

    test('"merge" keeps them below the other household\'s, and fills only '
        'its gaps', () async {
      final prefs = await settingsOfTheHouseholdLeft();

      await profiles().moveInto(mine, 'theirs');
      await applySyncedSettings(theirs, now: today);

      expect(await held(prefs), {
        'energyDraws': theirs['energyDraws']!.value,
        'checkInContacts.v1': theirs['checkInContacts.v1']!.value,
        // The clock stopped in the household left does not stop theirs.
        'outageStartedAt': theirs['outageStartedAt']!.value,
        'radioFrequencies': '{"NDR 2":87.6}',
      });

      // What goes out to the other devices, and what they make of it.
      final out = await readSyncedSettings(now: today);
      expect(out['radioFrequencies']!.at, settingsBroughtAlong);
      final there = mergeSettings(local: theirs, incoming: out);
      for (final key in theirs.keys) {
        expect(there[key], theirs[key], reason: key);
      }
      expect(there['radioFrequencies']!.value, '{"NDR 2":87.6}');
    });

    test('a merge taken back (#352) leaves the device as it was', () async {
      final prefs = await settingsOfTheHouseholdLeft();
      await addWater();
      final heldBefore = await held(prefs);
      final stamps = await householdSettingStamps();

      await profiles().moveInto(mine, 'theirs');
      // What a handover reads for its offer under the new id.
      await readSyncedSettings(now: today);
      await profiles().moveBack(mine, from: 'theirs', settings: stamps);

      expect(await names(mine.id), ['Trinkwasser']);
      expect(await names('theirs'), isEmpty);
      for (final profile in [
        container.read(householdProfileProvider).value!,
        (await const HouseholdProfileStore().load())!,
      ]) {
        expect(profile.id, mine.id);
        expect(profile.name, mine.name);
        expect(profile.children, mine.children);
      }
      expect(await held(prefs), heldBefore);
      // The stamps are this household's again, not "brought along".
      final out = await readSyncedSettings(now: today);
      expect(out['energyDraws']!.at, lastWeek);
      expect(out['radioFrequencies']!.at, isNot(settingsBroughtAlong));
    });

    test('a change made after merging wins as any change does', () async {
      final prefs = await settingsOfTheHouseholdLeft();
      await profiles().moveInto(mine, 'theirs');
      await applySyncedSettings(theirs, now: today);

      await prefs.setString('energyDraws', '[{"n":"Kühlschrank","w":60}]');
      final out = await readSyncedSettings(now: today);

      final there = mergeSettings(local: theirs, incoming: out);
      expect(there['energyDraws']!.value, '[{"n":"Kühlschrank","w":60}]');
    });
  });
}
