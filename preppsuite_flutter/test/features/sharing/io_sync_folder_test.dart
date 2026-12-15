import 'dart:io';

import 'package:preppsuite_flutter/core/bounded_input.dart';
import 'package:preppsuite_flutter/core/resource_limits.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:drift/native.dart';
import 'package:preppsuite_flutter/features/sharing/application/household_file.dart';
import 'package:preppsuite_flutter/features/sharing/application/shared_folder_sync_service.dart';
import 'package:preppsuite_flutter/features/sharing/application/sync_folder.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The only part of sharing that touches a real disk, and the part whose
/// failures happen on the user's machine rather than in a merge.
void main() {
  late Directory root;
  late IoSyncFolder folder;

  setUp(() {
    root = Directory.systemTemp.createTempSync('preppsuite-folder-test');
    folder = IoSyncFolder(root.path);
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('a run that finds nothing new writes nothing into the folder, '
      'not even a probe (#317)', () async {
    // Every run wrote a probe file into the folder and deleted it again,
    // every two minutes, and the cloud engine woke on every device for it.
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final identity = HouseholdFile(
      householdId: 'home',
      name: 'Familie',
      countryCode: 'DE',
      createdAt: DateTime.utc(2026),
    );
    SharedFolderSyncService service({required bool checkWritable}) =>
        SharedFolderSyncService(
          database: db,
          folder: folder,
          deviceId: 'phone',
          identity: identity,
          checkWritable: checkWritable,
        );
    Map<String, DateTime> stamps() => {
      for (final entry in root.listSync(recursive: true))
        entry.path: entry.statSync().modified,
    };

    final first = await service(checkWritable: true).sync();
    expect(first.error, isNull);
    expect(first.published, isTrue);
    final before = stamps();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final quiet = await service(checkWritable: false).sync();

    expect(quiet.error, isNull);
    expect(quiet.published, isFalse);
    expect(stamps(), before);
  });

  test(
    'oversized identity is an error rather than an absent household',
    () async {
      await folder.writeHouseholdFile('{}');
      await File(p.join(root.path, preppSuiteFolderName, 'household.json'))
          .writeAsString('x' * (maxHouseholdMetadataBytes + 1));
      await expectLater(
        folder.readHouseholdFile(),
        throwsA(isA<InputTooLarge>()),
      );
      expect(
        await File(p.join(root.path, preppSuiteFolderName, 'household.json'))
            .length(),
        maxHouseholdMetadataBytes + 1,
      );
    },
  );
  test(
    'claims its own subdirectory rather than the folder it was given',
    () async {
      await folder.writeDeviceFile('phone', '{}');

      expect(
        File(
          p.join(root.path, preppSuiteFolderName, 'devices', 'phone.json'),
        ).existsSync(),
        isTrue,
      );
      expect(
        root.listSync().map((e) => p.basename(e.path)),
        [preppSuiteFolderName],
      );
    },
  );

  // What is not there and what cannot be read are different answers, and
  // only the first may lead to a new identity being written (#312).
  group('a file that is there and cannot be read', () {
    final notText = [0xff, 0xfe, 0x00, 0x7b];

    test('as the identity file is an error, not an empty folder', () async {
      await folder.writeHouseholdFile('{}');
      File(
        p.join(root.path, preppSuiteFolderName, 'household.json'),
      ).writeAsBytesSync(notText);

      await expectLater(folder.readHouseholdFile(), throwsFormatException);
    });

    test('as a device file costs that file, not the run', () async {
      await folder.writeDeviceFile('other', '{}');
      File(
        p.join(root.path, preppSuiteFolderName, 'devices', 'other.json'),
      ).writeAsBytesSync(notText);

      expect(await folder.readDeviceFile('other'), isNull);
    });

    test('an identity file that is not there still reads as null', () async {
      expect(await folder.readHouseholdFile(), isNull);
    });
  });

  test('a write probe leaves nothing behind', () async {
    expect(await folder.isWritable(), isTrue);

    final leftovers = Directory(
      p.join(root.path, preppSuiteFolderName),
    ).listSync().map((e) => p.basename(e.path));
    expect(leftovers, ['devices']);
  });

  test('a folder that cannot be created is not writable', () async {
    // A path under a regular file can never become a directory.
    final blocker = File(p.join(root.path, 'blocker'))..writeAsStringSync('x');

    expect(await IoSyncFolder(blocker.path).isWritable(), isFalse);
  });

  test('lists device ids and ignores anything else in the folder', () async {
    await folder.writeDeviceFile('phone', '{}');
    await folder.writeDeviceFile('laptop', '{}');
    File(
      p.join(root.path, preppSuiteFolderName, 'devices', 'notes.txt'),
    ).writeAsStringSync('hello');

    expect(
      (await folder.listDeviceIds())..sort(),
      ['laptop', 'phone'],
    );
  });

  test('a rewrite replaces the file and leaves no temporary behind', () async {
    // The temporary is what makes the write atomic; a leftover would be
    // uploaded by the sync engine as a second, half-valid snapshot.
    await folder.writeDeviceFile('phone', '{"first": true}');
    await folder.writeDeviceFile('phone', '{"second": true}');

    expect(await folder.readDeviceFile('phone'), '{"second": true}');
    expect(await folder.listDeviceIds(), ['phone']);
    expect(
      Directory(
        p.join(root.path, preppSuiteFolderName, 'devices'),
      ).listSync().map((e) => p.basename(e.path)),
      ['phone.json'],
    );
  });

  test(
    'reading a device or household file that is not there returns null',
    () async {
      expect(await folder.readDeviceFile('phone'), isNull);
      expect(await folder.readHouseholdFile(), isNull);
    },
  );

  test('the household file round-trips', () async {
    await folder.writeHouseholdFile('{"householdId": "abc"}');

    expect(await folder.readHouseholdFile(), '{"householdId": "abc"}');
  });

  test('two devices reach the same state through a real directory', () async {
    // The service tests run against an in-memory folder; this one checks
    // that the same thing still holds once actual files are involved.
    final identity = HouseholdFile(
      householdId: 'household-1',
      name: 'Familie',
      countryCode: 'DE',
      createdAt: DateTime.utc(2026),
    );
    final phone = AppDatabase.forTesting(NativeDatabase.memory());
    final laptop = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(phone.close);
    addTearDown(laptop.close);

    await phone.upsertInventoryItem(
      InventoryItemsCompanion.insert(
        clientId: 'water',
        householdId: 'household-1',
        name: 'Trinkwasser',
        category: 'water',
        quantity: 6,
        unit: 'Flasche',
        storageLocation: 'Keller',
        updatedAt: DateTime.utc(2026),
      ),
    );

    SharedFolderSyncService serviceFor(AppDatabase db, String deviceId) =>
        SharedFolderSyncService(
          database: db,
          folder: folder,
          deviceId: deviceId,
          identity: identity,
        );

    await serviceFor(phone, 'phone').sync();
    final pulled = await serviceFor(laptop, 'laptop').sync();

    expect(pulled.received, 1);
    expect(pulled.devicesSeen, 2);
    expect(
      (await laptop.inventoryItemsForSync('household-1')).single.name,
      'Trinkwasser',
    );
  });

  test(
    'pictures live in photos/, written whole and removed again (#376)',
    () async {
      final name = '${'c' * 64}-phone.json';
      expect(await folder.listPhotoFiles(), isEmpty);
      expect(await folder.readPhotoFile(name), isNull);

      await folder.writePhotoFile(name, '{"sealed":true}');
      File(p.join(root.path, 'preppsuite', 'photos', 'stray.txt'))
          .writeAsStringSync('x');
      expect(await folder.listPhotoFiles(), [name]);
      expect(await folder.readPhotoFile(name), '{"sealed":true}');
      expect(
        Directory(p.join(root.path, 'preppsuite', 'photos'))
            .listSync()
            .where((e) => e.path.endsWith('.tmp')),
        isEmpty,
      );

      await folder.deletePhotoFile(name);
      await folder.deletePhotoFile(name);
      expect(await folder.listPhotoFiles(), isEmpty);
    },
  );
}
