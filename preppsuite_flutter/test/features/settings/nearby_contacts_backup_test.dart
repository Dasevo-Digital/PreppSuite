import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/home/application/nearby_emergency_contacts.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_service.dart';
import 'package:preppsuite_flutter/features/sharing/application/carried_settings.dart';
import 'package:preppsuite_flutter/features/sharing/application/settings_sync_store.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The nearby emergency contacts and this device's own backup (#315).
///
/// They were in no backup, no handover, no QR chain and no folder: a lost
/// telephone took the neighbour's number and the doctor's address with
/// it. They hold where people near the household live, so they stay on
/// the device like the meeting points (#204) and come back only from its
/// own backup.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const store = NearbyEmergencyContactStore();
  const doctor = NearbyEmergencyContact(
    id: 'c1',
    name: 'Hausarztpraxis Lindenweg',
    phone: '0531 111111',
    address: 'Lindenweg 4',
    coordinates: '52.2689, 10.5268',
  );
  const neighbour = NearbyEmergencyContact(
    id: 'c2',
    name: 'Nachbarin Ella',
    phone: '0531 222222',
    address: 'Lindenweg 6',
    coordinates: '',
  );

  late AppDatabase db;
  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('come back to a new device from its backup', () async {
    await store.update((_) => const [doctor, neighbour]);
    final raw = await BackupService(db).exportHousehold('home', 'passwort');
    expect(raw, isNot(contains('Lindenweg')));

    SharedPreferences.setMockInitialValues({});
    final restored = await BackupService(
      AppDatabase.forTesting(NativeDatabase.memory()),
    ).restoreAsNewHousehold(raw, 'passwort');

    expect(restored, isNotNull);
    final back = await store.load();
    expect(
      [for (final c in back) c.name],
      [
        'Hausarztpraxis Lindenweg',
        'Nachbarin Ella',
      ],
    );
    expect(back.first.coordinates, '52.2689, 10.5268');
  });

  test('come back over a household that lost them, and leave a list it '
      'has alone', () async {
    await store.update((_) => const [doctor]);
    final raw = await BackupService(db).exportHousehold('home', 'passwort');

    await store.clear();
    await BackupService(db).restore(raw, 'home', 'passwort');
    expect((await store.load()).single.name, 'Hausarztpraxis Lindenweg');

    // Changed since: the list here is newer than the file (#257).
    await store.update((_) => const [neighbour]);
    await BackupService(db).restore(raw, 'home', 'passwort');
    expect((await store.load()).single.name, 'Nachbarin Ella');
  });

  test('go to no other device, by any road', () async {
    await store.update((_) => const [doctor]);

    // Handover and QR chain.
    expect(
      (await readCarriedHousehold()).settings,
      isNot(contains(NearbyEmergencyContactStore.key)),
    );
    // The shared folder.
    expect(
      await readSyncedSettings(),
      isNot(contains(NearbyEmergencyContactStore.key)),
    );
    // Only this device's own backup has them.
    expect(
      (await readBackupHousehold()).settings[NearbyEmergencyContactStore.key],
      contains('Lindenweg'),
    );
  });

  test('and are not taken from one either', () async {
    const sent =
        '[{"id":"x","name":"Fremd","phone":"1","address":"",'
        '"coordinates":""}]';

    expect(
      await applyCarriedSettings({NearbyEmergencyContactStore.key: sent}),
      0,
    );
    expect(
      await applySyncedSettings({
        NearbyEmergencyContactStore.key: (
          value: sent,
          at: DateTime.utc(2026, 12, 2),
        ),
      }),
      0,
    );
    expect(await store.load(), isEmpty);
  });

  test('go with the household', () async {
    await store.update((_) => const [doctor]);

    await forgetHouseholdSettings();

    expect(await store.load(), isEmpty);
  });
}
