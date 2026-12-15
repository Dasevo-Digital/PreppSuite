import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../model/categories.dart';

import 'package:uuid/uuid.dart';

import '../../../core/photo_hashes.dart';
import '../../../local_db/database.dart';
import 'inventory_csv_import.dart';
import 'inventory_photo_service.dart';
import 'inventory_providers.dart';
import 'item_package.dart';
import 'package_nutrition.dart';
import 'photo_content_index.dart';
import 'inventory_numbers.dart';
import 'stock_today.dart';
import '../../../core/number_input.dart';

/// Local writes: create, update, and delete-as-tombstone. The UI never
/// talks to Drift directly — everything goes through here, which is what
/// keeps `dirty` and `updatedAt` set on every path.
///
/// Nothing here pushes. A write only marks the row dirty; publishing it to
/// a shared folder is the sync controller's job, on its own schedule.
class InventoryController {
  InventoryController(this._db, this.householdId, {PhotoContentIndex? photos})
    : _photos = photos ?? PhotoContentIndex.instance;

  final AppDatabase _db;
  final String householdId;
  final PhotoContentIndex _photos;

  /// Which pictures a row being saved has (#376): the list set by this
  /// edit, or nothing to say -- and nothing to write, places included --
  /// when its photos are the ones the screen opened with.
  ///
  /// Read here, from the files, because this is the one moment the device
  /// knows for certain: the person just chose these pictures. Left for
  /// later, the list would go out as unknown, and a version whose pictures
  /// changed would reach the other devices with their old ones still
  /// beside it.
  ///
  /// Pictures the row has that this device cannot show -- not fetched
  /// yet, or never sent -- are kept behind the ones on screen. The person
  /// could not see them, so they did not take them out; and without this,
  /// renaming an item on a device that had only its second picture so far
  /// took the first one off every other device.
  Future<({Value<String?> hashes, bool places})> _photosFor(
    List<String> photoPaths, {
    InventoryItem? existing,
  }) async {
    if (existing != null && listEquals(photoPaths, existing.photoPaths)) {
      return (hashes: const Value<String?>.absent(), places: false);
    }
    final stored = decodePhotoList(
      existing?.photoHashes,
      places: inventoryPhotoPlaces,
    );
    final before = [
      existing?.photoPath,
      existing?.secondPhotoPath,
      existing?.thirdPhotoPath,
    ];

    Future<String?> hashAt(String path) async {
      final slot = before.indexOf(path);
      final kept = slot < 0 ? null : stored?.places[slot];
      return kept ??
          await _photos.hashOf(
            File(InventoryPhotoService.resolvePhotoPath(path)),
          );
    }

    final shown = <String>[];
    for (final path in photoPaths.take(maxItemPhotos)) {
      final hash = await hashAt(path);
      // A picture on screen that cannot be read: what this edit holds is
      // not known, and an unknown list takes nothing from anybody.
      if (hash == null) {
        return (hashes: const Value<String?>(null), places: true);
      }
      shown.add(hash);
    }
    final hidden = <String>[
      if (stored != null)
        for (final (slot, hash) in stored.places.indexed)
          if (hash != null &&
              !shown.contains(hash) &&
              !_showsHere(before[slot]))
            hash,
    ];
    final places = <String?>[...shown, ...hidden].take(maxItemPhotos).toList();
    while (places.length < maxItemPhotos) {
      places.add(null);
    }
    return (hashes: Value(encodePhotoList(PhotoList(places))), places: true);
  }

  /// Whether the place stored as [path] shows a picture on this device.
  static bool _showsHere(String? path) =>
      path != null &&
      File(InventoryPhotoService.resolvePhotoPath(path)).existsSync();

