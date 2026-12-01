import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/local_database_encryption.dart';
import 'package:preppsuite_flutter/core/photo_vault.dart';
import 'package:preppsuite_flutter/core/portable_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryKeyStorage implements LocalDatabaseKeyStorage {
  final values = <String, String>{};

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

/// The pictures beside the encrypted databases.
///
/// The possessions list photographs valuables with their serial numbers;
/// a copied data folder handed those over in the clear while the database
/// next to them gave away nothing.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late LocalDatabaseEncryption original;
  late LocalDatabaseEncryption encryption;

  // The start of a JPEG and something after it.
  final picture = Uint8List.fromList([
    0xff, 0xd8, 0xff, 0xe0, //
    ...List.generate(4096, (i) => i % 251),
  ]);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PhotoVault.forgetDerivedKey();
    directory = await Directory.systemTemp.createTemp('preppsuite-vault-');
    original = LocalDatabaseEncryption.instance;
    encryption = LocalDatabaseEncryption(storage: _MemoryKeyStorage());
    await encryption.initialize(directory: directory);
    LocalDatabaseEncryption.instance = encryption;
  });

  tearDown(() async {
    LocalDatabaseEncryption.instance = original;
    PhotoVault.forgetDerivedKey();
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  File file(String name) => File('${directory.path}/$name');

  test('what is written is sealed, and reads back as it went in', () async {
    final target = file('photo.jpg');

    await const PhotoVault().write(target, picture);

    final stored = target.readAsBytesSync();
    expect(PhotoVault.isSealed(stored), isTrue);
    expect(stored.sublist(0, 4), isNot([0xff, 0xd8, 0xff, 0xe0]));
    expect(await const PhotoVault().read(target), picture);
  });

  test('a plain picture is read as it is, and sealed by the read', () async {
    final target = file('old.jpg')..writeAsBytesSync(picture);

    expect(await const PhotoVault().read(target), picture);

    expect(PhotoVault.isSealed(target.readAsBytesSync()), isTrue);
    expect(await const PhotoVault().read(target), picture);
  });

  test('the start-up sweep seals what nobody opened', () async {
    file('a.jpg').writeAsBytesSync(picture);
    file('b.jpg').writeAsBytesSync(picture);
    await const PhotoVault().write(file('c.jpg'), picture);

    expect(await const PhotoVault().sealDirectory(directory), 2);

    for (final name in ['a.jpg', 'b.jpg', 'c.jpg']) {
      expect(PhotoVault.isSealed(file(name).readAsBytesSync()), isTrue);
    }
    expect(
      directory.listSync().where((e) => e.path.endsWith('.tmp')),
      isEmpty,
    );
  });

  test('the sweep leaves a sealed picture as it is', () async {
    final target = file('sealed.jpg');
    await const PhotoVault().write(target, picture);
    final before = target.readAsBytesSync();

    expect(await const PhotoVault().sealDirectory(directory), 0);

    expect(target.readAsBytesSync(), before);
  });

  test('the sweep seals a file too short to hold a seal', () async {
    final target = file('tiny.jpg')..writeAsBytesSync([1, 2, 3]);

    expect(await const PhotoVault().sealDirectory(directory), 1);

    expect(PhotoVault.isSealed(target.readAsBytesSync()), isTrue);
    expect(await const PhotoVault().read(target), [1, 2, 3]);
  });

  test('another installation\'s key opens nothing', () async {
    final target = file('photo.jpg');
    await const PhotoVault().write(target, picture);

    final other = LocalDatabaseEncryption(storage: _MemoryKeyStorage());
    final otherDirectory = await Directory.systemTemp.createTemp('vault-b-');
    addTearDown(() => otherDirectory.delete(recursive: true));
    await other.initialize(directory: otherDirectory);
    PhotoVault.forgetDerivedKey();

    expect(await PhotoVault(other).read(target), isNull);
  });

  test('a missing picture is null, not an error', () async {
    expect(await const PhotoVault().read(file('nothing.jpg')), isNull);
  });

  // Whether a picture opens here, without opening all of it where the
  // first block says enough: "there is a file" was the answer before, and
  // a picture sealed under a key lost before "Neu einrichten" counted as
  // held for ever (#315).
  group('opens', () {
    test('a picture sealed here, and a plain one', () async {
      await const PhotoVault().write(file('sealed.jpg'), picture);
      file('plain.jpg').writeAsBytesSync(picture);

      expect(await const PhotoVault().opens(file('sealed.jpg')), isTrue);
      expect(await const PhotoVault().opens(file('plain.jpg')), isTrue);
      expect(await const PhotoVault().opens(file('nothing.jpg')), isFalse);
    });

    test('not one sealed under another key', () async {
      final other = LocalDatabaseEncryption(storage: _MemoryKeyStorage());
      final otherDirectory = await Directory.systemTemp.createTemp('vault-b-');
      addTearDown(() => otherDirectory.delete(recursive: true));
      await other.initialize(directory: otherDirectory);
      await PhotoVault(other).write(file('theirs.jpg'), picture);
      PhotoVault.forgetDerivedKey();

      expect(await const PhotoVault().opens(file('theirs.jpg')), isFalse);
    });

    test(
      'decides by the first block where that begins like a picture',
      () async {
        // Damage past the first block is what only the whole read sees;
        // that it goes unseen here shows the first block decided.
        final target = file('damaged.jpg');
        await const PhotoVault().write(target, picture);
        final bytes = target.readAsBytesSync();
        bytes[bytes.length - 20] ^= 0xff;
        target.writeAsBytesSync(bytes);

        expect(await const PhotoVault().read(target), isNull);
        expect(await const PhotoVault().opens(target), isTrue);
      },
    );

    test('opens the whole file where the first block says nothing', () async {
      final notAPicture = Uint8List.fromList(List.generate(64, (i) => i));
      await const PhotoVault().write(file('other.bin'), notAPicture);

      expect(await const PhotoVault().opens(file('other.bin')), isTrue);
    });
  });

  group('in a carried folder (#392)', () {
    Future<void> carry() async {
      await startPortableData(
        environment: {'PREPPSUITE_DATA': directory.path},
        executablePath: '${directory.path}/PreppSuite',
      );
      addTearDown(resetPortableData);
    }

    test('a new picture is written plain', () async {
      await carry();
      final target = file('new.jpg');

      await const PhotoVault().write(target, picture);

      expect(target.readAsBytesSync(), picture);
    });

    test('a picture sealed here by 3.0.3 opens and is kept plain', () async {
      final opened = file('opened.jpg');
      final swept = file('swept.jpg');
      await const PhotoVault().write(opened, picture);
      await const PhotoVault().write(swept, picture);
      await carry();

      expect(await const PhotoVault().read(opened), picture);
      expect(PhotoVault.isSealed(opened.readAsBytesSync()), isFalse);

      expect(await const PhotoVault().sealDirectory(directory), 1);
      expect(swept.readAsBytesSync(), picture);
    });

    test(
      'opens an installation\'s picture under its key, for the takeover',
      () async {
        final sealed = file('sealed.jpg');
        await const PhotoVault().write(sealed, picture);
        final stored = sealed.readAsBytesSync();

        expect(
          await PhotoVault.openWith(stored, encryption.dataKeyBytes!),
          picture,
        );
        expect(
          await PhotoVault.openWith(picture, encryption.dataKeyBytes!),
          picture,
        );
        expect(await PhotoVault.openWith(stored, Uint8List(32)), isNull);
      },
    );
  });
}
