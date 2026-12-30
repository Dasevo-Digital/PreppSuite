import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:preppsuite_flutter/core/photo_vault.dart';
import 'package:preppsuite_flutter/core/platform_storage.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_controller.dart';
import 'package:preppsuite_flutter/features/inventory/application/photo_content_index.dart';
import 'package:preppsuite_flutter/features/sharing/application/device_snapshot.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_encryption.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_photos.dart';
import 'package:preppsuite_flutter/features/sharing/application/household_file.dart';
import 'package:preppsuite_flutter/features/sharing/application/native_sync_folder.dart';
import 'package:preppsuite_flutter/features/sharing/application/shared_folder_sync_service.dart';
import 'package:preppsuite_flutter/features/sharing/application/sync_folder.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/categories.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'in_memory_photo_folder.dart';
import 'in_memory_sync_folder.dart';

/// Android writes a file in a picked folder in place: it is emptied and then
/// filled, and a phone that dies in between leaves half of it (#545).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const household = 'household-1';
  HouseholdFile identity({String name = 'Familie'}) => HouseholdFile(
    householdId: household,
    name: name,
    countryCode: 'DE',
    createdAt: DateTime.utc(2026),
  );

  group('household.json', () {
    late _AndroidFolder disk;
    const folder = NativeSyncFolder('content://tree/primary%3ASync');

    setUp(() {
      disk = _AndroidFolder();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(nativeStorageChannel, disk.answer);
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(nativeStorageChannel, null),
      );
    });

    test('is written behind a spare that is gone afterwards', () async {
      final contents = identity().encode();
      await folder.writeHouseholdFile(contents);
      expect(disk.log, [
        'write $householdSpareFilePath',
        'write $householdFilePath',
        'delete $householdSpareFilePath',
      ]);
      expect(disk.files, {householdFilePath: contents});
    });

    test('is whole again wherever the writing stopped', () async {
      final before = identity(name: 'Vorher').encode();
      final after = identity(name: 'Nachher').encode();
      // After every byte written and every file emptied. Whatever is found
      // there, it is the one or the other.
      final names = <String>[];
      for (var budget = 0; ; budget += 7) {
        disk
          ..files.clear()
          ..files[householdFilePath] = before
          ..bytesLeft = budget
          ..dead = false;
        var died = false;
        try {
          await folder.writeHouseholdFile(after);
        } on PlatformException {
          died = true;
        }
        // A phone that is switched on again, or any other device.
        disk
          ..bytesLeft = null
          ..dead = false;
        final read = HouseholdFile.decode((await folder.readHouseholdFile())!);
        expect(read, isNotNull, reason: 'died after $budget bytes');
        names.add(read!.name);
        // Put right for a version that knows no spare as well.
        expect(
          HouseholdFile.decode(disk.files[householdFilePath]!)?.name,
          read.name,
        );
        if (!died) break;
      }
      expect(names.toSet(), {'Vorher', 'Nachher'});
      expect(names.last, 'Nachher');
    });

    test('one from a later version is not taken for half of one', () async {
      final later = jsonEncode({'version': 9, 'householdId': household});
      disk.files[householdFilePath] = later;
      disk.files[householdSpareFilePath] = identity().encode();
      expect(await folder.readHouseholdFile(), later);
      expect(disk.log, ['read $householdFilePath']);
    });

    test('one that is missing stays missing', () async {
      disk.files[householdSpareFilePath] = identity().encode();
      expect(await folder.readHouseholdFile(), isNull);
    });

    test(
      'half of one without a spare is still said to be unreadable',
      () async {
        disk.files[householdFilePath] = '{"version": 1, "house';
        final raw = await folder.readHouseholdFile();
        expect(HouseholdFile.decode(raw!), isNull);
      },
    );

    test('a folder that refuses the spare keeps its file', () async {
      final before = identity().encode();
      disk.files[householdFilePath] = before;
      disk.refused = householdSpareFilePath;
      await expectLater(
        folder.writeHouseholdFile(identity(name: 'Neu').encode()),
        throwsA(isA<PlatformException>()),
      );
      expect(disk.files, {householdFilePath: before});
    });

    test('a folder that refuses the file is left without a spare', () async {
      final before = identity().encode();
      disk.files[householdFilePath] = before;
      disk.refused = householdFilePath;
      await expectLater(
        folder.writeHouseholdFile(identity(name: 'Neu').encode()),
        throwsA(isA<PlatformException>()),
      );
      expect(disk.files, {householdFilePath: before});
    });

    test('a folder sealed as the phone died opens with the password', () async {
      SharedPreferences.setMockInitialValues({});
      disk.files[householdFilePath] = identity().encode();
      const encryption = FolderEncryption(folder: folder);
      // The spare in full, and the file emptied and begun.
      disk.dieIn = householdFilePath;
      expect(
        await encryption.enable(
          householdId: household,
          passphrase: 'gemeinsames-kennwort',
        ),
        FolderEncryptionError.failed,
      );
      expect(HouseholdFile.decode(disk.files[householdFilePath]!), isNull);
      disk.dieIn = null;

      expect(await encryption.isEncrypted(), isTrue);
      // On a second device, which has only the folder and the password.
      SharedPreferences.setMockInitialValues({});
      expect(
        await encryption.unlock(
          householdId: household,
          passphrase: 'gemeinsames-kennwort',
        ),
        isNull,
      );
      expect(disk.files.keys, [householdFilePath]);
    });

    test('a computer at the same folder puts it right as well', () async {
      final root = Directory.systemTemp.createTempSync('half-written');
      addTearDown(() => root.deleteSync(recursive: true));
      final file = File(p.join(root.path, householdFilePath))
        ..createSync(recursive: true)
        ..writeAsStringSync('');
      final spare = File(p.join(root.path, householdSpareFilePath))
        ..writeAsStringSync(identity().encode());

      final onDisk = IoSyncFolder(root.path);
      expect(await onDisk.readHouseholdFile(), identity().encode());
      expect(file.readAsStringSync(), identity().encode());
      expect(spare.existsSync(), isFalse);

      // And one it writes itself leaves no older spare behind.
      spare.writeAsStringSync(identity(name: 'Alt').encode());
      await onDisk.writeHouseholdFile(identity(name: 'Neu').encode());
      expect(spare.existsSync(), isFalse);
    });
  });

  group('household.json broken off within a letter (#551)', () {
    late Directory root;
    late File file;
    late File spare;

    setUp(() {
      root = Directory.systemTemp.createTempSync('half-letter');
      final whole = utf8.encode(identity(name: 'Grün').encode());
      file = File(p.join(root.path, householdFilePath))
        ..createSync(recursive: true)
        // The first of the two bytes of "ü", and no more.
        ..writeAsBytesSync(whole.sublist(0, whole.indexOf(0xC3) + 1));
      spare = File(p.join(root.path, householdSpareFilePath));
    });
    tearDown(() => root.deleteSync(recursive: true));

    test('is read from the spare, and put right', () async {
      final contents = identity(name: 'Grün').encode();
      spare.writeAsStringSync(contents);
      expect(await IoSyncFolder(root.path).readHouseholdFile(), contents);
      expect(file.readAsStringSync(), contents);
      expect(spare.existsSync(), isFalse);
    });

    test('without a spare it is unreadable, not missing', () async {
      final folder = IoSyncFolder(root.path);
      await expectLater(folder.readHouseholdFile(), throwsFormatException);
      spare.writeAsStringSync('{"half');
      await expectLater(folder.readHouseholdFile(), throwsFormatException);
      expect(file.existsSync(), isTrue);
    });

    test('through the bridge of an iPhone or a Mac as well', () async {
      final contents = identity(name: 'Grün').encode();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final written = <String, String>{};
      messenger.setMockMethodCallHandler(nativeStorageChannel, (call) async {
        final arguments = call.arguments as Map;
        final path = arguments['path'] as String;
        switch (call.method) {
          case 'read' when written[path] != null:
            return written[path];
          case 'read' when path == householdSpareFilePath:
            return contents;
          case 'read':
            throw PlatformException(code: 'read-no-text');
          case 'write':
            written[path] = arguments['contents'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(nativeStorageChannel, null),
      );
      const folder = NativeSyncFolder('file:///Sync/');
      expect(await folder.readDeviceFile('phone'), isNull);
      expect(await folder.readHouseholdFile(), contents);
      expect(written, {householdFilePath: contents});
    });
  });

  group("a device's own file in a plain folder (#551)", () {
    test(
      'is written again after it broke off, although nothing changed',
      () async {
        SharedPreferences.setMockInitialValues({});
        final folder = InMemorySyncFolder()
          ..householdFile = identity().encode();
        final phone = AppDatabase.forTesting(NativeDatabase.memory());
        final laptop = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(phone.close);
        addTearDown(laptop.close);
        Future<SharedFolderSyncResult> sync(AppDatabase db, String id) =>
            SharedFolderSyncService(
              database: db,
              folder: folder,
              deviceId: id,
              identity: identity(),
            ).sync();

        await laptop.upsertInventoryItem(
          InventoryItemsCompanion.insert(
            clientId: 'water',
            householdId: household,
            name: 'Trinkwasser',
            category: 'water',
            quantity: 6,
            unit: 'l',
            storageLocation: 'Keller',
            updatedAt: DateTime.utc(2026),
            dirty: const Value(true),
          ),
        );
        await sync(laptop, 'laptop');
        await sync(phone, 'phone');
        final whole = folder.deviceFiles['phone']!;

        folder.deviceFiles['phone'] = whole.substring(0, whole.length ~/ 2);
        expect(
          (await sync(laptop, 'laptop')).error,
          SharedFolderSyncError.unsupportedVersion,
        );

        expect((await sync(phone, 'phone')).published, isTrue);
        expect(DeviceSnapshot.decode(folder.deviceFiles['phone']!), isNotNull);
        expect((await sync(laptop, 'laptop')).error, isNull);
        expect((await sync(phone, 'phone')).published, isFalse, reason: 'once');
      },
    );
  });

  group('a picture', () {
    late FolderKey key;
    late _SizedFolder folder;
    final tin = Uint8List.fromList([
      for (var i = 0; i < 5000; i++) i * 31 & 0xFF,
    ]);

    setUpAll(() async {
      key = await deriveFolderKey(
        'gemeinsames-kennwort',
        VaultParameters.testing,
      );
    });

    setUp(() async {
      folder = _SizedFolder()
        ..householdFile = HouseholdFile(
          householdId: household,
          name: 'Familie',
          countryCode: 'DE',
          createdAt: DateTime.utc(2026),
          vault: VaultParameters.testing,
          check: await buildCheckValue(key),
        ).encode();
    });

    Future<_Device> device(String id) async {
      final device = _Device(id);
      addTearDown(device.close);
      return device;
    }

    Future<FolderPhotoResult> sync(_Device device) async =>
        (await SharedFolderSyncService(
          database: device.db,
          folder: folder,
          deviceId: device.id,
          identity: HouseholdFile.decode(folder.householdFile!)!,
          key: key,
          photoIndex: device.index,
          photosDirectory: device.photos,
        ).sync()).photos;

    Future<void> addTin(_Device device) => device.inventory.addItem(
      name: 'Ravioli',
      category: InventoryItemCategory.food,
      quantity: 4,
      unit: 'Dose',
      storageLocation: 'Keller',
      photoPaths: [device.picture('tin', tin)],
    );

    for (final (what, kept) in [('half of it', 0.5), ('nothing', 0.0)]) {
      test('is sent again where the phone left $what', () async {
        final phone = await device('phone');
        final laptop = await device('laptop');
        await addTin(phone);
        await sync(phone);
        final name = folder.photoFiles.keys.single;
        final whole = folder.photoFiles[name]!;
        folder.photoFiles[name] = whole.substring(
          0,
          (whole.length * kept).round(),
        );
        expect((await sync(laptop)).fetched, 0);

        expect((await sync(phone)).sent, 1);
        expect(folder.photoFiles.keys, [name], reason: 'over the broken one');
        expect((await sync(laptop)).fetched, 1);
        expect((await sync(phone)).sent, 0);
      });
    }

    test('another device holds is put beside the broken one', () async {
      final phone = await device('phone');
      final laptop = await device('laptop');
      await addTin(phone);
      await sync(phone);
      await sync(laptop);
      final name = folder.photoFiles.keys.single;
      folder.photoFiles[name] = folder.photoFiles[name]!.substring(0, 900);

      expect((await sync(laptop)).sent, 1);
      expect(folder.photoFiles, hasLength(2));
      expect((await sync(await device('tablet'))).fetched, 1);
      expect((await sync(laptop)).sent, 0);
    });

    test('is looked at once where the folder tells a wrong size', () async {
      final phone = await device('phone');
      await addTin(phone);
      await sync(phone);
      folder.claims = 12;
      expect((await sync(phone)).sent, 0);
      expect(folder.photoReads, 1);
      expect((await sync(phone)).sent, 0);
      expect(folder.photoReads, 1);
      expect(folder.photoWrites, 1);
    });

    test('counts as sent where the folder says no size', () async {
      final phone = await device('phone');
      await addTin(phone);
      await sync(phone);
      folder.claims = null;
      expect((await sync(phone)).sent, 0);
      folder.answers = false;
      expect((await sync(phone)).sent, 0);
      expect(folder.photoReads, 0);
    });

    test('weighs in the folder what is expected of it', () async {
      for (final length in [0, 1, 2, 3, 100, 4999, 5000, 5001]) {
        final sealed = await encryptBytesForFolder(Uint8List(length), key);
        expect(sealed.length, sealedLengthForFolder(length), reason: '$length');
      }
      final vault = PhotoVault.sealedOverhead;
      expect(vault, 8 + 12 + 16);
    });

    test('has its size asked for only where the platform answers', () async {
      Object? reply = {'${'a' * 64}-phone.json': 12, 'notes.txt': 3};
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      addTearDown(
        () => messenger.setMockMethodCallHandler(nativeStorageChannel, null),
      );
      messenger.setMockMethodCallHandler(nativeStorageChannel, (call) async {
        expect(call.method, 'sizes');
        expect((call.arguments as Map)['path'], photosDirectoryPath);
        return reply;
      });
      const native = NativeSyncFolder('content://tree/primary%3ASync');
      expect(await native.photoFileSizes(), {'${'a' * 64}-phone.json': 12});
      reply = {'${'a' * 64}-phone.json': null};
      expect(await native.photoFileSizes(), {'${'a' * 64}-phone.json': null});

      // iOS and macOS, which replace a file in one step.
      messenger.setMockMethodCallHandler(
        nativeStorageChannel,
        (_) async => throw MissingPluginException(),
      );
      expect(await native.photoFileSizes(), isNull);
      messenger.setMockMethodCallHandler(
        nativeStorageChannel,
        (_) async => throw PlatformException(code: 'list-failed'),
      );
      expect(await native.photoFileSizes(), isNull);
    });
  });
}

/// The Android side of a picked folder, down to emptying a file before it is
/// filled.
class _AndroidFolder {
  final files = <String, String>{};
  final log = <String>[];

  /// How much is still written before the phone dies, or null for ever.
  int? bytesLeft;

  /// The file the phone dies in, half way.
  String? dieIn;

  /// A file the folder does not take, untouched.
  String? refused;

  Future<Object?> answer(MethodCall call) async {
    final path = (call.arguments as Map)['path'] as String;
    if (dead) throw PlatformException(code: 'dead');
    log.add('${call.method} $path');
    switch (call.method) {
      case 'read':
        return files[path];
      case 'delete':
        return files.remove(path) != null;
      case 'write':
        if (path == refused) throw PlatformException(code: 'write-failed');
        final contents = (call.arguments as Map)['contents'] as String;
        final left = path == dieIn ? contents.length ~/ 2 : bytesLeft;
        if (left != null && left < contents.length) {
          files[path] = contents.substring(0, left);
          dead = path != dieIn;
          throw PlatformException(code: 'write-failed');
        }
        files[path] = contents;
        if (bytesLeft != null) bytesLeft = bytesLeft! - contents.length;
        return null;
    }
    throw MissingPluginException();
  }

  /// Out of battery: nothing answers any more, not even the clearing up.
  bool dead = false;
}

class _SizedFolder extends InMemoryPhotoFolder implements SizedPhotoFolder {
  /// What the folder says of every file: 0 for the truth.
  int? claims = 0;
  bool answers = true;
  int photoReads = 0;

  @override
  Future<Map<String, int?>?> photoFileSizes() async => !answers
      ? null
      : {
          for (final MapEntry(:key, :value) in photoFiles.entries)
            key: claims == 0 ? value.length : claims,
        };

  @override
  Future<String?> readPhotoFile(String fileName) {
    photoReads++;
    return super.readPhotoFile(fileName);
  }
}

class _Device {
  _Device(this.id)
    : db = AppDatabase.forTesting(NativeDatabase.memory()),
      photos = Directory.systemTemp.createTempSync('photos-$id'),
      index = PhotoContentIndex(store: MemoryPhotoHashStore());

  final String id;
  final AppDatabase db;
  final Directory photos;
  final PhotoContentIndex index;

  InventoryController get inventory =>
      InventoryController(db, 'household-1', photos: index);

  String picture(String name, List<int> bytes) =>
      (File(p.join(photos.path, '$name.jpg'))..writeAsBytesSync(bytes)).path;

  Future<void> close() async {
    await db.close();
    photos.deleteSync(recursive: true);
  }
}