  Future<void> addItem({
    required String name,
    required InventoryItemCategory category,
    required double quantity,
    required String unit,
    required String storageLocation,
    DateTime? expirationDate,
    double? minQuantity,
    String? notes,
    String? barcode,
    String? offProductId,

    /// Up to three, the first being the one the list shows (#211).
    List<String> photoPaths = const [],
    double? dailyDose,

    /// Null keeps the household's own lead times for this item.
    String? expiryLeadDays,

    /// A `SupplyGroup` name, or null where the household has not said.
    String? foodGroup,

    /// The package the item comes in, or null; see `item_package.dart`.
    ItemPackage? package,
    PackageNutrition nutrition = const PackageNutrition(),

    /// Whose medicine this is, as a household member's `clientId`.
    String? memberId,

    /// Days before a medicine in daily use runs out to remind of a new
    /// prescription, or null for none; see the column.
    int? refillLeadDays,

    /// Every how many days this device's battery is checked, or null for
    /// a row without one (#179).
    int? chargeEveryDays,

    /// When it was last checked.
    DateTime? chargeCheckedAt,
  }) async {
    requireInventoryNumbers(
      quantity: quantity,
      minQuantity: minQuantity,
      dailyDose: dailyDose,
      nutrition: nutrition,
      packageSize: package?.size,
    );
    if (package != null && !isNonNegativeFinite(package.size)) {
      throw const InvalidInventoryNumbers();
    }
    final now = DateTime.now().toUtc();
    final photos = await _photosFor(photoPaths);
    await _db.upsertInventoryItem(
      InventoryItemsCompanion.insert(
        clientId: const Uuid().v4(),
        householdId: householdId,
        name: name,
        category: category.name,
        quantity: quantity,
        unit: unit,
        storageLocation: storageLocation,
        expirationDate: Value(expirationDate),
        minQuantity: Value(minQuantity),
        dailyDose: Value(dailyDose),
        expiryLeadDays: Value(expiryLeadDays),
        foodGroup: Value(foodGroup),
        packageName: Value(package?.name),
        packageSize: Value(package?.size),
        memberId: Value(memberId),
        refillLeadDays: Value(refillLeadDays),
        stockCountedAt: Value(now),
        chargeEveryDays: Value(chargeEveryDays),
        chargeCheckedAt: Value(chargeCheckedAt?.toUtc()),
        notes: Value(notes),
        barcode: Value(barcode),
        offProductId: Value(offProductId),
        // Left out when the photos are the ones the screen opened with:
        // the screen keeps them closed up, without the gaps a picture
        // that has not arrived yet leaves, and writing that back would
        // move pictures between places for nothing.
        photoPath: photos.places
            ? Value(photoPaths.elementAtOrNull(0))
            : const Value.absent(),
        secondPhotoPath: photos.places
            ? Value(photoPaths.elementAtOrNull(1))
            : const Value.absent(),
        thirdPhotoPath: photos.places
            ? Value(photoPaths.elementAtOrNull(2))
            : const Value.absent(),
        photoHashes: photos.hashes,
        calories: Value(nutrition.kcal),
        proteinGrams: Value(nutrition.proteinGrams),
        carbohydrateGrams: Value(nutrition.carbohydrateGrams),
        fatGrams: Value(nutrition.fatGrams),
        fiberGrams: Value(nutrition.fiberGrams),
        updatedAt: now,
        dirty: const Value(true),
      ),
    );
  }

