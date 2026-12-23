import 'package:drift/drift.dart' show Value;

import '../../../local_db/database.dart';
import '../../checklists/application/checklist_seeder.dart';
import '../../inventory/application/inventory_numbers.dart';
import 'device_snapshot.dart';
import 'health_data.dart';
import 'settings_sync.dart';

/// Reading a household out of the database and merging one back in.
///
/// Pulled out of `shared_folder_sync_service.dart` when a second and a
/// third way of moving a household appeared — the QR chain and the local
/// handover. All three carry the same [DeviceSnapshot]; only the road
/// between the two devices differs, and the merge rules must not.
///
/// That is the point of the file. A second copy of the merge would be a
/// second set of tie-break rules, and the one thing worse than a
/// household that fails to sync is two devices that quietly disagree
/// about what is in the cellar.

/// Stock rows that hold a number which cannot travel, by name, so whoever
/// reads the message knows which ones to open (#397).
///
/// An [InvalidInventoryNumbers], so everything that answers that answers
/// this too.
class InventoryNeedsCorrection extends InvalidInventoryNumbers {
  const InventoryNeedsCorrection(this.names);

  /// The names of the live rows concerned, in the order they are stored.
  final List<String> names;

  /// The first few of [names], for one line of text.
  String get shortList {
    const shown = 3;
    final first = names.take(shown).join(', ');
    return names.length > shown ? '$first …' : first;
  }

  @override
  String toString() => 'InventoryNeedsCorrection(${names.length} rows)';
}

/// Everything this device knows about [householdId], ready to send.
Future<DeviceSnapshot> readHouseholdSnapshot(
  AppDatabase db, {
  required String deviceId,
  required String householdId,

  /// The household's settings, stamped. Left out where the caller has
  /// no business carrying them -- a backup is a copy of this device and
  /// restoring one should not argue with the other devices about who
  /// changed the river gauge last.
  Map<String, StampedSetting> settings = const {},

  /// See [DeviceSnapshot.reads]: for the file in a sealed folder only.
  Set<String> reads = const {},
}) async {
  // Do not silently drop or rewrite a bad legacy row. Keep it editable
  // and tell the household to correct it before exporting a safety copy.
  // By name (#397): the shared folder said only "failed, the next run
  // tries again", every two minutes, and nothing of this device reached
  // the others.
  final inventory = await db.inventoryItemsForSync(householdId);
  final invalid = [
    for (final row in inventory)
      if (row.deletedAt == null && hasInvalidInventoryNumbers(row)) row.name,
  ];
  if (invalid.isNotEmpty) throw InventoryNeedsCorrection(invalid);
  return DeviceSnapshot(
    settings: settings,
    reads: reads,
    deviceId: deviceId,
    householdId: householdId,
    // Informational only. The merge compares each row's own version, not
    // this instant.
    writtenAt: DateTime.now().toUtc(),
    inventoryItems: [
      for (final row in inventory)
        encodeInventoryItem(
          row.deletedAt != null && hasInvalidInventoryNumbers(row)
              ? row.copyWith(
                  quantity: 0,
                  minQuantity: const Value(null),
                  dailyDose: const Value(null),
                  packageSize: const Value(null),
                  calories: const Value(null),
                  proteinGrams: const Value(null),
                  carbohydrateGrams: const Value(null),
                  fatGrams: const Value(null),
                  fiberGrams: const Value(null),
                )
              : row,
        ),
    ],
    checklistTemplates: [
      for (final row in await db.checklistTemplatesForSync(householdId))
        encodeChecklistTemplate(row),
    ],
    checklistItems: [
      for (final row in await db.checklistItemsForSync(householdId))
        encodeChecklistItem(row),
    ],
    budgetEntries: [
      for (final row in await db.budgetEntriesForSync(householdId))
        encodeBudgetEntry(row),
    ],
    householdPlans: [
      for (final row in await db.householdPlansForSync(householdId))
        encodeHouseholdPlan(row),
    ],
    householdMembers: [
      for (final row in await db.householdMembersForSync(householdId))
        encodeHouseholdMember(row),
    ],
    possessions: [
      for (final row in await db.possessionsForSync(householdId))
        encodePossession(row),
    ],
    neighbourOffers: [
      for (final row in await db.neighbourOffersForSync(householdId))
        encodeNeighbourOffer(row),
    ],
    reviewConfirmations: [
      for (final row in await db.reviewConfirmationsForSync(householdId))
        encodeReviewConfirmation(row),
    ],
  );
}

