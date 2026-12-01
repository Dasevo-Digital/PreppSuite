import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:preppsuite_flutter/core/local_database_encryption.dart';
import 'package:preppsuite_flutter/core/private_preferences.dart';
import 'package:preppsuite_flutter/features/home/application/nearby_emergency_contacts.dart';
import 'package:preppsuite_flutter/features/maps/application/personal_place.dart';
import 'package:preppsuite_flutter/features/preparedness/application/preparedness_hub_store.dart';
import 'package:preppsuite_flutter/features/sharing/application/carried_settings.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_key_store.dart';
import 'package:preppsuite_flutter/features/shelters/application/geo_bounds.dart';
import 'package:preppsuite_flutter/features/shelters/application/shelter_cache.dart';
import 'package:preppsuite_flutter/features/shelters/application/shelter_classification.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_store.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:preppsuite_flutter/model/household_profile_store.dart';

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

/// What the stores actually leave on the disk.
///
/// The container is tested on its own elsewhere. This asks the other
/// question, the one that decides whether any of it matters: does the code
/// that keeps the household's private values go through it.
void main() {
  late Directory directory;
  late LocalDatabaseEncryption original;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    directory = await Directory.systemTemp.createTemp('preppsuite-stores-');
    SharedPreferences.setMockInitialValues({});
    PrivatePreferences.forgetDerivedKey();

    original = LocalDatabaseEncryption.instance;
    final encryption = LocalDatabaseEncryption(storage: _MemoryKeyStorage());
    await encryption.initialize(directory: directory);
    LocalDatabaseEncryption.instance = encryption;
  });

  tearDown(() async {
    LocalDatabaseEncryption.instance = original;
    PrivatePreferences.forgetDerivedKey();
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  Future<void> expectSealed(String key, {required String clear}) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(key);
    expect(stored, isNotNull, reason: '$key was not written at all');
    expect(
      readEnvelope(stored!),
      isNotNull,
      reason: '$key is lying in the preferences file as it was',
    );
    expect(stored, isNot(contains(clear)));
  }

  test('the key to the shared folder', () async {
    // The one that used to be plain text on the argument that the
    // database beside it was plain too.
    await const FolderKeyStore().write('h1', FolderKey.decode(_aKey)!);

    await expectSealed('folderKey.h1', clear: _aKey);
    expect((await const FolderKeyStore().read('h1'))!.encode(), _aKey);
  }, skip: _skip);

  test('who lives here', () async {
    await const HouseholdProfileStore().save(
      const HouseholdProfile(
        id: 'h1',
        name: 'Familie Günther',
        countryCode: 'DE',
        personCount: 2,
      ),
    );

    await expectSealed('householdProfile', clear: 'Günther');
    expect(
      (await const HouseholdProfileStore().load())!.name,
      'Familie Günther',
    );
  }, skip: _skip);

  test('where they live', () async {
    await const WarningRegionStore().save(
      const WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '053340000000',
      ),
    );

    await expectSealed('warningRegionKey', clear: '053340000000');
    expect(
      (await const WarningRegionStore().load())!.ownRegionKey,
      '053340000000',
    );
  }, skip: _skip);

  test('the places they marked', () async {
    await const PersonalPlaceStore().save([
      PersonalPlace(
        id: 'p1',
        label: 'Mutter',
        latitude: 52.1,
        longitude: 10.5,
      ),
    ]);

    await expectSealed('personalMapPlaces.v1', clear: 'Mutter');
    expect((await const PersonalPlaceStore().load()).single.label, 'Mutter');
  }, skip: _skip);

  test('the crisis plan', () async {
    await const PreparednessHubStore().save(
      const PreparednessHubData(
        communication: PlanNote(text: 'Treffpunkt bei der alten Eiche'),
      ),
    );

    await expectSealed('preparednessHubV1', clear: 'Eiche');
    expect(
      (await const PreparednessHubStore().load()).communication.text,
      'Treffpunkt bei der alten Eiche',
    );
  }, skip: _skip);

  group('who is near at hand (#342)', () {
    // Names, numbers, addresses and coordinates lay in the preferences
    // file as they were typed.
    const contact = NearbyEmergencyContact(
      id: 'c1',
      name: 'Nachbarin Ella',
      phone: '0531 111111',
      address: 'Hauptstrasse 4',
      coordinates: '52.2689, 10.5268',
    );

    test('is sealed as it is written', () async {
      const store = NearbyEmergencyContactStore();
      await store.update((current) => [...current, contact]);

      await expectSealed('nearbyEmergencyContacts', clear: 'Nachbarin Ella');
      final stored = (await SharedPreferences.getInstance()).getString(
        'nearbyEmergencyContacts',
      )!;
      expect(stored, isNot(contains('52.2689')));
      expect(stored, isNot(contains('0531')));
      expect((await store.load()).single.address, 'Hauptstrasse 4');
    }, skip: _skip);

    test('and a list from before is sealed when it is read', () async {
      SharedPreferences.setMockInitialValues({
        'nearbyEmergencyContacts':
            '[{"id":"c1","name":"Nachbarin Ella","phone":"0531 111111",'
            '"address":"Hauptstrasse 4","coordinates":"52.2689, 10.5268"}]',
      });

      final contacts = await const NearbyEmergencyContactStore().load();

      expect(contacts.single.coordinates, '52.2689, 10.5268');
      await expectSealed('nearbyEmergencyContacts', clear: 'Hauptstrasse');
    }, skip: _skip);
  });

  test('where they looked for shelter (#342)', () async {
    const bounds = GeoBoundingBox(
      west: 10.50,
      south: 52.20,
      east: 10.60,
      north: 52.30,
    );
    await const ShelterCache().save(bounds, const [
      ClassifiedShelter(
        id: 'osm:42',
        name: 'Testschutzraum',
        lat: 52.25,
        lon: 10.55,
        confidence: ShelterConfidence.yellow,
        sourceLabel: 'OpenStreetMap',
      ),
    ]);

    await expectSealed('shelterCache.v3', clear: 'Testschutzraum');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('shelterCache.v3'), isNot(contains('52.2')));
    expect(prefs.getKeys().where((key) => key.contains('52.2')), isEmpty);
    expect(
      (await const ShelterCache().load(bounds))!.shelters.single.name,
      'Testschutzraum',
    );
  }, skip: _skip);

  test('a handover carries the value, not this device envelope', () async {
    // The far side has a different key. Carrying the envelope would hand
    // it something it can make nothing of -- and the journey is encrypted
    // on its own account, whichever road it takes.
    await const PreparednessHubStore().save(
      const PreparednessHubData(
        communication: PlanNote(text: 'Treffpunkt bei der alten Eiche'),
      ),
    );

    await const PrivatePreferences().setString(
      'checkInContacts.v1',
      'shared-contact-fixture',
    );
    final carried = await readCarriedSettings();
    expect(carried['checkInContacts.v1'], 'shared-contact-fixture');
    expect(carried, isNot(contains('preparednessHubV1')));
    expect(
      (await readBackupHousehold()).settings['preparednessHubV1'],
      contains('Eiche'),
    );
  }, skip: _skip);
}

const _aKey = 'bxTPeHfz7tHvVJFM5wTSTOdPLXFGUVxJ4A5vXDYKNfg=';

final _skip = LocalDatabaseEncryption.cipherAvailable
    ? null
    : 'The SQLite library in this build has no cipher.';
