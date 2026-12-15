import 'package:drift/drift.dart' show TableUpdateQuery, Value;
import 'package:preppsuite_flutter/features/inventory/application/inventory_numbers.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_csv_import.dart';
import 'package:preppsuite_flutter/features/sharing/application/snapshot_exchange.dart';
import 'package:preppsuite_flutter/features/sharing/application/device_snapshot.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:preppsuite_flutter/model/categories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_controller.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_providers.dart';
import 'package:preppsuite_flutter/features/inventory/application/item_package.dart';
import 'package:preppsuite_flutter/features/inventory/application/supply_calculator.dart';
import 'package:preppsuite_flutter/features/inventory/application/package_nutrition.dart';
import 'package:preppsuite_flutter/features/inventory/application/refill_reminder_planner.dart';
import 'package:preppsuite_flutter/features/inventory/application/stock_today.dart';
import 'package:preppsuite_flutter/local_db/database.dart';

void main() {
  const householdId = 'household-1';
  late AppDatabase db;
  late ProviderContainer container;
  late InventoryController controller;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
      ],
    );
    controller = container.read(inventoryControllerProvider(householdId));
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<InventoryItem> storedItem() async {
    final items = await db.watchInventoryItems(householdId).first;
    return items.single;
  }

  Future<void> addItem({double quantity = 5, double? minQuantity}) {
    return db.upsertInventoryItem(
      InventoryItemsCompanion.insert(
        clientId: 'a',
        householdId: householdId,
        name: 'Nudeln',
        category: 'food',
        quantity: quantity,
        unit: 'Stk',
        storageLocation: 'Keller',
        minQuantity: Value(minQuantity),
        updatedAt: DateTime.utc(2026),
        dirty: const Value(false),
      ),
    );
  }

  test(
    'finite inputs cannot overflow derived food, packages or medication dates',
    () async {
      expect(
        validInventoryNumbers(
          quantity: 1e308,
          nutrition: const PackageNutrition(kcal: 1e308),
        ),
        isFalse,
      );
      expect(validInventoryNumbers(quantity: 1, dailyDose: 1e-300), isFalse);
      expect(
        validInventoryNumbers(quantity: 1e308, packageSize: 1e-300),
        isFalse,
      );
      await expectLater(
        controller.addItem(
          name: 'test',
          category: InventoryItemCategory.medical,
          quantity: 1,
          dailyDose: 1e-300,
          unit: 'Stk',
          storageLocation: 'box',
        ),
        throwsA(isA<InvalidInventoryNumbers>()),
      );
      expect(await db.inventoryItemsForSync(householdId), isEmpty);
      await addItem(quantity: 1e308);
      final item = (await storedItem()).copyWith(category: 'water', unit: 'l');
      expect(
        () => calculateSupply(items: [item, item], days: 1),
        throwsA(isA<InvalidInventoryNumbers>()),
      );
    },
  );

  test(
    'all controller paths reject nonfinite numbers without writing',
    () async {
      for (final number in [double.infinity, double.nan, -1.0]) {
        await expectLater(
          controller.addItem(
            name: 'test',
            category: InventoryItemCategory.water,
            quantity: number,
            unit: 'l',
            storageLocation: 'box',
          ),
          throwsA(isA<InvalidInventoryNumbers>()),
        );
      }
      const valid = ParsedInventoryRow(
        name: 'test',
        category: InventoryItemCategory.water,
        quantity: 1,
        unit: 'l',
        storageLocation: 'box',
      );
      const invalid = ParsedInventoryRow(
        name: 'test',
        category: InventoryItemCategory.water,
        quantity: double.infinity,
        unit: 'l',
        storageLocation: 'box',
      );
      await expectLater(
        controller.addItemsBulk([valid, invalid]),
        throwsA(isA<InvalidInventoryNumbers>()),
      );
      expect(await db.inventoryItemsForSync(householdId), isEmpty);
      await addItem();
      final item = await storedItem();
      await expectLater(
        controller.consumeQuantity(item, double.infinity),
        throwsA(isA<InvalidInventoryNumbers>()),
      );
      await expectLater(
        controller.countInMeasure(
          item,
          perPackage: double.infinity,
          measure: 'g',
        ),
        throwsA(isA<InvalidInventoryNumbers>()),
      );
      expect((await storedItem()).quantity, 5);
    },
  );
  test(
    'invalid legacy values do not block an unrelated incoming row',
    () async {
      await addItem(quantity: double.infinity);
      final row = encodeInventoryItem(await storedItem());
      final snapshot = DeviceSnapshot(
        deviceId: 'remote',
        householdId: householdId,
        writtenAt: DateTime.now().toUtc(),
        inventoryItems: [
          {...row, 'clientId': 'b', 'quantity': 2},
        ],
      );
      expect(await applyHouseholdSnapshot(db, snapshot), 1);
      expect(await db.inventoryItemsForSync(householdId), hasLength(2));
    },
  );
  test(
    'legacy invalid stock is excluded, repairable and deletable with undo',
    () async {
      await addItem(quantity: double.infinity);
      final item = await storedItem();
      expect(calculateSupply(items: [item], days: 1).caloriesCurrent, 0);
      await expectLater(
        readHouseholdSnapshot(db, deviceId: 'test', householdId: householdId),
        throwsA(isA<InvalidInventoryNumbers>()),
      );
      await controller.deleteItem(item);
      final snapshot = await readHouseholdSnapshot(
        db,
        deviceId: 'test',
        householdId: householdId,
      );
      expect(snapshot.encode(), contains('deletedAt'));
      expect(snapshot.inventoryItems.single['quantity'], 0);
      await controller.restoreItem(item.clientId);
      expect((await storedItem()).quantity, double.infinity);
      await controller.updateItem(
        await storedItem(),
        name: 'fixed',
        category: InventoryItemCategory.water,
        quantity: 2,
        unit: 'l',
        storageLocation: 'box',
      );
      expect(
        calculateSupply(
          items: [await storedItem()],
          days: 1,
        ).waterCurrentLiters,
        2,
      );
      expect(
        (await readHouseholdSnapshot(
          db,
          deviceId: 'test',
          householdId: householdId,
        )).encode(),
        isNotEmpty,
      );
    },
  );

  group('a row changed after the screen opened it (#403)', () {
    // What a sync brings in from the laptop while the form or the consume
    // dialog is open on this device.
    Future<void> laptopEdits(InventoryItem row) async {
      final snapshot = DeviceSnapshot(
        deviceId: 'laptop',
        householdId: householdId,
        writtenAt: DateTime.now().toUtc(),
        inventoryItems: [
          {
            ...encodeInventoryItem(row),
            'name': 'Vollkornnudeln',
            'quantity': 8.0,
            'notes': 'vom Laptop',
            'updatedAt': DateTime.now()
                .toUtc()
                .add(const Duration(minutes: 1))
                .toIso8601String(),
          },
        ],
      );
      expect(await applyHouseholdSnapshot(db, snapshot), 1);
    }

    Future<InventoryItem> storedEvenIfDeleted() async =>
        (await db.inventoryItemsForSync(householdId)).single;

    test('deleting keeps the other device\'s edit, and so does undo', () async {
      await addItem(quantity: 5);
      final opened = await storedItem();
      await laptopEdits(opened);

      await controller.deleteItem(opened);

      final tombstone = await storedEvenIfDeleted();
      expect(tombstone.deletedAt, isNotNull);
      expect(tombstone.dirty, isTrue);
      expect(tombstone.name, 'Vollkornnudeln');
      expect(tombstone.quantity, 8);
      expect(tombstone.notes, 'vom Laptop');

      await controller.restoreItem(opened.clientId);
      final restored = await storedItem();
      expect(restored.name, 'Vollkornnudeln');
      expect(restored.quantity, 8);
      expect(restored.notes, 'vom Laptop');
    });

    test('consuming takes off what is stored, and keeps the rest', () async {
      await addItem(quantity: 5);
      final opened = await storedItem();
      await laptopEdits(opened);

      await controller.consumeQuantity(opened, 2);

      final after = await storedItem();
      expect(after.quantity, 6);
      expect(after.name, 'Vollkornnudeln');
      expect(after.notes, 'vom Laptop');
      expect(after.dirty, isTrue);
    });

    test('confirming a battery check keeps the rest of the edit', () async {
      await addItem(quantity: 5);
      final opened = await storedItem();
      await laptopEdits(opened);

      final at = DateTime.utc(2026, 11, 26, 9);
      await controller.markCharged(opened, at: at);

      final after = await storedItem();
      expect(after.chargeCheckedAt?.toUtc(), at);
      expect(after.name, 'Vollkornnudeln');
      expect(after.quantity, 8);
    });

    test('counting in a measure converts what is stored', () async {
      await addItem(quantity: 6);
      await db.customStatement("UPDATE inventory_items SET unit = 'Dose'");
      final opened = await storedItem();
      await laptopEdits(opened);

      await controller.countInMeasure(opened, perPackage: 400, measure: 'g');

      final after = await storedItem();
      expect(after.quantity, 3200);
      expect(after.unit, 'g');
      expect(after.name, 'Vollkornnudeln');
    });

    test('and not a second time once another device has', () async {
      await addItem(quantity: 6);
      await db.customStatement("UPDATE inventory_items SET unit = 'Dose'");
      final opened = await storedItem();
      await controller.countInMeasure(
        await storedItem(),
        perPackage: 400,
        measure: 'g',
      );

      await controller.countInMeasure(opened, perPackage: 400, measure: 'g');

      expect((await storedItem()).quantity, 2400);
    });

    test('consuming what was deleted meanwhile brings nothing back', () async {
      await addItem(quantity: 5);
      final opened = await storedItem();
      await controller.deleteItem(opened);

      await controller.consumeQuantity(opened, 2);

      final row = await storedEvenIfDeleted();
      expect(row.deletedAt, isNotNull);
      expect(row.quantity, 5);
    });
  });

  test(
    'undo restores a deletion with a newer version and can sync again',
    () async {
      await addItem(quantity: 7, minQuantity: 9);
      final before = await storedItem();
      await controller.deleteItem(before);
      final deleted = (await db.dirtyInventoryItems(householdId)).single;
      expect(await db.watchInventoryItems(householdId).first, isEmpty);
      await controller.restoreItem(before.clientId);
      final restored = await storedItem();
      expect(restored.quantity, 7);
      expect(restored.minQuantity, 9);
      expect(restored.updatedAt.isAfter(deleted.updatedAt), isTrue);
      expect(restored.dirty, isTrue);
      await controller.restoreItem(before.clientId);
      expect((await storedItem()).updatedAt, restored.updatedAt);
    },
  );

  group('countInMeasure (#109)', () {
    test('six tins become grams, the tin stays the package', () async {
      await addItem(quantity: 6, minQuantity: 2);
      await db.customStatement(
        "UPDATE inventory_items SET unit = 'Dose', calories = 120",
      );

      await controller.countInMeasure(
        await storedItem(),
        perPackage: 400,
        measure: 'g',
      );

      final item = await storedItem();
      expect(item.quantity, 2400);
      expect(item.unit, 'g');
      expect(item.minQuantity, 800);
      expect(item.packageName, 'Dose');
      expect(item.packageSize, 400);
      expect(item.dirty, isTrue);
      // What the change is for: the calculator counts it now, 2400 g at
      // 120 kcal per 100 g.
      expect(
        calculateSupply(items: [item], days: 1).caloriesCurrent,
        2880,
      );
      expect(foodWithoutMeasure([item]), isEmpty);

      // And one tin is still one tin at the shelf.
      await controller.consumeQuantity(item, ItemPackage.of(item)!.size);
      expect((await storedItem()).quantity, 2000);
    });

    test('a size of nothing changes nothing', () async {
      await addItem(quantity: 6);
      await controller.countInMeasure(
        await storedItem(),
        perPackage: 0,
        measure: 'g',
      );
      expect((await storedItem()).unit, 'Stk');
      expect((await storedItem()).quantity, 6);
    });
  });

  group('bookPurchases (#265)', () {
    test('adds to what is stored, counts it, and marks it', () async {
      await addItem(quantity: 1, minQuantity: 4);
      // Another device booked one down after the list was drawn: the
      // purchase adds to that, not to the list's 1.
      await db.upsertInventoryItem(
        (await storedItem())
            .toCompanion(false)
            .copyWith(quantity: const Value(0.5)),
      );

      final booked = await controller.bookPurchases({'a': 3});

      final item = await storedItem();
      expect(booked, {'a': 3});
      expect(item.quantity, 3.5);
      expect(item.dirty, isTrue);
      expect(item.stockCountedAt, isNotNull);
      expect(item.name, 'Nudeln');
      expect(item.minQuantity, 4);
    });

    test('all lines in one commit', () async {
      await addItem(quantity: 1, minQuantity: 4);
      await db.upsertInventoryItem(
        InventoryItemsCompanion.insert(
          clientId: 'b',
          householdId: householdId,
          name: 'Reis',
          category: 'food',
          quantity: 0,
          unit: 'kg',
          storageLocation: 'Keller',
          updatedAt: DateTime.utc(2026),
        ),
      );
      var commits = 0;
      final listening = db
          .tableUpdates(TableUpdateQuery.onTable(db.inventoryItems))
          .listen((_) => commits++);

      await controller.bookPurchases({'a': 3, 'b': 2});
      await pumpEventQueue();
      await listening.cancel();

      expect(commits, 1);
    });

    test('a deleted item is left alone, and not reported booked', () async {
      await addItem(quantity: 1);
      await controller.deleteItem(await storedItem());

      expect(await controller.bookPurchases({'a': 3}), isEmpty);
    });

    test('nought, a negative or an endless amount books nothing', () async {
      await addItem(quantity: 1);
      for (final amount in [0.0, -1.0, double.infinity, double.nan]) {
        await expectLater(
          controller.bookPurchases({'a': amount}),
          throwsA(isA<InvalidInventoryNumbers>()),
          reason: '$amount',
        );
      }
      expect((await storedItem()).quantity, 1);
    });

    test('can be taken back, from what is stored then', () async {
      await addItem(quantity: 1, minQuantity: 4);
      final booked = await controller.bookPurchases({'a': 3});

      await controller.takeBackPurchases(booked);

      final item = await storedItem();
      expect(item.quantity, 1);
      expect(item.dirty, isTrue);
    });
  });

  group('a pack in daily use (#268)', () {
    // Thirty tablets at one a day, counted twenty days ago: ten are left.
    Future<void> addPack({int? refillLeadDays = 7, int countedDaysAgo = 20}) {
      final today = DateTime.now();
      return db.upsertInventoryItem(
        InventoryItemsCompanion.insert(
          clientId: 'a',
          householdId: householdId,
          name: 'Ramipril',
          category: InventoryItemCategory.medical.name,
          quantity: 30,
          unit: 'Tablette',
          storageLocation: 'Hausapotheke',
          minQuantity: const Value(30),
          dailyDose: const Value(1),
          refillLeadDays: Value(refillLeadDays),
          stockCountedAt: Value(
            DateTime(
              today.year,
              today.month,
              today.day - countedDaysAgo,
              12,
            ).toUtc(),
          ),
          updatedAt: DateTime.utc(2026),
          dirty: const Value(false),
        ),
      );
    }

    bool countedToday(InventoryItem item) {
      final counted = item.stockCountedAt!.toLocal();
      final today = DateTime.now();
      return counted.year == today.year &&
          counted.month == today.month &&
          counted.day == today.day;
    }

    test(
      'a purchase adds to what is left today, not to the old count',
      () async {
        await addPack();

        await controller.bookPurchases({'a': 30});

        final item = await storedItem();
        expect(item.quantity, 40);
        expect(countedToday(item), isTrue);
      },
    );

    test('a use is taken from what is left today', () async {
      await addPack();

      await controller.consumeQuantity(await storedItem(), 2);

      final item = await storedItem();
      expect(item.quantity, 8);
      expect(countedToday(item), isTrue);
    });

    test('a reserve put into daily use is counted from today', () async {
      await addPack(refillLeadDays: null, countedDaysAgo: 60);
      final reserve = await storedItem();

      await controller.updateItem(
        reserve,
        name: reserve.name,
        category: InventoryItemCategory.medical,
        quantity: reserve.quantity,
        unit: reserve.unit,
        storageLocation: reserve.storageLocation,
        minQuantity: reserve.minQuantity,
        dailyDose: reserve.dailyDose,
        refillLeadDays: 7,
      );

      final item = await storedItem();
      expect(item.quantity, 30);
      expect(countedToday(item), isTrue);
    });

    test('a new pack as big as the last is a new count (#471)', () async {
      // Thirty counted thirty days ago at one a day: none left, and the
      // new pack holds thirty again.
      await addPack(countedDaysAgo: 30);
      final pack = await storedItem();
      expect(stockToday(pack), 0);

      await controller.updateItem(
        pack,
        name: pack.name,
        category: InventoryItemCategory.medical,
        quantity: 30,
        unit: pack.unit,
        storageLocation: pack.storageLocation,
        minQuantity: pack.minQuantity,
        dailyDose: pack.dailyDose,
        refillLeadDays: pack.refillLeadDays,
      );

      final item = await storedItem();
      expect(countedToday(item), isTrue);
      expect(stockToday(item), 30);
      final now = DateTime.now();
      final reminder = planRefillReminders(items: [item], now: now).single;
      expect(reminder.fireAt.isAfter(now), isTrue);
    });

    test('renaming it still leaves the count where it was', () async {
      await addPack(countedDaysAgo: 0);
      final pack = await storedItem();

      await controller.updateItem(
        pack,
        name: 'Ramipril 5 mg',
        category: InventoryItemCategory.medical,
        quantity: pack.quantity,
        unit: pack.unit,
        storageLocation: pack.storageLocation,
        minQuantity: pack.minQuantity,
        dailyDose: pack.dailyDose,
        refillLeadDays: pack.refillLeadDays,
      );

      expect((await storedItem()).stockCountedAt, pack.stockCountedAt);
    });
  });

  group('consumeQuantity', () {
    test('subtracts the amount and marks the row dirty for sync', () async {
      await addItem(quantity: 5);

      await controller.consumeQuantity(await storedItem(), 2);

      final item = await storedItem();
      expect(item.quantity, 3);
      expect(item.dirty, isTrue, reason: 'the change has to reach the server');
    });

    test('deducting everything leaves the item in place at zero', () async {
      // An emptied staple must stay visible: it is exactly what the
      // low-stock badge and the missing-equipment report exist for.
      await addItem(quantity: 2, minQuantity: 1);

      await controller.consumeQuantity(await storedItem(), 2);

      final item = await storedItem();
      expect(item.quantity, 0);
      expect(item.deletedAt, isNull, reason: 'never tombstoned by consuming');
    });

    test(
      'never goes negative, even if more is deducted than is there',
      () async {
        await addItem(quantity: 1);

        await controller.consumeQuantity(await storedItem(), 5);

        expect((await storedItem()).quantity, 0);
      },
    );

    test('leaves every other field untouched', () async {
      await addItem(quantity: 5, minQuantity: 2);
      final before = await storedItem();

      await controller.consumeQuantity(before, 1);
      final after = await storedItem();

      expect(after.name, before.name);
      expect(after.unit, before.unit);
      expect(after.storageLocation, before.storageLocation);
      expect(after.minQuantity, before.minQuantity);
      expect(after.category, before.category);
      expect(after.clientId, before.clientId);
    });

    test('stamps a fresh updatedAt so last-write-wins can order it', () async {
      await addItem(quantity: 5);
      final before = await storedItem();

      await controller.consumeQuantity(before, 1);

      expect((await storedItem()).updatedAt.isAfter(before.updatedAt), isTrue);
    });
  });

  group('nutrition', () {
    const scanned = PackageNutrition(
      kcal: 1750,
      proteinGrams: 42.5,
      carbohydrateGrams: 300,
      fatGrams: 8,
      fiberGrams: 15,
    );

    test('what the scan read is what the row holds', () async {
      await controller.addItem(
        name: 'Haferflocken',
        category: InventoryItemCategory.food,
        quantity: 1,
        unit: 'Packung',
        storageLocation: 'Keller',
        nutrition: scanned,
      );

      final item = await storedItem();
      expect(item.calories, 1750);
      expect(item.proteinGrams, 42.5);
      expect(item.carbohydrateGrams, 300);
      expect(item.fatGrams, 8);
      expect(item.fiberGrams, 15);
    });

    test('using some of an item keeps its nutrition', () async {
      // Consuming rewrites the whole row, so a column the rewrite forgets
      // is silently emptied — which is how a scanned label would be lost
      // the first time anyone ate from the packet.
      await controller.addItem(
        name: 'Haferflocken',
        category: InventoryItemCategory.food,
        quantity: 2,
        unit: 'Packung',
        storageLocation: 'Keller',
        nutrition: scanned,
      );

      await controller.consumeQuantity(await storedItem(), 1);

      final item = await storedItem();
      expect(item.quantity, 1);
      expect(item.calories, 1750);
      expect(item.proteinGrams, 42.5);
      expect(item.fiberGrams, 15);
    });

    test('an item nobody scanned keeps four nulls, not four zeroes', () async {
      await controller.addItem(
        name: 'Kerzen',
        category: InventoryItemCategory.other,
        quantity: 10,
        unit: 'Stk',
        storageLocation: 'Keller',
      );

      final item = await storedItem();
      expect(item.calories, isNull);
      expect(item.proteinGrams, isNull);
      expect(item.carbohydrateGrams, isNull);
      expect(item.fatGrams, isNull);
      expect(item.fiberGrams, isNull);
    });
  });

  /// A package is a second way to say an amount (#90). These hold the
  /// two things that make it worth having: it survives every rewrite of
  /// the row, and taking one jar off takes that jar's calories off the
  /// supply total.
  group('package', () {
    const jar = ItemPackage(name: 'Glas', size: 370);

    Future<void> addJars() => controller.addItem(
      name: 'Bohnen',
      category: InventoryItemCategory.food,
      quantity: 1110,
      unit: 'g',
      storageLocation: 'Keller',
      package: jar,
      nutrition: const PackageNutrition(kcal: 100),
    );

    test('what the form names is what the row holds', () async {
      await addJars();

      final item = await storedItem();
      expect(item.packageName, 'Glas');
      expect(item.packageSize, 370);
    });

    test('consuming keeps the package', () async {
      await addJars();

      await controller.consumeQuantity(await storedItem(), 370);

      final item = await storedItem();
      expect(item.quantity, 740);
      expect(ItemPackage.of(item)?.size, 370);
    });

    test('one jar consumed is one jar of calories gone', () async {
      await addJars();
      int kcal(InventoryItem item) =>
          calculateSupply(items: [item], days: 10).caloriesCurrent;
      final before = await storedItem();
      expect(kcal(before), 1110);

      await controller.consumeQuantity(before, jar.toUnits(1));

      expect(kcal(await storedItem()), 740);
    });

    test('an edit without a package removes it', () async {
      await addJars();
      final item = await storedItem();

      await controller.updateItem(
        item,
        name: item.name,
        category: InventoryItemCategory.food,
        quantity: item.quantity,
        unit: item.unit,
        storageLocation: item.storageLocation,
      );

      final edited = await storedItem();
      expect(edited.packageName, isNull);
      expect(edited.packageSize, isNull);
    });
  });

  test('a barcode taken off in the form is gone (#473)', () async {
    await controller.addItem(
      name: 'Nudeln',
      category: InventoryItemCategory.food,
      quantity: 500,
      unit: 'g',
      storageLocation: 'Keller',
      barcode: '4000000000000',
      offProductId: '4000000000000',
    );
    final item = await storedItem();
    expect(item.barcode, '4000000000000');

    await controller.updateItem(
      item,
      name: item.name,
      category: InventoryItemCategory.food,
      quantity: item.quantity,
      unit: item.unit,
      storageLocation: item.storageLocation,
    );

    final edited = await storedItem();
    expect(edited.barcode, isNull);
    expect(edited.offProductId, isNull);
    expect(
      await db.findInventoryItemByBarcode(householdId, '4000000000000'),
      isNull,
    );
  });

  /// Guards a bug that silently lost every edit to an already-synced row:
  /// `dirty` defaults to true only on INSERT, and `insertOnConflictUpdate`
  /// leaves out any column the companion does not set — so an update wrote
  /// the new values but left `dirty` at false, and the change was never
  /// picked up for push. Deletions were affected too, meaning a row deleted
  /// on one device stayed on every other one.
  group('every local write marks the row for push', () {
    test('after editing', () async {
      await addItem(quantity: 5);

      await controller.updateItem(
        await storedItem(),
        name: 'Reis',
        category: InventoryItemCategory.food,
        quantity: 5,
        unit: 'Stk',
        storageLocation: 'Keller',
      );

      expect((await storedItem()).dirty, isTrue);
    });

    test('after consuming', () async {
      await addItem(quantity: 5);

      await controller.consumeQuantity(await storedItem(), 1);

      expect((await storedItem()).dirty, isTrue);
    });

    test('after deleting', () async {
      await addItem(quantity: 5);

      await controller.deleteItem(await storedItem());

      final tombstoned = await db.dirtyInventoryItems(householdId);
      expect(tombstoned.single.deletedAt, isNotNull);
      expect(
        tombstoned.single.dirty,
        isTrue,
        reason: 'otherwise the deletion never reaches the other devices',
      );
    });
  });

  /// A pack in daily use is counted down from the day it was last counted
  /// (#150), so what counts as a count decides when it runs out.
  group('the count of a medicine', () {
    Future<void> addPills() => controller.addItem(
      name: 'Ramipril',
      category: InventoryItemCategory.medical,
      quantity: 60,
      unit: 'Tabletten',
      storageLocation: 'Bad',
      dailyDose: 2,
      memberId: 'member-1',
      refillLeadDays: 14,
    );

    test('is taken when the medicine is entered', () async {
      final before = DateTime.now().toUtc();
      await addPills();

      final item = await storedItem();
      expect(item.memberId, 'member-1');
      expect(item.refillLeadDays, 14);
      expect(
        item.stockCountedAt!.isBefore(
          before.subtract(const Duration(seconds: 1)),
        ),
        isFalse,
      );
    });

    test('stays where it was when only the name changes', () async {
      await addPills();
      final item = await storedItem();
      // Earlier today: on a later day the form offers what is left, and
      // the old count typed back is a new pack (#471).
      final today = DateTime.now();
      final counted = DateTime(today.year, today.month, today.day).toUtc();
      await db.upsertInventoryItem(
        item.toCompanion(false).copyWith(stockCountedAt: Value(counted)),
      );

      await controller.updateItem(
        await storedItem(),
        name: 'Ramipril 5 mg',
        category: InventoryItemCategory.medical,
        quantity: 60,
        unit: 'Tabletten',
        storageLocation: 'Bad',
        dailyDose: 2,
        memberId: 'member-1',
        refillLeadDays: 14,
      );

      final renamed = await storedItem();
      expect(renamed.name, 'Ramipril 5 mg');
      expect(renamed.stockCountedAt?.toUtc(), counted);
    });

    test('moves when a new figure is typed in', () async {
      await addPills();
      final item = await storedItem();
      final counted = DateTime.utc(2026, 9, 1);
      await db.upsertInventoryItem(
        item.toCompanion(false).copyWith(stockCountedAt: Value(counted)),
      );

      await controller.updateItem(
        await storedItem(),
        name: 'Ramipril',
        category: InventoryItemCategory.medical,
        quantity: 100,
        unit: 'Tabletten',
        storageLocation: 'Bad',
        dailyDose: 2,
        refillLeadDays: 14,
      );

      final recounted = await storedItem();
      expect(recounted.stockCountedAt!.toUtc().isAfter(counted), isTrue);
      expect(recounted.memberId, isNull);
    });

    test('moves when some is booked down', () async {
      await addPills();
      final item = await storedItem();
      // Ten days ago, at two a day: forty are left before the two booked
      // down (#268).
      final today = DateTime.now();
      final counted = DateTime(
        today.year,
        today.month,
        today.day - 10,
        12,
      ).toUtc();
      await db.upsertInventoryItem(
        item.toCompanion(false).copyWith(stockCountedAt: Value(counted)),
      );

      await controller.consumeQuantity(await storedItem(), 2);

      final booked = await storedItem();
      expect(booked.quantity, 38);
      expect(booked.stockCountedAt!.toUtc().isAfter(counted), isTrue);
      // Booking down is not editing: whose it is and the reminder stay.
      expect(booked.memberId, 'member-1');
      expect(booked.refillLeadDays, 14);
    });
  });

  group('booking out what a blackout spoilt (#276)', () {
    test('everything chosen goes to nought, and stays in the stores', () async {
      await addItem(quantity: 5, minQuantity: 2);

      final taken = await controller.bookOutAll(['a', 'not-there']);

      expect(taken, {'a': 5});
      final item = await storedItem();
      expect(item.quantity, 0);
      expect(item.deletedAt, isNull);
      expect(item.dirty, isTrue);
      expect(item.stockCountedAt, isNotNull);
    });

    test('what is already at nought is not booked, and not undone', () async {
      await addItem(quantity: 0);

      expect(await controller.bookOutAll(['a']), isEmpty);
    });

    test('putting it back is the stock as it was', () async {
      await addItem(quantity: 5, minQuantity: 2);

      final taken = await controller.bookOutAll(['a']);
      await controller.bookPurchases(taken);

      expect((await storedItem()).quantity, 5);
    });
  });
}