/// How many entries of its own [householdId] would bring into another
/// household, or lose by giving way to it: the number the question about
/// two households puts on screen (#399).
///
/// Not [DeviceSnapshot.rowCount]. That counts what travels, and a
/// household that had typed nothing carried some 230 rows all the same:
/// every built-in checklist line the seeder writes, besides every
/// tombstone. The dialog's "nothing to bring" was never shown. Here a
/// deleted row is no entry, and a built-in list or line counts only once
/// it has been changed -- the seeder stamps all of them
/// [ChecklistSeeder.seededAt], and any edit moves that on.
///
/// The confirmations of a review (#486) are no entries either: they say
/// something about the ones counted here.
///
/// Read from the tables rather than through [readHouseholdSnapshot],
/// which refuses a household holding a stock row that cannot travel:
/// asking the question must not depend on that.
Future<int> countOwnEntries(AppDatabase db, String householdId) async {
  bool live(DateTime? deletedAt) => deletedAt == null;
  bool changed(DateTime updatedAt) =>
      !updatedAt.isAtSameMomentAs(ChecklistSeeder.seededAt);

  var count = 0;
  for (final row in await db.inventoryItemsForSync(householdId)) {
    if (live(row.deletedAt)) count++;
  }
  for (final row in await db.checklistTemplatesForSync(householdId)) {
    if (live(row.deletedAt) && (!row.isBuiltIn || changed(row.updatedAt))) {
      count++;
    }
  }
  for (final row in await db.checklistItemsForSync(householdId)) {
    if (live(row.deletedAt) && changed(row.updatedAt)) count++;
  }
  for (final row in await db.budgetEntriesForSync(householdId)) {
    if (live(row.deletedAt)) count++;
  }
  for (final row in await db.householdPlansForSync(householdId)) {
    if (live(row.deletedAt)) count++;
  }
  for (final row in await db.householdMembersForSync(householdId)) {
    if (live(row.deletedAt)) count++;
  }
  for (final row in await db.possessionsForSync(householdId)) {
    if (live(row.deletedAt)) count++;
  }
  for (final row in await db.neighbourOffersForSync(householdId)) {
    if (live(row.deletedAt)) count++;
  }
  return count;
}

