import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_encryption.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_key_store.dart';
import 'package:preppsuite_flutter/features/sharing/application/household_file.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'in_memory_sync_folder.dart';

/// Switching a folder over, and getting a second device into it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late InMemorySyncFolder folder;
  late FolderEncryption encryption;

  // Long enough to be accepted; the real work factors make each of these
  // calls cost about a second, so the suite stays deliberately small.
  const passphrase = 'einhaushaltmitvorrat';

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    folder = InMemorySyncFolder()
      ..householdFile = HouseholdFile(
        householdId: 'h1',
        name: 'Zuhause',
        countryCode: 'DE',
        createdAt: DateTime.utc(2026, 1, 1),
      ).encode();
    encryption = FolderEncryption(folder: folder);
  });

  test('forgetting a key preserves the encryption requirement', () async {
    const store = FolderKeyStore();
    final key = await deriveFolderKey('test-key', VaultParameters.testing);
    await store.write('h1', key);
    await store.clear('h1');
    expect(await store.read('h1'), isNull);
    expect(await store.requiresEncryption('h1'), isTrue);
    expect(await store.requiresEncryption('other'), isFalse);
    expect(
      await encryption.enable(householdId: 'h1', passphrase: passphrase),
      isNotNull,
    );
    expect(await encryption.isEncrypted(), isFalse);
  });

  test('version 2 without vault cannot be treated as plaintext', () {
    expect(
      HouseholdFile.decode(
        folder.householdFile!.replaceFirst('"version": 1', '"version": 2'),
      ),
      isNull,
    );
  });

  test('a plain folder stays at version 1', () {
    // The asymmetry that keeps a household working while one member
    // updates: an older app must not be locked out of a folder that has
    // nothing new in it.
    expect(folder.householdFile, contains('"version": 1'));
  });

  test('turning it on marks the folder and keeps a key here', () async {
    final error = await encryption.enable(
      householdId: 'h1',
      passphrase: passphrase,
    );

    expect(error, isNull);
    expect(await encryption.isEncrypted(), isTrue);
    // Version 2 now, so an app that predates encryption refuses the
    // folder loudly instead of silently skipping every file in it.
    expect(folder.householdFile, contains('"version": 2'));
    expect(await const FolderKeyStore().read('h1'), isNotNull);
  });

  test('the passphrase itself never reaches the folder', () async {
    await encryption.enable(householdId: 'h1', passphrase: passphrase);

    expect(folder.householdFile!.contains(passphrase), isFalse);
  });

  // The name stood in plain text beside the sealed files (#342).
  test('the household\'s name is sealed with it', () async {
    await encryption.enable(householdId: 'h1', passphrase: passphrase);

    expect(folder.householdFile, isNot(contains('Zuhause')));
    final stored = HouseholdFile.decode(folder.householdFile!)!;
    expect(stored.nameIsSealed, isTrue);
    expect(
      await stored.nameWith(await const FolderKeyStore().read('h1')),
      'Zuhause',
    );
  });

  test('a short passphrase is refused and changes nothing', () async {
    final error = await encryption.enable(
      householdId: 'h1',
      passphrase: 'kurz',
    );

    expect(error, FolderEncryptionError.tooShort);
    expect(await encryption.isEncrypted(), isFalse);
    expect(await const FolderKeyStore().read('h1'), isNull);
  });

  test('turning it on twice is refused', () async {
    // It would strand every device holding the current key, and there is
    // no way to tell them apart from a device that never had one.
    await encryption.enable(householdId: 'h1', passphrase: passphrase);

    expect(
      await encryption.enable(householdId: 'h1', passphrase: passphrase),
      FolderEncryptionError.alreadyEncrypted,
    );
  });

  test('an empty folder cannot be switched over', () async {
    folder.householdFile = null;

    expect(
      await encryption.enable(householdId: 'h1', passphrase: passphrase),
      FolderEncryptionError.noFolder,
    );
  });

  group('founding an empty folder sealed (#214)', () {
    // A household that has been shared encrypted may not found a folder
    // in the clear, and before #214 it could not found one at all.
    final identity = HouseholdFile(
      householdId: 'h1',
      name: 'Zuhause',
      countryCode: 'DE',
      createdAt: DateTime.utc(2026, 1, 1),
    );

    setUp(() => folder.householdFile = null);

    test('seals it, and a second device gets in with the words', () async {
      expect(
        await encryption.found(identity: identity, passphrase: passphrase),
        isNull,
      );
      expect(folder.householdFile, contains('"version": 2'));
      expect(folder.householdFile, isNot(contains(passphrase)));
      // The name sealed as well (#342).
      expect(folder.householdFile, isNot(contains('Zuhause')));
      final first = await const FolderKeyStore().read('h1');

      SharedPreferences.setMockInitialValues({});
      expect(
        await encryption.unlock(householdId: 'h1', passphrase: passphrase),
        isNull,
      );
      expect((await const FolderKeyStore().read('h1'))!.bytes, first!.bytes);
    });

    test('writes over nobody who founded it in the meantime', () async {
      folder.householdFile = identity.encode();

      expect(
        await encryption.found(identity: identity, passphrase: passphrase),
        FolderEncryptionError.failed,
      );
      expect(folder.householdFile, contains('"version": 1'));
    });

    test('refuses a short password and writes nothing', () async {
      expect(
        await encryption.found(identity: identity, passphrase: 'kurz'),
        FolderEncryptionError.tooShort,
      );
      expect(folder.householdFile, isNull);
    });
  });

  group('a switch whose household.json could not be written', () {
    // The key is stored first, on purpose. A write that then failed used
    // to leave it there over a plain folder: every sync stopped with
    // `encryptionChanged`, and every new attempt was refused.
    test('is taken back, and can be tried again', () async {
      final failing = _FailingFolder(folder, landed: false);
      final error = await FolderEncryption(
        folder: failing,
      ).enable(householdId: 'h1', passphrase: passphrase);

      expect(error, FolderEncryptionError.failed);
      expect(await const FolderKeyStore().read('h1'), isNull);
      expect(await const FolderKeyStore().requiresEncryption('h1'), isFalse);

      expect(
        await encryption.enable(householdId: 'h1', passphrase: passphrase),
        isNull,
      );
      expect(await encryption.isEncrypted(), isTrue);
    });

    test('keeps the key when the sealed file landed after all', () async {
      // A write can fail after its bytes arrived. Dropping the key then
      // would make this the folder nobody can open.
      final failing = _FailingFolder(folder, landed: true);
      await FolderEncryption(
        folder: failing,
      ).enable(householdId: 'h1', passphrase: passphrase);

      expect(await encryption.isEncrypted(), isTrue);
      expect(await const FolderKeyStore().read('h1'), isNotNull);
    });
  });

  group('a second device', () {
    setUp(() async {
      await encryption.enable(householdId: 'h1', passphrase: passphrase);
      // A device that has the folder but not the key yet.
      SharedPreferences.setMockInitialValues({});
    });

    test('gets in with the right passphrase', () async {
      final error = await encryption.unlock(
        householdId: 'h1',
        passphrase: passphrase,
      );

      expect(error, isNull);
      expect(await const FolderKeyStore().read('h1'), isNotNull);
    });

    test('derives the same key the first device has', () async {
      // The whole premise of one shared passphrase: two devices must
      // arrive at identical bytes from the same words and the folder's
      // own salt, or neither can read the other's file.
      await encryption.unlock(householdId: 'h1', passphrase: passphrase);
      final second = await const FolderKeyStore().read('h1');

      final stored = HouseholdFile.decode(folder.householdFile!)!;
      final derived = await deriveFolderKey(passphrase, stored.vault!);

      expect(second!.bytes, derived.bytes);
    });

    test('is turned away by the wrong passphrase and keeps no key', () async {
      final error = await encryption.unlock(
        householdId: 'h1',
        passphrase: 'ganzetwasanderes',
      );

      expect(error, FolderEncryptionError.wrongPassphrase);
      expect(await const FolderKeyStore().read('h1'), isNull);
    });
  });
}

/// Fails writing `household.json`, with or without the bytes landing.
class _FailingFolder extends InMemorySyncFolder {
  _FailingFolder(InMemorySyncFolder source, {required this.landed}) {
    householdFile = source.householdFile;
    _source = source;
  }

  final bool landed;
  late final InMemorySyncFolder _source;

  @override
  Future<void> writeHouseholdFile(String contents) async {
    if (landed) _source.householdFile = householdFile = contents;
    throw const FileSystemException('the disk is full');
  }
}