  Future<void> updateItem(
    InventoryItem existing, {
    required String name,
    required InventoryItemCategory category,
    required double quantity,
    required String unit,
    required String storageLocation,
    DateTime? expirationDate,
    double? minQuantity,
    String? notes,

    /// The code and product the row is found by when scanning; null
    /// clears them, like every other field here (#473).
    String? barcode,
    String? offProductId,

    /// Up to three, the first being the one the list shows (#211).
    List<String> photoPaths = const [],
    double? dailyDose,

    /// Null keeps the household's own lead times for this item.
    String? expiryLeadDays,

    /// A `SupplyGroup` name, or null where the household has not said.
    String? foodGroup,

    /// The package the item comes in, or null; see `item_package.dart`.
    ItemPackage? package,
    PackageNutrition nutrition = const PackageNutrition(),

    /// Whose medicine this is, as a household member's `clientId`.
    String? memberId,

    /// Days before a medicine in daily use runs out to remind of a new
    /// prescription, or null for none; see the column.
    int? refillLeadDays,

    /// Every how many days this device's battery is checked, or null for
    /// a row without one (#179).
    int? chargeEveryDays,

    /// When it was last checked.
    DateTime? chargeCheckedAt,
  }) async {
    requireInventoryNumbers(
      quantity: quantity,
      minQuantity: minQuantity,
      dailyDose: dailyDose,
      nutrition: nutrition,
      packageSize: package?.size,
    );
    final now = DateTime.now().toUtc();
    // A new figure is a new count. Anything else on the row -- a name, a
    // shelf, a note -- leaves the count where it was: a pack in daily use
    // counted from a rename would read as full again (#150). A stock that
    // starts being taken from daily is counted from today as well; from
    // its old count, a reserve put into use would arrive half empty
    // (#268). The form offers what is left today, so a figure that differs
    // from that is a count too, even when it equals the old count: a new
    // pack of thirty after the last thirty ran out is the normal case, and
    // compared with the stored thirty alone it kept the old date, read as
    // empty and never brought the next prescription reminder (#471).
    if (package != null && !isNonNegativeFinite(package.size)) {
      throw const InvalidInventoryNumbers();
    }
    final recounted =
        quantity != existing.quantity ||
        quantity != stockToday(existing, now: now) ||
        (refillLeadDays != null && existing.refillLeadDays == null);
    final photos = await _photosFor(photoPaths, existing: existing);
    await _db.upsertInventoryItem(
      InventoryItemsCompanion.insert(
        clientId: existing.clientId,
        householdId: existing.householdId,
        name: name,
        category: category.name,
        // What the form holds, null included: the form passes its whole
        // state, and a code taken off there (a wrong scan) fell back to
        // the stored one, so scanning to book out still found this row
        // (#473).
        barcode: Value(barcode),
        offProductId: Value(offProductId),
        quantity: quantity,
        unit: unit,
        storageLocation: storageLocation,
        expirationDate: Value(expirationDate),
        minQuantity: Value(minQuantity),
        dailyDose: Value(dailyDose),
        expiryLeadDays: Value(expiryLeadDays),
        foodGroup: Value(foodGroup),
        packageName: Value(package?.name),
        packageSize: Value(package?.size),
        memberId: Value(memberId),
        refillLeadDays: Value(refillLeadDays),
        stockCountedAt: recounted ? Value(now) : const Value.absent(),
        chargeEveryDays: Value(chargeEveryDays),
        chargeCheckedAt: Value(chargeCheckedAt?.toUtc()),
        notes: Value(notes),
        // Left out when the photos are the ones the screen opened with:
        // the screen keeps them closed up, without the gaps a picture
        // that has not arrived yet leaves, and writing that back would
        // move pictures between places for nothing.
        photoPath: photos.places
            ? Value(photoPaths.elementAtOrNull(0))
            : const Value.absent(),
        secondPhotoPath: photos.places
            ? Value(photoPaths.elementAtOrNull(1))
            : const Value.absent(),
        thirdPhotoPath: photos.places
            ? Value(photoPaths.elementAtOrNull(2))
            : const Value.absent(),
        photoHashes: photos.hashes,
        calories: Value(nutrition.kcal),
        proteinGrams: Value(nutrition.proteinGrams),
        carbohydrateGrams: Value(nutrition.carbohydrateGrams),
        fatGrams: Value(nutrition.fatGrams),
        fiberGrams: Value(nutrition.fiberGrams),
        updatedAt: now,
        dirty: const Value(true),
      ),
    );
  }

  /// Inserts many items in a single batch, e.g. from a CSV import. Each
  /// row gets a fresh [clientId], same as [addItem].
  Future<void> addItemsBulk(List<ParsedInventoryRow> rows) async {
    if (rows.isEmpty) return;
    for (final row in rows) {
      requireInventoryNumbers(
        quantity: row.quantity,
        minQuantity: row.minQuantity,
      );
    }
    await _db.upsertInventoryItems([
      for (final row in rows)
        InventoryItemsCompanion.insert(
          clientId: const Uuid().v4(),
          householdId: householdId,
          name: row.name,
          category: row.category.name,
          quantity: row.quantity,
          unit: row.unit,
          storageLocation: row.storageLocation,
          expirationDate: Value(row.expirationDate),
          minQuantity: Value(row.minQuantity),
          notes: Value(row.notes),
          stockCountedAt: Value(DateTime.now().toUtc()),
          updatedAt: DateTime.now().toUtc(),
          dirty: const Value(true),
        ),
    ]);
  }

