import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/bounded_input.dart';
import 'package:preppsuite_flutter/core/resource_limits.dart';
import 'package:preppsuite_flutter/features/sharing/application/device_snapshot.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/sharing/application/household_file.dart';
import 'package:preppsuite_flutter/features/sharing/application/shared_folder_sync_service.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'in_memory_sync_folder.dart';
import 'version_3_1_0.dart';

/// Device files packed before they are sealed (#500), and what a device
/// that has not been updated makes of them.
///
/// Every change writes the whole file again, half a megabyte for three
/// hundred items, and a tenth of that packed. A version up to 3.1.0 cannot
/// open a packed file, so nobody writes one while such a device is there.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const householdId = 'household-1';

  late InMemorySyncFolder folder;
  late FolderKey key;
  final parameters = VaultParameters.testing;

  setUpAll(() async {
    key = await deriveFolderKey('gemeinsames-kennwort', parameters);
  });

  Future<HouseholdFile> identity() async => HouseholdFile(
    householdId: householdId,
    name: 'Familie',
    countryCode: 'DE',
    createdAt: DateTime.utc(2026),
    vault: parameters,
    check: await buildCheckValue(key),
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    folder = InMemorySyncFolder()..householdFile = (await identity()).encode();
  });

  AppDatabase database() {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  Future<SharedFolderSyncResult> sync(AppDatabase db, String deviceId) async =>
      SharedFolderSyncService(
        database: db,
        folder: folder,
        deviceId: deviceId,
        identity: await identity(),
        key: key,
      ).sync();

  Future<List<String>> syncOld(AppDatabase db, String deviceId) => sync310(
    folder,
    db: db,
    deviceId: deviceId,
    householdId: householdId,
    key: key,
  );

  var second = 0;
  Future<void> put(AppDatabase db, String name, {double quantity = 1}) =>
      db.upsertInventoryItem(
        InventoryItemsCompanion.insert(
          clientId: name,
          householdId: householdId,
          name: name,
          category: 'food',
          quantity: quantity,
          unit: 'Packung',
          storageLocation: 'Keller',
          updatedAt: DateTime.utc(2026, 3).add(Duration(seconds: second++)),
          dirty: const Value(true),
        ),
      );

  Future<List<String>> names(AppDatabase db) async => [
    for (final row in await db.watchInventoryItems(householdId).first) row.name,
  ]..sort();

  bool packed(String deviceId) =>
      readEnvelope(folder.deviceFiles[deviceId]!)!.zip == 'gzip';

  group('the envelope', () {
    final text = List.generate(200, (i) => 'Zeile $i äöü').join('\n');

    test('packs, and opens again', () async {
      final plain = await encryptForFolder(text, key);
      final small = await encryptForFolder(text, key, packed: true);

      expect(small.length, lessThan(plain.length ~/ 2));
      expect(await decryptFromFolder(small, key), text);
      expect(await decryptFromFolder(plain, key), text);
      expect(jsonDecode(small), containsPair('v', 1));
      expect(jsonDecode(small), containsPair('alg', 'aes-gcm-256'));
      expect(jsonDecode(plain), isNot(contains('zip')));
    });

    test('says so where nobody without the key can change it', () async {
      final small = jsonDecode(
        await encryptForFolder(text, key, packed: true),
      ) as Map<String, Object?>;
      final plain =
          jsonDecode(await encryptForFolder(text, key)) as Map<String, Object?>;

      final without = jsonEncode({...small}..remove('zip'));
      final added = jsonEncode({...plain, 'zip': 'gzip'});
      expect(await decryptFromFolder(without, key), isNull);
      expect(await decryptFromFolder(added, key), isNull);
    });

    test('packed in a way of a later version is sealed, not plain', () async {
      final later =
          jsonDecode(await encryptForFolder(text, key)) as Map<String, Object?>;
      final raw = jsonEncode({...later, 'zip': 'brotli'});

      expect(looksEncrypted(raw), isTrue);
      expect(await decryptFromFolder(raw, key), isNull);
    });

    test('unpacks no more than a device file may hold', () async {
      // 64 MiB of nothing, some 64 KB packed: only somebody with the key
      // could write it, and it still must not take the memory.
      final bomb = gzip.encode(Uint8List(maxSnapshotBytes + 1));
      final algorithm = AesGcm.with256bits();
      final box = await algorithm.encrypt(
        bomb,
        secretKey: SecretKey(key.bytes),
        nonce: algorithm.newNonce(),
        aad: folderGzipAad,
      );
      final raw = jsonEncode({
        'preppsuite': 'enc',
        'v': 1,
        'alg': 'aes-gcm-256',
        'zip': 'gzip',
        'nonce': base64Encode(box.nonce),
        'data': base64Encode(box.cipherText),
        'mac': base64Encode(box.mac.bytes),
      });
      expect(await decryptFromFolder(raw, key), isNull);

      await expectLater(
        encryptForFolder('0' * (maxSnapshotBytes + 1), key, packed: true),
        throwsA(isA<InputTooLarge>()),
        reason: 'nor is one written that nobody would open',
      );
    });
  });

  group('version 3.1.0', () {
    test('takes a packed file for sealed: skips it, deletes nothing', () async {
      final raw = await encryptForFolder('{"version":1}', key, packed: true);

      expect(looksEncrypted310(raw), isTrue);
      expect(await decryptFromFolder310(raw, key), isNull);
      folder.deviceFiles['new'] = raw;
      expect(plainDeviceFiles310(folder, ownDeviceId: 'old'), isEmpty);
    });

    test('reads what is written while it is in the folder', () async {
      final phone = database();
      final old = database();
      await put(old, 'Reis');
      await syncOld(old, 'old');
      await put(phone, 'Nudeln');
      await sync(phone, 'phone');

      expect(packed('phone'), isFalse);
      expect(await syncOld(old, 'old'), isEmpty);
      expect(await names(old), ['Nudeln', 'Reis']);
      expect(await names(phone), ['Nudeln', 'Reis']);

      // And so it stays, for every further change.
      await put(phone, 'Linsen');
      await sync(phone, 'phone');
      expect(packed('phone'), isFalse);
      expect(await syncOld(old, 'old'), isEmpty);
      expect(await names(old), ['Linsen', 'Nudeln', 'Reis']);
    });
  });

  group('two devices that both read it', () {
    /// Both have said so, and nothing is left to say.
    Future<(AppDatabase, AppDatabase)> settled() async {
      final phone = database();
      final laptop = database();
      await put(phone, 'Reis');
      await sync(phone, 'phone');
      await sync(laptop, 'laptop');
      await sync(phone, 'phone');
      return (phone, laptop);
    }

    test('pack from the next change on, and it arrives', () async {
      final (phone, laptop) = await settled();

      await put(phone, 'Nudeln');
      await sync(phone, 'phone');
      expect(packed('phone'), isTrue);

      expect((await sync(laptop, 'laptop')).received, 1);
      expect(packed('laptop'), isTrue);
      expect(await names(laptop), ['Nudeln', 'Reis']);
    });

    test('write nothing only to pack', () async {
      final (phone, laptop) = await settled();
      final writes = folder.deviceWrites;

      for (var round = 0; round < 3; round++) {
        expect((await sync(phone, 'phone')).published, isFalse);
        expect((await sync(laptop, 'laptop')).published, isFalse);
      }
      expect(folder.deviceWrites, writes);
    });

    test('unpack at once for an older device that joins', () async {
      final (phone, laptop) = await settled();
      await put(phone, 'Nudeln');
      await sync(phone, 'phone');
      await sync(laptop, 'laptop');
      expect(packed('phone') && packed('laptop'), isTrue);

      // It finds nothing it can read, says so, and leaves its own file.
      final old = database();
      await put(old, 'Kerzen');
      expect(await syncOld(old, 'old'), ['phone', 'laptop']);
      expect(plainDeviceFiles310(folder, ownDeviceId: 'old'), isEmpty);

      // One device that looks is enough: each file holds the household.
      expect((await sync(phone, 'phone')).published, isTrue);
      expect(packed('phone'), isFalse);
      await syncOld(old, 'old');
      expect(await names(old), ['Kerzen', 'Nudeln', 'Reis']);

      // The laptop's as well, without a change of its own once it has
      // taken in what is new, and then all is quiet again.
      await sync(laptop, 'laptop');
      expect(packed('laptop'), isFalse);
      expect(await syncOld(old, 'old'), isEmpty);
      await sync(phone, 'phone');
      final writes = folder.deviceWrites;
      await sync(phone, 'phone');
      await sync(laptop, 'laptop');
      expect(folder.deviceWrites, writes);
    });

    test('unpack for an older device even with nothing new', () async {
      final (phone, laptop) = await settled();
      await put(phone, 'Nudeln');
      await sync(phone, 'phone');
      await sync(laptop, 'laptop');

      // It knows no row the others do not.
      await syncOld(database(), 'old');

      final run = await sync(phone, 'phone');
      expect(run.received, 0);
      expect(run.published, isTrue);
      expect(packed('phone'), isFalse);
      expect((await sync(phone, 'phone')).published, isFalse);
    });

    test('are not put off by a file that does not open for now', () async {
      final (phone, laptop) = await settled();
      await put(phone, 'Nudeln');
      await sync(phone, 'phone');
      await sync(laptop, 'laptop');
      final whole = folder.deviceFiles['laptop']!;

      // Cut short on its way, or damaged, but it has been read before.
      for (final (name, damaged) in [
        ('Linsen', whole.substring(0, whole.length ~/ 2)),
        ('Mais', whole.replaceFirst('"data":"', '"data":"AAAA')),
      ]) {
        folder.deviceFiles['laptop'] = damaged;
        expect((await sync(phone, 'phone')).published, isFalse);
        await put(phone, name);
        await sync(phone, 'phone');
        expect(packed('phone'), isTrue, reason: name);
      }
    });

    test('do not pack for a device never read, nor write for it', () async {
      final (phone, laptop) = await settled();
      await put(phone, 'Nudeln');
      await sync(phone, 'phone');
      await sync(laptop, 'laptop');
      expect(packed('phone'), isTrue);

      final other = await deriveFolderKey('ein-anderes-kennwort', parameters);
      folder.deviceFiles['stranger'] = await encryptForFolder('{}', other);

      expect((await sync(phone, 'phone')).published, isFalse);
      expect(packed('phone'), isTrue);
      await put(phone, 'Linsen');
      await sync(phone, 'phone');
      expect(packed('phone'), isFalse);
    });

    test('wait for one that has no password yet', () async {
      final (phone, _) = await settled();
      // Whatever a plain file says, it is not read in a sealed folder.
      folder.deviceFiles['tablet'] = DeviceSnapshot(
        deviceId: 'tablet',
        householdId: householdId,
        writtenAt: DateTime.utc(2026),
        reads: const {folderGzip},
      ).encode();

      await put(phone, 'Nudeln');
      final run = await sync(phone, 'phone');
      expect(run.plainDevices, ['tablet']);
      expect(packed('phone'), isFalse);

      await deletePlainDeviceFiles(folder, ownDeviceId: 'phone');
      await put(phone, 'Linsen');
      await sync(phone, 'phone');
      expect(packed('phone'), isTrue);
    });
  });

  test('a device alone in its folder does not pack', () async {
    final phone = database();
    await put(phone, 'Reis');
    await sync(phone, 'phone');
    await put(phone, 'Nudeln');
    await sync(phone, 'phone');

    expect(packed('phone'), isFalse);
    // So the first to join may run any version.
    final old = database();
    expect(await syncOld(old, 'old'), isEmpty);
    expect(await names(old), ['Nudeln', 'Reis']);
  });

  test('an update is said once, without anything changing', () async {
    // The phone ran 3.1.0 until now: everything it has is in the folder,
    // in a file that does not say what it can read.
    final phone = database();
    final laptop = database();
    await put(phone, 'Reis');
    await sync(phone, 'phone');
    await sync(laptop, 'laptop');
    final file = await decryptFromFolder(folder.deviceFiles['phone']!, key);
    final said = jsonDecode(file!) as Map<String, Object?>;
    expect(said.remove('reads'), ['gzip']);
    folder.deviceFiles['phone'] = await encryptForFolder310(
      jsonEncode(said),
      key,
    );

    expect((await sync(phone, 'phone')).published, isTrue);
    expect(packed('phone'), isTrue, reason: 'the laptop has said it before');
    expect((await sync(phone, 'phone')).published, isFalse);
  });

  test('a restart writes nothing', () async {
    final directory = await Directory.systemTemp.createTemp('packed-');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/phone.sqlite');
    var phone = AppDatabase.forTesting(NativeDatabase(file));
    final laptop = database();
    await put(phone, 'Reis');
    await sync(phone, 'phone');
    await sync(laptop, 'laptop');
    await sync(phone, 'phone');
    expect(packed('phone'), isFalse);
    await phone.close();

    // Nothing is remembered: the file has to say it.
    phone = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(() => phone.close());
    expect((await sync(phone, 'phone')).published, isFalse);
  });

  test('a device file has no indentation', () async {
    final written = DeviceSnapshot(
      deviceId: 'phone',
      householdId: householdId,
      writtenAt: DateTime.utc(2026),
      inventoryItems: const [
        {'clientId': 'reis', 'name': 'Reis'},
      ],
    ).encode();
    expect(written, isNot(contains('\n')));
    expect(written, contains('{"clientId":"reis","name":"Reis"}'));
    expect(written, isNot(contains('reads')), reason: 'only when sealed');
  });
}
