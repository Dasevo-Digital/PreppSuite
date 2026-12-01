import 'dart:io';
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'package:preppsuite_flutter/core/local_database_encryption.dart';
import 'package:preppsuite_flutter/core/portable_data.dart';
import 'package:preppsuite_flutter/core/private_preferences.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';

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

class _NoKeyStorage implements LocalDatabaseKeyStorage {
  @override
  Future<void> delete(String key) async => throw StateError('no key store');

  @override
  Future<String?> read(String key) async => throw StateError('no key store');

  @override
  Future<void> write(String key, String value) async =>
      throw StateError('no key store');
}

class _DelayedPreferences extends InMemorySharedPreferencesStore {
  _DelayedPreferences() : super.withData({'flutter.sample': 'old'});
  final started = Completer<void>();
  final release = Completer<void>();
  bool first = true;
  @override
  Future<bool> setValue(String type, String key, Object value) async {
    if (first && key == 'flutter.sample') {
      first = false;
      started.complete();
      await release.future;
    }
    return super.setValue(type, key, value);
  }
}

void main() {
  late Directory directory;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    directory = await Directory.systemTemp.createTemp('preppsuite-private-');
    SharedPreferences.setMockInitialValues({});
    PrivatePreferences.forgetDerivedKey();
  });

  tearDown(() async {
    resetPortableData();
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  Future<LocalDatabaseEncryption> withKey() async {
    final encryption = LocalDatabaseEncryption(storage: _MemoryKeyStorage());
    await encryption.initialize(directory: directory);
    return encryption;
  }

  Future<String?> raw(String key) async =>
      (await SharedPreferences.getInstance()).getString(key);

  test('a stored value is not readable in the preferences file', () async {
    final store = PrivatePreferences(await withKey());

    await store.setString('warningRegion', '05334');

    expect(await raw('warningRegion'), isNot('05334'));
    expect(readEnvelope((await raw('warningRegion'))!), isNotNull);
    expect(await store.getString('warningRegion'), '05334');
  }, skip: _skip);

  test('a value from an older version still reads', () async {
    SharedPreferences.setMockInitialValues({'warningRegion': '05334'});
    final store = PrivatePreferences(await withKey());

    expect(await store.getString('warningRegion'), '05334');
  }, skip: _skip);

  test('and is put away properly on the way out', () async {
    // No migration step to run and none to interrupt: reading it once is
    // what moves it.
    SharedPreferences.setMockInitialValues({'warningRegion': '05334'});
    final store = PrivatePreferences(await withKey());

    await store.getString('warningRegion');

    expect(readEnvelope((await raw('warningRegion'))!), isNotNull);
    expect(await store.getString('warningRegion'), '05334');
  }, skip: _skip);

  test(
    'a migrated read cannot undo a concurrent deletion after reload',
    () async {
      SharedPreferences.setMockInitialValues({'sample': 'old'});
      final store = PrivatePreferences(await withKey());
      final reading = store.getString('sample');
      await store.remove('sample');
      await reading;
      await (await SharedPreferences.getInstance()).reload();
      expect(await store.getString('sample'), isNull);
    },
    skip: _skip,
  );

  test('a legacy list migration cannot recreate a removed list', () async {
    SharedPreferences.setMockInitialValues({
      'sample': <String>['old'],
    });
    final store = PrivatePreferences(await withKey());
    final reading = store.getStringList('sample');
    await store.remove('sample');
    await reading;
    expect(await store.getStringList('sample'), isNull);
  }, skip: _skip);

  test(
    'slow migration preserves a later edit and does not block another key',
    () async {
      SharedPreferences.setMockInitialValues({'sample': 'old'});
      final backend = _DelayedPreferences();
      SharedPreferencesStorePlatform.instance = backend;
      final store = PrivatePreferences(await withKey());
      final reading = store.getString('sample');
      await backend.started.future;
      final writing = store.setString('sample', 'new');
      await store.setString('other', 'independent');
      backend.release.complete();
      await reading;
      await writing;
      await (await SharedPreferences.getInstance()).reload();
      expect(await store.getString('sample'), 'new');
      expect(await store.getString('other'), 'independent');
    },
    skip: _skip,
  );

  test('a device without a key store keeps storing as before', () async {
    final encryption = LocalDatabaseEncryption(storage: _NoKeyStorage());
    await encryption.initializeOrMarkUnavailable(directory: directory);
    final store = PrivatePreferences(encryption);

    await store.setString('warningRegion', '05334');

    // Plainly, exactly as yesterday. Refusing to remember somebody's
    // region because the keyring is missing would be the worse answer.
    expect(await raw('warningRegion'), '05334');
    expect(await store.getString('warningRegion'), '05334');
  });

  test('another installation cannot read it', () async {
    final store = PrivatePreferences(await withKey());
    await store.setString('warningRegion', '05334');
    final envelope = await raw('warningRegion');

    PrivatePreferences.forgetDerivedKey();
    final other = await Directory.systemTemp.createTemp('preppsuite-other-');
    final stranger = LocalDatabaseEncryption(storage: _MemoryKeyStorage());
    await stranger.initialize(directory: other);
    SharedPreferences.setMockInitialValues({'warningRegion': envelope!});

    expect(await PrivatePreferences(stranger).getString('warningRegion'), null);
    await other.delete(recursive: true);
  }, skip: _skip);

  test('the key is derived, not the data key itself', () async {
    // One secret, two uses. A key that opens the databases must not also
    // be the key to the values beside them.
    final encryption = await withKey();
    final store = PrivatePreferences(encryption);
    await store.setString('warningRegion', '05334');

    final asDataKey = FolderKey(encryption.dataKeyBytes!);
    expect(
      await decryptFromFolder((await raw('warningRegion'))!, asDataKey),
      isNull,
    );
  }, skip: _skip);

  test('a carried folder is never sealed with this machine key', () async {
    // The folder is meant to be opened on the next computer, and the key
    // stays in this one's keychain. Sealing it here would lose the
    // household at exactly the moment the stick is plugged in elsewhere.
    final encryption = await withKey();
    await startPortableData(
      environment: {'PREPPSUITE_DATA': directory.path},
      executablePath: '${directory.path}/PreppSuite',
    );
    expect(portableLocation.isPortable, isTrue);

    await PrivatePreferences(encryption).setString('warningRegion', '05334');

    expect(await raw('warningRegion'), '05334');
  }, skip: _skip);

  test('a value sealed into a carried folder opens here and is kept plain '
      '(#392)', () async {
    // 3.0.3 copied the installation's sealed settings into the folder it
    // took the household over to. On the computer whose key sealed them
    // they open, and the folder keeps them plain from then on.
    final encryption = await withKey();
    await PrivatePreferences(encryption).setString('warningRegion', '05334');
    final envelope = (await raw('warningRegion'))!;
    expect(readEnvelope(envelope), isNotNull);

    SharedPreferences.setMockInitialValues({});
    await startPortableData(
      environment: {'PREPPSUITE_DATA': directory.path},
      executablePath: '${directory.path}/PreppSuite',
    );
    await (await SharedPreferences.getInstance()).setString(
      'warningRegion',
      envelope,
    );

    expect(
      await PrivatePreferences(encryption).getString('warningRegion'),
      '05334',
    );
    expect(await raw('warningRegion'), '05334');
  }, skip: _skip);

  group('a number, such as a coordinate (#342)', () {
    test('is sealed and reads back as the same number', () async {
      final store = PrivatePreferences(await withKey());

      await store.setDouble('latitude', 52.268912345678);

      final stored = (await SharedPreferences.getInstance()).get('latitude');
      expect(stored, isA<String>());
      expect(readEnvelope(stored! as String), isNotNull);
      expect(stored, isNot(contains('52.26')));
      expect(await store.getDouble('latitude'), 52.268912345678);
    }, skip: _skip);

    test('kept as a plain double before is sealed as it is read', () async {
      SharedPreferences.setMockInitialValues({'latitude': 52.27});
      final store = PrivatePreferences(await withKey());

      expect(await store.getDouble('latitude'), 52.27);

      final stored = (await SharedPreferences.getInstance()).get('latitude');
      expect(readEnvelope(stored! as String), isNotNull);
      expect(await store.getDouble('latitude'), 52.27);
    }, skip: _skip);

    test('is a plain double without a key, as it always was', () async {
      const store = PrivatePreferences();

      await store.setDouble('latitude', 52.27);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getDouble('latitude'), 52.27);
      expect(await store.getDouble('latitude'), 52.27);
    });

    test('is never sealed in a carried folder, and one sealed into it is '
        'kept plain from then on (#392)', () async {
      final encryption = await withKey();
      await PrivatePreferences(encryption).setDouble('latitude', 52.27);
      final envelope = (await raw('latitude'))!;
      expect(readEnvelope(envelope), isNotNull);

      SharedPreferences.setMockInitialValues({});
      await startPortableData(
        environment: {'PREPPSUITE_DATA': directory.path},
        executablePath: '${directory.path}/PreppSuite',
      );
      final store = PrivatePreferences(encryption);
      await store.setDouble('longitude', 10.52);
      await (await SharedPreferences.getInstance()).setString(
        'latitude',
        envelope,
      );

      expect(await store.getDouble('latitude'), 52.27);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('latitude'), '52.27');
      expect(prefs.getDouble('longitude'), 10.52);
      expect(await store.getDouble('longitude'), 10.52);
    }, skip: _skip);

    test('a received number is refused if this device changed it', () async {
      final store = PrivatePreferences(await withKey());
      await store.setDouble('latitude', 52.27);
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.get('latitude');

      await store.setDouble('latitude', 53.55);
      expect(
        await store.compareAndSetDouble(
          'latitude',
          expectedStored: token,
          value: 48.14,
          preferences: prefs,
        ),
        isFalse,
      );
      expect(await store.getDouble('latitude'), 53.55);

      expect(
        await store.compareAndSetDouble(
          'latitude',
          expectedStored: prefs.get('latitude'),
          value: 48.14,
          preferences: prefs,
        ),
        isTrue,
      );
      expect(readEnvelope(prefs.getString('latitude')!), isNotNull);
      expect(await store.getDouble('latitude'), 48.14);
    }, skip: _skip);
  });

  test(
    'an installation\'s value opens under its key, for the takeover',
    () async {
      final encryption = await withKey();
      await PrivatePreferences(encryption).setString('warningRegion', '05334');
      final envelope = (await raw('warningRegion'))!;

      expect(
        await PrivatePreferences.openWith(envelope, encryption.dataKeyBytes!),
        '05334',
      );
      expect(
        await PrivatePreferences.openWith('plain', encryption.dataKeyBytes!),
        'plain',
      );
      final other = Uint8List(32);
      expect(await PrivatePreferences.openWith(envelope, other), isNull);
    },
    skip: _skip,
  );
}

/// Without a cipher the installation never reaches encrypted mode and
/// there is no data key to derive from.
final _skip = LocalDatabaseEncryption.cipherAvailable
    ? null
    : 'The SQLite library in this build has no cipher.';