  /// Deducts [amount] from an item's stock — the rotation step: use up
  /// what is nearest to expiring and write down what is left, without
  /// going through the full edit form.
  ///
  /// Reaching zero leaves the item in place rather than tombstoning it.
  /// A staple that ran out is exactly what the low-stock badge and the
  /// missing-equipment report are for; deleting it would quietly drop it
  /// off both, which is the opposite of what an emptied supply should do.
  ///
  /// Taken off the row as stored, in one transaction, not off [existing]
  /// (#403): that is the copy the dialog was opened on, and a sync may
  /// have brought another device's edit since -- a new name, a new
  /// count, a picture. Writing the copy back undid that edit here and,
  /// once published, everywhere. A row deleted meanwhile is left alone.
  Future<void> consumeQuantity(InventoryItem existing, double amount) async {
    if (!isNonNegativeFinite(amount)) {
      throw const InvalidInventoryNumbers();
    }
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final row = await _stored(existing.clientId);
      if (row == null || row.deletedAt != null) return;
      if (hasInvalidInventoryNumbers(row)) {
        throw const InvalidInventoryNumbers();
      }
      // From what is there today: a pack in daily use has been taken from
      // since it was counted, and the new count starts now (#268).
      final onHand = stockToday(row, now: now);
      final remaining = (onHand - amount).clamp(0.0, onHand);
      await _db.upsertInventoryItem(
        row
            .toCompanion(false)
            .copyWith(
              quantity: Value(remaining),
              // Booking down is counting: what is left is now known
              // (#150).
              stockCountedAt: Value(now),
              updatedAt: Value(now),
              dirty: const Value(true),
            ),
      );
    });
  }

  /// Books what was bought into stock (#265): [bought] maps an item's
  /// client id to the amount, in the item's own unit.
  ///
  /// Added to the row as it is stored, not as the shopping list showed
  /// it: the list may be minutes old, and another device may have booked
  /// some of it down since. Buying is counting as well, so the count's
  /// date moves on, which is what a pack in daily use runs out from --
  /// and its new count is what is left of it today plus what was bought,
  /// not the old count plus what was bought (#268). All in one
  /// transaction: the lists recount once, and a booking cut short books
  /// nothing. Returns what was booked, for [takeBackPurchases].
  Future<Map<String, double>> bookPurchases(Map<String, double> bought) async {
    for (final amount in bought.values) {
      if (!isNonNegativeFinite(amount) || amount <= 0) {
        throw const InvalidInventoryNumbers();
      }
    }
    final booked = <String, double>{};
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      for (final MapEntry(key: clientId, value: amount) in bought.entries) {
        final row = await _stored(clientId);
        if (row == null || row.deletedAt != null) continue;
        if (hasInvalidInventoryNumbers(row)) {
          throw const InvalidInventoryNumbers();
        }
        final quantity = stockToday(row, now: now) + amount;
        requireInventoryNumbers(
          quantity: quantity,
          minQuantity: row.minQuantity,
          dailyDose: row.dailyDose,
          packageSize: row.packageSize,
          nutrition: PackageNutrition.ofItem(row),
        );
        await _db.upsertInventoryItem(
          row
              .toCompanion(false)
              .copyWith(
                quantity: Value(quantity),
                stockCountedAt: Value(now),
                updatedAt: Value(now),
                dirty: const Value(true),
              ),
        );
        booked[clientId] = amount;
      }
    });
    return booked;
  }

  /// Undoes [bookPurchases]: takes each amount off again, from the row as
  /// stored now, and never below zero. A new version like any other
  /// write, so the undoing reaches the other devices as well.
  Future<void> takeBackPurchases(Map<String, double> booked) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      for (final MapEntry(key: clientId, value: amount) in booked.entries) {
        final row = await _stored(clientId);
        if (row == null || row.deletedAt != null) continue;
        await _db.upsertInventoryItem(
          row
              .toCompanion(false)
              .copyWith(
                quantity: Value(
                  (row.quantity - amount).clamp(0.0, row.quantity),
                ),
                updatedAt: Value(now),
                dirty: const Value(true),
              ),
        );
      }
    });
  }

  /// Books each of [clientIds] out entirely (#276): what a blackout has
  /// spoilt is thrown out, all of it, and the stock should say so.
  ///
  /// From the row as stored and what is on it today, in one transaction,
  /// with the count's date moved on, like [consumeQuantity]. The rows
  /// stay at nought rather than going, so a minimum puts them on the
  /// shopping list. Returns what was on each, for [bookPurchases] to put
  /// back: adding it to nothing is the stock as it was, counted now.
  Future<Map<String, double>> bookOutAll(Iterable<String> clientIds) async {
    final taken = <String, double>{};
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      for (final clientId in clientIds) {
        final row = await _stored(clientId);
        if (row == null || row.deletedAt != null) continue;
        if (hasInvalidInventoryNumbers(row)) {
          throw const InvalidInventoryNumbers();
        }
        final onHand = stockToday(row, now: now);
        if (!(onHand > 0)) continue;
        await _db.upsertInventoryItem(
          row
              .toCompanion(false)
              .copyWith(
                quantity: const Value(0),
                stockCountedAt: Value(now),
                updatedAt: Value(now),
                dirty: const Value(true),
              ),
        );
        taken[clientId] = onHand;
      }
    });
    return taken;
  }

  Future<InventoryItem?> _stored(String clientId) =>
      (_db.select(_db.inventoryItems)..where(
            (t) =>
                t.clientId.equals(clientId) & t.householdId.equals(householdId),
          ))
          .getSingleOrNull();

  /// Turns food counted in packages -- "6 Dosen" -- into a measure, once
  /// the household has said what one holds (#109).
  ///
  /// Such a row counts no calories: a label is per 100 g and a tin has no
  /// weight until somebody reads it. Since 2.3.8 the form only takes
  /// measures for food, but rows from before stay as they were typed, and
  /// the supply calculator could only say they were missing. This keeps
  /// the package as the way to say an amount at the shelf -- the old unit
  /// becomes its name -- so taking one tin still takes one tin, and the
  /// calories drop with it.
  ///
  /// On the row as stored, like [consumeQuantity] (#403): the sheet may
  /// have been open while another device booked a tin. A row that is
  /// gone, or no longer counted in the package the sheet asked about, is
  /// left alone -- converting a second time would multiply grams by the
  /// size of a tin.
  Future<void> countInMeasure(
    InventoryItem existing, {
    required double perPackage,
    required String measure,
  }) async {
    if (!isNonNegativeFinite(perPackage) ||
        hasInvalidInventoryNumbers(existing)) {
      throw const InvalidInventoryNumbers();
    }
    await _db.transaction(() async {
      final row = await _stored(existing.clientId);
      if (row == null || row.deletedAt != null || row.unit != existing.unit) {
        return;
      }
      if (hasInvalidInventoryNumbers(row)) {
        throw const InvalidInventoryNumbers();
      }
      final package = ItemPackage.from(row.unit, perPackage);
      if (package == null) return;
      final minimum = row.minQuantity;
      requireInventoryNumbers(
        nutrition: PackageNutrition.ofItem(row),
        dailyDose: row.dailyDose,
        packageSize: package.size,
        quantity: package.toUnits(row.quantity),
        minQuantity: minimum == null ? null : package.toUnits(minimum),
      );
      await _db.upsertInventoryItem(
        row
            .toCompanion(false)
            .copyWith(
              quantity: Value(package.toUnits(row.quantity)),
              unit: Value(measure),
              minQuantity: Value(
                minimum == null ? null : package.toUnits(minimum),
              ),
              packageName: Value(package.name),
              packageSize: Value(package.size),
              updatedAt: Value(DateTime.now().toUtc()),
              dirty: const Value(true),
            ),
      );
    });
  }

  /// Records that [existing]'s battery was just charged and tested
  /// (#179), which is what moves its next check along.
  ///
  /// The whole row otherwise as stored, so a check confirmed from the
  /// list cannot undo an edit made on another device a moment earlier --
  /// it is a write like any other, dirty and with a new version. Read
  /// from the database, not from [existing], which is the row the list
  /// drew (#403); a row deleted meanwhile is left alone.
  Future<void> markCharged(InventoryItem existing, {DateTime? at}) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final row = await _stored(existing.clientId);
      if (row == null || row.deletedAt != null) return;
      await _db.upsertInventoryItem(
        row
            .toCompanion(false)
            .copyWith(
              chargeCheckedAt: Value((at ?? now).toUtc()),
              updatedAt: Value(now),
              dirty: const Value(true),
            ),
      );
    });
  }

  /// Undo restores the latest stored fields, not an old form snapshot.
  Future<void> restoreItem(String clientId) async {
    final row =
        await (_db.select(_db.inventoryItems)..where(
              (t) =>
                  t.clientId.equals(clientId) &
                  t.householdId.equals(householdId),
            ))
            .getSingleOrNull();
    if (row == null || row.deletedAt == null) return;
    await _db.upsertInventoryItem(
      row
          .toCompanion(false)
          .copyWith(
            deletedAt: const Value(null),
            updatedAt: Value(DateTime.now().toUtc()),
            dirty: const Value(true),
          ),
    );
  }

  /// Tombstones [existing]: the row as stored with `deletedAt` set, and
  /// nothing else changed (#403).
  ///
  /// [existing] is the copy the form was opened on. Written back, it put
  /// the form's old name, count and notes over whatever another device
  /// had changed since, and "Rückgängig" then brought back the old state
  /// as the newest version, so the other device's edit was gone
  /// everywhere.
  Future<void> deleteItem(InventoryItem existing) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final row = await _stored(existing.clientId);
      if (row == null || row.deletedAt != null) return;
      await _db.upsertInventoryItem(
        row
            .toCompanion(false)
            .copyWith(
              deletedAt: Value(now),
              updatedAt: Value(now),
              dirty: const Value(true),
            ),
      );
    });
  }
}

final inventoryControllerProvider = Provider.autoDispose
    .family<InventoryController, String>(
      (ref, householdId) => InventoryController(
        ref.watch(appDatabaseProvider),
        householdId,
      ),
    );
