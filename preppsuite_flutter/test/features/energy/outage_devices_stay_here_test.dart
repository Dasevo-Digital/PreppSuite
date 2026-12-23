import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_devices.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_service.dart';
import 'package:preppsuite_flutter/features/sharing/application/carried_settings.dart';
import 'package:preppsuite_flutter/features/sharing/application/settings_sync_store.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The household's own battery devices go into this device's backup and
/// nowhere else (#488).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const store = OutageDeviceStore();
  const device = OutageDevice(
    id: 'g1',
    label: 'Kasten im Flur',
    runtime: Duration(hours: 8),
    spares: 2,
    nextStep: 'Zur Wache fahren',
    phone: '0531 1234',
  );

  late AppDatabase db;
  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('to no other device, by any road', () async {
    await store.put(device);

    // Handover, over the network or as QR codes.
    final handover = await readCarriedHousehold();
    expect(handover.settings, isNot(contains(OutageDeviceStore.key)));
    expect('${handover.toJson()}', isNot(contains('Kasten im Flur')));
    // The shared folder, sealed or not.
    final synced = await readSyncedSettings();
    expect(synced, isNot(contains(OutageDeviceStore.key)));
    expect('$synced', isNot(contains('Kasten im Flur')));
  });

  test('and none is taken from one', () async {
    final sent = encodeOutageDevices([device]);
    expect(await applyCarriedSettings({OutageDeviceStore.key: sent}), 0);
    expect(
      await applySyncedSettings({
        OutageDeviceStore.key: (value: sent, at: DateTime.utc(2026, 12, 23)),
      }),
      0,
    );
    expect(await store.load(), isEmpty);
  });

  test('back from the backup, which gives nothing away', () async {
    await store.put(device);
    final raw = await BackupService(db).exportHousehold('home', 'passwort');
    expect(raw, isNot(contains('Kasten im Flur')));

    SharedPreferences.setMockInitialValues({});
    final other = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(other.close);
    await BackupService(other).restoreAsNewHousehold(raw, 'passwort');
    expect((await store.load()).single.toJson(), device.toJson());
  });

  test('a backup does not undo a change made since', () async {
    await store.put(device);
    final raw = await BackupService(db).exportHousehold('home', 'passwort');
    await store.put(
      const OutageDevice(
        id: 'g1',
        label: 'Kasten im Flur',
        runtime: Duration(hours: 5),
      ),
    );
    await BackupService(db).restore(raw, 'home', 'passwort');
    expect((await store.load()).single.runtime, const Duration(hours: 5));
  });

  test('gone with the household', () async {
    await store.put(device);
    await forgetHouseholdSettings();
    expect(await store.load(), isEmpty);
  });

  test('editing a device leaves its changed battery alone', () async {
    final at = DateTime.utc(2026, 12, 23, 23);
    await store.put(device);
    await store.noteSwap('g1', at, 1);
    await store.put(device);
    final kept = (await store.load()).single;
    expect(kept.swappedAt, at);
    expect(kept.swaps, 1);

    await store.forgetSwaps();
    expect((await store.load()).single.swappedAt, isNull);
  });
}
