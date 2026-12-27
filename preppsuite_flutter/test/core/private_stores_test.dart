import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:preppsuite_flutter/core/local_database_encryption.dart';
import 'package:preppsuite_flutter/core/private_preferences.dart';
import 'package:preppsuite_flutter/features/daylight/application/daylight_store.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_devices.dart';
import 'package:preppsuite_flutter/features/home/application/nearby_emergency_contacts.dart';
import 'package:preppsuite_flutter/features/maps/application/personal_place.dart';
import 'package:preppsuite_flutter/features/preparedness/application/preparedness_hub_store.dart';
import 'package:preppsuite_flutter/features/sharing/application/carried_settings.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_key_store.dart';
import 'package:preppsuite_flutter/features/sharing/application/settings_sync_store.dart';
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

  // Sealed again it is another value, and where the settings are one file
  // each of the three was a write of all of it, every quarter of an hour
  // (#514).
  test('the same regions again are not written again', () async {
    const store = WarningRegionStore();
    const keys = [
      'warningCountryCode',
      'warningRegionKey',
      'warningExtraRegions',
    ];
    Future<List<String?>> stored() async {
      final prefs = await SharedPreferences.getInstance();
      return [for (final key in keys) prefs.getString(key)];
    }

    WarningRegionFilter filter({
      String? region = '053340000000',
      String? label = 'Oma',
    }) => WarningRegionFilter(
      countryCode: 'DE',
      ownRegionKey: region,
      extraRegions: [
        WarningRegion(
          kind: WarningRegionKind.kreis,
          value: '09162',
          label: label,
        ),
      ],
    );

    await store.save(filter());
    final first = await stored();
    expect(first, everyElement(isNotNull));
    await store.save(filter());
    expect(await stored(), first);

    // Another region is written, and so is another name for a place, which
    // the filter's own `==` leaves out.
    await store.save(filter(region: '03101'));
    expect(await stored(), isNot(first));
    expect((await store.load())!.ownRegionKey, '03101');
    await store.save(filter(region: '03101', label: 'Tante'));
    expect((await store.load())!.extraRegions.single.label, 'Tante');

    // And no region is a change like any other, then nothing again.
    await store.save(filter(region: null));
    expect((await store.load())!.ownRegionKey, isNull);
    final without = await stored();
    await store.save(filter(region: ''));
    expect(await stored(), without);
  }, skip: _skip);

  test('regions that cannot be opened are written anew', () async {
    const store = WarningRegionStore();
    const filter = WarningRegionFilter(
      countryCode: 'DE',
      ownRegionKey: '03101',
    );
    await store.save(filter);

    final prefs = await SharedPreferences.getInstance();
    final sealed = prefs.getString('warningRegionKey')!;
    await prefs.setString(
      'warningRegionKey',
      await encryptForFolder('03101', FolderKey.decode(_aKey)!),
    );
    expect((await store.load())!.ownRegionKey, isNull);

    await store.save(filter);

    expect((await store.load())!.ownRegionKey, '03101');
    expect(prefs.getString('warningRegionKey'), isNot(sealed));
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

    test('and so are the devices of the blackout clock (#488)', () async {
      const store = OutageDeviceStore();
      await store.put(
        const OutageDevice(
          id: 'g1',
          label: 'Kasten im Flur',
          runtime: Duration(hours: 8),
        ),
      );
      await expectSealed(OutageDeviceStore.key, clear: 'Kasten');
      expect((await store.load()).single.label, 'Kasten im Flur');
    }, skip: _skip);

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

  group('where the sun is worked out for (#342)', () {
    // Usually home, often from the position fix itself, and kept as plain
    // doubles beside the encrypted database.
    test('is sealed as it is written', () async {
      await const DaylightStore().save(
        const DaylightPlace(latitude: 52.2689, longitude: 10.5268, name: 'Oma'),
      );

      await expectSealed('daylightLatitude', clear: '52.26');
      await expectSealed('daylightLongitude', clear: '10.52');
      await expectSealed('daylightPlaceName', clear: 'Oma');
      final place = (await const DaylightStore().load())!;
      expect(place.latitude, 52.2689);
      expect(place.longitude, 10.5268);
      expect(place.name, 'Oma');
    }, skip: _skip);

    test('and a place from before is sealed when it is read', () async {
      SharedPreferences.setMockInitialValues({
        'daylightLatitude': 52.27,
        'daylightLongitude': 10.52,
        'daylightPlaceName': 'Hier',
      });

      final place = (await const DaylightStore().load())!;

      expect(place.latitude, 52.27);
      expect(place.longitude, 10.52);
      expect(place.name, 'Hier');
      await expectSealed('daylightLatitude', clear: '52.27');
      await expectSealed('daylightLongitude', clear: '10.52');
      await expectSealed('daylightPlaceName', clear: 'Hier');
    }, skip: _skip);

    test('still travels as numbers and a name, and arrives sealed', () async {
      await const DaylightStore().save(
        const DaylightPlace(latitude: 52.2689, longitude: 10.5268, name: 'Oma'),
      );

      // What goes to another device or into the backup is the value, as
      // older devices read it, not this device's envelope.
      final carried = await readCarriedSettings();
      expect(carried['daylightLatitude'], 52.2689);
      expect(carried['daylightLongitude'], 10.5268);
      expect(carried['daylightPlaceName'], 'Oma');
      expect(
        (await readBackupHousehold()).settings['daylightLatitude'],
        52.2689,
      );

      SharedPreferences.setMockInitialValues({});
      expect(
        await applyCarriedSettings({
          'daylightLatitude': 53.55,
          'daylightLongitude': 9.99,
          'daylightPlaceName': 'Hamburg',
        }),
        3,
      );
      await expectSealed('daylightLatitude', clear: '53.55');
      expect((await const DaylightStore().load())!.name, 'Hamburg');

      // And by the shared folder, which compares what is stored first.
      final prefs = await SharedPreferences.getInstance();
      await readSyncedSettings(preferences: prefs, now: DateTime.utc(2026, 12));
      expect(
        await applySyncedSettings(
          {'daylightLatitude': (value: 48.14, at: DateTime.utc(2026, 12, 2))},
          preferences: prefs,
          now: DateTime.utc(2026, 12, 3),
        ),
        1,
      );
      await expectSealed('daylightLatitude', clear: '48.14');
      expect((await const DaylightStore().load())!.latitude, 48.14);
    }, skip: _skip);
  });

  test('where they looked for shelter (#342)', () async {
    const bounds = GeoBoundingBox(
      west: 10.50,
      south: 52.20,
      east: 10.60,
      north: 52.30,
    );
    await const ShelterCache().save(
      bounds,
      overpass: const [
        ClassifiedShelter(
          id: 'osm:42',
          name: 'Testschutzraum',
          lat: 52.25,
          lon: 10.55,
          confidence: ShelterConfidence.yellow,
          sourceLabel: 'OpenStreetMap',
        ),
      ],
    );

    await expectSealed('shelterCache.v3', clear: 'Testschutzraum');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('shelterCache.v3'), isNot(contains('52.2')));
    expect(prefs.getKeys().where((key) => key.contains('52.2')), isEmpty);
    expect(
      (await const ShelterCache().load(bounds))!.overpass!.shelters.single.name,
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