/// Merges [snapshot] in and answers how many rows it taught us.
///
/// The merge itself lives in the database and is version-based: a row is
/// taken only when it is newer than what is held. So applying the same
/// snapshot twice changes nothing the second time, and applying an old
/// one changes nothing at all — which is what makes it safe to hand a
/// household around by any road, in any order.
///
/// [replacing] is for the answer "replace" on a road that merges before
/// it moves -- the QR chain, the local handover (#341). This device's own
/// rows are about to be discarded, so where the snapshot brings a row
/// under a client id this device also holds in another household --
/// every built-in checklist row has one id in every household -- the
/// snapshot's version is taken whatever the versions say. Compared, this
/// device's tick or deletion won, was discarded with the rest, and the
/// line was gone in both versions.
///
/// [passOn] marks every row taken in as `dirty`, so that a shared folder
/// this device is in passes it on (#341). A snapshot decodes clean, and a
/// row that came by handover, QR chain or backup stayed clean: with A and
/// B in one folder and C handing over to B, the next run on B found
/// nothing unpublished and A heard of C's rows only once B changed
/// something. Only the folder itself passes false: what it reads there
/// the others have, and a run that learned something publishes anyway.
///
/// [healthData] false is for a device file the folder holds in the clear
/// (#428), where health data does not belong and where an older version
/// still writes it. Its emergency cards are left out, and so is a stock
/// row that is a medicine somebody takes -- in the file, or here. The
/// second half matters as much as the first: the other device's copy of
/// a row that became such a medicine here is the stock it was before, and
/// once edited there it is newer. Taken in, it would switch off the dose,
/// the card and the prescription reminder this device holds, for a row
/// whose current version the other device never got to see.
Future<int> applyHouseholdSnapshot(
  AppDatabase db,
  DeviceSnapshot snapshot, {
  bool replacing = false,
  bool passOn = true,
  bool healthData = true,
}) {
  final taken = healthData ? snapshot : snapshot.withoutHealthData();
  final dirty = Value(passOn);
  final inventory = [
    for (final json in taken.inventoryItems)
      ?incomingRow(json, decodeInventoryItem(json)?.copyWith(dirty: dirty)),
  ];
  final templates = [
    for (final json in taken.checklistTemplates)
      ?incomingRow(json, decodeChecklistTemplate(json)?.copyWith(dirty: dirty)),
  ];
  final items = [
    for (final json in taken.checklistItems)
      ?incomingRow(json, decodeChecklistItem(json)?.copyWith(dirty: dirty)),
  ];
  final budget = [
    for (final json in taken.budgetEntries)
      ?incomingRow(json, decodeBudgetEntry(json)?.copyWith(dirty: dirty)),
  ];
  final plans = [
    for (final json in taken.householdPlans)
      ?incomingRow(json, decodeHouseholdPlan(json)?.copyWith(dirty: dirty)),
  ];
  final members = [
    for (final json in taken.householdMembers)
      ?incomingRow(json, decodeHouseholdMember(json)?.copyWith(dirty: dirty)),
  ];
  final owned = [
    for (final json in taken.possessions)
      ?incomingRow(json, decodePossession(json)?.copyWith(dirty: dirty)),
  ];
  final offers = [
    for (final json in taken.neighbourOffers)
      ?incomingRow(json, decodeNeighbourOffer(json)?.copyWith(dirty: dirty)),
  ];
  final reviews = [
    for (final json in taken.reviewConfirmations)
      ?incomingRow(
        json,
        decodeReviewConfirmation(json)?.copyWith(dirty: dirty),
      ),
  ];
  Future<int> merge() async => db.mergeIncomingRows(
    inventory: healthData
        ? inventory
        : await _withoutMedicineTakenHere(db, inventory),
    templates: templates,
    items: items,
    budget: budget,
    plans: plans,
    members: members,
    owned: owned,
    offers: offers,
    reviews: reviews,
  );
  // One transaction where what is held here decides what is taken in.
  if (!replacing) return healthData ? merge() : db.transaction(merge);

  Set<String> ids<C>(List<IncomingRow<C>> rows) => {
    for (final row in rows) row.clientId,
  };
  // One transaction: a merge that fails puts back what gave way to it.
  return db.transaction(() async {
    await db.deleteRowsGivingWay(
      snapshot.householdId,
      inventory: ids(inventory),
      templates: ids(templates),
      items: ids(items),
      budget: ids(budget),
      plans: ids(plans),
      members: ids(members),
      owned: ids(owned),
      offers: ids(offers),
    );
    return merge();
  });
}

/// [rows] without those this device holds as a medicine somebody takes
/// (#428); see [applyHouseholdSnapshot]. By client id across every
/// household, as the merge matches them.
Future<List<IncomingRow<InventoryItemsCompanion>>> _withoutMedicineTakenHere(
  AppDatabase db,
  List<IncomingRow<InventoryItemsCompanion>> rows,
) async {
  if (rows.isEmpty) return rows;
  final takenHere = {
    for (final row in await db.select(db.inventoryItems).get())
      if (inventoryItemIsHealthData(row)) row.clientId,
  };
  return [
    for (final row in rows)
      if (!takenHere.contains(row.clientId)) row,
  ];
}

/// Lifts the two fields the merge compares out of the raw JSON, so the
/// comparison never has to reach into a companion's `Value`s.
IncomingRow<C>? incomingRow<C>(Map<String, Object?> json, C? companion) {
  if (companion == null) return null;
  final clientId = json['clientId'];
  final updatedAt = rowVersion(json['updatedAt']);
  if (clientId is! String || updatedAt == null) return null;
  return (clientId: clientId, updatedAt: updatedAt, companion: companion);
}
