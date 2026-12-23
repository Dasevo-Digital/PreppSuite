import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/daylight/application/daylight_store.dart';
import 'package:preppsuite_flutter/features/sharing/application/carried_settings.dart';
import 'package:preppsuite_flutter/features/sharing/application/device_snapshot.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/sharing/application/household_file.dart';
import 'package:preppsuite_flutter/features/sharing/application/settings_sync_store.dart';
import 'package:preppsuite_flutter/features/sharing/application/shared_folder_sync_service.dart';
import 'package:preppsuite_flutter/features/sharing/application/snapshot_exchange.dart';
import 'package:preppsuite_flutter/features/warnings/application/heavy_rain_hazard.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations_de.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations_en.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations_es.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'in_memory_sync_folder.dart';

/// Exact places go through a sealed folder only (#498).
///
/// The app and its privacy notes said the heavy rain check stays on the
/// device, while its coordinates and the address typed in went into every
/// shared folder, in plain text where that folder is in the clear.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const householdId = 'household-1';
  const address = 'Musterstraße 7, Musterstadt';

  /// What must not be readable in a folder in the clear.
  const secrets = [
    '52.123456',
    '10.654321',
    'Musterstra',
    '48.765432',
    '9.123987',
    'Hof am Berg',
    'heavyRainHazard',
    'daylight',
  ];

  late InMemorySyncFolder folder;
  late FolderKey key;
  final parameters = VaultParameters.testing;

  setUpAll(() async {
    key = await deriveFolderKey('gemeinsames-kennwort', parameters);
  });

  HouseholdFile identity({String? check}) => HouseholdFile(
    householdId: householdId,
    name: 'Familie',
    countryCode: 'DE',
    createdAt: DateTime.utc(2026),
    vault: check == null ? null : parameters,
    check: check,
  );

  Future<HouseholdFile> sealedIdentity() async =>
      identity(check: await buildCheckValue(key));

  Future<void> seal() async =>
      folder.householdFile = (await sealedIdentity()).encode();

  setUp(
    () => folder = InMemorySyncFolder()..householdFile = identity().encode(),
  );

  _Device device(String id) {
    final made = _Device(id);
    addTearDown(made.db.close);
    return made;
  }

  Future<SharedFolderSyncResult> sync(
    _Device device, {
    bool republish = false,
  }) => device.run(() async {
    final sealed = HouseholdFile.decode(folder.householdFile!)!.isEncrypted;
    final result = await SharedFolderSyncService(
      database: device.db,
      folder: folder,
      deviceId: device.id,
      identity: sealed ? await sealedIdentity() : identity(),
      key: sealed ? key : null,
      republish: republish,
    ).sync();
    expect(result.error, isNull, reason: '${device.id} ran');
    return result;
  });

  HeavyRainHazard hazard({String place = address, int day = 1}) =>
      HeavyRainHazard(
        latitude: 52.123456,
        longitude: 10.654321,
        placeName: place,
        checkedAt: DateTime.utc(2026, 12, day),
        covered: true,
      );

  /// The heavy rain check, the daylight place, and a gauge beside them
  /// that travels everywhere.
  Future<void> setPlaces(_Device device) => device.run(() async {
    await const HeavyRainStore().save(hazard());
    await const DaylightStore().save(
      const DaylightPlace(
        latitude: 48.765432,
        longitude: 9.123987,
        name: 'Hof am Berg',
      ),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pegelStation', 'MAGDEBURG');
  });

  Future<String?> gauge(_Device device) => device.run(
    () async =>
        (await SharedPreferences.getInstance()).getString('pegelStation'),
  );

  Future<HeavyRainHazard?> check(_Device device) =>
      device.run(const HeavyRainStore().load);

  Future<DaylightPlace?> daylight(_Device device) =>
      device.run(const DaylightStore().load);

  /// What a version before #498 writes for [device] into a folder in the
  /// clear: every setting in step.
  Future<String> olderFile(_Device device) => device.run(
    () async => (await readHouseholdSnapshot(
      device.db,
      deviceId: device.id,
      householdId: householdId,
      settings: await readSyncedSettings(),
    )).encode(),
  );

  group('a folder in the clear', () {
    test('holds neither coordinates nor address', () async {
      final phone = device('phone');
      await setPlaces(phone);
      await sync(phone);

      final written = folder.deviceFiles['phone']!;
      expect(looksEncrypted(written), isFalse);
      for (final secret in secrets) {
        expect(written, isNot(contains(secret)), reason: secret);
      }
      expect(written, contains('MAGDEBURG'), reason: 'the rest travels');
    });

    test('is not written again because one of them changed', () async {
      final phone = device('phone');
      await setPlaces(phone);
      await sync(phone);
      final writes = folder.deviceWrites;

      await phone.run(
        () => const HeavyRainStore().save(hazard(place: 'Hof', day: 2)),
      );

      expect((await sync(phone)).published, isFalse);
      expect(folder.deviceWrites, writes);
    });

    test('takes nothing away from another device by leaving it out', () async {
      final phone = device('phone');
      final laptop = device('laptop');
      await setPlaces(phone);
      await setPlaces(laptop);
      await sync(phone);
      await sync(laptop);
      await sync(phone);
      await sync(laptop);

      for (final each in [phone, laptop]) {
        expect((await check(each))?.placeName, address, reason: each.id);
        expect((await daylight(each))?.name, 'Hof am Berg', reason: each.id);
      }
    });

    test('does not say that one was removed here either', () async {
      final phone = device('phone');
      final laptop = device('laptop');
      await setPlaces(phone);
      await setPlaces(laptop);
      await sync(phone);
      await sync(laptop);

      await phone.run(const HeavyRainStore().clear);
      await sync(phone);
      await sync(laptop);

      expect(folder.deviceFiles['phone'], isNot(contains('heavyRainHazard')));
      expect((await check(laptop))?.placeName, address);
    });

    test('loses what a version before wrote, on the next run', () async {
      // Everything is said and clean: without a reason of its own, this
      // device would not write its file again.
      final phone = device('phone');
      await setPlaces(phone);
      await sync(phone);
      folder.deviceFiles['phone'] = await olderFile(phone);
      expect(folder.deviceFiles['phone'], contains('52.123456'));

      expect((await sync(phone)).published, isTrue);

      for (final secret in secrets) {
        expect(
          folder.deviceFiles['phone'],
          isNot(contains(secret)),
          reason: secret,
        );
      }
      expect((await check(phone))?.placeName, address, reason: 'kept here');
      expect((await sync(phone)).published, isFalse, reason: 'once is enough');
    });

    test('gives nothing of it on that an older device still writes', () async {
      final older = device('older');
      final laptop = device('laptop');
      await setPlaces(older);
      folder.deviceFiles['older'] = await olderFile(older);

      await sync(laptop);

      expect(await check(laptop), isNull);
      expect(await daylight(laptop), isNull);
      expect(await gauge(laptop), 'MAGDEBURG');
      expect(folder.deviceFiles['laptop'], isNot(contains('52.123456')));
    });
  });

  group('a sealed folder', () {
    test('carries both to the other devices', () async {
      await seal();
      final phone = device('phone');
      final laptop = device('laptop');
      await setPlaces(phone);
      await sync(phone);
      await sync(laptop);

      expect((await check(laptop))?.placeName, address);
      expect((await check(laptop))?.latitude, 52.123456);
      expect((await daylight(laptop))?.latitude, 48.765432);
      expect((await daylight(laptop))?.name, 'Hof am Berg');
    });

    test('takes in what waited while it was in the clear', () async {
      final phone = device('phone');
      final laptop = device('laptop');
      await setPlaces(phone);
      await sync(phone);
      await sync(laptop);
      expect(await check(laptop), isNull);

      // The phone seals the folder and republishes, as the card does.
      await seal();
      await sync(phone, republish: true);
      await sync(laptop);

      expect((await check(laptop))?.placeName, address);
      expect((await daylight(laptop))?.name, 'Hof am Berg');
    });
  });

  // A setting added to the list travels into a folder in the clear unless
  // somebody decides otherwise. Here is where that is decided.
  test('every setting in step is either held back or known to be open', () {
    const open = {
      'watchedAutobahnen',
      'pegelStation',
      'radiationStation',
      'airQualityStation',
      'fireDangerStation',
      'energyDraws',
      'energyReserves',
      'outageStartedAt',
      'outageFreezerFull',
      'drillProgress',
      'drillLastCompleted',
      // Names and numbers, no place. The notes and the folder card say that
      // a folder in the clear can be read by whoever sees it.
      'checkInContacts.v1',
      'radioFrequencies',
      'expiryLeadDays',
      'chargeReminderDays',
      'reviewReminderDays',
      'mapTileProvider',
      'firstAidPackUrl',
      'knowledgeArticleBookmarksV1',
    };
    final inStep = {
      for (final entry in carriedSettings.entries)
        if (entry.value.when == CarriedWhen.always) entry.key,
    };
    expect(inStep.difference(exactPlaceSettings), open);
    expect(exactPlaceSettings.difference(inStep), isEmpty);
  });

  test('the folder card and the heavy rain page say so', () {
    const words = {
      'de': ('Starkregen und Hochwasser', 'Tageslicht', 'verschlüsselt'),
      'en': ('heavy rain and flood check', 'daylight', 'encrypted'),
      'es': ('lluvias torrenciales y crecidas', 'luz del día', 'cifrada'),
    };
    for (final l10n in <AppLocalizations>[
      AppLocalizationsDe(),
      AppLocalizationsEn(),
      AppLocalizationsEs(),
    ]) {
      final (check, daylight, sealed) = words[l10n.localeName]!;
      for (final text in [l10n.folderEncryptionOff, l10n.folderEncryptionOn]) {
        expect(text, contains(check), reason: l10n.localeName);
        expect(text, contains(daylight), reason: l10n.localeName);
      }
      expect(l10n.heavyRainIntro, contains(sealed), reason: l10n.localeName);
    }
  });

  test('the snapshot of a sealed folder names them', () async {
    await seal();
    final phone = device('phone');
    await setPlaces(phone);
    await sync(phone);

    final opened = await decryptFromFolder(folder.deviceFiles['phone']!, key);
    expect(
      DeviceSnapshot.decode(opened!)!.settings.keys,
      containsAll(exactPlaceSettings),
    );
  });
}

/// One device: its database and its own preferences, which the plugin's
/// mock holds only once for the whole test.
class _Device {
  _Device(this.id);

  final String id;
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  Map<String, Object> _preferences = {};

  Future<T> run<T>(Future<T> Function() action) async {
    SharedPreferences.setMockInitialValues(_preferences);
    try {
      return await action();
    } finally {
      final prefs = await SharedPreferences.getInstance();
      _preferences = {
        for (final key in prefs.getKeys()) key: prefs.get(key)!,
      };
    }
  }
}
