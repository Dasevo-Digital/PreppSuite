import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/household/application/review_here.dart';
import 'package:preppsuite_flutter/features/household/application/review_items.dart';
import 'package:preppsuite_flutter/features/household/application/review_providers.dart';
import 'package:preppsuite_flutter/features/preparedness/application/preparedness_hub_store.dart';
import 'package:preppsuite_flutter/features/sharing/application/device_snapshot.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/sharing/application/household_file.dart';
import 'package:preppsuite_flutter/features/sharing/application/shared_folder_sync_service.dart';
import 'package:preppsuite_flutter/features/sharing/application/snapshot_exchange.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'in_memory_sync_folder.dart';

/// "Still right" across two devices (#486): one confirms, the other
/// changes. The change stays, and the confirmation does not count for it.
void main() {
  const householdId = 'household-1';
  const profile = HouseholdProfile(
    id: householdId,
    name: 'Familie',
    countryCode: 'DE',
  );

  late InMemorySyncFolder folder;
  late AppDatabase phone;
  late AppDatabase laptop;
  late FolderKey key;

  final parameters = VaultParameters.testing;

  setUpAll(() async {
    key = await deriveFolderKey('gemeinsames-kennwort', parameters);
  });

  Future<HouseholdFile> identity({required bool sealed}) async => HouseholdFile(
    householdId: householdId,
    name: 'Familie',
    countryCode: 'DE',
    createdAt: DateTime.utc(2026),
    vault: sealed ? parameters : null,
    check: sealed ? await buildCheckValue(key) : null,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    folder = InMemorySyncFolder()
      ..householdFile = (await identity(sealed: true)).encode();
    phone = AppDatabase.forTesting(NativeDatabase.memory());
    laptop = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await phone.close();
    await laptop.close();
  });

  Future<SharedFolderSyncResult> sync(AppDatabase db, String deviceId) async {
    final sealed = HouseholdFile.decode(folder.householdFile!)!.isEncrypted;
    final result = await SharedFolderSyncService(
      database: db,
      folder: folder,
      deviceId: deviceId,
      identity: await identity(sealed: sealed),
      key: sealed ? key : null,
    ).sync();
    expect(result.error, isNull, reason: '$deviceId ran');
    return result;
  }

  Future<void> writeCard(AppDatabase db, String allergies, DateTime at) =>
      db.upsertHouseholdMember(
        HouseholdMembersCompanion.insert(
          clientId: 'lena',
          householdId: householdId,
          name: 'Lena',
          allergies: Value(allergies),
          updatedAt: at,
          dirty: const Value(true),
        ),
      );

  Future<void> writePlan(AppDatabase db, String phone, DateTime at) =>
      db.upsertHouseholdPlan(
        HouseholdPlansCompanion.insert(
          clientId: householdId,
          householdId: householdId,
          contactName: const Value('Tante'),
          contactPhone: Value(phone),
          meetingPointNear: const Value('Ecke'),
          updatedAt: at,
          dirty: const Value(true),
        ),
      );

  ReviewController controller(AppDatabase db) =>
      ReviewController(database: db, householdId: householdId);

  Future<ReviewItem> item(AppDatabase db, String subject) async =>
      (await controller(db).itemNow(subject, profile))!;

  Future<void> bothUpToDate() async {
    await writeCard(phone, 'Penicillin', DateTime.utc(2026, 1, 1));
    await writePlan(phone, '0170 1', DateTime.utc(2026, 1, 1));
    await sync(phone, 'phone');
    await sync(laptop, 'laptop');
  }

  test('a confirmation reaches the other device', () async {
    await bothUpToDate();
    final at = DateTime.utc(2026, 6, 1, 12);
    await controller(
      phone,
    ).confirm(await item(phone, 'member:lena'), now: at);
    await sync(phone, 'phone');
    await sync(laptop, 'laptop');

    expect((await item(laptop, 'member:lena')).confirmedAt, at.toLocal());
  });

  test('confirmed here, changed there: the change stays on both, and the '
      'confirmation does not count for it', () async {
    await bothUpToDate();

    // The laptop writes the new allergy at eleven, the phone -- which has
    // not seen it -- finds the old card right at noon.
    final changed = DateTime.utc(2026, 6, 1, 11);
    await writeCard(laptop, 'Penicillin, Nüsse', changed);
    await controller(phone).confirm(
      await item(phone, 'member:lena'),
      now: DateTime.utc(2026, 6, 1, 12),
    );
    await sync(phone, 'phone');
    await sync(laptop, 'laptop');
    await sync(phone, 'phone');

    for (final db in [phone, laptop]) {
      final card = await item(db, 'member:lena');
      expect(card.member!.allergies, 'Penicillin, Nüsse');
      expect(card.confirmedAt, isNull, reason: 'given for the old card');
      expect(card.asOf, changed.toLocal());
    }
  });

  test('the same for the number in the plan, while the meeting point '
      'confirmed beside it stays confirmed', () async {
    await bothUpToDate();
    final changed = DateTime.utc(2026, 6, 1, 11);
    final confirmed = DateTime.utc(2026, 6, 1, 12);
    await writePlan(laptop, '0170 2', changed);
    for (final subject in ['contact', 'meetingPoints']) {
      await controller(
        phone,
      ).confirm(await item(phone, subject), now: confirmed);
    }
    await sync(phone, 'phone');
    await sync(laptop, 'laptop');
    await sync(phone, 'phone');

    for (final db in [phone, laptop]) {
      final plan = await db.watchHouseholdPlan(householdId).first;
      expect(plan!.contactPhone, '0170 2');
      expect((await item(db, 'contact')).asOf, changed.toLocal());
      expect((await item(db, 'meetingPoints')).asOf, confirmed.toLocal());
    }
  });

  test('two devices confirming different cards lose neither', () async {
    await bothUpToDate();
    await controller(phone).confirm(
      await item(phone, 'contact'),
      now: DateTime.utc(2026, 6, 1),
    );
    await controller(laptop).confirm(
      await item(laptop, 'meetingPoints'),
      now: DateTime.utc(2026, 6, 2),
    );
    await sync(phone, 'phone');
    await sync(laptop, 'laptop');
    await sync(phone, 'phone');

    for (final db in [phone, laptop]) {
      expect((await item(db, 'contact')).confirmedAt, isNotNull);
      expect((await item(db, 'meetingPoints')).confirmedAt, isNotNull);
    }
  });

  group('a folder in the clear', () {
    setUp(() async {
      folder.householdFile = (await identity(sealed: false)).encode();
    });

    test('holds nothing of the review, and is not written for it', () async {
      await writeCard(phone, 'Penicillin', DateTime.utc(2026));
      await writePlan(phone, '0170 1', DateTime.utc(2026));
      await sync(phone, 'phone');
      final before = folder.deviceFiles['phone'];

      final review = controller(phone);
      for (final subject in ['member:lena', 'contact', 'kit', 'people']) {
        await review.confirm(await item(phone, subject));
      }
      await review.recordPrintout(withCards: true);
      final run = await sync(phone, 'phone');

      expect(run.published, isFalse, reason: 'nothing for this folder');
      expect(folder.deviceFiles['phone'], before);
      final raw = folder.deviceFiles['phone']!;
      expect(DeviceSnapshot.decode(raw)!.reviewConfirmations, isEmpty);
      expect(raw, isNot(contains('member:')));
      expect(raw, isNot(contains('lena')));

      // Rewritten for another reason, it still does not say.
      await writePlan(phone, '0170 3', DateTime.utc(2026, 2));
      await sync(phone, 'phone');
      expect(folder.deviceFiles['phone'], isNot(before));
      expect(
        DeviceSnapshot.decode(folder.deviceFiles['phone']!)!
            .reviewConfirmations,
        isEmpty,
      );
    });

    test('sends them once it is sealed', () async {
      await writePlan(phone, '0170 1', DateTime.utc(2026));
      await sync(phone, 'phone');
      await controller(phone).confirm(await item(phone, 'contact'));
      await sync(phone, 'phone');

      folder.householdFile = (await identity(sealed: true)).encode();
      await sync(phone, 'phone');
      await sync(laptop, 'laptop');

      expect((await item(laptop, 'contact')).confirmedAt, isNotNull);
    });
  });

  test('which region was confirmed goes to no other device', () async {
    await bothUpToDate();
    await controller(phone).confirm(await item(phone, 'region'));
    await controller(phone).confirm(await item(phone, 'people'));

    expect(await phone.reviewConfirmationsForSync(householdId), isEmpty);
    expect(
      (await const ReviewHereStore().load()).confirmed.keys,
      {'region', 'people'},
    );
  });

  test('confirming the kit ticks it off in the hub and keeps the rest of '
      'the plan there', () async {
    await const PreparednessHubStore().save(
      const PreparednessHubData(support: PlanNote(text: 'Oma abholen')),
    );
    final at = DateTime(2026, 6, 1, 12);
    await controller(phone).confirm(await item(phone, 'kit'), now: at);

    final hub = await const PreparednessHubStore().load();
    expect(hub.maintenance['kit'], at);
    expect(hub.support.text, 'Oma abholen');
  });

  test('confirming touches no row it is about', () async {
    await bothUpToDate();
    Future<List<DateTime>> versions() async => [
      (await phone.watchHouseholdPlan(householdId).first)!.updatedAt,
      (await phone.householdMembersOnce(householdId)).single.updatedAt,
    ];
    final before = await versions();
    for (final subject in ['contact', 'meetingPoints', 'kit', 'member:lena']) {
      await controller(phone).confirm(await item(phone, subject));
    }
    await controller(phone).recordPrintout(withCards: true);

    expect(await versions(), before);
  });

  test('a snapshot carries them, for a handover and a backup', () async {
    await writePlan(phone, '0170 1', DateTime.utc(2026));
    await controller(phone).confirm(await item(phone, 'contact'));

    final raw = (await readHouseholdSnapshot(
      phone,
      householdId: householdId,
      deviceId: 'phone',
    )).encode();
    await applyHouseholdSnapshot(laptop, DeviceSnapshot.decode(raw)!);

    expect((await item(laptop, 'contact')).confirmedAt, isNotNull);
  });
}
