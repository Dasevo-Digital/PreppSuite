// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $InventoryItemsTable extends InventoryItems
    with TableInfo<$InventoryItemsTable, InventoryItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InventoryItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientIdMeta = const VerificationMeta(
    'clientId',
  );
  @override
  late final GeneratedColumn<String> clientId = GeneratedColumn<String>(
    'client_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _barcodeMeta = const VerificationMeta(
    'barcode',
  );
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _offProductIdMeta = const VerificationMeta(
    'offProductId',
  );
  @override
  late final GeneratedColumn<String> offProductId = GeneratedColumn<String>(
    'off_product_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<double> quantity = GeneratedColumn<double>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storageLocationMeta = const VerificationMeta(
    'storageLocation',
  );
  @override
  late final GeneratedColumn<String> storageLocation = GeneratedColumn<String>(
    'storage_location',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expirationDateMeta = const VerificationMeta(
    'expirationDate',
  );
  @override
  late final GeneratedColumn<DateTime> expirationDate =
      GeneratedColumn<DateTime>(
        'expiration_date',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _minQuantityMeta = const VerificationMeta(
    'minQuantity',
  );
  @override
  late final GeneratedColumn<double> minQuantity = GeneratedColumn<double>(
    'min_quantity',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _caloriesMeta = const VerificationMeta(
    'calories',
  );
  @override
  late final GeneratedColumn<double> calories = GeneratedColumn<double>(
    'calories',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _proteinGramsMeta = const VerificationMeta(
    'proteinGrams',
  );
  @override
  late final GeneratedColumn<double> proteinGrams = GeneratedColumn<double>(
    'protein_grams',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _carbohydrateGramsMeta = const VerificationMeta(
    'carbohydrateGrams',
  );
  @override
  late final GeneratedColumn<double> carbohydrateGrams =
      GeneratedColumn<double>(
        'carbohydrate_grams',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _fatGramsMeta = const VerificationMeta(
    'fatGrams',
  );
  @override
  late final GeneratedColumn<double> fatGrams = GeneratedColumn<double>(
    'fat_grams',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fiberGramsMeta = const VerificationMeta(
    'fiberGrams',
  );
  @override
  late final GeneratedColumn<double> fiberGrams = GeneratedColumn<double>(
    'fiber_grams',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dailyDoseMeta = const VerificationMeta(
    'dailyDose',
  );
  @override
  late final GeneratedColumn<double> dailyDose = GeneratedColumn<double>(
    'daily_dose',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _foodGroupMeta = const VerificationMeta(
    'foodGroup',
  );
  @override
  late final GeneratedColumn<String> foodGroup = GeneratedColumn<String>(
    'food_group',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _packageNameMeta = const VerificationMeta(
    'packageName',
  );
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
    'package_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _packageSizeMeta = const VerificationMeta(
    'packageSize',
  );
  @override
  late final GeneratedColumn<double> packageSize = GeneratedColumn<double>(
    'package_size',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _expiryLeadDaysMeta = const VerificationMeta(
    'expiryLeadDays',
  );
  @override
  late final GeneratedColumn<String> expiryLeadDays = GeneratedColumn<String>(
    'expiry_lead_days',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _memberIdMeta = const VerificationMeta(
    'memberId',
  );
  @override
  late final GeneratedColumn<String> memberId = GeneratedColumn<String>(
    'member_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _refillLeadDaysMeta = const VerificationMeta(
    'refillLeadDays',
  );
  @override
  late final GeneratedColumn<int> refillLeadDays = GeneratedColumn<int>(
    'refill_lead_days',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stockCountedAtMeta = const VerificationMeta(
    'stockCountedAt',
  );
  @override
  late final GeneratedColumn<DateTime> stockCountedAt =
      GeneratedColumn<DateTime>(
        'stock_counted_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _chargeEveryDaysMeta = const VerificationMeta(
    'chargeEveryDays',
  );
  @override
  late final GeneratedColumn<int> chargeEveryDays = GeneratedColumn<int>(
    'charge_every_days',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chargeCheckedAtMeta = const VerificationMeta(
    'chargeCheckedAt',
  );
  @override
  late final GeneratedColumn<DateTime> chargeCheckedAt =
      GeneratedColumn<DateTime>(
        'charge_checked_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoPathMeta = const VerificationMeta(
    'photoPath',
  );
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
    'photo_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _secondPhotoPathMeta = const VerificationMeta(
    'secondPhotoPath',
  );
  @override
  late final GeneratedColumn<String> secondPhotoPath = GeneratedColumn<String>(
    'second_photo_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _thirdPhotoPathMeta = const VerificationMeta(
    'thirdPhotoPath',
  );
  @override
  late final GeneratedColumn<String> thirdPhotoPath = GeneratedColumn<String>(
    'third_photo_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoHashesMeta = const VerificationMeta(
    'photoHashes',
  );
  @override
  late final GeneratedColumn<String> photoHashes = GeneratedColumn<String>(
    'photo_hashes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientId,
    householdId,
    name,
    category,
    barcode,
    offProductId,
    quantity,
    unit,
    storageLocation,
    expirationDate,
    minQuantity,
    calories,
    proteinGrams,
    carbohydrateGrams,
    fatGrams,
    fiberGrams,
    dailyDose,
    foodGroup,
    packageName,
    packageSize,
    expiryLeadDays,
    memberId,
    refillLeadDays,
    stockCountedAt,
    chargeEveryDays,
    chargeCheckedAt,
    notes,
    photoPath,
    secondPhotoPath,
    thirdPhotoPath,
    photoHashes,
    updatedAt,
    deletedAt,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'inventory_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<InventoryItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_id')) {
      context.handle(
        _clientIdMeta,
        clientId.isAcceptableOrUnknown(data['client_id']!, _clientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clientIdMeta);
    }
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    }
    if (data.containsKey('off_product_id')) {
      context.handle(
        _offProductIdMeta,
        offProductId.isAcceptableOrUnknown(
          data['off_product_id']!,
          _offProductIdMeta,
        ),
      );
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    } else if (isInserting) {
      context.missing(_quantityMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('storage_location')) {
      context.handle(
        _storageLocationMeta,
        storageLocation.isAcceptableOrUnknown(
          data['storage_location']!,
          _storageLocationMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_storageLocationMeta);
    }
    if (data.containsKey('expiration_date')) {
      context.handle(
        _expirationDateMeta,
        expirationDate.isAcceptableOrUnknown(
          data['expiration_date']!,
          _expirationDateMeta,
        ),
      );
    }
    if (data.containsKey('min_quantity')) {
      context.handle(
        _minQuantityMeta,
        minQuantity.isAcceptableOrUnknown(
          data['min_quantity']!,
          _minQuantityMeta,
        ),
      );
    }
    if (data.containsKey('calories')) {
      context.handle(
        _caloriesMeta,
        calories.isAcceptableOrUnknown(data['calories']!, _caloriesMeta),
      );
    }
    if (data.containsKey('protein_grams')) {
      context.handle(
        _proteinGramsMeta,
        proteinGrams.isAcceptableOrUnknown(
          data['protein_grams']!,
          _proteinGramsMeta,
        ),
      );
    }
    if (data.containsKey('carbohydrate_grams')) {
      context.handle(
        _carbohydrateGramsMeta,
        carbohydrateGrams.isAcceptableOrUnknown(
          data['carbohydrate_grams']!,
          _carbohydrateGramsMeta,
        ),
      );
    }
    if (data.containsKey('fat_grams')) {
      context.handle(
        _fatGramsMeta,
        fatGrams.isAcceptableOrUnknown(data['fat_grams']!, _fatGramsMeta),
      );
    }
    if (data.containsKey('fiber_grams')) {
      context.handle(
        _fiberGramsMeta,
        fiberGrams.isAcceptableOrUnknown(data['fiber_grams']!, _fiberGramsMeta),
      );
    }
    if (data.containsKey('daily_dose')) {
      context.handle(
        _dailyDoseMeta,
        dailyDose.isAcceptableOrUnknown(data['daily_dose']!, _dailyDoseMeta),
      );
    }
    if (data.containsKey('food_group')) {
      context.handle(
        _foodGroupMeta,
        foodGroup.isAcceptableOrUnknown(data['food_group']!, _foodGroupMeta),
      );
    }
    if (data.containsKey('package_name')) {
      context.handle(
        _packageNameMeta,
        packageName.isAcceptableOrUnknown(
          data['package_name']!,
          _packageNameMeta,
        ),
      );
    }
    if (data.containsKey('package_size')) {
      context.handle(
        _packageSizeMeta,
        packageSize.isAcceptableOrUnknown(
          data['package_size']!,
          _packageSizeMeta,
        ),
      );
    }
    if (data.containsKey('expiry_lead_days')) {
      context.handle(
        _expiryLeadDaysMeta,
        expiryLeadDays.isAcceptableOrUnknown(
          data['expiry_lead_days']!,
          _expiryLeadDaysMeta,
        ),
      );
    }
    if (data.containsKey('member_id')) {
      context.handle(
        _memberIdMeta,
        memberId.isAcceptableOrUnknown(data['member_id']!, _memberIdMeta),
      );
    }
    if (data.containsKey('refill_lead_days')) {
      context.handle(
        _refillLeadDaysMeta,
        refillLeadDays.isAcceptableOrUnknown(
          data['refill_lead_days']!,
          _refillLeadDaysMeta,
        ),
      );
    }
    if (data.containsKey('stock_counted_at')) {
      context.handle(
        _stockCountedAtMeta,
        stockCountedAt.isAcceptableOrUnknown(
          data['stock_counted_at']!,
          _stockCountedAtMeta,
        ),
      );
    }
    if (data.containsKey('charge_every_days')) {
      context.handle(
        _chargeEveryDaysMeta,
        chargeEveryDays.isAcceptableOrUnknown(
          data['charge_every_days']!,
          _chargeEveryDaysMeta,
        ),
      );
    }
    if (data.containsKey('charge_checked_at')) {
      context.handle(
        _chargeCheckedAtMeta,
        chargeCheckedAt.isAcceptableOrUnknown(
          data['charge_checked_at']!,
          _chargeCheckedAtMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('photo_path')) {
      context.handle(
        _photoPathMeta,
        photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta),
      );
    }
    if (data.containsKey('second_photo_path')) {
      context.handle(
        _secondPhotoPathMeta,
        secondPhotoPath.isAcceptableOrUnknown(
          data['second_photo_path']!,
          _secondPhotoPathMeta,
        ),
      );
    }
    if (data.containsKey('third_photo_path')) {
      context.handle(
        _thirdPhotoPathMeta,
        thirdPhotoPath.isAcceptableOrUnknown(
          data['third_photo_path']!,
          _thirdPhotoPathMeta,
        ),
      );
    }
    if (data.containsKey('photo_hashes')) {
      context.handle(
        _photoHashesMeta,
        photoHashes.isAcceptableOrUnknown(
          data['photo_hashes']!,
          _photoHashesMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientId};
  @override
  InventoryItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InventoryItem(
      clientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_id'],
      )!,
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      ),
      offProductId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}off_product_id'],
      ),
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}quantity'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
      storageLocation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}storage_location'],
      )!,
      expirationDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expiration_date'],
      ),
      minQuantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}min_quantity'],
      ),
      calories: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}calories'],
      ),
      proteinGrams: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}protein_grams'],
      ),
      carbohydrateGrams: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}carbohydrate_grams'],
      ),
      fatGrams: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}fat_grams'],
      ),
      fiberGrams: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}fiber_grams'],
      ),
      dailyDose: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}daily_dose'],
      ),
      foodGroup: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}food_group'],
      ),
      packageName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_name'],
      ),
      packageSize: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}package_size'],
      ),
      expiryLeadDays: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expiry_lead_days'],
      ),
      memberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_id'],
      ),
      refillLeadDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}refill_lead_days'],
      ),
      stockCountedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}stock_counted_at'],
      ),
      chargeEveryDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}charge_every_days'],
      ),
      chargeCheckedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}charge_checked_at'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      photoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_path'],
      ),
      secondPhotoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}second_photo_path'],
      ),
      thirdPhotoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}third_photo_path'],
      ),
      photoHashes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_hashes'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $InventoryItemsTable createAlias(String alias) {
    return $InventoryItemsTable(attachedDatabase, alias);
  }
}

class InventoryItem extends DataClass implements Insertable<InventoryItem> {
  final String clientId;
  final String householdId;
  final String name;

  /// Stores an `InventoryItemCategory` enum name (see
  /// `lib/model/categories.dart`) as plain text — which is why renaming a
  /// value there silently orphans existing rows.
  final String category;
  final String? barcode;
  final String? offProductId;
  final double quantity;
  final String unit;
  final String storageLocation;
  final DateTime? expirationDate;
  final double? minQuantity;

  /// Kilocalories per **100 g**, or per 100 ml where [unit] is a volume
  /// — exactly as a label prints it.
  ///
  /// Only meaningful for `category: food`. The household's total is
  /// `calories / 100 * ` the stock reduced to grams or millilitres; see
  /// `food_amount.dart`, which is also what decides whether [unit] can be
  /// reduced at all.
  ///
  /// This column has meant three things, and the first two were both
  /// wrong for the same reason. It began as a total for the stock, which
  /// nothing could maintain: `consumeQuantity` lowers the quantity and
  /// cannot rescale a figure whose basis it does not know. It then became
  /// a figure per stored unit, which survived that but pushed the
  /// conversion onto the scanner — and the scanner had to guess a package
  /// size to do it, which is where both of the bugs after it came from.
  ///
  /// Per 100 is what the label says. Nothing converts on the way in, so
  /// there is nothing to get wrong on the way in; the arithmetic happens
  /// once, where the quantity is known.
  final double? calories;

  /// Macronutrients on the same basis: grams per 100 g, or per 100 ml.
  ///
  /// The same basis as [calories] now, which it did not use to be — these
  /// were per package while the energy was per unit, and a reader had to
  /// know that. Filled in from the barcode (see
  /// `open_food_facts_service.dart`) or by hand, and null wherever the
  /// label does not say, which is most non-food supplies.
  final double? proteinGrams;
  final double? carbohydrateGrams;
  final double? fatGrams;
  final double? fiberGrams;

  /// How much of [unit] is taken each day, for a medicine.
  ///
  /// The one figure that turns a stock into an answer: two tablets a day
  /// out of sixty is a month. Null everywhere else, and null on a
  /// medicine whose dose the household has not typed in — which stays a
  /// stock without an answer rather than becoming a guessed one.
  ///
  /// In the item's own [unit] on purpose. A dose in milligrams against a
  /// stock in tablets would need the strength per tablet, and that is a
  /// second number off the same packet for no gain: whoever counts
  /// tablets knows how many a day.
  final double? dailyDose;

  /// Which of the BLE's supply groups this row counts towards, as a
  /// `SupplyGroup` enum name — or null, which is what almost every row
  /// starts as.
  ///
  /// Set by the household and never guessed. "Nudeln" is grain and
  /// "Öl" is fats often enough that a keyword rule would look clever, and
  /// it would be wrong the once somebody stored nut oil under a brand
  /// name. The same reason `dailyDose` is asked for rather than derived.
  ///
  /// Only meaningful on `food` and `water` rows; see
  /// `supply_groups.dart`, which also explains why the axis is the BLE's
  /// groups and not nutrients.
  final String? foodGroup;

  /// What one package of this item is called — "Glas", "Dose", "Stück" —
  /// or null where the household counts in the unit alone.
  ///
  /// Free text, like [unit] has always been, and never a measure of its
  /// own: a jar has no weight until somebody reads it, which is why food
  /// is stored in grams or millilitres at all (see `food_amount.dart`).
  /// The package rides on top of that measure, it does not replace it.
  /// What it buys is the everyday case at the shelf: "one jar is gone",
  /// without anybody working out that a jar is 370 g.
  ///
  /// Set together with [packageSize] or not at all; the form refuses one
  /// without the other, and `item_package.dart` ignores a half.
  final String? packageName;

  /// How much one [packageName] holds, in the item's own [unit] — 370
  /// for a jar of an item counted in grams.
  ///
  /// In the item's unit and not in grams, so that a medicine counted in
  /// tablets can say "Packung à 20" with the same two fields. The
  /// calculations never read it: the quantity is still the stock, and
  /// this only converts what the consume dialog is told.
  final double? packageSize;

  /// Lead times for this one item's expiry reminders, as a
  /// comma-separated list of days — or null to follow the household's
  /// own setting, which is what nearly every row does.
  ///
  /// Three states, and the middle one is the reason this is text and not
  /// a number: null is "whatever the household picked", an empty string
  /// is "this item, never" — a jar of salt that outlives everyone does
  /// not need a reminder at all — and a list is this item's own.
  /// A single integer column could not tell the first two apart, and
  /// could not carry two reminders either.
  ///
  /// Not validated by the database. The form only ever writes the same
  /// round numbers the settings offer, and `decodeItemLeadDays` throws
  /// nothing away except what cannot be a day.
  final String? expiryLeadDays;

  /// Whose medicine this is: the `clientId` of a household member, the
  /// person an emergency card describes — or null, which is every
  /// non-medicine and a medicine the whole household shares.
  ///
  /// Not a foreign key. A card can be deleted on one device while this
  /// row is edited on another, and the shared folder has to merge both;
  /// a dangling id reads as "nobody in particular", which is what it
  /// then is (#150).
  final String? memberId;

  /// Days before this medicine runs out to remind the household of a new
  /// prescription — or null for no reminder, which is also what marks a
  /// stock that is not being taken from (#150).
  ///
  /// The two go together on purpose. A reserve kept for a crisis lasts
  /// "as many days as there are tablets" from whenever the crisis
  /// begins, so its reach is counted from today. A pack in daily use
  /// shrinks every day whether anybody books it or not, so its end is a
  /// date, counted from [stockCountedAt]; that date is what a reminder
  /// can be set against. Asking for the reminder is the household saying
  /// which of the two this is.
  final int? refillLeadDays;

  /// When [quantity] was last written by the household: entered, edited
  /// to a new figure or booked down -- or null on a row from before
  /// schema 23, which then counts from [updatedAt].
  ///
  /// Not [updatedAt] itself, which moves when anything on the row
  /// changes. Renaming a medicine does not recount it, and a pack in
  /// daily use counted from the rename would read as full again (#150).
  final DateTime? stockCountedAt;

  /// Every how many days this device's battery is to be charged and
  /// tested -- or null, which is every row that has no battery to look
  /// after and is what every row starts as (#179).
  ///
  /// Per row, beside the household's one reminder for "the equipment".
  /// A power bank, a hand-crank radio and a head torch drain at different
  /// speeds, and one interval for all of them is either too often for the
  /// radio or too seldom for the power bank.
  final int? chargeEveryDays;

  /// When somebody last confirmed that this battery was charged and
  /// working, or null while nobody has. The next check is due
  /// [chargeEveryDays] after it, in calendar days.
  ///
  /// Not [updatedAt], for the same reason [stockCountedAt] is not:
  /// renaming a torch does not charge it.
  final DateTime? chargeCheckedAt;
  final String? notes;

  /// Path to a locally-stored photo of the item (see
  /// `inventory_photo_service.dart`), relative to the app's documents
  /// directory. Device-local and deliberately never shared: the path means
  /// nothing on another device. The merge leaves this column alone; which
  /// picture it is travels as [photoHashes], and through an encrypted
  /// folder the picture with it (#376).
  final String? photoPath;

  /// The second and third photo of the item (#211): the same kind of
  /// device-local path as [photoPath], left out of every snapshot for the
  /// same reason. [photoPath] stays the first, the one the list shows.
  ///
  /// Two columns rather than one list, because a handover brings pictures
  /// one at a time and not always all of them: a third photo can arrive
  /// before the second, and a column per place keeps where it belongs.
  final String? secondPhotoPath;
  final String? thirdPhotoPath;

  /// What the three photos *are*, for every device (#376): a JSON list of
  /// three places, each the SHA-256 of the picture in it or null for an
  /// empty one. The paths above say where a picture lies on this machine;
  /// this says which picture belongs there, and it travels.
  ///
  /// Null as a whole means not known -- a row from before #376, or one
  /// whose photos changed here and have not been read yet. That is a
  /// different statement from three empty places, and the merge keeps
  /// the two apart: an unknown list never clears a known one. See
  /// `photo_hashes.dart`.
  final String? photoHashes;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool dirty;
  const InventoryItem({
    required this.clientId,
    required this.householdId,
    required this.name,
    required this.category,
    this.barcode,
    this.offProductId,
    required this.quantity,
    required this.unit,
    required this.storageLocation,
    this.expirationDate,
    this.minQuantity,
    this.calories,
    this.proteinGrams,
    this.carbohydrateGrams,
    this.fatGrams,
    this.fiberGrams,
    this.dailyDose,
    this.foodGroup,
    this.packageName,
    this.packageSize,
    this.expiryLeadDays,
    this.memberId,
    this.refillLeadDays,
    this.stockCountedAt,
    this.chargeEveryDays,
    this.chargeCheckedAt,
    this.notes,
    this.photoPath,
    this.secondPhotoPath,
    this.thirdPhotoPath,
    this.photoHashes,
    required this.updatedAt,
    this.deletedAt,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_id'] = Variable<String>(clientId);
    map['household_id'] = Variable<String>(householdId);
    map['name'] = Variable<String>(name);
    map['category'] = Variable<String>(category);
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    if (!nullToAbsent || offProductId != null) {
      map['off_product_id'] = Variable<String>(offProductId);
    }
    map['quantity'] = Variable<double>(quantity);
    map['unit'] = Variable<String>(unit);
    map['storage_location'] = Variable<String>(storageLocation);
    if (!nullToAbsent || expirationDate != null) {
      map['expiration_date'] = Variable<DateTime>(expirationDate);
    }
    if (!nullToAbsent || minQuantity != null) {
      map['min_quantity'] = Variable<double>(minQuantity);
    }
    if (!nullToAbsent || calories != null) {
      map['calories'] = Variable<double>(calories);
    }
    if (!nullToAbsent || proteinGrams != null) {
      map['protein_grams'] = Variable<double>(proteinGrams);
    }
    if (!nullToAbsent || carbohydrateGrams != null) {
      map['carbohydrate_grams'] = Variable<double>(carbohydrateGrams);
    }
    if (!nullToAbsent || fatGrams != null) {
      map['fat_grams'] = Variable<double>(fatGrams);
    }
    if (!nullToAbsent || fiberGrams != null) {
      map['fiber_grams'] = Variable<double>(fiberGrams);
    }
    if (!nullToAbsent || dailyDose != null) {
      map['daily_dose'] = Variable<double>(dailyDose);
    }
    if (!nullToAbsent || foodGroup != null) {
      map['food_group'] = Variable<String>(foodGroup);
    }
    if (!nullToAbsent || packageName != null) {
      map['package_name'] = Variable<String>(packageName);
    }
    if (!nullToAbsent || packageSize != null) {
      map['package_size'] = Variable<double>(packageSize);
    }
    if (!nullToAbsent || expiryLeadDays != null) {
      map['expiry_lead_days'] = Variable<String>(expiryLeadDays);
    }
    if (!nullToAbsent || memberId != null) {
      map['member_id'] = Variable<String>(memberId);
    }
    if (!nullToAbsent || refillLeadDays != null) {
      map['refill_lead_days'] = Variable<int>(refillLeadDays);
    }
    if (!nullToAbsent || stockCountedAt != null) {
      map['stock_counted_at'] = Variable<DateTime>(stockCountedAt);
    }
    if (!nullToAbsent || chargeEveryDays != null) {
      map['charge_every_days'] = Variable<int>(chargeEveryDays);
    }
    if (!nullToAbsent || chargeCheckedAt != null) {
      map['charge_checked_at'] = Variable<DateTime>(chargeCheckedAt);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    if (!nullToAbsent || secondPhotoPath != null) {
      map['second_photo_path'] = Variable<String>(secondPhotoPath);
    }
    if (!nullToAbsent || thirdPhotoPath != null) {
      map['third_photo_path'] = Variable<String>(thirdPhotoPath);
    }
    if (!nullToAbsent || photoHashes != null) {
      map['photo_hashes'] = Variable<String>(photoHashes);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  InventoryItemsCompanion toCompanion(bool nullToAbsent) {
    return InventoryItemsCompanion(
      clientId: Value(clientId),
      householdId: Value(householdId),
      name: Value(name),
      category: Value(category),
      barcode: barcode == null && nullToAbsent
          ? const Value.absent()
          : Value(barcode),
      offProductId: offProductId == null && nullToAbsent
          ? const Value.absent()
          : Value(offProductId),
      quantity: Value(quantity),
      unit: Value(unit),
      storageLocation: Value(storageLocation),
      expirationDate: expirationDate == null && nullToAbsent
          ? const Value.absent()
          : Value(expirationDate),
      minQuantity: minQuantity == null && nullToAbsent
          ? const Value.absent()
          : Value(minQuantity),
      calories: calories == null && nullToAbsent
          ? const Value.absent()
          : Value(calories),
      proteinGrams: proteinGrams == null && nullToAbsent
          ? const Value.absent()
          : Value(proteinGrams),
      carbohydrateGrams: carbohydrateGrams == null && nullToAbsent
          ? const Value.absent()
          : Value(carbohydrateGrams),
      fatGrams: fatGrams == null && nullToAbsent
          ? const Value.absent()
          : Value(fatGrams),
      fiberGrams: fiberGrams == null && nullToAbsent
          ? const Value.absent()
          : Value(fiberGrams),
      dailyDose: dailyDose == null && nullToAbsent
          ? const Value.absent()
          : Value(dailyDose),
      foodGroup: foodGroup == null && nullToAbsent
          ? const Value.absent()
          : Value(foodGroup),
      packageName: packageName == null && nullToAbsent
          ? const Value.absent()
          : Value(packageName),
      packageSize: packageSize == null && nullToAbsent
          ? const Value.absent()
          : Value(packageSize),
      expiryLeadDays: expiryLeadDays == null && nullToAbsent
          ? const Value.absent()
          : Value(expiryLeadDays),
      memberId: memberId == null && nullToAbsent
          ? const Value.absent()
          : Value(memberId),
      refillLeadDays: refillLeadDays == null && nullToAbsent
          ? const Value.absent()
          : Value(refillLeadDays),
      stockCountedAt: stockCountedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(stockCountedAt),
      chargeEveryDays: chargeEveryDays == null && nullToAbsent
          ? const Value.absent()
          : Value(chargeEveryDays),
      chargeCheckedAt: chargeCheckedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(chargeCheckedAt),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      secondPhotoPath: secondPhotoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(secondPhotoPath),
      thirdPhotoPath: thirdPhotoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(thirdPhotoPath),
      photoHashes: photoHashes == null && nullToAbsent
          ? const Value.absent()
          : Value(photoHashes),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      dirty: Value(dirty),
    );
  }

  factory InventoryItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InventoryItem(
      clientId: serializer.fromJson<String>(json['clientId']),
      householdId: serializer.fromJson<String>(json['householdId']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String>(json['category']),
      barcode: serializer.fromJson<String?>(json['barcode']),
      offProductId: serializer.fromJson<String?>(json['offProductId']),
      quantity: serializer.fromJson<double>(json['quantity']),
      unit: serializer.fromJson<String>(json['unit']),
      storageLocation: serializer.fromJson<String>(json['storageLocation']),
      expirationDate: serializer.fromJson<DateTime?>(json['expirationDate']),
      minQuantity: serializer.fromJson<double?>(json['minQuantity']),
      calories: serializer.fromJson<double?>(json['calories']),
      proteinGrams: serializer.fromJson<double?>(json['proteinGrams']),
      carbohydrateGrams: serializer.fromJson<double?>(
        json['carbohydrateGrams'],
      ),
      fatGrams: serializer.fromJson<double?>(json['fatGrams']),
      fiberGrams: serializer.fromJson<double?>(json['fiberGrams']),
      dailyDose: serializer.fromJson<double?>(json['dailyDose']),
      foodGroup: serializer.fromJson<String?>(json['foodGroup']),
      packageName: serializer.fromJson<String?>(json['packageName']),
      packageSize: serializer.fromJson<double?>(json['packageSize']),
      expiryLeadDays: serializer.fromJson<String?>(json['expiryLeadDays']),
      memberId: serializer.fromJson<String?>(json['memberId']),
      refillLeadDays: serializer.fromJson<int?>(json['refillLeadDays']),
      stockCountedAt: serializer.fromJson<DateTime?>(json['stockCountedAt']),
      chargeEveryDays: serializer.fromJson<int?>(json['chargeEveryDays']),
      chargeCheckedAt: serializer.fromJson<DateTime?>(json['chargeCheckedAt']),
      notes: serializer.fromJson<String?>(json['notes']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      secondPhotoPath: serializer.fromJson<String?>(json['secondPhotoPath']),
      thirdPhotoPath: serializer.fromJson<String?>(json['thirdPhotoPath']),
      photoHashes: serializer.fromJson<String?>(json['photoHashes']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientId': serializer.toJson<String>(clientId),
      'householdId': serializer.toJson<String>(householdId),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String>(category),
      'barcode': serializer.toJson<String?>(barcode),
      'offProductId': serializer.toJson<String?>(offProductId),
      'quantity': serializer.toJson<double>(quantity),
      'unit': serializer.toJson<String>(unit),
      'storageLocation': serializer.toJson<String>(storageLocation),
      'expirationDate': serializer.toJson<DateTime?>(expirationDate),
      'minQuantity': serializer.toJson<double?>(minQuantity),
      'calories': serializer.toJson<double?>(calories),
      'proteinGrams': serializer.toJson<double?>(proteinGrams),
      'carbohydrateGrams': serializer.toJson<double?>(carbohydrateGrams),
      'fatGrams': serializer.toJson<double?>(fatGrams),
      'fiberGrams': serializer.toJson<double?>(fiberGrams),
      'dailyDose': serializer.toJson<double?>(dailyDose),
      'foodGroup': serializer.toJson<String?>(foodGroup),
      'packageName': serializer.toJson<String?>(packageName),
      'packageSize': serializer.toJson<double?>(packageSize),
      'expiryLeadDays': serializer.toJson<String?>(expiryLeadDays),
      'memberId': serializer.toJson<String?>(memberId),
      'refillLeadDays': serializer.toJson<int?>(refillLeadDays),
      'stockCountedAt': serializer.toJson<DateTime?>(stockCountedAt),
      'chargeEveryDays': serializer.toJson<int?>(chargeEveryDays),
      'chargeCheckedAt': serializer.toJson<DateTime?>(chargeCheckedAt),
      'notes': serializer.toJson<String?>(notes),
      'photoPath': serializer.toJson<String?>(photoPath),
      'secondPhotoPath': serializer.toJson<String?>(secondPhotoPath),
      'thirdPhotoPath': serializer.toJson<String?>(thirdPhotoPath),
      'photoHashes': serializer.toJson<String?>(photoHashes),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  InventoryItem copyWith({
    String? clientId,
    String? householdId,
    String? name,
    String? category,
    Value<String?> barcode = const Value.absent(),
    Value<String?> offProductId = const Value.absent(),
    double? quantity,
    String? unit,
    String? storageLocation,
    Value<DateTime?> expirationDate = const Value.absent(),
    Value<double?> minQuantity = const Value.absent(),
    Value<double?> calories = const Value.absent(),
    Value<double?> proteinGrams = const Value.absent(),
    Value<double?> carbohydrateGrams = const Value.absent(),
    Value<double?> fatGrams = const Value.absent(),
    Value<double?> fiberGrams = const Value.absent(),
    Value<double?> dailyDose = const Value.absent(),
    Value<String?> foodGroup = const Value.absent(),
    Value<String?> packageName = const Value.absent(),
    Value<double?> packageSize = const Value.absent(),
    Value<String?> expiryLeadDays = const Value.absent(),
    Value<String?> memberId = const Value.absent(),
    Value<int?> refillLeadDays = const Value.absent(),
    Value<DateTime?> stockCountedAt = const Value.absent(),
    Value<int?> chargeEveryDays = const Value.absent(),
    Value<DateTime?> chargeCheckedAt = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<String?> photoPath = const Value.absent(),
    Value<String?> secondPhotoPath = const Value.absent(),
    Value<String?> thirdPhotoPath = const Value.absent(),
    Value<String?> photoHashes = const Value.absent(),
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? dirty,
  }) => InventoryItem(
    clientId: clientId ?? this.clientId,
    householdId: householdId ?? this.householdId,
    name: name ?? this.name,
    category: category ?? this.category,
    barcode: barcode.present ? barcode.value : this.barcode,
    offProductId: offProductId.present ? offProductId.value : this.offProductId,
    quantity: quantity ?? this.quantity,
    unit: unit ?? this.unit,
    storageLocation: storageLocation ?? this.storageLocation,
    expirationDate: expirationDate.present
        ? expirationDate.value
        : this.expirationDate,
    minQuantity: minQuantity.present ? minQuantity.value : this.minQuantity,
    calories: calories.present ? calories.value : this.calories,
    proteinGrams: proteinGrams.present ? proteinGrams.value : this.proteinGrams,
    carbohydrateGrams: carbohydrateGrams.present
        ? carbohydrateGrams.value
        : this.carbohydrateGrams,
    fatGrams: fatGrams.present ? fatGrams.value : this.fatGrams,
    fiberGrams: fiberGrams.present ? fiberGrams.value : this.fiberGrams,
    dailyDose: dailyDose.present ? dailyDose.value : this.dailyDose,
    foodGroup: foodGroup.present ? foodGroup.value : this.foodGroup,
    packageName: packageName.present ? packageName.value : this.packageName,
    packageSize: packageSize.present ? packageSize.value : this.packageSize,
    expiryLeadDays: expiryLeadDays.present
        ? expiryLeadDays.value
        : this.expiryLeadDays,
    memberId: memberId.present ? memberId.value : this.memberId,
    refillLeadDays: refillLeadDays.present
        ? refillLeadDays.value
        : this.refillLeadDays,
    stockCountedAt: stockCountedAt.present
        ? stockCountedAt.value
        : this.stockCountedAt,
    chargeEveryDays: chargeEveryDays.present
        ? chargeEveryDays.value
        : this.chargeEveryDays,
    chargeCheckedAt: chargeCheckedAt.present
        ? chargeCheckedAt.value
        : this.chargeCheckedAt,
    notes: notes.present ? notes.value : this.notes,
    photoPath: photoPath.present ? photoPath.value : this.photoPath,
    secondPhotoPath: secondPhotoPath.present
        ? secondPhotoPath.value
        : this.secondPhotoPath,
    thirdPhotoPath: thirdPhotoPath.present
        ? thirdPhotoPath.value
        : this.thirdPhotoPath,
    photoHashes: photoHashes.present ? photoHashes.value : this.photoHashes,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    dirty: dirty ?? this.dirty,
  );
  InventoryItem copyWithCompanion(InventoryItemsCompanion data) {
    return InventoryItem(
      clientId: data.clientId.present ? data.clientId.value : this.clientId,
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      offProductId: data.offProductId.present
          ? data.offProductId.value
          : this.offProductId,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      unit: data.unit.present ? data.unit.value : this.unit,
      storageLocation: data.storageLocation.present
          ? data.storageLocation.value
          : this.storageLocation,
      expirationDate: data.expirationDate.present
          ? data.expirationDate.value
          : this.expirationDate,
      minQuantity: data.minQuantity.present
          ? data.minQuantity.value
          : this.minQuantity,
      calories: data.calories.present ? data.calories.value : this.calories,
      proteinGrams: data.proteinGrams.present
          ? data.proteinGrams.value
          : this.proteinGrams,
      carbohydrateGrams: data.carbohydrateGrams.present
          ? data.carbohydrateGrams.value
          : this.carbohydrateGrams,
      fatGrams: data.fatGrams.present ? data.fatGrams.value : this.fatGrams,
      fiberGrams: data.fiberGrams.present
          ? data.fiberGrams.value
          : this.fiberGrams,
      dailyDose: data.dailyDose.present ? data.dailyDose.value : this.dailyDose,
      foodGroup: data.foodGroup.present ? data.foodGroup.value : this.foodGroup,
      packageName: data.packageName.present
          ? data.packageName.value
          : this.packageName,
      packageSize: data.packageSize.present
          ? data.packageSize.value
          : this.packageSize,
      expiryLeadDays: data.expiryLeadDays.present
          ? data.expiryLeadDays.value
          : this.expiryLeadDays,
      memberId: data.memberId.present ? data.memberId.value : this.memberId,
      refillLeadDays: data.refillLeadDays.present
          ? data.refillLeadDays.value
          : this.refillLeadDays,
      stockCountedAt: data.stockCountedAt.present
          ? data.stockCountedAt.value
          : this.stockCountedAt,
      chargeEveryDays: data.chargeEveryDays.present
          ? data.chargeEveryDays.value
          : this.chargeEveryDays,
      chargeCheckedAt: data.chargeCheckedAt.present
          ? data.chargeCheckedAt.value
          : this.chargeCheckedAt,
      notes: data.notes.present ? data.notes.value : this.notes,
      photoPath: data.photoPath.present ? data.photoPath.value : this.photoPath,
      secondPhotoPath: data.secondPhotoPath.present
          ? data.secondPhotoPath.value
          : this.secondPhotoPath,
      thirdPhotoPath: data.thirdPhotoPath.present
          ? data.thirdPhotoPath.value
          : this.thirdPhotoPath,
      photoHashes: data.photoHashes.present
          ? data.photoHashes.value
          : this.photoHashes,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InventoryItem(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('barcode: $barcode, ')
          ..write('offProductId: $offProductId, ')
          ..write('quantity: $quantity, ')
          ..write('unit: $unit, ')
          ..write('storageLocation: $storageLocation, ')
          ..write('expirationDate: $expirationDate, ')
          ..write('minQuantity: $minQuantity, ')
          ..write('calories: $calories, ')
          ..write('proteinGrams: $proteinGrams, ')
          ..write('carbohydrateGrams: $carbohydrateGrams, ')
          ..write('fatGrams: $fatGrams, ')
          ..write('fiberGrams: $fiberGrams, ')
          ..write('dailyDose: $dailyDose, ')
          ..write('foodGroup: $foodGroup, ')
          ..write('packageName: $packageName, ')
          ..write('packageSize: $packageSize, ')
          ..write('expiryLeadDays: $expiryLeadDays, ')
          ..write('memberId: $memberId, ')
          ..write('refillLeadDays: $refillLeadDays, ')
          ..write('stockCountedAt: $stockCountedAt, ')
          ..write('chargeEveryDays: $chargeEveryDays, ')
          ..write('chargeCheckedAt: $chargeCheckedAt, ')
          ..write('notes: $notes, ')
          ..write('photoPath: $photoPath, ')
          ..write('secondPhotoPath: $secondPhotoPath, ')
          ..write('thirdPhotoPath: $thirdPhotoPath, ')
          ..write('photoHashes: $photoHashes, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    clientId,
    householdId,
    name,
    category,
    barcode,
    offProductId,
    quantity,
    unit,
    storageLocation,
    expirationDate,
    minQuantity,
    calories,
    proteinGrams,
    carbohydrateGrams,
    fatGrams,
    fiberGrams,
    dailyDose,
    foodGroup,
    packageName,
    packageSize,
    expiryLeadDays,
    memberId,
    refillLeadDays,
    stockCountedAt,
    chargeEveryDays,
    chargeCheckedAt,
    notes,
    photoPath,
    secondPhotoPath,
    thirdPhotoPath,
    photoHashes,
    updatedAt,
    deletedAt,
    dirty,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InventoryItem &&
          other.clientId == this.clientId &&
          other.householdId == this.householdId &&
          other.name == this.name &&
          other.category == this.category &&
          other.barcode == this.barcode &&
          other.offProductId == this.offProductId &&
          other.quantity == this.quantity &&
          other.unit == this.unit &&
          other.storageLocation == this.storageLocation &&
          other.expirationDate == this.expirationDate &&
          other.minQuantity == this.minQuantity &&
          other.calories == this.calories &&
          other.proteinGrams == this.proteinGrams &&
          other.carbohydrateGrams == this.carbohydrateGrams &&
          other.fatGrams == this.fatGrams &&
          other.fiberGrams == this.fiberGrams &&
          other.dailyDose == this.dailyDose &&
          other.foodGroup == this.foodGroup &&
          other.packageName == this.packageName &&
          other.packageSize == this.packageSize &&
          other.expiryLeadDays == this.expiryLeadDays &&
          other.memberId == this.memberId &&
          other.refillLeadDays == this.refillLeadDays &&
          other.stockCountedAt == this.stockCountedAt &&
          other.chargeEveryDays == this.chargeEveryDays &&
          other.chargeCheckedAt == this.chargeCheckedAt &&
          other.notes == this.notes &&
          other.photoPath == this.photoPath &&
          other.secondPhotoPath == this.secondPhotoPath &&
          other.thirdPhotoPath == this.thirdPhotoPath &&
          other.photoHashes == this.photoHashes &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.dirty == this.dirty);
}

class InventoryItemsCompanion extends UpdateCompanion<InventoryItem> {
  final Value<String> clientId;
  final Value<String> householdId;
  final Value<String> name;
  final Value<String> category;
  final Value<String?> barcode;
  final Value<String?> offProductId;
  final Value<double> quantity;
  final Value<String> unit;
  final Value<String> storageLocation;
  final Value<DateTime?> expirationDate;
  final Value<double?> minQuantity;
  final Value<double?> calories;
  final Value<double?> proteinGrams;
  final Value<double?> carbohydrateGrams;
  final Value<double?> fatGrams;
  final Value<double?> fiberGrams;
  final Value<double?> dailyDose;
  final Value<String?> foodGroup;
  final Value<String?> packageName;
  final Value<double?> packageSize;
  final Value<String?> expiryLeadDays;
  final Value<String?> memberId;
  final Value<int?> refillLeadDays;
  final Value<DateTime?> stockCountedAt;
  final Value<int?> chargeEveryDays;
  final Value<DateTime?> chargeCheckedAt;
  final Value<String?> notes;
  final Value<String?> photoPath;
  final Value<String?> secondPhotoPath;
  final Value<String?> thirdPhotoPath;
  final Value<String?> photoHashes;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> dirty;
  final Value<int> rowid;
  const InventoryItemsCompanion({
    this.clientId = const Value.absent(),
    this.householdId = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.barcode = const Value.absent(),
    this.offProductId = const Value.absent(),
    this.quantity = const Value.absent(),
    this.unit = const Value.absent(),
    this.storageLocation = const Value.absent(),
    this.expirationDate = const Value.absent(),
    this.minQuantity = const Value.absent(),
    this.calories = const Value.absent(),
    this.proteinGrams = const Value.absent(),
    this.carbohydrateGrams = const Value.absent(),
    this.fatGrams = const Value.absent(),
    this.fiberGrams = const Value.absent(),
    this.dailyDose = const Value.absent(),
    this.foodGroup = const Value.absent(),
    this.packageName = const Value.absent(),
    this.packageSize = const Value.absent(),
    this.expiryLeadDays = const Value.absent(),
    this.memberId = const Value.absent(),
    this.refillLeadDays = const Value.absent(),
    this.stockCountedAt = const Value.absent(),
    this.chargeEveryDays = const Value.absent(),
    this.chargeCheckedAt = const Value.absent(),
    this.notes = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.secondPhotoPath = const Value.absent(),
    this.thirdPhotoPath = const Value.absent(),
    this.photoHashes = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InventoryItemsCompanion.insert({
    required String clientId,
    required String householdId,
    required String name,
    required String category,
    this.barcode = const Value.absent(),
    this.offProductId = const Value.absent(),
    required double quantity,
    required String unit,
    required String storageLocation,
    this.expirationDate = const Value.absent(),
    this.minQuantity = const Value.absent(),
    this.calories = const Value.absent(),
    this.proteinGrams = const Value.absent(),
    this.carbohydrateGrams = const Value.absent(),
    this.fatGrams = const Value.absent(),
    this.fiberGrams = const Value.absent(),
    this.dailyDose = const Value.absent(),
    this.foodGroup = const Value.absent(),
    this.packageName = const Value.absent(),
    this.packageSize = const Value.absent(),
    this.expiryLeadDays = const Value.absent(),
    this.memberId = const Value.absent(),
    this.refillLeadDays = const Value.absent(),
    this.stockCountedAt = const Value.absent(),
    this.chargeEveryDays = const Value.absent(),
    this.chargeCheckedAt = const Value.absent(),
    this.notes = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.secondPhotoPath = const Value.absent(),
    this.thirdPhotoPath = const Value.absent(),
    this.photoHashes = const Value.absent(),
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clientId = Value(clientId),
       householdId = Value(householdId),
       name = Value(name),
       category = Value(category),
       quantity = Value(quantity),
       unit = Value(unit),
       storageLocation = Value(storageLocation),
       updatedAt = Value(updatedAt);
  static Insertable<InventoryItem> custom({
    Expression<String>? clientId,
    Expression<String>? householdId,
    Expression<String>? name,
    Expression<String>? category,
    Expression<String>? barcode,
    Expression<String>? offProductId,
    Expression<double>? quantity,
    Expression<String>? unit,
    Expression<String>? storageLocation,
    Expression<DateTime>? expirationDate,
    Expression<double>? minQuantity,
    Expression<double>? calories,
    Expression<double>? proteinGrams,
    Expression<double>? carbohydrateGrams,
    Expression<double>? fatGrams,
    Expression<double>? fiberGrams,
    Expression<double>? dailyDose,
    Expression<String>? foodGroup,
    Expression<String>? packageName,
    Expression<double>? packageSize,
    Expression<String>? expiryLeadDays,
    Expression<String>? memberId,
    Expression<int>? refillLeadDays,
    Expression<DateTime>? stockCountedAt,
    Expression<int>? chargeEveryDays,
    Expression<DateTime>? chargeCheckedAt,
    Expression<String>? notes,
    Expression<String>? photoPath,
    Expression<String>? secondPhotoPath,
    Expression<String>? thirdPhotoPath,
    Expression<String>? photoHashes,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? dirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientId != null) 'client_id': clientId,
      if (householdId != null) 'household_id': householdId,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (barcode != null) 'barcode': barcode,
      if (offProductId != null) 'off_product_id': offProductId,
      if (quantity != null) 'quantity': quantity,
      if (unit != null) 'unit': unit,
      if (storageLocation != null) 'storage_location': storageLocation,
      if (expirationDate != null) 'expiration_date': expirationDate,
      if (minQuantity != null) 'min_quantity': minQuantity,
      if (calories != null) 'calories': calories,
      if (proteinGrams != null) 'protein_grams': proteinGrams,
      if (carbohydrateGrams != null) 'carbohydrate_grams': carbohydrateGrams,
      if (fatGrams != null) 'fat_grams': fatGrams,
      if (fiberGrams != null) 'fiber_grams': fiberGrams,
      if (dailyDose != null) 'daily_dose': dailyDose,
      if (foodGroup != null) 'food_group': foodGroup,
      if (packageName != null) 'package_name': packageName,
      if (packageSize != null) 'package_size': packageSize,
      if (expiryLeadDays != null) 'expiry_lead_days': expiryLeadDays,
      if (memberId != null) 'member_id': memberId,
      if (refillLeadDays != null) 'refill_lead_days': refillLeadDays,
      if (stockCountedAt != null) 'stock_counted_at': stockCountedAt,
      if (chargeEveryDays != null) 'charge_every_days': chargeEveryDays,
      if (chargeCheckedAt != null) 'charge_checked_at': chargeCheckedAt,
      if (notes != null) 'notes': notes,
      if (photoPath != null) 'photo_path': photoPath,
      if (secondPhotoPath != null) 'second_photo_path': secondPhotoPath,
      if (thirdPhotoPath != null) 'third_photo_path': thirdPhotoPath,
      if (photoHashes != null) 'photo_hashes': photoHashes,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (dirty != null) 'dirty': dirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InventoryItemsCompanion copyWith({
    Value<String>? clientId,
    Value<String>? householdId,
    Value<String>? name,
    Value<String>? category,
    Value<String?>? barcode,
    Value<String?>? offProductId,
    Value<double>? quantity,
    Value<String>? unit,
    Value<String>? storageLocation,
    Value<DateTime?>? expirationDate,
    Value<double?>? minQuantity,
    Value<double?>? calories,
    Value<double?>? proteinGrams,
    Value<double?>? carbohydrateGrams,
    Value<double?>? fatGrams,
    Value<double?>? fiberGrams,
    Value<double?>? dailyDose,
    Value<String?>? foodGroup,
    Value<String?>? packageName,
    Value<double?>? packageSize,
    Value<String?>? expiryLeadDays,
    Value<String?>? memberId,
    Value<int?>? refillLeadDays,
    Value<DateTime?>? stockCountedAt,
    Value<int?>? chargeEveryDays,
    Value<DateTime?>? chargeCheckedAt,
    Value<String?>? notes,
    Value<String?>? photoPath,
    Value<String?>? secondPhotoPath,
    Value<String?>? thirdPhotoPath,
    Value<String?>? photoHashes,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? dirty,
    Value<int>? rowid,
  }) {
    return InventoryItemsCompanion(
      clientId: clientId ?? this.clientId,
      householdId: householdId ?? this.householdId,
      name: name ?? this.name,
      category: category ?? this.category,
      barcode: barcode ?? this.barcode,
      offProductId: offProductId ?? this.offProductId,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      storageLocation: storageLocation ?? this.storageLocation,
      expirationDate: expirationDate ?? this.expirationDate,
      minQuantity: minQuantity ?? this.minQuantity,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbohydrateGrams: carbohydrateGrams ?? this.carbohydrateGrams,
      fatGrams: fatGrams ?? this.fatGrams,
      fiberGrams: fiberGrams ?? this.fiberGrams,
      dailyDose: dailyDose ?? this.dailyDose,
      foodGroup: foodGroup ?? this.foodGroup,
      packageName: packageName ?? this.packageName,
      packageSize: packageSize ?? this.packageSize,
      expiryLeadDays: expiryLeadDays ?? this.expiryLeadDays,
      memberId: memberId ?? this.memberId,
      refillLeadDays: refillLeadDays ?? this.refillLeadDays,
      stockCountedAt: stockCountedAt ?? this.stockCountedAt,
      chargeEveryDays: chargeEveryDays ?? this.chargeEveryDays,
      chargeCheckedAt: chargeCheckedAt ?? this.chargeCheckedAt,
      notes: notes ?? this.notes,
      photoPath: photoPath ?? this.photoPath,
      secondPhotoPath: secondPhotoPath ?? this.secondPhotoPath,
      thirdPhotoPath: thirdPhotoPath ?? this.thirdPhotoPath,
      photoHashes: photoHashes ?? this.photoHashes,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      dirty: dirty ?? this.dirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientId.present) {
      map['client_id'] = Variable<String>(clientId.value);
    }
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (offProductId.present) {
      map['off_product_id'] = Variable<String>(offProductId.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<double>(quantity.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (storageLocation.present) {
      map['storage_location'] = Variable<String>(storageLocation.value);
    }
    if (expirationDate.present) {
      map['expiration_date'] = Variable<DateTime>(expirationDate.value);
    }
    if (minQuantity.present) {
      map['min_quantity'] = Variable<double>(minQuantity.value);
    }
    if (calories.present) {
      map['calories'] = Variable<double>(calories.value);
    }
    if (proteinGrams.present) {
      map['protein_grams'] = Variable<double>(proteinGrams.value);
    }
    if (carbohydrateGrams.present) {
      map['carbohydrate_grams'] = Variable<double>(carbohydrateGrams.value);
    }
    if (fatGrams.present) {
      map['fat_grams'] = Variable<double>(fatGrams.value);
    }
    if (fiberGrams.present) {
      map['fiber_grams'] = Variable<double>(fiberGrams.value);
    }
    if (dailyDose.present) {
      map['daily_dose'] = Variable<double>(dailyDose.value);
    }
    if (foodGroup.present) {
      map['food_group'] = Variable<String>(foodGroup.value);
    }
    if (packageName.present) {
      map['package_name'] = Variable<String>(packageName.value);
    }
    if (packageSize.present) {
      map['package_size'] = Variable<double>(packageSize.value);
    }
    if (expiryLeadDays.present) {
      map['expiry_lead_days'] = Variable<String>(expiryLeadDays.value);
    }
    if (memberId.present) {
      map['member_id'] = Variable<String>(memberId.value);
    }
    if (refillLeadDays.present) {
      map['refill_lead_days'] = Variable<int>(refillLeadDays.value);
    }
    if (stockCountedAt.present) {
      map['stock_counted_at'] = Variable<DateTime>(stockCountedAt.value);
    }
    if (chargeEveryDays.present) {
      map['charge_every_days'] = Variable<int>(chargeEveryDays.value);
    }
    if (chargeCheckedAt.present) {
      map['charge_checked_at'] = Variable<DateTime>(chargeCheckedAt.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (secondPhotoPath.present) {
      map['second_photo_path'] = Variable<String>(secondPhotoPath.value);
    }
    if (thirdPhotoPath.present) {
      map['third_photo_path'] = Variable<String>(thirdPhotoPath.value);
    }
    if (photoHashes.present) {
      map['photo_hashes'] = Variable<String>(photoHashes.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InventoryItemsCompanion(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('barcode: $barcode, ')
          ..write('offProductId: $offProductId, ')
          ..write('quantity: $quantity, ')
          ..write('unit: $unit, ')
          ..write('storageLocation: $storageLocation, ')
          ..write('expirationDate: $expirationDate, ')
          ..write('minQuantity: $minQuantity, ')
          ..write('calories: $calories, ')
          ..write('proteinGrams: $proteinGrams, ')
          ..write('carbohydrateGrams: $carbohydrateGrams, ')
          ..write('fatGrams: $fatGrams, ')
          ..write('fiberGrams: $fiberGrams, ')
          ..write('dailyDose: $dailyDose, ')
          ..write('foodGroup: $foodGroup, ')
          ..write('packageName: $packageName, ')
          ..write('packageSize: $packageSize, ')
          ..write('expiryLeadDays: $expiryLeadDays, ')
          ..write('memberId: $memberId, ')
          ..write('refillLeadDays: $refillLeadDays, ')
          ..write('stockCountedAt: $stockCountedAt, ')
          ..write('chargeEveryDays: $chargeEveryDays, ')
          ..write('chargeCheckedAt: $chargeCheckedAt, ')
          ..write('notes: $notes, ')
          ..write('photoPath: $photoPath, ')
          ..write('secondPhotoPath: $secondPhotoPath, ')
          ..write('thirdPhotoPath: $thirdPhotoPath, ')
          ..write('photoHashes: $photoHashes, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChecklistTemplatesTable extends ChecklistTemplates
    with TableInfo<$ChecklistTemplatesTable, ChecklistTemplate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChecklistTemplatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientIdMeta = const VerificationMeta(
    'clientId',
  );
  @override
  late final GeneratedColumn<String> clientId = GeneratedColumn<String>(
    'client_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('preparation'),
  );
  static const VerificationMeta _isBuiltInMeta = const VerificationMeta(
    'isBuiltIn',
  );
  @override
  late final GeneratedColumn<bool> isBuiltIn = GeneratedColumn<bool>(
    'is_built_in',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_built_in" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientId,
    householdId,
    title,
    category,
    kind,
    isBuiltIn,
    updatedAt,
    deletedAt,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checklist_templates';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChecklistTemplate> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_id')) {
      context.handle(
        _clientIdMeta,
        clientId.isAcceptableOrUnknown(data['client_id']!, _clientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clientIdMeta);
    }
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('is_built_in')) {
      context.handle(
        _isBuiltInMeta,
        isBuiltIn.isAcceptableOrUnknown(data['is_built_in']!, _isBuiltInMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientId};
  @override
  ChecklistTemplate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChecklistTemplate(
      clientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_id'],
      )!,
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      isBuiltIn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_built_in'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $ChecklistTemplatesTable createAlias(String alias) {
    return $ChecklistTemplatesTable(attachedDatabase, alias);
  }
}

class ChecklistTemplate extends DataClass
    implements Insertable<ChecklistTemplate> {
  final String clientId;
  final String? householdId;
  final String title;

  /// Stores a `ChecklistCategory` enum name (see
  /// `lib/model/categories.dart`) as plain text.
  final String category;

  /// Stores a `ChecklistKind` enum name — preparation or response.
  ///
  /// Defaulted rather than nullable, because every list is one or the
  /// other and a third state would only have to be decided again on
  /// every screen that reads it. Rows written before schema 17 come back
  /// as `preparation`; the built-in ones are put right by
  /// `ChecklistSeeder` on the next launch.
  final String kind;
  final bool isBuiltIn;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool dirty;
  const ChecklistTemplate({
    required this.clientId,
    this.householdId,
    required this.title,
    required this.category,
    required this.kind,
    required this.isBuiltIn,
    required this.updatedAt,
    this.deletedAt,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_id'] = Variable<String>(clientId);
    if (!nullToAbsent || householdId != null) {
      map['household_id'] = Variable<String>(householdId);
    }
    map['title'] = Variable<String>(title);
    map['category'] = Variable<String>(category);
    map['kind'] = Variable<String>(kind);
    map['is_built_in'] = Variable<bool>(isBuiltIn);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  ChecklistTemplatesCompanion toCompanion(bool nullToAbsent) {
    return ChecklistTemplatesCompanion(
      clientId: Value(clientId),
      householdId: householdId == null && nullToAbsent
          ? const Value.absent()
          : Value(householdId),
      title: Value(title),
      category: Value(category),
      kind: Value(kind),
      isBuiltIn: Value(isBuiltIn),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      dirty: Value(dirty),
    );
  }

  factory ChecklistTemplate.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChecklistTemplate(
      clientId: serializer.fromJson<String>(json['clientId']),
      householdId: serializer.fromJson<String?>(json['householdId']),
      title: serializer.fromJson<String>(json['title']),
      category: serializer.fromJson<String>(json['category']),
      kind: serializer.fromJson<String>(json['kind']),
      isBuiltIn: serializer.fromJson<bool>(json['isBuiltIn']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientId': serializer.toJson<String>(clientId),
      'householdId': serializer.toJson<String?>(householdId),
      'title': serializer.toJson<String>(title),
      'category': serializer.toJson<String>(category),
      'kind': serializer.toJson<String>(kind),
      'isBuiltIn': serializer.toJson<bool>(isBuiltIn),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  ChecklistTemplate copyWith({
    String? clientId,
    Value<String?> householdId = const Value.absent(),
    String? title,
    String? category,
    String? kind,
    bool? isBuiltIn,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? dirty,
  }) => ChecklistTemplate(
    clientId: clientId ?? this.clientId,
    householdId: householdId.present ? householdId.value : this.householdId,
    title: title ?? this.title,
    category: category ?? this.category,
    kind: kind ?? this.kind,
    isBuiltIn: isBuiltIn ?? this.isBuiltIn,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    dirty: dirty ?? this.dirty,
  );
  ChecklistTemplate copyWithCompanion(ChecklistTemplatesCompanion data) {
    return ChecklistTemplate(
      clientId: data.clientId.present ? data.clientId.value : this.clientId,
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      title: data.title.present ? data.title.value : this.title,
      category: data.category.present ? data.category.value : this.category,
      kind: data.kind.present ? data.kind.value : this.kind,
      isBuiltIn: data.isBuiltIn.present ? data.isBuiltIn.value : this.isBuiltIn,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChecklistTemplate(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('title: $title, ')
          ..write('category: $category, ')
          ..write('kind: $kind, ')
          ..write('isBuiltIn: $isBuiltIn, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientId,
    householdId,
    title,
    category,
    kind,
    isBuiltIn,
    updatedAt,
    deletedAt,
    dirty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChecklistTemplate &&
          other.clientId == this.clientId &&
          other.householdId == this.householdId &&
          other.title == this.title &&
          other.category == this.category &&
          other.kind == this.kind &&
          other.isBuiltIn == this.isBuiltIn &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.dirty == this.dirty);
}

class ChecklistTemplatesCompanion extends UpdateCompanion<ChecklistTemplate> {
  final Value<String> clientId;
  final Value<String?> householdId;
  final Value<String> title;
  final Value<String> category;
  final Value<String> kind;
  final Value<bool> isBuiltIn;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> dirty;
  final Value<int> rowid;
  const ChecklistTemplatesCompanion({
    this.clientId = const Value.absent(),
    this.householdId = const Value.absent(),
    this.title = const Value.absent(),
    this.category = const Value.absent(),
    this.kind = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChecklistTemplatesCompanion.insert({
    required String clientId,
    this.householdId = const Value.absent(),
    required String title,
    required String category,
    this.kind = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clientId = Value(clientId),
       title = Value(title),
       category = Value(category),
       updatedAt = Value(updatedAt);
  static Insertable<ChecklistTemplate> custom({
    Expression<String>? clientId,
    Expression<String>? householdId,
    Expression<String>? title,
    Expression<String>? category,
    Expression<String>? kind,
    Expression<bool>? isBuiltIn,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? dirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientId != null) 'client_id': clientId,
      if (householdId != null) 'household_id': householdId,
      if (title != null) 'title': title,
      if (category != null) 'category': category,
      if (kind != null) 'kind': kind,
      if (isBuiltIn != null) 'is_built_in': isBuiltIn,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (dirty != null) 'dirty': dirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChecklistTemplatesCompanion copyWith({
    Value<String>? clientId,
    Value<String?>? householdId,
    Value<String>? title,
    Value<String>? category,
    Value<String>? kind,
    Value<bool>? isBuiltIn,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? dirty,
    Value<int>? rowid,
  }) {
    return ChecklistTemplatesCompanion(
      clientId: clientId ?? this.clientId,
      householdId: householdId ?? this.householdId,
      title: title ?? this.title,
      category: category ?? this.category,
      kind: kind ?? this.kind,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      dirty: dirty ?? this.dirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientId.present) {
      map['client_id'] = Variable<String>(clientId.value);
    }
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (isBuiltIn.present) {
      map['is_built_in'] = Variable<bool>(isBuiltIn.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChecklistTemplatesCompanion(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('title: $title, ')
          ..write('category: $category, ')
          ..write('kind: $kind, ')
          ..write('isBuiltIn: $isBuiltIn, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChecklistItemsTable extends ChecklistItems
    with TableInfo<$ChecklistItemsTable, ChecklistItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChecklistItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientIdMeta = const VerificationMeta(
    'clientId',
  );
  @override
  late final GeneratedColumn<String> clientId = GeneratedColumn<String>(
    'client_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _templateClientIdMeta = const VerificationMeta(
    'templateClientId',
  );
  @override
  late final GeneratedColumn<String> templateClientId = GeneratedColumn<String>(
    'template_client_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetQuantityMeta = const VerificationMeta(
    'targetQuantity',
  );
  @override
  late final GeneratedColumn<double> targetQuantity = GeneratedColumn<double>(
    'target_quantity',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isCheckedMeta = const VerificationMeta(
    'isChecked',
  );
  @override
  late final GeneratedColumn<bool> isChecked = GeneratedColumn<bool>(
    'is_checked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_checked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _linkedInventoryItemIdMeta =
      const VerificationMeta('linkedInventoryItemId');
  @override
  late final GeneratedColumn<String> linkedInventoryItemId =
      GeneratedColumn<String>(
        'linked_inventory_item_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientId,
    householdId,
    templateClientId,
    title,
    targetQuantity,
    isChecked,
    linkedInventoryItemId,
    sortOrder,
    updatedAt,
    deletedAt,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checklist_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChecklistItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_id')) {
      context.handle(
        _clientIdMeta,
        clientId.isAcceptableOrUnknown(data['client_id']!, _clientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clientIdMeta);
    }
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    }
    if (data.containsKey('template_client_id')) {
      context.handle(
        _templateClientIdMeta,
        templateClientId.isAcceptableOrUnknown(
          data['template_client_id']!,
          _templateClientIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_templateClientIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('target_quantity')) {
      context.handle(
        _targetQuantityMeta,
        targetQuantity.isAcceptableOrUnknown(
          data['target_quantity']!,
          _targetQuantityMeta,
        ),
      );
    }
    if (data.containsKey('is_checked')) {
      context.handle(
        _isCheckedMeta,
        isChecked.isAcceptableOrUnknown(data['is_checked']!, _isCheckedMeta),
      );
    }
    if (data.containsKey('linked_inventory_item_id')) {
      context.handle(
        _linkedInventoryItemIdMeta,
        linkedInventoryItemId.isAcceptableOrUnknown(
          data['linked_inventory_item_id']!,
          _linkedInventoryItemIdMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientId};
  @override
  ChecklistItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChecklistItem(
      clientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_id'],
      )!,
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      ),
      templateClientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_client_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      targetQuantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}target_quantity'],
      ),
      isChecked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_checked'],
      )!,
      linkedInventoryItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}linked_inventory_item_id'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $ChecklistItemsTable createAlias(String alias) {
    return $ChecklistItemsTable(attachedDatabase, alias);
  }
}

class ChecklistItem extends DataClass implements Insertable<ChecklistItem> {
  final String clientId;
  final String? householdId;
  final String templateClientId;
  final String title;
  final double? targetQuantity;
  final bool isChecked;
  final String? linkedInventoryItemId;
  final int sortOrder;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool dirty;
  const ChecklistItem({
    required this.clientId,
    this.householdId,
    required this.templateClientId,
    required this.title,
    this.targetQuantity,
    required this.isChecked,
    this.linkedInventoryItemId,
    required this.sortOrder,
    required this.updatedAt,
    this.deletedAt,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_id'] = Variable<String>(clientId);
    if (!nullToAbsent || householdId != null) {
      map['household_id'] = Variable<String>(householdId);
    }
    map['template_client_id'] = Variable<String>(templateClientId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || targetQuantity != null) {
      map['target_quantity'] = Variable<double>(targetQuantity);
    }
    map['is_checked'] = Variable<bool>(isChecked);
    if (!nullToAbsent || linkedInventoryItemId != null) {
      map['linked_inventory_item_id'] = Variable<String>(linkedInventoryItemId);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  ChecklistItemsCompanion toCompanion(bool nullToAbsent) {
    return ChecklistItemsCompanion(
      clientId: Value(clientId),
      householdId: householdId == null && nullToAbsent
          ? const Value.absent()
          : Value(householdId),
      templateClientId: Value(templateClientId),
      title: Value(title),
      targetQuantity: targetQuantity == null && nullToAbsent
          ? const Value.absent()
          : Value(targetQuantity),
      isChecked: Value(isChecked),
      linkedInventoryItemId: linkedInventoryItemId == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedInventoryItemId),
      sortOrder: Value(sortOrder),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      dirty: Value(dirty),
    );
  }

  factory ChecklistItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChecklistItem(
      clientId: serializer.fromJson<String>(json['clientId']),
      householdId: serializer.fromJson<String?>(json['householdId']),
      templateClientId: serializer.fromJson<String>(json['templateClientId']),
      title: serializer.fromJson<String>(json['title']),
      targetQuantity: serializer.fromJson<double?>(json['targetQuantity']),
      isChecked: serializer.fromJson<bool>(json['isChecked']),
      linkedInventoryItemId: serializer.fromJson<String?>(
        json['linkedInventoryItemId'],
      ),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientId': serializer.toJson<String>(clientId),
      'householdId': serializer.toJson<String?>(householdId),
      'templateClientId': serializer.toJson<String>(templateClientId),
      'title': serializer.toJson<String>(title),
      'targetQuantity': serializer.toJson<double?>(targetQuantity),
      'isChecked': serializer.toJson<bool>(isChecked),
      'linkedInventoryItemId': serializer.toJson<String?>(
        linkedInventoryItemId,
      ),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  ChecklistItem copyWith({
    String? clientId,
    Value<String?> householdId = const Value.absent(),
    String? templateClientId,
    String? title,
    Value<double?> targetQuantity = const Value.absent(),
    bool? isChecked,
    Value<String?> linkedInventoryItemId = const Value.absent(),
    int? sortOrder,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? dirty,
  }) => ChecklistItem(
    clientId: clientId ?? this.clientId,
    householdId: householdId.present ? householdId.value : this.householdId,
    templateClientId: templateClientId ?? this.templateClientId,
    title: title ?? this.title,
    targetQuantity: targetQuantity.present
        ? targetQuantity.value
        : this.targetQuantity,
    isChecked: isChecked ?? this.isChecked,
    linkedInventoryItemId: linkedInventoryItemId.present
        ? linkedInventoryItemId.value
        : this.linkedInventoryItemId,
    sortOrder: sortOrder ?? this.sortOrder,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    dirty: dirty ?? this.dirty,
  );
  ChecklistItem copyWithCompanion(ChecklistItemsCompanion data) {
    return ChecklistItem(
      clientId: data.clientId.present ? data.clientId.value : this.clientId,
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      templateClientId: data.templateClientId.present
          ? data.templateClientId.value
          : this.templateClientId,
      title: data.title.present ? data.title.value : this.title,
      targetQuantity: data.targetQuantity.present
          ? data.targetQuantity.value
          : this.targetQuantity,
      isChecked: data.isChecked.present ? data.isChecked.value : this.isChecked,
      linkedInventoryItemId: data.linkedInventoryItemId.present
          ? data.linkedInventoryItemId.value
          : this.linkedInventoryItemId,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChecklistItem(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('templateClientId: $templateClientId, ')
          ..write('title: $title, ')
          ..write('targetQuantity: $targetQuantity, ')
          ..write('isChecked: $isChecked, ')
          ..write('linkedInventoryItemId: $linkedInventoryItemId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientId,
    householdId,
    templateClientId,
    title,
    targetQuantity,
    isChecked,
    linkedInventoryItemId,
    sortOrder,
    updatedAt,
    deletedAt,
    dirty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChecklistItem &&
          other.clientId == this.clientId &&
          other.householdId == this.householdId &&
          other.templateClientId == this.templateClientId &&
          other.title == this.title &&
          other.targetQuantity == this.targetQuantity &&
          other.isChecked == this.isChecked &&
          other.linkedInventoryItemId == this.linkedInventoryItemId &&
          other.sortOrder == this.sortOrder &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.dirty == this.dirty);
}

class ChecklistItemsCompanion extends UpdateCompanion<ChecklistItem> {
  final Value<String> clientId;
  final Value<String?> householdId;
  final Value<String> templateClientId;
  final Value<String> title;
  final Value<double?> targetQuantity;
  final Value<bool> isChecked;
  final Value<String?> linkedInventoryItemId;
  final Value<int> sortOrder;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> dirty;
  final Value<int> rowid;
  const ChecklistItemsCompanion({
    this.clientId = const Value.absent(),
    this.householdId = const Value.absent(),
    this.templateClientId = const Value.absent(),
    this.title = const Value.absent(),
    this.targetQuantity = const Value.absent(),
    this.isChecked = const Value.absent(),
    this.linkedInventoryItemId = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChecklistItemsCompanion.insert({
    required String clientId,
    this.householdId = const Value.absent(),
    required String templateClientId,
    required String title,
    this.targetQuantity = const Value.absent(),
    this.isChecked = const Value.absent(),
    this.linkedInventoryItemId = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clientId = Value(clientId),
       templateClientId = Value(templateClientId),
       title = Value(title),
       updatedAt = Value(updatedAt);
  static Insertable<ChecklistItem> custom({
    Expression<String>? clientId,
    Expression<String>? householdId,
    Expression<String>? templateClientId,
    Expression<String>? title,
    Expression<double>? targetQuantity,
    Expression<bool>? isChecked,
    Expression<String>? linkedInventoryItemId,
    Expression<int>? sortOrder,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? dirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientId != null) 'client_id': clientId,
      if (householdId != null) 'household_id': householdId,
      if (templateClientId != null) 'template_client_id': templateClientId,
      if (title != null) 'title': title,
      if (targetQuantity != null) 'target_quantity': targetQuantity,
      if (isChecked != null) 'is_checked': isChecked,
      if (linkedInventoryItemId != null)
        'linked_inventory_item_id': linkedInventoryItemId,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (dirty != null) 'dirty': dirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChecklistItemsCompanion copyWith({
    Value<String>? clientId,
    Value<String?>? householdId,
    Value<String>? templateClientId,
    Value<String>? title,
    Value<double?>? targetQuantity,
    Value<bool>? isChecked,
    Value<String?>? linkedInventoryItemId,
    Value<int>? sortOrder,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? dirty,
    Value<int>? rowid,
  }) {
    return ChecklistItemsCompanion(
      clientId: clientId ?? this.clientId,
      householdId: householdId ?? this.householdId,
      templateClientId: templateClientId ?? this.templateClientId,
      title: title ?? this.title,
      targetQuantity: targetQuantity ?? this.targetQuantity,
      isChecked: isChecked ?? this.isChecked,
      linkedInventoryItemId:
          linkedInventoryItemId ?? this.linkedInventoryItemId,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      dirty: dirty ?? this.dirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientId.present) {
      map['client_id'] = Variable<String>(clientId.value);
    }
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (templateClientId.present) {
      map['template_client_id'] = Variable<String>(templateClientId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (targetQuantity.present) {
      map['target_quantity'] = Variable<double>(targetQuantity.value);
    }
    if (isChecked.present) {
      map['is_checked'] = Variable<bool>(isChecked.value);
    }
    if (linkedInventoryItemId.present) {
      map['linked_inventory_item_id'] = Variable<String>(
        linkedInventoryItemId.value,
      );
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChecklistItemsCompanion(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('templateClientId: $templateClientId, ')
          ..write('title: $title, ')
          ..write('targetQuantity: $targetQuantity, ')
          ..write('isChecked: $isChecked, ')
          ..write('linkedInventoryItemId: $linkedInventoryItemId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetEntriesTable extends BudgetEntries
    with TableInfo<$BudgetEntriesTable, BudgetEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientIdMeta = const VerificationMeta(
    'clientId',
  );
  @override
  late final GeneratedColumn<String> clientId = GeneratedColumn<String>(
    'client_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountCentsMeta = const VerificationMeta(
    'amountCents',
  );
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
    'amount_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _purchaseDateMeta = const VerificationMeta(
    'purchaseDate',
  );
  @override
  late final GeneratedColumn<DateTime> purchaseDate = GeneratedColumn<DateTime>(
    'purchase_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _linkedInventoryItemIdMeta =
      const VerificationMeta('linkedInventoryItemId');
  @override
  late final GeneratedColumn<String> linkedInventoryItemId =
      GeneratedColumn<String>(
        'linked_inventory_item_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientId,
    householdId,
    label,
    amountCents,
    currency,
    category,
    purchaseDate,
    linkedInventoryItemId,
    updatedAt,
    deletedAt,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budget_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_id')) {
      context.handle(
        _clientIdMeta,
        clientId.isAcceptableOrUnknown(data['client_id']!, _clientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clientIdMeta);
    }
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('amount_cents')) {
      context.handle(
        _amountCentsMeta,
        amountCents.isAcceptableOrUnknown(
          data['amount_cents']!,
          _amountCentsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountCentsMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('purchase_date')) {
      context.handle(
        _purchaseDateMeta,
        purchaseDate.isAcceptableOrUnknown(
          data['purchase_date']!,
          _purchaseDateMeta,
        ),
      );
    }
    if (data.containsKey('linked_inventory_item_id')) {
      context.handle(
        _linkedInventoryItemIdMeta,
        linkedInventoryItemId.isAcceptableOrUnknown(
          data['linked_inventory_item_id']!,
          _linkedInventoryItemIdMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientId};
  @override
  BudgetEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetEntry(
      clientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_id'],
      )!,
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      amountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_cents'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      purchaseDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}purchase_date'],
      ),
      linkedInventoryItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}linked_inventory_item_id'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $BudgetEntriesTable createAlias(String alias) {
    return $BudgetEntriesTable(attachedDatabase, alias);
  }
}

class BudgetEntry extends DataClass implements Insertable<BudgetEntry> {
  final String clientId;
  final String householdId;
  final String label;

  /// Integer cents, to avoid floating-point money.
  final int amountCents;
  final String currency;

  /// Stores an `InventoryItemCategory` enum name as plain text.
  final String category;
  final DateTime? purchaseDate;
  final String? linkedInventoryItemId;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool dirty;
  const BudgetEntry({
    required this.clientId,
    required this.householdId,
    required this.label,
    required this.amountCents,
    required this.currency,
    required this.category,
    this.purchaseDate,
    this.linkedInventoryItemId,
    required this.updatedAt,
    this.deletedAt,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_id'] = Variable<String>(clientId);
    map['household_id'] = Variable<String>(householdId);
    map['label'] = Variable<String>(label);
    map['amount_cents'] = Variable<int>(amountCents);
    map['currency'] = Variable<String>(currency);
    map['category'] = Variable<String>(category);
    if (!nullToAbsent || purchaseDate != null) {
      map['purchase_date'] = Variable<DateTime>(purchaseDate);
    }
    if (!nullToAbsent || linkedInventoryItemId != null) {
      map['linked_inventory_item_id'] = Variable<String>(linkedInventoryItemId);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  BudgetEntriesCompanion toCompanion(bool nullToAbsent) {
    return BudgetEntriesCompanion(
      clientId: Value(clientId),
      householdId: Value(householdId),
      label: Value(label),
      amountCents: Value(amountCents),
      currency: Value(currency),
      category: Value(category),
      purchaseDate: purchaseDate == null && nullToAbsent
          ? const Value.absent()
          : Value(purchaseDate),
      linkedInventoryItemId: linkedInventoryItemId == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedInventoryItemId),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      dirty: Value(dirty),
    );
  }

  factory BudgetEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetEntry(
      clientId: serializer.fromJson<String>(json['clientId']),
      householdId: serializer.fromJson<String>(json['householdId']),
      label: serializer.fromJson<String>(json['label']),
      amountCents: serializer.fromJson<int>(json['amountCents']),
      currency: serializer.fromJson<String>(json['currency']),
      category: serializer.fromJson<String>(json['category']),
      purchaseDate: serializer.fromJson<DateTime?>(json['purchaseDate']),
      linkedInventoryItemId: serializer.fromJson<String?>(
        json['linkedInventoryItemId'],
      ),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientId': serializer.toJson<String>(clientId),
      'householdId': serializer.toJson<String>(householdId),
      'label': serializer.toJson<String>(label),
      'amountCents': serializer.toJson<int>(amountCents),
      'currency': serializer.toJson<String>(currency),
      'category': serializer.toJson<String>(category),
      'purchaseDate': serializer.toJson<DateTime?>(purchaseDate),
      'linkedInventoryItemId': serializer.toJson<String?>(
        linkedInventoryItemId,
      ),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  BudgetEntry copyWith({
    String? clientId,
    String? householdId,
    String? label,
    int? amountCents,
    String? currency,
    String? category,
    Value<DateTime?> purchaseDate = const Value.absent(),
    Value<String?> linkedInventoryItemId = const Value.absent(),
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? dirty,
  }) => BudgetEntry(
    clientId: clientId ?? this.clientId,
    householdId: householdId ?? this.householdId,
    label: label ?? this.label,
    amountCents: amountCents ?? this.amountCents,
    currency: currency ?? this.currency,
    category: category ?? this.category,
    purchaseDate: purchaseDate.present ? purchaseDate.value : this.purchaseDate,
    linkedInventoryItemId: linkedInventoryItemId.present
        ? linkedInventoryItemId.value
        : this.linkedInventoryItemId,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    dirty: dirty ?? this.dirty,
  );
  BudgetEntry copyWithCompanion(BudgetEntriesCompanion data) {
    return BudgetEntry(
      clientId: data.clientId.present ? data.clientId.value : this.clientId,
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      label: data.label.present ? data.label.value : this.label,
      amountCents: data.amountCents.present
          ? data.amountCents.value
          : this.amountCents,
      currency: data.currency.present ? data.currency.value : this.currency,
      category: data.category.present ? data.category.value : this.category,
      purchaseDate: data.purchaseDate.present
          ? data.purchaseDate.value
          : this.purchaseDate,
      linkedInventoryItemId: data.linkedInventoryItemId.present
          ? data.linkedInventoryItemId.value
          : this.linkedInventoryItemId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetEntry(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('label: $label, ')
          ..write('amountCents: $amountCents, ')
          ..write('currency: $currency, ')
          ..write('category: $category, ')
          ..write('purchaseDate: $purchaseDate, ')
          ..write('linkedInventoryItemId: $linkedInventoryItemId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientId,
    householdId,
    label,
    amountCents,
    currency,
    category,
    purchaseDate,
    linkedInventoryItemId,
    updatedAt,
    deletedAt,
    dirty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetEntry &&
          other.clientId == this.clientId &&
          other.householdId == this.householdId &&
          other.label == this.label &&
          other.amountCents == this.amountCents &&
          other.currency == this.currency &&
          other.category == this.category &&
          other.purchaseDate == this.purchaseDate &&
          other.linkedInventoryItemId == this.linkedInventoryItemId &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.dirty == this.dirty);
}

class BudgetEntriesCompanion extends UpdateCompanion<BudgetEntry> {
  final Value<String> clientId;
  final Value<String> householdId;
  final Value<String> label;
  final Value<int> amountCents;
  final Value<String> currency;
  final Value<String> category;
  final Value<DateTime?> purchaseDate;
  final Value<String?> linkedInventoryItemId;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> dirty;
  final Value<int> rowid;
  const BudgetEntriesCompanion({
    this.clientId = const Value.absent(),
    this.householdId = const Value.absent(),
    this.label = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.currency = const Value.absent(),
    this.category = const Value.absent(),
    this.purchaseDate = const Value.absent(),
    this.linkedInventoryItemId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetEntriesCompanion.insert({
    required String clientId,
    required String householdId,
    required String label,
    required int amountCents,
    required String currency,
    required String category,
    this.purchaseDate = const Value.absent(),
    this.linkedInventoryItemId = const Value.absent(),
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clientId = Value(clientId),
       householdId = Value(householdId),
       label = Value(label),
       amountCents = Value(amountCents),
       currency = Value(currency),
       category = Value(category),
       updatedAt = Value(updatedAt);
  static Insertable<BudgetEntry> custom({
    Expression<String>? clientId,
    Expression<String>? householdId,
    Expression<String>? label,
    Expression<int>? amountCents,
    Expression<String>? currency,
    Expression<String>? category,
    Expression<DateTime>? purchaseDate,
    Expression<String>? linkedInventoryItemId,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? dirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientId != null) 'client_id': clientId,
      if (householdId != null) 'household_id': householdId,
      if (label != null) 'label': label,
      if (amountCents != null) 'amount_cents': amountCents,
      if (currency != null) 'currency': currency,
      if (category != null) 'category': category,
      if (purchaseDate != null) 'purchase_date': purchaseDate,
      if (linkedInventoryItemId != null)
        'linked_inventory_item_id': linkedInventoryItemId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (dirty != null) 'dirty': dirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetEntriesCompanion copyWith({
    Value<String>? clientId,
    Value<String>? householdId,
    Value<String>? label,
    Value<int>? amountCents,
    Value<String>? currency,
    Value<String>? category,
    Value<DateTime?>? purchaseDate,
    Value<String?>? linkedInventoryItemId,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? dirty,
    Value<int>? rowid,
  }) {
    return BudgetEntriesCompanion(
      clientId: clientId ?? this.clientId,
      householdId: householdId ?? this.householdId,
      label: label ?? this.label,
      amountCents: amountCents ?? this.amountCents,
      currency: currency ?? this.currency,
      category: category ?? this.category,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      linkedInventoryItemId:
          linkedInventoryItemId ?? this.linkedInventoryItemId,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      dirty: dirty ?? this.dirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientId.present) {
      map['client_id'] = Variable<String>(clientId.value);
    }
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (purchaseDate.present) {
      map['purchase_date'] = Variable<DateTime>(purchaseDate.value);
    }
    if (linkedInventoryItemId.present) {
      map['linked_inventory_item_id'] = Variable<String>(
        linkedInventoryItemId.value,
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetEntriesCompanion(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('label: $label, ')
          ..write('amountCents: $amountCents, ')
          ..write('currency: $currency, ')
          ..write('category: $category, ')
          ..write('purchaseDate: $purchaseDate, ')
          ..write('linkedInventoryItemId: $linkedInventoryItemId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HouseholdMembersTable extends HouseholdMembers
    with TableInfo<$HouseholdMembersTable, HouseholdMember> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HouseholdMembersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientIdMeta = const VerificationMeta(
    'clientId',
  );
  @override
  late final GeneratedColumn<String> clientId = GeneratedColumn<String>(
    'client_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _birthYearMeta = const VerificationMeta(
    'birthYear',
  );
  @override
  late final GeneratedColumn<int> birthYear = GeneratedColumn<int>(
    'birth_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bloodTypeMeta = const VerificationMeta(
    'bloodType',
  );
  @override
  late final GeneratedColumn<String> bloodType = GeneratedColumn<String>(
    'blood_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _allergiesMeta = const VerificationMeta(
    'allergies',
  );
  @override
  late final GeneratedColumn<String> allergies = GeneratedColumn<String>(
    'allergies',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _medicationMeta = const VerificationMeta(
    'medication',
  );
  @override
  late final GeneratedColumn<String> medication = GeneratedColumn<String>(
    'medication',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _conditionsMeta = const VerificationMeta(
    'conditions',
  );
  @override
  late final GeneratedColumn<String> conditions = GeneratedColumn<String>(
    'conditions',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _insuranceMeta = const VerificationMeta(
    'insurance',
  );
  @override
  late final GeneratedColumn<String> insurance = GeneratedColumn<String>(
    'insurance',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _doctorMeta = const VerificationMeta('doctor');
  @override
  late final GeneratedColumn<String> doctor = GeneratedColumn<String>(
    'doctor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _emergencyContactMeta = const VerificationMeta(
    'emergencyContact',
  );
  @override
  late final GeneratedColumn<String> emergencyContact = GeneratedColumn<String>(
    'emergency_contact',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _careNeedsMeta = const VerificationMeta(
    'careNeeds',
  );
  @override
  late final GeneratedColumn<String> careNeeds = GeneratedColumn<String>(
    'care_needs',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _speciesMeta = const VerificationMeta(
    'species',
  );
  @override
  late final GeneratedColumn<String> species = GeneratedColumn<String>(
    'species',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chipNumberMeta = const VerificationMeta(
    'chipNumber',
  );
  @override
  late final GeneratedColumn<String> chipNumber = GeneratedColumn<String>(
    'chip_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientId,
    householdId,
    name,
    birthYear,
    bloodType,
    allergies,
    medication,
    conditions,
    insurance,
    doctor,
    emergencyContact,
    careNeeds,
    notes,
    species,
    chipNumber,
    sortOrder,
    updatedAt,
    deletedAt,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'household_members';
  @override
  VerificationContext validateIntegrity(
    Insertable<HouseholdMember> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_id')) {
      context.handle(
        _clientIdMeta,
        clientId.isAcceptableOrUnknown(data['client_id']!, _clientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clientIdMeta);
    }
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('birth_year')) {
      context.handle(
        _birthYearMeta,
        birthYear.isAcceptableOrUnknown(data['birth_year']!, _birthYearMeta),
      );
    }
    if (data.containsKey('blood_type')) {
      context.handle(
        _bloodTypeMeta,
        bloodType.isAcceptableOrUnknown(data['blood_type']!, _bloodTypeMeta),
      );
    }
    if (data.containsKey('allergies')) {
      context.handle(
        _allergiesMeta,
        allergies.isAcceptableOrUnknown(data['allergies']!, _allergiesMeta),
      );
    }
    if (data.containsKey('medication')) {
      context.handle(
        _medicationMeta,
        medication.isAcceptableOrUnknown(data['medication']!, _medicationMeta),
      );
    }
    if (data.containsKey('conditions')) {
      context.handle(
        _conditionsMeta,
        conditions.isAcceptableOrUnknown(data['conditions']!, _conditionsMeta),
      );
    }
    if (data.containsKey('insurance')) {
      context.handle(
        _insuranceMeta,
        insurance.isAcceptableOrUnknown(data['insurance']!, _insuranceMeta),
      );
    }
    if (data.containsKey('doctor')) {
      context.handle(
        _doctorMeta,
        doctor.isAcceptableOrUnknown(data['doctor']!, _doctorMeta),
      );
    }
    if (data.containsKey('emergency_contact')) {
      context.handle(
        _emergencyContactMeta,
        emergencyContact.isAcceptableOrUnknown(
          data['emergency_contact']!,
          _emergencyContactMeta,
        ),
      );
    }
    if (data.containsKey('care_needs')) {
      context.handle(
        _careNeedsMeta,
        careNeeds.isAcceptableOrUnknown(data['care_needs']!, _careNeedsMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('species')) {
      context.handle(
        _speciesMeta,
        species.isAcceptableOrUnknown(data['species']!, _speciesMeta),
      );
    }
    if (data.containsKey('chip_number')) {
      context.handle(
        _chipNumberMeta,
        chipNumber.isAcceptableOrUnknown(data['chip_number']!, _chipNumberMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientId};
  @override
  HouseholdMember map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HouseholdMember(
      clientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_id'],
      )!,
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      birthYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}birth_year'],
      ),
      bloodType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}blood_type'],
      ),
      allergies: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}allergies'],
      ),
      medication: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}medication'],
      ),
      conditions: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conditions'],
      ),
      insurance: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}insurance'],
      ),
      doctor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}doctor'],
      ),
      emergencyContact: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}emergency_contact'],
      ),
      careNeeds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}care_needs'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      species: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}species'],
      ),
      chipNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chip_number'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $HouseholdMembersTable createAlias(String alias) {
    return $HouseholdMembersTable(attachedDatabase, alias);
  }
}

class HouseholdMember extends DataClass implements Insertable<HouseholdMember> {
  final String clientId;
  final String householdId;
  final String name;

  /// Year only, not a date. It is asked for so a paramedic knows roughly
  /// who they are treating; a birthday would be more than the reason
  /// needs, and this app does not collect more than it uses.
  final int? birthYear;
  final String? bloodType;
  final String? allergies;

  /// What they take regularly — the thing a household has to keep in the
  /// stores and the thing that must not be guessed at in an emergency.
  final String? medication;
  final String? conditions;
  final String? insurance;
  final String? doctor;

  /// Who to call about this person specifically.
  final String? emergencyContact;

  /// Practical dependencies that matter before a diagnosis: an assistive
  /// device, power requirement, care arrangement or accessible transport.
  final String? careNeeds;
  final String? notes;

  /// Null for a person; for an animal, what kind -- a `CardSpecies` name
  /// (`dog`, `cat`, `other`) (#151).
  ///
  /// An animal gets a card of its own rather than a list somewhere else:
  /// what it needs in an emergency is what a person's card already holds
  /// -- a vet, medicines, who looks after it, what it must not eat -- and
  /// its food and medicines in the stores can then name it the way a
  /// person's do. Not who the household feeds: the head counts stay in
  /// the profile, which is what the supply calculator reads.
  final String? species;

  /// An animal's transponder or tattoo number, which is what a shelter
  /// or a vet asks for first (#151). Null on a person's card.
  final String? chipNumber;

  /// Keeps the cards in the order the household put them in rather than
  /// alphabetically, which would put a child before a parent for no
  /// reason anyone chose.
  final int sortOrder;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool dirty;
  const HouseholdMember({
    required this.clientId,
    required this.householdId,
    required this.name,
    this.birthYear,
    this.bloodType,
    this.allergies,
    this.medication,
    this.conditions,
    this.insurance,
    this.doctor,
    this.emergencyContact,
    this.careNeeds,
    this.notes,
    this.species,
    this.chipNumber,
    required this.sortOrder,
    required this.updatedAt,
    this.deletedAt,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_id'] = Variable<String>(clientId);
    map['household_id'] = Variable<String>(householdId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || birthYear != null) {
      map['birth_year'] = Variable<int>(birthYear);
    }
    if (!nullToAbsent || bloodType != null) {
      map['blood_type'] = Variable<String>(bloodType);
    }
    if (!nullToAbsent || allergies != null) {
      map['allergies'] = Variable<String>(allergies);
    }
    if (!nullToAbsent || medication != null) {
      map['medication'] = Variable<String>(medication);
    }
    if (!nullToAbsent || conditions != null) {
      map['conditions'] = Variable<String>(conditions);
    }
    if (!nullToAbsent || insurance != null) {
      map['insurance'] = Variable<String>(insurance);
    }
    if (!nullToAbsent || doctor != null) {
      map['doctor'] = Variable<String>(doctor);
    }
    if (!nullToAbsent || emergencyContact != null) {
      map['emergency_contact'] = Variable<String>(emergencyContact);
    }
    if (!nullToAbsent || careNeeds != null) {
      map['care_needs'] = Variable<String>(careNeeds);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || species != null) {
      map['species'] = Variable<String>(species);
    }
    if (!nullToAbsent || chipNumber != null) {
      map['chip_number'] = Variable<String>(chipNumber);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  HouseholdMembersCompanion toCompanion(bool nullToAbsent) {
    return HouseholdMembersCompanion(
      clientId: Value(clientId),
      householdId: Value(householdId),
      name: Value(name),
      birthYear: birthYear == null && nullToAbsent
          ? const Value.absent()
          : Value(birthYear),
      bloodType: bloodType == null && nullToAbsent
          ? const Value.absent()
          : Value(bloodType),
      allergies: allergies == null && nullToAbsent
          ? const Value.absent()
          : Value(allergies),
      medication: medication == null && nullToAbsent
          ? const Value.absent()
          : Value(medication),
      conditions: conditions == null && nullToAbsent
          ? const Value.absent()
          : Value(conditions),
      insurance: insurance == null && nullToAbsent
          ? const Value.absent()
          : Value(insurance),
      doctor: doctor == null && nullToAbsent
          ? const Value.absent()
          : Value(doctor),
      emergencyContact: emergencyContact == null && nullToAbsent
          ? const Value.absent()
          : Value(emergencyContact),
      careNeeds: careNeeds == null && nullToAbsent
          ? const Value.absent()
          : Value(careNeeds),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      species: species == null && nullToAbsent
          ? const Value.absent()
          : Value(species),
      chipNumber: chipNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(chipNumber),
      sortOrder: Value(sortOrder),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      dirty: Value(dirty),
    );
  }

  factory HouseholdMember.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HouseholdMember(
      clientId: serializer.fromJson<String>(json['clientId']),
      householdId: serializer.fromJson<String>(json['householdId']),
      name: serializer.fromJson<String>(json['name']),
      birthYear: serializer.fromJson<int?>(json['birthYear']),
      bloodType: serializer.fromJson<String?>(json['bloodType']),
      allergies: serializer.fromJson<String?>(json['allergies']),
      medication: serializer.fromJson<String?>(json['medication']),
      conditions: serializer.fromJson<String?>(json['conditions']),
      insurance: serializer.fromJson<String?>(json['insurance']),
      doctor: serializer.fromJson<String?>(json['doctor']),
      emergencyContact: serializer.fromJson<String?>(json['emergencyContact']),
      careNeeds: serializer.fromJson<String?>(json['careNeeds']),
      notes: serializer.fromJson<String?>(json['notes']),
      species: serializer.fromJson<String?>(json['species']),
      chipNumber: serializer.fromJson<String?>(json['chipNumber']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientId': serializer.toJson<String>(clientId),
      'householdId': serializer.toJson<String>(householdId),
      'name': serializer.toJson<String>(name),
      'birthYear': serializer.toJson<int?>(birthYear),
      'bloodType': serializer.toJson<String?>(bloodType),
      'allergies': serializer.toJson<String?>(allergies),
      'medication': serializer.toJson<String?>(medication),
      'conditions': serializer.toJson<String?>(conditions),
      'insurance': serializer.toJson<String?>(insurance),
      'doctor': serializer.toJson<String?>(doctor),
      'emergencyContact': serializer.toJson<String?>(emergencyContact),
      'careNeeds': serializer.toJson<String?>(careNeeds),
      'notes': serializer.toJson<String?>(notes),
      'species': serializer.toJson<String?>(species),
      'chipNumber': serializer.toJson<String?>(chipNumber),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  HouseholdMember copyWith({
    String? clientId,
    String? householdId,
    String? name,
    Value<int?> birthYear = const Value.absent(),
    Value<String?> bloodType = const Value.absent(),
    Value<String?> allergies = const Value.absent(),
    Value<String?> medication = const Value.absent(),
    Value<String?> conditions = const Value.absent(),
    Value<String?> insurance = const Value.absent(),
    Value<String?> doctor = const Value.absent(),
    Value<String?> emergencyContact = const Value.absent(),
    Value<String?> careNeeds = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<String?> species = const Value.absent(),
    Value<String?> chipNumber = const Value.absent(),
    int? sortOrder,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? dirty,
  }) => HouseholdMember(
    clientId: clientId ?? this.clientId,
    householdId: householdId ?? this.householdId,
    name: name ?? this.name,
    birthYear: birthYear.present ? birthYear.value : this.birthYear,
    bloodType: bloodType.present ? bloodType.value : this.bloodType,
    allergies: allergies.present ? allergies.value : this.allergies,
    medication: medication.present ? medication.value : this.medication,
    conditions: conditions.present ? conditions.value : this.conditions,
    insurance: insurance.present ? insurance.value : this.insurance,
    doctor: doctor.present ? doctor.value : this.doctor,
    emergencyContact: emergencyContact.present
        ? emergencyContact.value
        : this.emergencyContact,
    careNeeds: careNeeds.present ? careNeeds.value : this.careNeeds,
    notes: notes.present ? notes.value : this.notes,
    species: species.present ? species.value : this.species,
    chipNumber: chipNumber.present ? chipNumber.value : this.chipNumber,
    sortOrder: sortOrder ?? this.sortOrder,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    dirty: dirty ?? this.dirty,
  );
  HouseholdMember copyWithCompanion(HouseholdMembersCompanion data) {
    return HouseholdMember(
      clientId: data.clientId.present ? data.clientId.value : this.clientId,
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      name: data.name.present ? data.name.value : this.name,
      birthYear: data.birthYear.present ? data.birthYear.value : this.birthYear,
      bloodType: data.bloodType.present ? data.bloodType.value : this.bloodType,
      allergies: data.allergies.present ? data.allergies.value : this.allergies,
      medication: data.medication.present
          ? data.medication.value
          : this.medication,
      conditions: data.conditions.present
          ? data.conditions.value
          : this.conditions,
      insurance: data.insurance.present ? data.insurance.value : this.insurance,
      doctor: data.doctor.present ? data.doctor.value : this.doctor,
      emergencyContact: data.emergencyContact.present
          ? data.emergencyContact.value
          : this.emergencyContact,
      careNeeds: data.careNeeds.present ? data.careNeeds.value : this.careNeeds,
      notes: data.notes.present ? data.notes.value : this.notes,
      species: data.species.present ? data.species.value : this.species,
      chipNumber: data.chipNumber.present
          ? data.chipNumber.value
          : this.chipNumber,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HouseholdMember(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('name: $name, ')
          ..write('birthYear: $birthYear, ')
          ..write('bloodType: $bloodType, ')
          ..write('allergies: $allergies, ')
          ..write('medication: $medication, ')
          ..write('conditions: $conditions, ')
          ..write('insurance: $insurance, ')
          ..write('doctor: $doctor, ')
          ..write('emergencyContact: $emergencyContact, ')
          ..write('careNeeds: $careNeeds, ')
          ..write('notes: $notes, ')
          ..write('species: $species, ')
          ..write('chipNumber: $chipNumber, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientId,
    householdId,
    name,
    birthYear,
    bloodType,
    allergies,
    medication,
    conditions,
    insurance,
    doctor,
    emergencyContact,
    careNeeds,
    notes,
    species,
    chipNumber,
    sortOrder,
    updatedAt,
    deletedAt,
    dirty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HouseholdMember &&
          other.clientId == this.clientId &&
          other.householdId == this.householdId &&
          other.name == this.name &&
          other.birthYear == this.birthYear &&
          other.bloodType == this.bloodType &&
          other.allergies == this.allergies &&
          other.medication == this.medication &&
          other.conditions == this.conditions &&
          other.insurance == this.insurance &&
          other.doctor == this.doctor &&
          other.emergencyContact == this.emergencyContact &&
          other.careNeeds == this.careNeeds &&
          other.notes == this.notes &&
          other.species == this.species &&
          other.chipNumber == this.chipNumber &&
          other.sortOrder == this.sortOrder &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.dirty == this.dirty);
}

class HouseholdMembersCompanion extends UpdateCompanion<HouseholdMember> {
  final Value<String> clientId;
  final Value<String> householdId;
  final Value<String> name;
  final Value<int?> birthYear;
  final Value<String?> bloodType;
  final Value<String?> allergies;
  final Value<String?> medication;
  final Value<String?> conditions;
  final Value<String?> insurance;
  final Value<String?> doctor;
  final Value<String?> emergencyContact;
  final Value<String?> careNeeds;
  final Value<String?> notes;
  final Value<String?> species;
  final Value<String?> chipNumber;
  final Value<int> sortOrder;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> dirty;
  final Value<int> rowid;
  const HouseholdMembersCompanion({
    this.clientId = const Value.absent(),
    this.householdId = const Value.absent(),
    this.name = const Value.absent(),
    this.birthYear = const Value.absent(),
    this.bloodType = const Value.absent(),
    this.allergies = const Value.absent(),
    this.medication = const Value.absent(),
    this.conditions = const Value.absent(),
    this.insurance = const Value.absent(),
    this.doctor = const Value.absent(),
    this.emergencyContact = const Value.absent(),
    this.careNeeds = const Value.absent(),
    this.notes = const Value.absent(),
    this.species = const Value.absent(),
    this.chipNumber = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HouseholdMembersCompanion.insert({
    required String clientId,
    required String householdId,
    required String name,
    this.birthYear = const Value.absent(),
    this.bloodType = const Value.absent(),
    this.allergies = const Value.absent(),
    this.medication = const Value.absent(),
    this.conditions = const Value.absent(),
    this.insurance = const Value.absent(),
    this.doctor = const Value.absent(),
    this.emergencyContact = const Value.absent(),
    this.careNeeds = const Value.absent(),
    this.notes = const Value.absent(),
    this.species = const Value.absent(),
    this.chipNumber = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clientId = Value(clientId),
       householdId = Value(householdId),
       name = Value(name),
       updatedAt = Value(updatedAt);
  static Insertable<HouseholdMember> custom({
    Expression<String>? clientId,
    Expression<String>? householdId,
    Expression<String>? name,
    Expression<int>? birthYear,
    Expression<String>? bloodType,
    Expression<String>? allergies,
    Expression<String>? medication,
    Expression<String>? conditions,
    Expression<String>? insurance,
    Expression<String>? doctor,
    Expression<String>? emergencyContact,
    Expression<String>? careNeeds,
    Expression<String>? notes,
    Expression<String>? species,
    Expression<String>? chipNumber,
    Expression<int>? sortOrder,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? dirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientId != null) 'client_id': clientId,
      if (householdId != null) 'household_id': householdId,
      if (name != null) 'name': name,
      if (birthYear != null) 'birth_year': birthYear,
      if (bloodType != null) 'blood_type': bloodType,
      if (allergies != null) 'allergies': allergies,
      if (medication != null) 'medication': medication,
      if (conditions != null) 'conditions': conditions,
      if (insurance != null) 'insurance': insurance,
      if (doctor != null) 'doctor': doctor,
      if (emergencyContact != null) 'emergency_contact': emergencyContact,
      if (careNeeds != null) 'care_needs': careNeeds,
      if (notes != null) 'notes': notes,
      if (species != null) 'species': species,
      if (chipNumber != null) 'chip_number': chipNumber,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (dirty != null) 'dirty': dirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HouseholdMembersCompanion copyWith({
    Value<String>? clientId,
    Value<String>? householdId,
    Value<String>? name,
    Value<int?>? birthYear,
    Value<String?>? bloodType,
    Value<String?>? allergies,
    Value<String?>? medication,
    Value<String?>? conditions,
    Value<String?>? insurance,
    Value<String?>? doctor,
    Value<String?>? emergencyContact,
    Value<String?>? careNeeds,
    Value<String?>? notes,
    Value<String?>? species,
    Value<String?>? chipNumber,
    Value<int>? sortOrder,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? dirty,
    Value<int>? rowid,
  }) {
    return HouseholdMembersCompanion(
      clientId: clientId ?? this.clientId,
      householdId: householdId ?? this.householdId,
      name: name ?? this.name,
      birthYear: birthYear ?? this.birthYear,
      bloodType: bloodType ?? this.bloodType,
      allergies: allergies ?? this.allergies,
      medication: medication ?? this.medication,
      conditions: conditions ?? this.conditions,
      insurance: insurance ?? this.insurance,
      doctor: doctor ?? this.doctor,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      careNeeds: careNeeds ?? this.careNeeds,
      notes: notes ?? this.notes,
      species: species ?? this.species,
      chipNumber: chipNumber ?? this.chipNumber,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      dirty: dirty ?? this.dirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientId.present) {
      map['client_id'] = Variable<String>(clientId.value);
    }
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (birthYear.present) {
      map['birth_year'] = Variable<int>(birthYear.value);
    }
    if (bloodType.present) {
      map['blood_type'] = Variable<String>(bloodType.value);
    }
    if (allergies.present) {
      map['allergies'] = Variable<String>(allergies.value);
    }
    if (medication.present) {
      map['medication'] = Variable<String>(medication.value);
    }
    if (conditions.present) {
      map['conditions'] = Variable<String>(conditions.value);
    }
    if (insurance.present) {
      map['insurance'] = Variable<String>(insurance.value);
    }
    if (doctor.present) {
      map['doctor'] = Variable<String>(doctor.value);
    }
    if (emergencyContact.present) {
      map['emergency_contact'] = Variable<String>(emergencyContact.value);
    }
    if (careNeeds.present) {
      map['care_needs'] = Variable<String>(careNeeds.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (species.present) {
      map['species'] = Variable<String>(species.value);
    }
    if (chipNumber.present) {
      map['chip_number'] = Variable<String>(chipNumber.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HouseholdMembersCompanion(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('name: $name, ')
          ..write('birthYear: $birthYear, ')
          ..write('bloodType: $bloodType, ')
          ..write('allergies: $allergies, ')
          ..write('medication: $medication, ')
          ..write('conditions: $conditions, ')
          ..write('insurance: $insurance, ')
          ..write('doctor: $doctor, ')
          ..write('emergencyContact: $emergencyContact, ')
          ..write('careNeeds: $careNeeds, ')
          ..write('notes: $notes, ')
          ..write('species: $species, ')
          ..write('chipNumber: $chipNumber, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HouseholdPlansTable extends HouseholdPlans
    with TableInfo<$HouseholdPlansTable, HouseholdPlan> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HouseholdPlansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientIdMeta = const VerificationMeta(
    'clientId',
  );
  @override
  late final GeneratedColumn<String> clientId = GeneratedColumn<String>(
    'client_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _meetingPointNearMeta = const VerificationMeta(
    'meetingPointNear',
  );
  @override
  late final GeneratedColumn<String> meetingPointNear = GeneratedColumn<String>(
    'meeting_point_near',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _meetingPointFarMeta = const VerificationMeta(
    'meetingPointFar',
  );
  @override
  late final GeneratedColumn<String> meetingPointFar = GeneratedColumn<String>(
    'meeting_point_far',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contactNameMeta = const VerificationMeta(
    'contactName',
  );
  @override
  late final GeneratedColumn<String> contactName = GeneratedColumn<String>(
    'contact_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contactPhoneMeta = const VerificationMeta(
    'contactPhone',
  );
  @override
  late final GeneratedColumn<String> contactPhone = GeneratedColumn<String>(
    'contact_phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kitLocationMeta = const VerificationMeta(
    'kitLocation',
  );
  @override
  late final GeneratedColumn<String> kitLocation = GeneratedColumn<String>(
    'kit_location',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shutoffLocationMeta = const VerificationMeta(
    'shutoffLocation',
  );
  @override
  late final GeneratedColumn<String> shutoffLocation = GeneratedColumn<String>(
    'shutoff_location',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localContactPointMeta = const VerificationMeta(
    'localContactPoint',
  );
  @override
  late final GeneratedColumn<String> localContactPoint =
      GeneratedColumn<String>(
        'local_contact_point',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientId,
    householdId,
    meetingPointNear,
    meetingPointFar,
    contactName,
    contactPhone,
    kitLocation,
    shutoffLocation,
    localContactPoint,
    notes,
    updatedAt,
    deletedAt,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'household_plans';
  @override
  VerificationContext validateIntegrity(
    Insertable<HouseholdPlan> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_id')) {
      context.handle(
        _clientIdMeta,
        clientId.isAcceptableOrUnknown(data['client_id']!, _clientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clientIdMeta);
    }
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('meeting_point_near')) {
      context.handle(
        _meetingPointNearMeta,
        meetingPointNear.isAcceptableOrUnknown(
          data['meeting_point_near']!,
          _meetingPointNearMeta,
        ),
      );
    }
    if (data.containsKey('meeting_point_far')) {
      context.handle(
        _meetingPointFarMeta,
        meetingPointFar.isAcceptableOrUnknown(
          data['meeting_point_far']!,
          _meetingPointFarMeta,
        ),
      );
    }
    if (data.containsKey('contact_name')) {
      context.handle(
        _contactNameMeta,
        contactName.isAcceptableOrUnknown(
          data['contact_name']!,
          _contactNameMeta,
        ),
      );
    }
    if (data.containsKey('contact_phone')) {
      context.handle(
        _contactPhoneMeta,
        contactPhone.isAcceptableOrUnknown(
          data['contact_phone']!,
          _contactPhoneMeta,
        ),
      );
    }
    if (data.containsKey('kit_location')) {
      context.handle(
        _kitLocationMeta,
        kitLocation.isAcceptableOrUnknown(
          data['kit_location']!,
          _kitLocationMeta,
        ),
      );
    }
    if (data.containsKey('shutoff_location')) {
      context.handle(
        _shutoffLocationMeta,
        shutoffLocation.isAcceptableOrUnknown(
          data['shutoff_location']!,
          _shutoffLocationMeta,
        ),
      );
    }
    if (data.containsKey('local_contact_point')) {
      context.handle(
        _localContactPointMeta,
        localContactPoint.isAcceptableOrUnknown(
          data['local_contact_point']!,
          _localContactPointMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientId};
  @override
  HouseholdPlan map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HouseholdPlan(
      clientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_id'],
      )!,
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      meetingPointNear: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meeting_point_near'],
      ),
      meetingPointFar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meeting_point_far'],
      ),
      contactName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contact_name'],
      ),
      contactPhone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contact_phone'],
      ),
      kitLocation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kit_location'],
      ),
      shutoffLocation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shutoff_location'],
      ),
      localContactPoint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_contact_point'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $HouseholdPlansTable createAlias(String alias) {
    return $HouseholdPlansTable(attachedDatabase, alias);
  }
}

class HouseholdPlan extends DataClass implements Insertable<HouseholdPlan> {
  /// The household id, not a generated id. See the class comment.
  final String clientId;
  final String householdId;

  /// Where to gather if the house has to be left in a hurry — the corner,
  /// the neighbour's drive. Somewhere reachable on foot without a plan.
  final String? meetingPointNear;

  /// Where to gather if the whole area is cleared and the near one cannot
  /// be reached.
  final String? meetingPointFar;

  /// Someone outside the region everyone can ring to say where they are.
  final String? contactName;
  final String? contactPhone;

  /// Where the emergency luggage is kept, so nobody searches for it in
  /// the dark.
  final String? kitLocation;

  /// Where the water, gas and power can be shut off.
  final String? shutoffLocation;

  /// The building the municipality opens when the power has been out for
  /// a long time: on emergency supply, staffed, and the place an emergency
  /// call can still be handed over when no phone works.
  ///
  /// Typed in by hand rather than looked up, because there is no national
  /// dataset to look it up in. These are run by the Laender and the
  /// municipalities, and even the name changes with the border --
  /// Katastrophenschutz-Leuchtturm in Berlin and Brandenburg,
  /// Notfalltreffpunkt in Baden-Wuerttemberg, Notfallinfopunkt in
  /// Schleswig-Holstein. Whoever fills this in knows what theirs is
  /// called; the app must not pretend to.
  ///
  /// Not one of the meeting points above, and kept apart from them on
  /// purpose: those are where a household gathers, this is where it goes
  /// for information and help. A household that has agreed a meeting
  /// point still has nowhere to report a fire from.
  final String? localContactPoint;
  final String? notes;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool dirty;
  const HouseholdPlan({
    required this.clientId,
    required this.householdId,
    this.meetingPointNear,
    this.meetingPointFar,
    this.contactName,
    this.contactPhone,
    this.kitLocation,
    this.shutoffLocation,
    this.localContactPoint,
    this.notes,
    required this.updatedAt,
    this.deletedAt,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_id'] = Variable<String>(clientId);
    map['household_id'] = Variable<String>(householdId);
    if (!nullToAbsent || meetingPointNear != null) {
      map['meeting_point_near'] = Variable<String>(meetingPointNear);
    }
    if (!nullToAbsent || meetingPointFar != null) {
      map['meeting_point_far'] = Variable<String>(meetingPointFar);
    }
    if (!nullToAbsent || contactName != null) {
      map['contact_name'] = Variable<String>(contactName);
    }
    if (!nullToAbsent || contactPhone != null) {
      map['contact_phone'] = Variable<String>(contactPhone);
    }
    if (!nullToAbsent || kitLocation != null) {
      map['kit_location'] = Variable<String>(kitLocation);
    }
    if (!nullToAbsent || shutoffLocation != null) {
      map['shutoff_location'] = Variable<String>(shutoffLocation);
    }
    if (!nullToAbsent || localContactPoint != null) {
      map['local_contact_point'] = Variable<String>(localContactPoint);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  HouseholdPlansCompanion toCompanion(bool nullToAbsent) {
    return HouseholdPlansCompanion(
      clientId: Value(clientId),
      householdId: Value(householdId),
      meetingPointNear: meetingPointNear == null && nullToAbsent
          ? const Value.absent()
          : Value(meetingPointNear),
      meetingPointFar: meetingPointFar == null && nullToAbsent
          ? const Value.absent()
          : Value(meetingPointFar),
      contactName: contactName == null && nullToAbsent
          ? const Value.absent()
          : Value(contactName),
      contactPhone: contactPhone == null && nullToAbsent
          ? const Value.absent()
          : Value(contactPhone),
      kitLocation: kitLocation == null && nullToAbsent
          ? const Value.absent()
          : Value(kitLocation),
      shutoffLocation: shutoffLocation == null && nullToAbsent
          ? const Value.absent()
          : Value(shutoffLocation),
      localContactPoint: localContactPoint == null && nullToAbsent
          ? const Value.absent()
          : Value(localContactPoint),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      dirty: Value(dirty),
    );
  }

  factory HouseholdPlan.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HouseholdPlan(
      clientId: serializer.fromJson<String>(json['clientId']),
      householdId: serializer.fromJson<String>(json['householdId']),
      meetingPointNear: serializer.fromJson<String?>(json['meetingPointNear']),
      meetingPointFar: serializer.fromJson<String?>(json['meetingPointFar']),
      contactName: serializer.fromJson<String?>(json['contactName']),
      contactPhone: serializer.fromJson<String?>(json['contactPhone']),
      kitLocation: serializer.fromJson<String?>(json['kitLocation']),
      shutoffLocation: serializer.fromJson<String?>(json['shutoffLocation']),
      localContactPoint: serializer.fromJson<String?>(
        json['localContactPoint'],
      ),
      notes: serializer.fromJson<String?>(json['notes']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientId': serializer.toJson<String>(clientId),
      'householdId': serializer.toJson<String>(householdId),
      'meetingPointNear': serializer.toJson<String?>(meetingPointNear),
      'meetingPointFar': serializer.toJson<String?>(meetingPointFar),
      'contactName': serializer.toJson<String?>(contactName),
      'contactPhone': serializer.toJson<String?>(contactPhone),
      'kitLocation': serializer.toJson<String?>(kitLocation),
      'shutoffLocation': serializer.toJson<String?>(shutoffLocation),
      'localContactPoint': serializer.toJson<String?>(localContactPoint),
      'notes': serializer.toJson<String?>(notes),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  HouseholdPlan copyWith({
    String? clientId,
    String? householdId,
    Value<String?> meetingPointNear = const Value.absent(),
    Value<String?> meetingPointFar = const Value.absent(),
    Value<String?> contactName = const Value.absent(),
    Value<String?> contactPhone = const Value.absent(),
    Value<String?> kitLocation = const Value.absent(),
    Value<String?> shutoffLocation = const Value.absent(),
    Value<String?> localContactPoint = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? dirty,
  }) => HouseholdPlan(
    clientId: clientId ?? this.clientId,
    householdId: householdId ?? this.householdId,
    meetingPointNear: meetingPointNear.present
        ? meetingPointNear.value
        : this.meetingPointNear,
    meetingPointFar: meetingPointFar.present
        ? meetingPointFar.value
        : this.meetingPointFar,
    contactName: contactName.present ? contactName.value : this.contactName,
    contactPhone: contactPhone.present ? contactPhone.value : this.contactPhone,
    kitLocation: kitLocation.present ? kitLocation.value : this.kitLocation,
    shutoffLocation: shutoffLocation.present
        ? shutoffLocation.value
        : this.shutoffLocation,
    localContactPoint: localContactPoint.present
        ? localContactPoint.value
        : this.localContactPoint,
    notes: notes.present ? notes.value : this.notes,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    dirty: dirty ?? this.dirty,
  );
  HouseholdPlan copyWithCompanion(HouseholdPlansCompanion data) {
    return HouseholdPlan(
      clientId: data.clientId.present ? data.clientId.value : this.clientId,
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      meetingPointNear: data.meetingPointNear.present
          ? data.meetingPointNear.value
          : this.meetingPointNear,
      meetingPointFar: data.meetingPointFar.present
          ? data.meetingPointFar.value
          : this.meetingPointFar,
      contactName: data.contactName.present
          ? data.contactName.value
          : this.contactName,
      contactPhone: data.contactPhone.present
          ? data.contactPhone.value
          : this.contactPhone,
      kitLocation: data.kitLocation.present
          ? data.kitLocation.value
          : this.kitLocation,
      shutoffLocation: data.shutoffLocation.present
          ? data.shutoffLocation.value
          : this.shutoffLocation,
      localContactPoint: data.localContactPoint.present
          ? data.localContactPoint.value
          : this.localContactPoint,
      notes: data.notes.present ? data.notes.value : this.notes,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HouseholdPlan(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('meetingPointNear: $meetingPointNear, ')
          ..write('meetingPointFar: $meetingPointFar, ')
          ..write('contactName: $contactName, ')
          ..write('contactPhone: $contactPhone, ')
          ..write('kitLocation: $kitLocation, ')
          ..write('shutoffLocation: $shutoffLocation, ')
          ..write('localContactPoint: $localContactPoint, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientId,
    householdId,
    meetingPointNear,
    meetingPointFar,
    contactName,
    contactPhone,
    kitLocation,
    shutoffLocation,
    localContactPoint,
    notes,
    updatedAt,
    deletedAt,
    dirty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HouseholdPlan &&
          other.clientId == this.clientId &&
          other.householdId == this.householdId &&
          other.meetingPointNear == this.meetingPointNear &&
          other.meetingPointFar == this.meetingPointFar &&
          other.contactName == this.contactName &&
          other.contactPhone == this.contactPhone &&
          other.kitLocation == this.kitLocation &&
          other.shutoffLocation == this.shutoffLocation &&
          other.localContactPoint == this.localContactPoint &&
          other.notes == this.notes &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.dirty == this.dirty);
}

class HouseholdPlansCompanion extends UpdateCompanion<HouseholdPlan> {
  final Value<String> clientId;
  final Value<String> householdId;
  final Value<String?> meetingPointNear;
  final Value<String?> meetingPointFar;
  final Value<String?> contactName;
  final Value<String?> contactPhone;
  final Value<String?> kitLocation;
  final Value<String?> shutoffLocation;
  final Value<String?> localContactPoint;
  final Value<String?> notes;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> dirty;
  final Value<int> rowid;
  const HouseholdPlansCompanion({
    this.clientId = const Value.absent(),
    this.householdId = const Value.absent(),
    this.meetingPointNear = const Value.absent(),
    this.meetingPointFar = const Value.absent(),
    this.contactName = const Value.absent(),
    this.contactPhone = const Value.absent(),
    this.kitLocation = const Value.absent(),
    this.shutoffLocation = const Value.absent(),
    this.localContactPoint = const Value.absent(),
    this.notes = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HouseholdPlansCompanion.insert({
    required String clientId,
    required String householdId,
    this.meetingPointNear = const Value.absent(),
    this.meetingPointFar = const Value.absent(),
    this.contactName = const Value.absent(),
    this.contactPhone = const Value.absent(),
    this.kitLocation = const Value.absent(),
    this.shutoffLocation = const Value.absent(),
    this.localContactPoint = const Value.absent(),
    this.notes = const Value.absent(),
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clientId = Value(clientId),
       householdId = Value(householdId),
       updatedAt = Value(updatedAt);
  static Insertable<HouseholdPlan> custom({
    Expression<String>? clientId,
    Expression<String>? householdId,
    Expression<String>? meetingPointNear,
    Expression<String>? meetingPointFar,
    Expression<String>? contactName,
    Expression<String>? contactPhone,
    Expression<String>? kitLocation,
    Expression<String>? shutoffLocation,
    Expression<String>? localContactPoint,
    Expression<String>? notes,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? dirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientId != null) 'client_id': clientId,
      if (householdId != null) 'household_id': householdId,
      if (meetingPointNear != null) 'meeting_point_near': meetingPointNear,
      if (meetingPointFar != null) 'meeting_point_far': meetingPointFar,
      if (contactName != null) 'contact_name': contactName,
      if (contactPhone != null) 'contact_phone': contactPhone,
      if (kitLocation != null) 'kit_location': kitLocation,
      if (shutoffLocation != null) 'shutoff_location': shutoffLocation,
      if (localContactPoint != null) 'local_contact_point': localContactPoint,
      if (notes != null) 'notes': notes,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (dirty != null) 'dirty': dirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HouseholdPlansCompanion copyWith({
    Value<String>? clientId,
    Value<String>? householdId,
    Value<String?>? meetingPointNear,
    Value<String?>? meetingPointFar,
    Value<String?>? contactName,
    Value<String?>? contactPhone,
    Value<String?>? kitLocation,
    Value<String?>? shutoffLocation,
    Value<String?>? localContactPoint,
    Value<String?>? notes,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? dirty,
    Value<int>? rowid,
  }) {
    return HouseholdPlansCompanion(
      clientId: clientId ?? this.clientId,
      householdId: householdId ?? this.householdId,
      meetingPointNear: meetingPointNear ?? this.meetingPointNear,
      meetingPointFar: meetingPointFar ?? this.meetingPointFar,
      contactName: contactName ?? this.contactName,
      contactPhone: contactPhone ?? this.contactPhone,
      kitLocation: kitLocation ?? this.kitLocation,
      shutoffLocation: shutoffLocation ?? this.shutoffLocation,
      localContactPoint: localContactPoint ?? this.localContactPoint,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      dirty: dirty ?? this.dirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientId.present) {
      map['client_id'] = Variable<String>(clientId.value);
    }
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (meetingPointNear.present) {
      map['meeting_point_near'] = Variable<String>(meetingPointNear.value);
    }
    if (meetingPointFar.present) {
      map['meeting_point_far'] = Variable<String>(meetingPointFar.value);
    }
    if (contactName.present) {
      map['contact_name'] = Variable<String>(contactName.value);
    }
    if (contactPhone.present) {
      map['contact_phone'] = Variable<String>(contactPhone.value);
    }
    if (kitLocation.present) {
      map['kit_location'] = Variable<String>(kitLocation.value);
    }
    if (shutoffLocation.present) {
      map['shutoff_location'] = Variable<String>(shutoffLocation.value);
    }
    if (localContactPoint.present) {
      map['local_contact_point'] = Variable<String>(localContactPoint.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HouseholdPlansCompanion(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('meetingPointNear: $meetingPointNear, ')
          ..write('meetingPointFar: $meetingPointFar, ')
          ..write('contactName: $contactName, ')
          ..write('contactPhone: $contactPhone, ')
          ..write('kitLocation: $kitLocation, ')
          ..write('shutoffLocation: $shutoffLocation, ')
          ..write('localContactPoint: $localContactPoint, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PossessionsTable extends Possessions
    with TableInfo<$PossessionsTable, Possession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PossessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientIdMeta = const VerificationMeta(
    'clientId',
  );
  @override
  late final GeneratedColumn<String> clientId = GeneratedColumn<String>(
    'client_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roomMeta = const VerificationMeta('room');
  @override
  late final GeneratedColumn<String> room = GeneratedColumn<String>(
    'room',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serialNumberMeta = const VerificationMeta(
    'serialNumber',
  );
  @override
  late final GeneratedColumn<String> serialNumber = GeneratedColumn<String>(
    'serial_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _acquiredOnMeta = const VerificationMeta(
    'acquiredOn',
  );
  @override
  late final GeneratedColumn<DateTime> acquiredOn = GeneratedColumn<DateTime>(
    'acquired_on',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _purchasePriceCentsMeta =
      const VerificationMeta('purchasePriceCents');
  @override
  late final GeneratedColumn<int> purchasePriceCents = GeneratedColumn<int>(
    'purchase_price_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoPathMeta = const VerificationMeta(
    'photoPath',
  );
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
    'photo_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoHashesMeta = const VerificationMeta(
    'photoHashes',
  );
  @override
  late final GeneratedColumn<String> photoHashes = GeneratedColumn<String>(
    'photo_hashes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientId,
    householdId,
    name,
    room,
    serialNumber,
    acquiredOn,
    purchasePriceCents,
    currency,
    notes,
    photoPath,
    photoHashes,
    updatedAt,
    deletedAt,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'possessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Possession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_id')) {
      context.handle(
        _clientIdMeta,
        clientId.isAcceptableOrUnknown(data['client_id']!, _clientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clientIdMeta);
    }
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('room')) {
      context.handle(
        _roomMeta,
        room.isAcceptableOrUnknown(data['room']!, _roomMeta),
      );
    }
    if (data.containsKey('serial_number')) {
      context.handle(
        _serialNumberMeta,
        serialNumber.isAcceptableOrUnknown(
          data['serial_number']!,
          _serialNumberMeta,
        ),
      );
    }
    if (data.containsKey('acquired_on')) {
      context.handle(
        _acquiredOnMeta,
        acquiredOn.isAcceptableOrUnknown(data['acquired_on']!, _acquiredOnMeta),
      );
    }
    if (data.containsKey('purchase_price_cents')) {
      context.handle(
        _purchasePriceCentsMeta,
        purchasePriceCents.isAcceptableOrUnknown(
          data['purchase_price_cents']!,
          _purchasePriceCentsMeta,
        ),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('photo_path')) {
      context.handle(
        _photoPathMeta,
        photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta),
      );
    }
    if (data.containsKey('photo_hashes')) {
      context.handle(
        _photoHashesMeta,
        photoHashes.isAcceptableOrUnknown(
          data['photo_hashes']!,
          _photoHashesMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientId};
  @override
  Possession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Possession(
      clientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_id'],
      )!,
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      room: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}room'],
      ),
      serialNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}serial_number'],
      ),
      acquiredOn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}acquired_on'],
      ),
      purchasePriceCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}purchase_price_cents'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      photoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_path'],
      ),
      photoHashes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_hashes'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $PossessionsTable createAlias(String alias) {
    return $PossessionsTable(attachedDatabase, alias);
  }
}

class Possession extends DataClass implements Insertable<Possession> {
  final String clientId;
  final String householdId;
  final String name;

  /// Free text rather than an enum. An insurer's list is grouped by room,
  /// and a household's rooms are its own — "Dachboden", "Garage",
  /// "Wohnwagen" are all answers no fixed list would have held.
  final String? room;

  /// The one field that cannot be reconstructed after the fact, which is
  /// why it is here at all.
  final String? serialNumber;
  final DateTime? acquiredOn;

  /// Integer cents, like [BudgetEntries] — money is never a double here.
  /// What was paid, not what it is worth today: the first is a fact the
  /// household has a receipt for, the second is an opinion an insurer
  /// forms.
  final int? purchasePriceCents;
  final String? currency;
  final String? notes;

  /// Path to a locally-stored photo, relative to the app's documents
  /// directory — same convention as [InventoryItems.photoPath], and
  /// device-local for the same reason: the path means nothing elsewhere.
  /// The picture reaches the other devices through an encrypted shared
  /// folder (#376), a handover or a backup, never a plain folder.
  ///
  /// Which is worth saying out loud for this table in particular: the
  /// photo is the most persuasive part of a claim, and without one of
  /// those roads it lives only on the device that took it. That is what
  /// the PDF export is for.
  final String? photoPath;

  /// Which picture [photoPath] holds, as a JSON list of one SHA-256 or
  /// null; the same as [InventoryItems.photoHashes], with one place.
  final String? photoHashes;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool dirty;
  const Possession({
    required this.clientId,
    required this.householdId,
    required this.name,
    this.room,
    this.serialNumber,
    this.acquiredOn,
    this.purchasePriceCents,
    this.currency,
    this.notes,
    this.photoPath,
    this.photoHashes,
    required this.updatedAt,
    this.deletedAt,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_id'] = Variable<String>(clientId);
    map['household_id'] = Variable<String>(householdId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || room != null) {
      map['room'] = Variable<String>(room);
    }
    if (!nullToAbsent || serialNumber != null) {
      map['serial_number'] = Variable<String>(serialNumber);
    }
    if (!nullToAbsent || acquiredOn != null) {
      map['acquired_on'] = Variable<DateTime>(acquiredOn);
    }
    if (!nullToAbsent || purchasePriceCents != null) {
      map['purchase_price_cents'] = Variable<int>(purchasePriceCents);
    }
    if (!nullToAbsent || currency != null) {
      map['currency'] = Variable<String>(currency);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    if (!nullToAbsent || photoHashes != null) {
      map['photo_hashes'] = Variable<String>(photoHashes);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  PossessionsCompanion toCompanion(bool nullToAbsent) {
    return PossessionsCompanion(
      clientId: Value(clientId),
      householdId: Value(householdId),
      name: Value(name),
      room: room == null && nullToAbsent ? const Value.absent() : Value(room),
      serialNumber: serialNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(serialNumber),
      acquiredOn: acquiredOn == null && nullToAbsent
          ? const Value.absent()
          : Value(acquiredOn),
      purchasePriceCents: purchasePriceCents == null && nullToAbsent
          ? const Value.absent()
          : Value(purchasePriceCents),
      currency: currency == null && nullToAbsent
          ? const Value.absent()
          : Value(currency),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      photoHashes: photoHashes == null && nullToAbsent
          ? const Value.absent()
          : Value(photoHashes),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      dirty: Value(dirty),
    );
  }

  factory Possession.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Possession(
      clientId: serializer.fromJson<String>(json['clientId']),
      householdId: serializer.fromJson<String>(json['householdId']),
      name: serializer.fromJson<String>(json['name']),
      room: serializer.fromJson<String?>(json['room']),
      serialNumber: serializer.fromJson<String?>(json['serialNumber']),
      acquiredOn: serializer.fromJson<DateTime?>(json['acquiredOn']),
      purchasePriceCents: serializer.fromJson<int?>(json['purchasePriceCents']),
      currency: serializer.fromJson<String?>(json['currency']),
      notes: serializer.fromJson<String?>(json['notes']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      photoHashes: serializer.fromJson<String?>(json['photoHashes']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientId': serializer.toJson<String>(clientId),
      'householdId': serializer.toJson<String>(householdId),
      'name': serializer.toJson<String>(name),
      'room': serializer.toJson<String?>(room),
      'serialNumber': serializer.toJson<String?>(serialNumber),
      'acquiredOn': serializer.toJson<DateTime?>(acquiredOn),
      'purchasePriceCents': serializer.toJson<int?>(purchasePriceCents),
      'currency': serializer.toJson<String?>(currency),
      'notes': serializer.toJson<String?>(notes),
      'photoPath': serializer.toJson<String?>(photoPath),
      'photoHashes': serializer.toJson<String?>(photoHashes),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  Possession copyWith({
    String? clientId,
    String? householdId,
    String? name,
    Value<String?> room = const Value.absent(),
    Value<String?> serialNumber = const Value.absent(),
    Value<DateTime?> acquiredOn = const Value.absent(),
    Value<int?> purchasePriceCents = const Value.absent(),
    Value<String?> currency = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<String?> photoPath = const Value.absent(),
    Value<String?> photoHashes = const Value.absent(),
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? dirty,
  }) => Possession(
    clientId: clientId ?? this.clientId,
    householdId: householdId ?? this.householdId,
    name: name ?? this.name,
    room: room.present ? room.value : this.room,
    serialNumber: serialNumber.present ? serialNumber.value : this.serialNumber,
    acquiredOn: acquiredOn.present ? acquiredOn.value : this.acquiredOn,
    purchasePriceCents: purchasePriceCents.present
        ? purchasePriceCents.value
        : this.purchasePriceCents,
    currency: currency.present ? currency.value : this.currency,
    notes: notes.present ? notes.value : this.notes,
    photoPath: photoPath.present ? photoPath.value : this.photoPath,
    photoHashes: photoHashes.present ? photoHashes.value : this.photoHashes,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    dirty: dirty ?? this.dirty,
  );
  Possession copyWithCompanion(PossessionsCompanion data) {
    return Possession(
      clientId: data.clientId.present ? data.clientId.value : this.clientId,
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      name: data.name.present ? data.name.value : this.name,
      room: data.room.present ? data.room.value : this.room,
      serialNumber: data.serialNumber.present
          ? data.serialNumber.value
          : this.serialNumber,
      acquiredOn: data.acquiredOn.present
          ? data.acquiredOn.value
          : this.acquiredOn,
      purchasePriceCents: data.purchasePriceCents.present
          ? data.purchasePriceCents.value
          : this.purchasePriceCents,
      currency: data.currency.present ? data.currency.value : this.currency,
      notes: data.notes.present ? data.notes.value : this.notes,
      photoPath: data.photoPath.present ? data.photoPath.value : this.photoPath,
      photoHashes: data.photoHashes.present
          ? data.photoHashes.value
          : this.photoHashes,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Possession(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('name: $name, ')
          ..write('room: $room, ')
          ..write('serialNumber: $serialNumber, ')
          ..write('acquiredOn: $acquiredOn, ')
          ..write('purchasePriceCents: $purchasePriceCents, ')
          ..write('currency: $currency, ')
          ..write('notes: $notes, ')
          ..write('photoPath: $photoPath, ')
          ..write('photoHashes: $photoHashes, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientId,
    householdId,
    name,
    room,
    serialNumber,
    acquiredOn,
    purchasePriceCents,
    currency,
    notes,
    photoPath,
    photoHashes,
    updatedAt,
    deletedAt,
    dirty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Possession &&
          other.clientId == this.clientId &&
          other.householdId == this.householdId &&
          other.name == this.name &&
          other.room == this.room &&
          other.serialNumber == this.serialNumber &&
          other.acquiredOn == this.acquiredOn &&
          other.purchasePriceCents == this.purchasePriceCents &&
          other.currency == this.currency &&
          other.notes == this.notes &&
          other.photoPath == this.photoPath &&
          other.photoHashes == this.photoHashes &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.dirty == this.dirty);
}

class PossessionsCompanion extends UpdateCompanion<Possession> {
  final Value<String> clientId;
  final Value<String> householdId;
  final Value<String> name;
  final Value<String?> room;
  final Value<String?> serialNumber;
  final Value<DateTime?> acquiredOn;
  final Value<int?> purchasePriceCents;
  final Value<String?> currency;
  final Value<String?> notes;
  final Value<String?> photoPath;
  final Value<String?> photoHashes;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> dirty;
  final Value<int> rowid;
  const PossessionsCompanion({
    this.clientId = const Value.absent(),
    this.householdId = const Value.absent(),
    this.name = const Value.absent(),
    this.room = const Value.absent(),
    this.serialNumber = const Value.absent(),
    this.acquiredOn = const Value.absent(),
    this.purchasePriceCents = const Value.absent(),
    this.currency = const Value.absent(),
    this.notes = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.photoHashes = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PossessionsCompanion.insert({
    required String clientId,
    required String householdId,
    required String name,
    this.room = const Value.absent(),
    this.serialNumber = const Value.absent(),
    this.acquiredOn = const Value.absent(),
    this.purchasePriceCents = const Value.absent(),
    this.currency = const Value.absent(),
    this.notes = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.photoHashes = const Value.absent(),
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clientId = Value(clientId),
       householdId = Value(householdId),
       name = Value(name),
       updatedAt = Value(updatedAt);
  static Insertable<Possession> custom({
    Expression<String>? clientId,
    Expression<String>? householdId,
    Expression<String>? name,
    Expression<String>? room,
    Expression<String>? serialNumber,
    Expression<DateTime>? acquiredOn,
    Expression<int>? purchasePriceCents,
    Expression<String>? currency,
    Expression<String>? notes,
    Expression<String>? photoPath,
    Expression<String>? photoHashes,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? dirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientId != null) 'client_id': clientId,
      if (householdId != null) 'household_id': householdId,
      if (name != null) 'name': name,
      if (room != null) 'room': room,
      if (serialNumber != null) 'serial_number': serialNumber,
      if (acquiredOn != null) 'acquired_on': acquiredOn,
      if (purchasePriceCents != null)
        'purchase_price_cents': purchasePriceCents,
      if (currency != null) 'currency': currency,
      if (notes != null) 'notes': notes,
      if (photoPath != null) 'photo_path': photoPath,
      if (photoHashes != null) 'photo_hashes': photoHashes,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (dirty != null) 'dirty': dirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PossessionsCompanion copyWith({
    Value<String>? clientId,
    Value<String>? householdId,
    Value<String>? name,
    Value<String?>? room,
    Value<String?>? serialNumber,
    Value<DateTime?>? acquiredOn,
    Value<int?>? purchasePriceCents,
    Value<String?>? currency,
    Value<String?>? notes,
    Value<String?>? photoPath,
    Value<String?>? photoHashes,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? dirty,
    Value<int>? rowid,
  }) {
    return PossessionsCompanion(
      clientId: clientId ?? this.clientId,
      householdId: householdId ?? this.householdId,
      name: name ?? this.name,
      room: room ?? this.room,
      serialNumber: serialNumber ?? this.serialNumber,
      acquiredOn: acquiredOn ?? this.acquiredOn,
      purchasePriceCents: purchasePriceCents ?? this.purchasePriceCents,
      currency: currency ?? this.currency,
      notes: notes ?? this.notes,
      photoPath: photoPath ?? this.photoPath,
      photoHashes: photoHashes ?? this.photoHashes,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      dirty: dirty ?? this.dirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientId.present) {
      map['client_id'] = Variable<String>(clientId.value);
    }
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (room.present) {
      map['room'] = Variable<String>(room.value);
    }
    if (serialNumber.present) {
      map['serial_number'] = Variable<String>(serialNumber.value);
    }
    if (acquiredOn.present) {
      map['acquired_on'] = Variable<DateTime>(acquiredOn.value);
    }
    if (purchasePriceCents.present) {
      map['purchase_price_cents'] = Variable<int>(purchasePriceCents.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (photoHashes.present) {
      map['photo_hashes'] = Variable<String>(photoHashes.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PossessionsCompanion(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('name: $name, ')
          ..write('room: $room, ')
          ..write('serialNumber: $serialNumber, ')
          ..write('acquiredOn: $acquiredOn, ')
          ..write('purchasePriceCents: $purchasePriceCents, ')
          ..write('currency: $currency, ')
          ..write('notes: $notes, ')
          ..write('photoPath: $photoPath, ')
          ..write('photoHashes: $photoHashes, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NeighbourOffersTable extends NeighbourOffers
    with TableInfo<$NeighbourOffersTable, NeighbourOffer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NeighbourOffersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientIdMeta = const VerificationMeta(
    'clientId',
  );
  @override
  late final GeneratedColumn<String> clientId = GeneratedColumn<String>(
    'client_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receivedMeta = const VerificationMeta(
    'received',
  );
  @override
  late final GeneratedColumn<bool> received = GeneratedColumn<bool>(
    'received',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("received" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contactMeta = const VerificationMeta(
    'contact',
  );
  @override
  late final GeneratedColumn<String> contact = GeneratedColumn<String>(
    'contact',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _offeredOnMeta = const VerificationMeta(
    'offeredOn',
  );
  @override
  late final GeneratedColumn<DateTime> offeredOn = GeneratedColumn<DateTime>(
    'offered_on',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientId,
    householdId,
    received,
    kind,
    body,
    contact,
    offeredOn,
    updatedAt,
    deletedAt,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'neighbour_offers';
  @override
  VerificationContext validateIntegrity(
    Insertable<NeighbourOffer> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_id')) {
      context.handle(
        _clientIdMeta,
        clientId.isAcceptableOrUnknown(data['client_id']!, _clientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clientIdMeta);
    }
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('received')) {
      context.handle(
        _receivedMeta,
        received.isAcceptableOrUnknown(data['received']!, _receivedMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('contact')) {
      context.handle(
        _contactMeta,
        contact.isAcceptableOrUnknown(data['contact']!, _contactMeta),
      );
    }
    if (data.containsKey('offered_on')) {
      context.handle(
        _offeredOnMeta,
        offeredOn.isAcceptableOrUnknown(data['offered_on']!, _offeredOnMeta),
      );
    } else if (isInserting) {
      context.missing(_offeredOnMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientId};
  @override
  NeighbourOffer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NeighbourOffer(
      clientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_id'],
      )!,
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      received: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}received'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      contact: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contact'],
      ),
      offeredOn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}offered_on'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $NeighbourOffersTable createAlias(String alias) {
    return $NeighbourOffersTable(attachedDatabase, alias);
  }
}

class NeighbourOffer extends DataClass implements Insertable<NeighbourOffer> {
  final String clientId;
  final String householdId;

  /// False for the household's own offers, true for scanned ones.
  final bool received;

  /// `NeighbourOfferKind.name`. Text rather than an index, so a kind
  /// added later reads as "other" on an older app instead of as the
  /// wrong one.
  final String kind;

  /// The offer itself, as its author wrote it: "20 l Trinkwasser".
  final String body;

  /// How to reach whoever made it, as they chose to put it -- "Haus 4,
  /// 2. Stock", a first name, a phone number. Never filled in by the app.
  final String? contact;

  /// The day the offer was made, by its author. Carried in the code, so a
  /// scanned offer says how old it is: water offered in March is not
  /// necessarily still there in October.
  final DateTime offeredOn;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool dirty;
  const NeighbourOffer({
    required this.clientId,
    required this.householdId,
    required this.received,
    required this.kind,
    required this.body,
    this.contact,
    required this.offeredOn,
    required this.updatedAt,
    this.deletedAt,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_id'] = Variable<String>(clientId);
    map['household_id'] = Variable<String>(householdId);
    map['received'] = Variable<bool>(received);
    map['kind'] = Variable<String>(kind);
    map['body'] = Variable<String>(body);
    if (!nullToAbsent || contact != null) {
      map['contact'] = Variable<String>(contact);
    }
    map['offered_on'] = Variable<DateTime>(offeredOn);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  NeighbourOffersCompanion toCompanion(bool nullToAbsent) {
    return NeighbourOffersCompanion(
      clientId: Value(clientId),
      householdId: Value(householdId),
      received: Value(received),
      kind: Value(kind),
      body: Value(body),
      contact: contact == null && nullToAbsent
          ? const Value.absent()
          : Value(contact),
      offeredOn: Value(offeredOn),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      dirty: Value(dirty),
    );
  }

  factory NeighbourOffer.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NeighbourOffer(
      clientId: serializer.fromJson<String>(json['clientId']),
      householdId: serializer.fromJson<String>(json['householdId']),
      received: serializer.fromJson<bool>(json['received']),
      kind: serializer.fromJson<String>(json['kind']),
      body: serializer.fromJson<String>(json['body']),
      contact: serializer.fromJson<String?>(json['contact']),
      offeredOn: serializer.fromJson<DateTime>(json['offeredOn']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientId': serializer.toJson<String>(clientId),
      'householdId': serializer.toJson<String>(householdId),
      'received': serializer.toJson<bool>(received),
      'kind': serializer.toJson<String>(kind),
      'body': serializer.toJson<String>(body),
      'contact': serializer.toJson<String?>(contact),
      'offeredOn': serializer.toJson<DateTime>(offeredOn),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  NeighbourOffer copyWith({
    String? clientId,
    String? householdId,
    bool? received,
    String? kind,
    String? body,
    Value<String?> contact = const Value.absent(),
    DateTime? offeredOn,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? dirty,
  }) => NeighbourOffer(
    clientId: clientId ?? this.clientId,
    householdId: householdId ?? this.householdId,
    received: received ?? this.received,
    kind: kind ?? this.kind,
    body: body ?? this.body,
    contact: contact.present ? contact.value : this.contact,
    offeredOn: offeredOn ?? this.offeredOn,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    dirty: dirty ?? this.dirty,
  );
  NeighbourOffer copyWithCompanion(NeighbourOffersCompanion data) {
    return NeighbourOffer(
      clientId: data.clientId.present ? data.clientId.value : this.clientId,
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      received: data.received.present ? data.received.value : this.received,
      kind: data.kind.present ? data.kind.value : this.kind,
      body: data.body.present ? data.body.value : this.body,
      contact: data.contact.present ? data.contact.value : this.contact,
      offeredOn: data.offeredOn.present ? data.offeredOn.value : this.offeredOn,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NeighbourOffer(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('received: $received, ')
          ..write('kind: $kind, ')
          ..write('body: $body, ')
          ..write('contact: $contact, ')
          ..write('offeredOn: $offeredOn, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientId,
    householdId,
    received,
    kind,
    body,
    contact,
    offeredOn,
    updatedAt,
    deletedAt,
    dirty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NeighbourOffer &&
          other.clientId == this.clientId &&
          other.householdId == this.householdId &&
          other.received == this.received &&
          other.kind == this.kind &&
          other.body == this.body &&
          other.contact == this.contact &&
          other.offeredOn == this.offeredOn &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.dirty == this.dirty);
}

class NeighbourOffersCompanion extends UpdateCompanion<NeighbourOffer> {
  final Value<String> clientId;
  final Value<String> householdId;
  final Value<bool> received;
  final Value<String> kind;
  final Value<String> body;
  final Value<String?> contact;
  final Value<DateTime> offeredOn;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> dirty;
  final Value<int> rowid;
  const NeighbourOffersCompanion({
    this.clientId = const Value.absent(),
    this.householdId = const Value.absent(),
    this.received = const Value.absent(),
    this.kind = const Value.absent(),
    this.body = const Value.absent(),
    this.contact = const Value.absent(),
    this.offeredOn = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NeighbourOffersCompanion.insert({
    required String clientId,
    required String householdId,
    this.received = const Value.absent(),
    required String kind,
    required String body,
    this.contact = const Value.absent(),
    required DateTime offeredOn,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clientId = Value(clientId),
       householdId = Value(householdId),
       kind = Value(kind),
       body = Value(body),
       offeredOn = Value(offeredOn),
       updatedAt = Value(updatedAt);
  static Insertable<NeighbourOffer> custom({
    Expression<String>? clientId,
    Expression<String>? householdId,
    Expression<bool>? received,
    Expression<String>? kind,
    Expression<String>? body,
    Expression<String>? contact,
    Expression<DateTime>? offeredOn,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? dirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientId != null) 'client_id': clientId,
      if (householdId != null) 'household_id': householdId,
      if (received != null) 'received': received,
      if (kind != null) 'kind': kind,
      if (body != null) 'body': body,
      if (contact != null) 'contact': contact,
      if (offeredOn != null) 'offered_on': offeredOn,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (dirty != null) 'dirty': dirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NeighbourOffersCompanion copyWith({
    Value<String>? clientId,
    Value<String>? householdId,
    Value<bool>? received,
    Value<String>? kind,
    Value<String>? body,
    Value<String?>? contact,
    Value<DateTime>? offeredOn,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? dirty,
    Value<int>? rowid,
  }) {
    return NeighbourOffersCompanion(
      clientId: clientId ?? this.clientId,
      householdId: householdId ?? this.householdId,
      received: received ?? this.received,
      kind: kind ?? this.kind,
      body: body ?? this.body,
      contact: contact ?? this.contact,
      offeredOn: offeredOn ?? this.offeredOn,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      dirty: dirty ?? this.dirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientId.present) {
      map['client_id'] = Variable<String>(clientId.value);
    }
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (received.present) {
      map['received'] = Variable<bool>(received.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (contact.present) {
      map['contact'] = Variable<String>(contact.value);
    }
    if (offeredOn.present) {
      map['offered_on'] = Variable<DateTime>(offeredOn.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NeighbourOffersCompanion(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('received: $received, ')
          ..write('kind: $kind, ')
          ..write('body: $body, ')
          ..write('contact: $contact, ')
          ..write('offeredOn: $offeredOn, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReviewConfirmationsTable extends ReviewConfirmations
    with TableInfo<$ReviewConfirmationsTable, ReviewConfirmation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReviewConfirmationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientIdMeta = const VerificationMeta(
    'clientId',
  );
  @override
  late final GeneratedColumn<String> clientId = GeneratedColumn<String>(
    'client_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectMeta = const VerificationMeta(
    'subject',
  );
  @override
  late final GeneratedColumn<String> subject = GeneratedColumn<String>(
    'subject',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _confirmedAtMeta = const VerificationMeta(
    'confirmedAt',
  );
  @override
  late final GeneratedColumn<DateTime> confirmedAt = GeneratedColumn<DateTime>(
    'confirmed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientId,
    householdId,
    subject,
    state,
    confirmedAt,
    updatedAt,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'review_confirmations';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReviewConfirmation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_id')) {
      context.handle(
        _clientIdMeta,
        clientId.isAcceptableOrUnknown(data['client_id']!, _clientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clientIdMeta);
    }
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('subject')) {
      context.handle(
        _subjectMeta,
        subject.isAcceptableOrUnknown(data['subject']!, _subjectMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('confirmed_at')) {
      context.handle(
        _confirmedAtMeta,
        confirmedAt.isAcceptableOrUnknown(
          data['confirmed_at']!,
          _confirmedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_confirmedAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientId};
  @override
  ReviewConfirmation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReviewConfirmation(
      clientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_id'],
      )!,
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      subject: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      confirmedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}confirmed_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $ReviewConfirmationsTable createAlias(String alias) {
    return $ReviewConfirmationsTable(attachedDatabase, alias);
  }
}

class ReviewConfirmation extends DataClass
    implements Insertable<ReviewConfirmation> {
  /// `<householdId>/<subject>`, see `reviewConfirmationId`. Made up from
  /// what it is about rather than generated, so that two devices confirming
  /// the same thing write one row. Moving into another household gives the
  /// rows new ids for that reason, see `adoptHouseholdId`.
  final String clientId;
  final String householdId;

  /// What was confirmed: `member:<id>`, `contact`, `kit` and so on.
  final String subject;
  final String state;

  /// The day somebody said so. Shown, and counted from for the next time;
  /// which of two rows wins is [updatedAt]'s to decide, as everywhere.
  final DateTime confirmedAt;
  final DateTime updatedAt;
  final bool dirty;
  const ReviewConfirmation({
    required this.clientId,
    required this.householdId,
    required this.subject,
    required this.state,
    required this.confirmedAt,
    required this.updatedAt,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_id'] = Variable<String>(clientId);
    map['household_id'] = Variable<String>(householdId);
    map['subject'] = Variable<String>(subject);
    map['state'] = Variable<String>(state);
    map['confirmed_at'] = Variable<DateTime>(confirmedAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  ReviewConfirmationsCompanion toCompanion(bool nullToAbsent) {
    return ReviewConfirmationsCompanion(
      clientId: Value(clientId),
      householdId: Value(householdId),
      subject: Value(subject),
      state: Value(state),
      confirmedAt: Value(confirmedAt),
      updatedAt: Value(updatedAt),
      dirty: Value(dirty),
    );
  }

  factory ReviewConfirmation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReviewConfirmation(
      clientId: serializer.fromJson<String>(json['clientId']),
      householdId: serializer.fromJson<String>(json['householdId']),
      subject: serializer.fromJson<String>(json['subject']),
      state: serializer.fromJson<String>(json['state']),
      confirmedAt: serializer.fromJson<DateTime>(json['confirmedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientId': serializer.toJson<String>(clientId),
      'householdId': serializer.toJson<String>(householdId),
      'subject': serializer.toJson<String>(subject),
      'state': serializer.toJson<String>(state),
      'confirmedAt': serializer.toJson<DateTime>(confirmedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  ReviewConfirmation copyWith({
    String? clientId,
    String? householdId,
    String? subject,
    String? state,
    DateTime? confirmedAt,
    DateTime? updatedAt,
    bool? dirty,
  }) => ReviewConfirmation(
    clientId: clientId ?? this.clientId,
    householdId: householdId ?? this.householdId,
    subject: subject ?? this.subject,
    state: state ?? this.state,
    confirmedAt: confirmedAt ?? this.confirmedAt,
    updatedAt: updatedAt ?? this.updatedAt,
    dirty: dirty ?? this.dirty,
  );
  ReviewConfirmation copyWithCompanion(ReviewConfirmationsCompanion data) {
    return ReviewConfirmation(
      clientId: data.clientId.present ? data.clientId.value : this.clientId,
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      subject: data.subject.present ? data.subject.value : this.subject,
      state: data.state.present ? data.state.value : this.state,
      confirmedAt: data.confirmedAt.present
          ? data.confirmedAt.value
          : this.confirmedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReviewConfirmation(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('subject: $subject, ')
          ..write('state: $state, ')
          ..write('confirmedAt: $confirmedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientId,
    householdId,
    subject,
    state,
    confirmedAt,
    updatedAt,
    dirty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReviewConfirmation &&
          other.clientId == this.clientId &&
          other.householdId == this.householdId &&
          other.subject == this.subject &&
          other.state == this.state &&
          other.confirmedAt == this.confirmedAt &&
          other.updatedAt == this.updatedAt &&
          other.dirty == this.dirty);
}

class ReviewConfirmationsCompanion extends UpdateCompanion<ReviewConfirmation> {
  final Value<String> clientId;
  final Value<String> householdId;
  final Value<String> subject;
  final Value<String> state;
  final Value<DateTime> confirmedAt;
  final Value<DateTime> updatedAt;
  final Value<bool> dirty;
  final Value<int> rowid;
  const ReviewConfirmationsCompanion({
    this.clientId = const Value.absent(),
    this.householdId = const Value.absent(),
    this.subject = const Value.absent(),
    this.state = const Value.absent(),
    this.confirmedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReviewConfirmationsCompanion.insert({
    required String clientId,
    required String householdId,
    required String subject,
    required String state,
    required DateTime confirmedAt,
    required DateTime updatedAt,
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clientId = Value(clientId),
       householdId = Value(householdId),
       subject = Value(subject),
       state = Value(state),
       confirmedAt = Value(confirmedAt),
       updatedAt = Value(updatedAt);
  static Insertable<ReviewConfirmation> custom({
    Expression<String>? clientId,
    Expression<String>? householdId,
    Expression<String>? subject,
    Expression<String>? state,
    Expression<DateTime>? confirmedAt,
    Expression<DateTime>? updatedAt,
    Expression<bool>? dirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientId != null) 'client_id': clientId,
      if (householdId != null) 'household_id': householdId,
      if (subject != null) 'subject': subject,
      if (state != null) 'state': state,
      if (confirmedAt != null) 'confirmed_at': confirmedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (dirty != null) 'dirty': dirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReviewConfirmationsCompanion copyWith({
    Value<String>? clientId,
    Value<String>? householdId,
    Value<String>? subject,
    Value<String>? state,
    Value<DateTime>? confirmedAt,
    Value<DateTime>? updatedAt,
    Value<bool>? dirty,
    Value<int>? rowid,
  }) {
    return ReviewConfirmationsCompanion(
      clientId: clientId ?? this.clientId,
      householdId: householdId ?? this.householdId,
      subject: subject ?? this.subject,
      state: state ?? this.state,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      dirty: dirty ?? this.dirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientId.present) {
      map['client_id'] = Variable<String>(clientId.value);
    }
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (subject.present) {
      map['subject'] = Variable<String>(subject.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (confirmedAt.present) {
      map['confirmed_at'] = Variable<DateTime>(confirmedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewConfirmationsCompanion(')
          ..write('clientId: $clientId, ')
          ..write('householdId: $householdId, ')
          ..write('subject: $subject, ')
          ..write('state: $state, ')
          ..write('confirmedAt: $confirmedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('dirty: $dirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WarningsTable extends Warnings with TableInfo<$WarningsTable, Warning> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WarningsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _externalIdMeta = const VerificationMeta(
    'externalId',
  );
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countryCodeMeta = const VerificationMeta(
    'countryCode',
  );
  @override
  late final GeneratedColumn<String> countryCode = GeneratedColumn<String>(
    'country_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _regionKeyMeta = const VerificationMeta(
    'regionKey',
  );
  @override
  late final GeneratedColumn<String> regionKey = GeneratedColumn<String>(
    'region_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _severityMeta = const VerificationMeta(
    'severity',
  );
  @override
  late final GeneratedColumn<String> severity = GeneratedColumn<String>(
    'severity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventTypeMeta = const VerificationMeta(
    'eventType',
  );
  @override
  late final GeneratedColumn<String> eventType = GeneratedColumn<String>(
    'event_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _headlineMeta = const VerificationMeta(
    'headline',
  );
  @override
  late final GeneratedColumn<String> headline = GeneratedColumn<String>(
    'headline',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _instructionMeta = const VerificationMeta(
    'instruction',
  );
  @override
  late final GeneratedColumn<String> instruction = GeneratedColumn<String>(
    'instruction',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _areaDescriptionMeta = const VerificationMeta(
    'areaDescription',
  );
  @override
  late final GeneratedColumn<String> areaDescription = GeneratedColumn<String>(
    'area_description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _senderContactMeta = const VerificationMeta(
    'senderContact',
  );
  @override
  late final GeneratedColumn<String> senderContact = GeneratedColumn<String>(
    'sender_contact',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _polygonsJsonMeta = const VerificationMeta(
    'polygonsJson',
  );
  @override
  late final GeneratedColumn<String> polygonsJson = GeneratedColumn<String>(
    'polygons_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _translationsJsonMeta = const VerificationMeta(
    'translationsJson',
  );
  @override
  late final GeneratedColumn<String> translationsJson = GeneratedColumn<String>(
    'translations_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _messageTypeMeta = const VerificationMeta(
    'messageType',
  );
  @override
  late final GeneratedColumn<String> messageType = GeneratedColumn<String>(
    'message_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventCodeMeta = const VerificationMeta(
    'eventCode',
  );
  @override
  late final GeneratedColumn<String> eventCode = GeneratedColumn<String>(
    'event_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _predecessorsMeta = const VerificationMeta(
    'predecessors',
  );
  @override
  late final GeneratedColumn<String> predecessors = GeneratedColumn<String>(
    'predecessors',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _effectiveMeta = const VerificationMeta(
    'effective',
  );
  @override
  late final GeneratedColumn<DateTime> effective = GeneratedColumn<DateTime>(
    'effective',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expiresMeta = const VerificationMeta(
    'expires',
  );
  @override
  late final GeneratedColumn<DateTime> expires = GeneratedColumn<DateTime>(
    'expires',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sentMeta = const VerificationMeta('sent');
  @override
  late final GeneratedColumn<DateTime> sent = GeneratedColumn<DateTime>(
    'sent',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notifiedMeta = const VerificationMeta(
    'notified',
  );
  @override
  late final GeneratedColumn<bool> notified = GeneratedColumn<bool>(
    'notified',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("notified" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _claimedAtMeta = const VerificationMeta(
    'claimedAt',
  );
  @override
  late final GeneratedColumn<DateTime> claimedAt = GeneratedColumn<DateTime>(
    'claimed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    source,
    externalId,
    countryCode,
    regionKey,
    severity,
    eventType,
    headline,
    description,
    instruction,
    areaDescription,
    senderContact,
    polygonsJson,
    translationsJson,
    messageType,
    eventCode,
    predecessors,
    effective,
    expires,
    sent,
    updatedAt,
    notified,
    claimedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'warnings';
  @override
  VerificationContext validateIntegrity(
    Insertable<Warning> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_externalIdMeta);
    }
    if (data.containsKey('country_code')) {
      context.handle(
        _countryCodeMeta,
        countryCode.isAcceptableOrUnknown(
          data['country_code']!,
          _countryCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_countryCodeMeta);
    }
    if (data.containsKey('region_key')) {
      context.handle(
        _regionKeyMeta,
        regionKey.isAcceptableOrUnknown(data['region_key']!, _regionKeyMeta),
      );
    }
    if (data.containsKey('severity')) {
      context.handle(
        _severityMeta,
        severity.isAcceptableOrUnknown(data['severity']!, _severityMeta),
      );
    } else if (isInserting) {
      context.missing(_severityMeta);
    }
    if (data.containsKey('event_type')) {
      context.handle(
        _eventTypeMeta,
        eventType.isAcceptableOrUnknown(data['event_type']!, _eventTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_eventTypeMeta);
    }
    if (data.containsKey('headline')) {
      context.handle(
        _headlineMeta,
        headline.isAcceptableOrUnknown(data['headline']!, _headlineMeta),
      );
    } else if (isInserting) {
      context.missing(_headlineMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('instruction')) {
      context.handle(
        _instructionMeta,
        instruction.isAcceptableOrUnknown(
          data['instruction']!,
          _instructionMeta,
        ),
      );
    }
    if (data.containsKey('area_description')) {
      context.handle(
        _areaDescriptionMeta,
        areaDescription.isAcceptableOrUnknown(
          data['area_description']!,
          _areaDescriptionMeta,
        ),
      );
    }
    if (data.containsKey('sender_contact')) {
      context.handle(
        _senderContactMeta,
        senderContact.isAcceptableOrUnknown(
          data['sender_contact']!,
          _senderContactMeta,
        ),
      );
    }
    if (data.containsKey('polygons_json')) {
      context.handle(
        _polygonsJsonMeta,
        polygonsJson.isAcceptableOrUnknown(
          data['polygons_json']!,
          _polygonsJsonMeta,
        ),
      );
    }
    if (data.containsKey('translations_json')) {
      context.handle(
        _translationsJsonMeta,
        translationsJson.isAcceptableOrUnknown(
          data['translations_json']!,
          _translationsJsonMeta,
        ),
      );
    }
    if (data.containsKey('message_type')) {
      context.handle(
        _messageTypeMeta,
        messageType.isAcceptableOrUnknown(
          data['message_type']!,
          _messageTypeMeta,
        ),
      );
    }
    if (data.containsKey('event_code')) {
      context.handle(
        _eventCodeMeta,
        eventCode.isAcceptableOrUnknown(data['event_code']!, _eventCodeMeta),
      );
    }
    if (data.containsKey('predecessors')) {
      context.handle(
        _predecessorsMeta,
        predecessors.isAcceptableOrUnknown(
          data['predecessors']!,
          _predecessorsMeta,
        ),
      );
    }
    if (data.containsKey('effective')) {
      context.handle(
        _effectiveMeta,
        effective.isAcceptableOrUnknown(data['effective']!, _effectiveMeta),
      );
    } else if (isInserting) {
      context.missing(_effectiveMeta);
    }
    if (data.containsKey('expires')) {
      context.handle(
        _expiresMeta,
        expires.isAcceptableOrUnknown(data['expires']!, _expiresMeta),
      );
    }
    if (data.containsKey('sent')) {
      context.handle(
        _sentMeta,
        sent.isAcceptableOrUnknown(data['sent']!, _sentMeta),
      );
    } else if (isInserting) {
      context.missing(_sentMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('notified')) {
      context.handle(
        _notifiedMeta,
        notified.isAcceptableOrUnknown(data['notified']!, _notifiedMeta),
      );
    }
    if (data.containsKey('claimed_at')) {
      context.handle(
        _claimedAtMeta,
        claimedAt.isAcceptableOrUnknown(data['claimed_at']!, _claimedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {source, externalId};
  @override
  Warning map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Warning(
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      )!,
      countryCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country_code'],
      )!,
      regionKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}region_key'],
      ),
      severity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}severity'],
      )!,
      eventType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_type'],
      )!,
      headline: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}headline'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      instruction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}instruction'],
      ),
      areaDescription: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}area_description'],
      ),
      senderContact: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender_contact'],
      ),
      polygonsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}polygons_json'],
      ),
      translationsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}translations_json'],
      ),
      messageType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_type'],
      ),
      eventCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_code'],
      ),
      predecessors: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}predecessors'],
      ),
      effective: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}effective'],
      )!,
      expires: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expires'],
      ),
      sent: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}sent'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      notified: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}notified'],
      )!,
      claimedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}claimed_at'],
      ),
    );
  }

  @override
  $WarningsTable createAlias(String alias) {
    return $WarningsTable(attachedDatabase, alias);
  }
}

class Warning extends DataClass implements Insertable<Warning> {
  /// A `WarningSource` enum name as plain text.
  final String source;

  /// The feed's own id for this warning.
  final String externalId;
  final String countryCode;
  final String? regionKey;

  /// Stores a `WarningSeverity` enum name as plain text.
  final String severity;
  final String eventType;
  final String headline;
  final String? description;
  final String? instruction;
  final String? areaDescription;
  final String? senderContact;
  final String? polygonsJson;

  /// The official translations the BBK sends with a warning, as JSON from
  /// language to text (#357): `{"en": {"headline": …}, "de-ls": …}`. Null
  /// until the detail has been read, `{}` when it came without any. The
  /// German columns above stay what the app reasons with.
  final String? translationsJson;

  /// CAP's `msgType` as the BBK sends it: `Alert`, `Update` or `Cancel`
  /// (schema 29). The German headline says "Entwarnung" itself; a
  /// translated title has to be told (#357). Null for MeteoAlarm and for
  /// rows stored before.
  final String? messageType;

  /// The BBK's official code for the kind of event (schema 34, #526), as
  /// `BBK-EVC-010`. What decides which steps the app offers: the title is
  /// the sender's own, and "Feuerwehreinsatz" does not say that smoke is
  /// in the air. Null where the message names none — every warning of the
  /// DWD and the flood centres, and MeteoAlarm — and for rows stored
  /// before.
  final String? eventCode;

  /// The ids of the messages a BBK warning updates or ends, as its detail
  /// names them, separated by blanks (schema 35, #555). An all-clear rings
  /// for whoever was told of what it ends, and only this says what that
  /// was. With its own id among them the warning is ended under the id it
  /// was announced with. Null where the detail names none or has not been
  /// read, and for rows stored before.
  final String? predecessors;
  final DateTime effective;
  final DateTime? expires;
  final DateTime sent;

  /// When this row was last written locally. Drives "what is new since I
  /// last looked", which is what decides whether to notify.
  final DateTime updatedAt;

  /// True once a notification has gone out for this warning, so a repeated
  /// poll does not announce the same thing again. Separate from
  /// [updatedAt] because a warning can be rewritten by its source without
  /// becoming newsworthy again.
  final bool notified;

  /// When a poll last set out to announce this warning (schema 32, #479).
  ///
  /// A claim, not a record: it keeps a second poll from showing the same
  /// warning at the same moment, for `AppDatabase.warningClaimHoldsFor`,
  /// and [notified] is only set once the notification is up. A poll that
  /// ends in between leaves the warning unannounced, and the next one
  /// announces it. This device's own business, like everything here.
  final DateTime? claimedAt;
  const Warning({
    required this.source,
    required this.externalId,
    required this.countryCode,
    this.regionKey,
    required this.severity,
    required this.eventType,
    required this.headline,
    this.description,
    this.instruction,
    this.areaDescription,
    this.senderContact,
    this.polygonsJson,
    this.translationsJson,
    this.messageType,
    this.eventCode,
    this.predecessors,
    required this.effective,
    this.expires,
    required this.sent,
    required this.updatedAt,
    required this.notified,
    this.claimedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source'] = Variable<String>(source);
    map['external_id'] = Variable<String>(externalId);
    map['country_code'] = Variable<String>(countryCode);
    if (!nullToAbsent || regionKey != null) {
      map['region_key'] = Variable<String>(regionKey);
    }
    map['severity'] = Variable<String>(severity);
    map['event_type'] = Variable<String>(eventType);
    map['headline'] = Variable<String>(headline);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || instruction != null) {
      map['instruction'] = Variable<String>(instruction);
    }
    if (!nullToAbsent || areaDescription != null) {
      map['area_description'] = Variable<String>(areaDescription);
    }
    if (!nullToAbsent || senderContact != null) {
      map['sender_contact'] = Variable<String>(senderContact);
    }
    if (!nullToAbsent || polygonsJson != null) {
      map['polygons_json'] = Variable<String>(polygonsJson);
    }
    if (!nullToAbsent || translationsJson != null) {
      map['translations_json'] = Variable<String>(translationsJson);
    }
    if (!nullToAbsent || messageType != null) {
      map['message_type'] = Variable<String>(messageType);
    }
    if (!nullToAbsent || eventCode != null) {
      map['event_code'] = Variable<String>(eventCode);
    }
    if (!nullToAbsent || predecessors != null) {
      map['predecessors'] = Variable<String>(predecessors);
    }
    map['effective'] = Variable<DateTime>(effective);
    if (!nullToAbsent || expires != null) {
      map['expires'] = Variable<DateTime>(expires);
    }
    map['sent'] = Variable<DateTime>(sent);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['notified'] = Variable<bool>(notified);
    if (!nullToAbsent || claimedAt != null) {
      map['claimed_at'] = Variable<DateTime>(claimedAt);
    }
    return map;
  }

  WarningsCompanion toCompanion(bool nullToAbsent) {
    return WarningsCompanion(
      source: Value(source),
      externalId: Value(externalId),
      countryCode: Value(countryCode),
      regionKey: regionKey == null && nullToAbsent
          ? const Value.absent()
          : Value(regionKey),
      severity: Value(severity),
      eventType: Value(eventType),
      headline: Value(headline),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      instruction: instruction == null && nullToAbsent
          ? const Value.absent()
          : Value(instruction),
      areaDescription: areaDescription == null && nullToAbsent
          ? const Value.absent()
          : Value(areaDescription),
      senderContact: senderContact == null && nullToAbsent
          ? const Value.absent()
          : Value(senderContact),
      polygonsJson: polygonsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(polygonsJson),
      translationsJson: translationsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(translationsJson),
      messageType: messageType == null && nullToAbsent
          ? const Value.absent()
          : Value(messageType),
      eventCode: eventCode == null && nullToAbsent
          ? const Value.absent()
          : Value(eventCode),
      predecessors: predecessors == null && nullToAbsent
          ? const Value.absent()
          : Value(predecessors),
      effective: Value(effective),
      expires: expires == null && nullToAbsent
          ? const Value.absent()
          : Value(expires),
      sent: Value(sent),
      updatedAt: Value(updatedAt),
      notified: Value(notified),
      claimedAt: claimedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(claimedAt),
    );
  }

  factory Warning.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Warning(
      source: serializer.fromJson<String>(json['source']),
      externalId: serializer.fromJson<String>(json['externalId']),
      countryCode: serializer.fromJson<String>(json['countryCode']),
      regionKey: serializer.fromJson<String?>(json['regionKey']),
      severity: serializer.fromJson<String>(json['severity']),
      eventType: serializer.fromJson<String>(json['eventType']),
      headline: serializer.fromJson<String>(json['headline']),
      description: serializer.fromJson<String?>(json['description']),
      instruction: serializer.fromJson<String?>(json['instruction']),
      areaDescription: serializer.fromJson<String?>(json['areaDescription']),
      senderContact: serializer.fromJson<String?>(json['senderContact']),
      polygonsJson: serializer.fromJson<String?>(json['polygonsJson']),
      translationsJson: serializer.fromJson<String?>(json['translationsJson']),
      messageType: serializer.fromJson<String?>(json['messageType']),
      eventCode: serializer.fromJson<String?>(json['eventCode']),
      predecessors: serializer.fromJson<String?>(json['predecessors']),
      effective: serializer.fromJson<DateTime>(json['effective']),
      expires: serializer.fromJson<DateTime?>(json['expires']),
      sent: serializer.fromJson<DateTime>(json['sent']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      notified: serializer.fromJson<bool>(json['notified']),
      claimedAt: serializer.fromJson<DateTime?>(json['claimedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'source': serializer.toJson<String>(source),
      'externalId': serializer.toJson<String>(externalId),
      'countryCode': serializer.toJson<String>(countryCode),
      'regionKey': serializer.toJson<String?>(regionKey),
      'severity': serializer.toJson<String>(severity),
      'eventType': serializer.toJson<String>(eventType),
      'headline': serializer.toJson<String>(headline),
      'description': serializer.toJson<String?>(description),
      'instruction': serializer.toJson<String?>(instruction),
      'areaDescription': serializer.toJson<String?>(areaDescription),
      'senderContact': serializer.toJson<String?>(senderContact),
      'polygonsJson': serializer.toJson<String?>(polygonsJson),
      'translationsJson': serializer.toJson<String?>(translationsJson),
      'messageType': serializer.toJson<String?>(messageType),
      'eventCode': serializer.toJson<String?>(eventCode),
      'predecessors': serializer.toJson<String?>(predecessors),
      'effective': serializer.toJson<DateTime>(effective),
      'expires': serializer.toJson<DateTime?>(expires),
      'sent': serializer.toJson<DateTime>(sent),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'notified': serializer.toJson<bool>(notified),
      'claimedAt': serializer.toJson<DateTime?>(claimedAt),
    };
  }

  Warning copyWith({
    String? source,
    String? externalId,
    String? countryCode,
    Value<String?> regionKey = const Value.absent(),
    String? severity,
    String? eventType,
    String? headline,
    Value<String?> description = const Value.absent(),
    Value<String?> instruction = const Value.absent(),
    Value<String?> areaDescription = const Value.absent(),
    Value<String?> senderContact = const Value.absent(),
    Value<String?> polygonsJson = const Value.absent(),
    Value<String?> translationsJson = const Value.absent(),
    Value<String?> messageType = const Value.absent(),
    Value<String?> eventCode = const Value.absent(),
    Value<String?> predecessors = const Value.absent(),
    DateTime? effective,
    Value<DateTime?> expires = const Value.absent(),
    DateTime? sent,
    DateTime? updatedAt,
    bool? notified,
    Value<DateTime?> claimedAt = const Value.absent(),
  }) => Warning(
    source: source ?? this.source,
    externalId: externalId ?? this.externalId,
    countryCode: countryCode ?? this.countryCode,
    regionKey: regionKey.present ? regionKey.value : this.regionKey,
    severity: severity ?? this.severity,
    eventType: eventType ?? this.eventType,
    headline: headline ?? this.headline,
    description: description.present ? description.value : this.description,
    instruction: instruction.present ? instruction.value : this.instruction,
    areaDescription: areaDescription.present
        ? areaDescription.value
        : this.areaDescription,
    senderContact: senderContact.present
        ? senderContact.value
        : this.senderContact,
    polygonsJson: polygonsJson.present ? polygonsJson.value : this.polygonsJson,
    translationsJson: translationsJson.present
        ? translationsJson.value
        : this.translationsJson,
    messageType: messageType.present ? messageType.value : this.messageType,
    eventCode: eventCode.present ? eventCode.value : this.eventCode,
    predecessors: predecessors.present ? predecessors.value : this.predecessors,
    effective: effective ?? this.effective,
    expires: expires.present ? expires.value : this.expires,
    sent: sent ?? this.sent,
    updatedAt: updatedAt ?? this.updatedAt,
    notified: notified ?? this.notified,
    claimedAt: claimedAt.present ? claimedAt.value : this.claimedAt,
  );
  Warning copyWithCompanion(WarningsCompanion data) {
    return Warning(
      source: data.source.present ? data.source.value : this.source,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
      countryCode: data.countryCode.present
          ? data.countryCode.value
          : this.countryCode,
      regionKey: data.regionKey.present ? data.regionKey.value : this.regionKey,
      severity: data.severity.present ? data.severity.value : this.severity,
      eventType: data.eventType.present ? data.eventType.value : this.eventType,
      headline: data.headline.present ? data.headline.value : this.headline,
      description: data.description.present
          ? data.description.value
          : this.description,
      instruction: data.instruction.present
          ? data.instruction.value
          : this.instruction,
      areaDescription: data.areaDescription.present
          ? data.areaDescription.value
          : this.areaDescription,
      senderContact: data.senderContact.present
          ? data.senderContact.value
          : this.senderContact,
      polygonsJson: data.polygonsJson.present
          ? data.polygonsJson.value
          : this.polygonsJson,
      translationsJson: data.translationsJson.present
          ? data.translationsJson.value
          : this.translationsJson,
      messageType: data.messageType.present
          ? data.messageType.value
          : this.messageType,
      eventCode: data.eventCode.present ? data.eventCode.value : this.eventCode,
      predecessors: data.predecessors.present
          ? data.predecessors.value
          : this.predecessors,
      effective: data.effective.present ? data.effective.value : this.effective,
      expires: data.expires.present ? data.expires.value : this.expires,
      sent: data.sent.present ? data.sent.value : this.sent,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      notified: data.notified.present ? data.notified.value : this.notified,
      claimedAt: data.claimedAt.present ? data.claimedAt.value : this.claimedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Warning(')
          ..write('source: $source, ')
          ..write('externalId: $externalId, ')
          ..write('countryCode: $countryCode, ')
          ..write('regionKey: $regionKey, ')
          ..write('severity: $severity, ')
          ..write('eventType: $eventType, ')
          ..write('headline: $headline, ')
          ..write('description: $description, ')
          ..write('instruction: $instruction, ')
          ..write('areaDescription: $areaDescription, ')
          ..write('senderContact: $senderContact, ')
          ..write('polygonsJson: $polygonsJson, ')
          ..write('translationsJson: $translationsJson, ')
          ..write('messageType: $messageType, ')
          ..write('eventCode: $eventCode, ')
          ..write('predecessors: $predecessors, ')
          ..write('effective: $effective, ')
          ..write('expires: $expires, ')
          ..write('sent: $sent, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('notified: $notified, ')
          ..write('claimedAt: $claimedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    source,
    externalId,
    countryCode,
    regionKey,
    severity,
    eventType,
    headline,
    description,
    instruction,
    areaDescription,
    senderContact,
    polygonsJson,
    translationsJson,
    messageType,
    eventCode,
    predecessors,
    effective,
    expires,
    sent,
    updatedAt,
    notified,
    claimedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Warning &&
          other.source == this.source &&
          other.externalId == this.externalId &&
          other.countryCode == this.countryCode &&
          other.regionKey == this.regionKey &&
          other.severity == this.severity &&
          other.eventType == this.eventType &&
          other.headline == this.headline &&
          other.description == this.description &&
          other.instruction == this.instruction &&
          other.areaDescription == this.areaDescription &&
          other.senderContact == this.senderContact &&
          other.polygonsJson == this.polygonsJson &&
          other.translationsJson == this.translationsJson &&
          other.messageType == this.messageType &&
          other.eventCode == this.eventCode &&
          other.predecessors == this.predecessors &&
          other.effective == this.effective &&
          other.expires == this.expires &&
          other.sent == this.sent &&
          other.updatedAt == this.updatedAt &&
          other.notified == this.notified &&
          other.claimedAt == this.claimedAt);
}

class WarningsCompanion extends UpdateCompanion<Warning> {
  final Value<String> source;
  final Value<String> externalId;
  final Value<String> countryCode;
  final Value<String?> regionKey;
  final Value<String> severity;
  final Value<String> eventType;
  final Value<String> headline;
  final Value<String?> description;
  final Value<String?> instruction;
  final Value<String?> areaDescription;
  final Value<String?> senderContact;
  final Value<String?> polygonsJson;
  final Value<String?> translationsJson;
  final Value<String?> messageType;
  final Value<String?> eventCode;
  final Value<String?> predecessors;
  final Value<DateTime> effective;
  final Value<DateTime?> expires;
  final Value<DateTime> sent;
  final Value<DateTime> updatedAt;
  final Value<bool> notified;
  final Value<DateTime?> claimedAt;
  final Value<int> rowid;
  const WarningsCompanion({
    this.source = const Value.absent(),
    this.externalId = const Value.absent(),
    this.countryCode = const Value.absent(),
    this.regionKey = const Value.absent(),
    this.severity = const Value.absent(),
    this.eventType = const Value.absent(),
    this.headline = const Value.absent(),
    this.description = const Value.absent(),
    this.instruction = const Value.absent(),
    this.areaDescription = const Value.absent(),
    this.senderContact = const Value.absent(),
    this.polygonsJson = const Value.absent(),
    this.translationsJson = const Value.absent(),
    this.messageType = const Value.absent(),
    this.eventCode = const Value.absent(),
    this.predecessors = const Value.absent(),
    this.effective = const Value.absent(),
    this.expires = const Value.absent(),
    this.sent = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.notified = const Value.absent(),
    this.claimedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WarningsCompanion.insert({
    required String source,
    required String externalId,
    required String countryCode,
    this.regionKey = const Value.absent(),
    required String severity,
    required String eventType,
    required String headline,
    this.description = const Value.absent(),
    this.instruction = const Value.absent(),
    this.areaDescription = const Value.absent(),
    this.senderContact = const Value.absent(),
    this.polygonsJson = const Value.absent(),
    this.translationsJson = const Value.absent(),
    this.messageType = const Value.absent(),
    this.eventCode = const Value.absent(),
    this.predecessors = const Value.absent(),
    required DateTime effective,
    this.expires = const Value.absent(),
    required DateTime sent,
    required DateTime updatedAt,
    this.notified = const Value.absent(),
    this.claimedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : source = Value(source),
       externalId = Value(externalId),
       countryCode = Value(countryCode),
       severity = Value(severity),
       eventType = Value(eventType),
       headline = Value(headline),
       effective = Value(effective),
       sent = Value(sent),
       updatedAt = Value(updatedAt);
  static Insertable<Warning> custom({
    Expression<String>? source,
    Expression<String>? externalId,
    Expression<String>? countryCode,
    Expression<String>? regionKey,
    Expression<String>? severity,
    Expression<String>? eventType,
    Expression<String>? headline,
    Expression<String>? description,
    Expression<String>? instruction,
    Expression<String>? areaDescription,
    Expression<String>? senderContact,
    Expression<String>? polygonsJson,
    Expression<String>? translationsJson,
    Expression<String>? messageType,
    Expression<String>? eventCode,
    Expression<String>? predecessors,
    Expression<DateTime>? effective,
    Expression<DateTime>? expires,
    Expression<DateTime>? sent,
    Expression<DateTime>? updatedAt,
    Expression<bool>? notified,
    Expression<DateTime>? claimedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (source != null) 'source': source,
      if (externalId != null) 'external_id': externalId,
      if (countryCode != null) 'country_code': countryCode,
      if (regionKey != null) 'region_key': regionKey,
      if (severity != null) 'severity': severity,
      if (eventType != null) 'event_type': eventType,
      if (headline != null) 'headline': headline,
      if (description != null) 'description': description,
      if (instruction != null) 'instruction': instruction,
      if (areaDescription != null) 'area_description': areaDescription,
      if (senderContact != null) 'sender_contact': senderContact,
      if (polygonsJson != null) 'polygons_json': polygonsJson,
      if (translationsJson != null) 'translations_json': translationsJson,
      if (messageType != null) 'message_type': messageType,
      if (eventCode != null) 'event_code': eventCode,
      if (predecessors != null) 'predecessors': predecessors,
      if (effective != null) 'effective': effective,
      if (expires != null) 'expires': expires,
      if (sent != null) 'sent': sent,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (notified != null) 'notified': notified,
      if (claimedAt != null) 'claimed_at': claimedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WarningsCompanion copyWith({
    Value<String>? source,
    Value<String>? externalId,
    Value<String>? countryCode,
    Value<String?>? regionKey,
    Value<String>? severity,
    Value<String>? eventType,
    Value<String>? headline,
    Value<String?>? description,
    Value<String?>? instruction,
    Value<String?>? areaDescription,
    Value<String?>? senderContact,
    Value<String?>? polygonsJson,
    Value<String?>? translationsJson,
    Value<String?>? messageType,
    Value<String?>? eventCode,
    Value<String?>? predecessors,
    Value<DateTime>? effective,
    Value<DateTime?>? expires,
    Value<DateTime>? sent,
    Value<DateTime>? updatedAt,
    Value<bool>? notified,
    Value<DateTime?>? claimedAt,
    Value<int>? rowid,
  }) {
    return WarningsCompanion(
      source: source ?? this.source,
      externalId: externalId ?? this.externalId,
      countryCode: countryCode ?? this.countryCode,
      regionKey: regionKey ?? this.regionKey,
      severity: severity ?? this.severity,
      eventType: eventType ?? this.eventType,
      headline: headline ?? this.headline,
      description: description ?? this.description,
      instruction: instruction ?? this.instruction,
      areaDescription: areaDescription ?? this.areaDescription,
      senderContact: senderContact ?? this.senderContact,
      polygonsJson: polygonsJson ?? this.polygonsJson,
      translationsJson: translationsJson ?? this.translationsJson,
      messageType: messageType ?? this.messageType,
      eventCode: eventCode ?? this.eventCode,
      predecessors: predecessors ?? this.predecessors,
      effective: effective ?? this.effective,
      expires: expires ?? this.expires,
      sent: sent ?? this.sent,
      updatedAt: updatedAt ?? this.updatedAt,
      notified: notified ?? this.notified,
      claimedAt: claimedAt ?? this.claimedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    if (countryCode.present) {
      map['country_code'] = Variable<String>(countryCode.value);
    }
    if (regionKey.present) {
      map['region_key'] = Variable<String>(regionKey.value);
    }
    if (severity.present) {
      map['severity'] = Variable<String>(severity.value);
    }
    if (eventType.present) {
      map['event_type'] = Variable<String>(eventType.value);
    }
    if (headline.present) {
      map['headline'] = Variable<String>(headline.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (instruction.present) {
      map['instruction'] = Variable<String>(instruction.value);
    }
    if (areaDescription.present) {
      map['area_description'] = Variable<String>(areaDescription.value);
    }
    if (senderContact.present) {
      map['sender_contact'] = Variable<String>(senderContact.value);
    }
    if (polygonsJson.present) {
      map['polygons_json'] = Variable<String>(polygonsJson.value);
    }
    if (translationsJson.present) {
      map['translations_json'] = Variable<String>(translationsJson.value);
    }
    if (messageType.present) {
      map['message_type'] = Variable<String>(messageType.value);
    }
    if (eventCode.present) {
      map['event_code'] = Variable<String>(eventCode.value);
    }
    if (predecessors.present) {
      map['predecessors'] = Variable<String>(predecessors.value);
    }
    if (effective.present) {
      map['effective'] = Variable<DateTime>(effective.value);
    }
    if (expires.present) {
      map['expires'] = Variable<DateTime>(expires.value);
    }
    if (sent.present) {
      map['sent'] = Variable<DateTime>(sent.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (notified.present) {
      map['notified'] = Variable<bool>(notified.value);
    }
    if (claimedAt.present) {
      map['claimed_at'] = Variable<DateTime>(claimedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WarningsCompanion(')
          ..write('source: $source, ')
          ..write('externalId: $externalId, ')
          ..write('countryCode: $countryCode, ')
          ..write('regionKey: $regionKey, ')
          ..write('severity: $severity, ')
          ..write('eventType: $eventType, ')
          ..write('headline: $headline, ')
          ..write('description: $description, ')
          ..write('instruction: $instruction, ')
          ..write('areaDescription: $areaDescription, ')
          ..write('senderContact: $senderContact, ')
          ..write('polygonsJson: $polygonsJson, ')
          ..write('translationsJson: $translationsJson, ')
          ..write('messageType: $messageType, ')
          ..write('eventCode: $eventCode, ')
          ..write('predecessors: $predecessors, ')
          ..write('effective: $effective, ')
          ..write('expires: $expires, ')
          ..write('sent: $sent, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('notified: $notified, ')
          ..write('claimedAt: $claimedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncStateTable extends SyncState
    with TableInfo<$SyncStateTable, SyncStateData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStateTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entityMeta = const VerificationMeta('entity');
  @override
  late final GeneratedColumn<String> entity = GeneratedColumn<String>(
    'entity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastPulledAtMeta = const VerificationMeta(
    'lastPulledAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastPulledAt = GeneratedColumn<DateTime>(
    'last_pulled_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [entity, lastPulledAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncStateData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entity')) {
      context.handle(
        _entityMeta,
        entity.isAcceptableOrUnknown(data['entity']!, _entityMeta),
      );
    } else if (isInserting) {
      context.missing(_entityMeta);
    }
    if (data.containsKey('last_pulled_at')) {
      context.handle(
        _lastPulledAtMeta,
        lastPulledAt.isAcceptableOrUnknown(
          data['last_pulled_at']!,
          _lastPulledAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastPulledAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entity};
  @override
  SyncStateData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateData(
      entity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity'],
      )!,
      lastPulledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_pulled_at'],
      )!,
    );
  }

  @override
  $SyncStateTable createAlias(String alias) {
    return $SyncStateTable(attachedDatabase, alias);
  }
}

class SyncStateData extends DataClass implements Insertable<SyncStateData> {
  final String entity;
  final DateTime lastPulledAt;
  const SyncStateData({required this.entity, required this.lastPulledAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entity'] = Variable<String>(entity);
    map['last_pulled_at'] = Variable<DateTime>(lastPulledAt);
    return map;
  }

  SyncStateCompanion toCompanion(bool nullToAbsent) {
    return SyncStateCompanion(
      entity: Value(entity),
      lastPulledAt: Value(lastPulledAt),
    );
  }

  factory SyncStateData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateData(
      entity: serializer.fromJson<String>(json['entity']),
      lastPulledAt: serializer.fromJson<DateTime>(json['lastPulledAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entity': serializer.toJson<String>(entity),
      'lastPulledAt': serializer.toJson<DateTime>(lastPulledAt),
    };
  }

  SyncStateData copyWith({String? entity, DateTime? lastPulledAt}) =>
      SyncStateData(
        entity: entity ?? this.entity,
        lastPulledAt: lastPulledAt ?? this.lastPulledAt,
      );
  SyncStateData copyWithCompanion(SyncStateCompanion data) {
    return SyncStateData(
      entity: data.entity.present ? data.entity.value : this.entity,
      lastPulledAt: data.lastPulledAt.present
          ? data.lastPulledAt.value
          : this.lastPulledAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateData(')
          ..write('entity: $entity, ')
          ..write('lastPulledAt: $lastPulledAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(entity, lastPulledAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStateData &&
          other.entity == this.entity &&
          other.lastPulledAt == this.lastPulledAt);
}

class SyncStateCompanion extends UpdateCompanion<SyncStateData> {
  final Value<String> entity;
  final Value<DateTime> lastPulledAt;
  final Value<int> rowid;
  const SyncStateCompanion({
    this.entity = const Value.absent(),
    this.lastPulledAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStateCompanion.insert({
    required String entity,
    required DateTime lastPulledAt,
    this.rowid = const Value.absent(),
  }) : entity = Value(entity),
       lastPulledAt = Value(lastPulledAt);
  static Insertable<SyncStateData> custom({
    Expression<String>? entity,
    Expression<DateTime>? lastPulledAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entity != null) 'entity': entity,
      if (lastPulledAt != null) 'last_pulled_at': lastPulledAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncStateCompanion copyWith({
    Value<String>? entity,
    Value<DateTime>? lastPulledAt,
    Value<int>? rowid,
  }) {
    return SyncStateCompanion(
      entity: entity ?? this.entity,
      lastPulledAt: lastPulledAt ?? this.lastPulledAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entity.present) {
      map['entity'] = Variable<String>(entity.value);
    }
    if (lastPulledAt.present) {
      map['last_pulled_at'] = Variable<DateTime>(lastPulledAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateCompanion(')
          ..write('entity: $entity, ')
          ..write('lastPulledAt: $lastPulledAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  late final $InventoryItemsTable inventoryItems = $InventoryItemsTable(this);
  late final $ChecklistTemplatesTable checklistTemplates =
      $ChecklistTemplatesTable(this);
  late final $ChecklistItemsTable checklistItems = $ChecklistItemsTable(this);
  late final $BudgetEntriesTable budgetEntries = $BudgetEntriesTable(this);
  late final $HouseholdMembersTable householdMembers = $HouseholdMembersTable(
    this,
  );
  late final $HouseholdPlansTable householdPlans = $HouseholdPlansTable(this);
  late final $PossessionsTable possessions = $PossessionsTable(this);
  late final $NeighbourOffersTable neighbourOffers = $NeighbourOffersTable(
    this,
  );
  late final $ReviewConfirmationsTable reviewConfirmations =
      $ReviewConfirmationsTable(this);
  late final $WarningsTable warnings = $WarningsTable(this);
  late final $SyncStateTable syncState = $SyncStateTable(this);
  late final Index inventoryItemsHousehold = Index(
    'inventory_items_household',
    'CREATE INDEX inventory_items_household ON inventory_items (household_id)',
  );
  late final Index checklistTemplatesHousehold = Index(
    'checklist_templates_household',
    'CREATE INDEX checklist_templates_household ON checklist_templates (household_id)',
  );
  late final Index checklistItemsHousehold = Index(
    'checklist_items_household',
    'CREATE INDEX checklist_items_household ON checklist_items (household_id)',
  );
  late final Index checklistItemsTemplate = Index(
    'checklist_items_template',
    'CREATE INDEX checklist_items_template ON checklist_items (template_client_id)',
  );
  late final Index budgetEntriesHousehold = Index(
    'budget_entries_household',
    'CREATE INDEX budget_entries_household ON budget_entries (household_id)',
  );
  late final Index householdMembersHousehold = Index(
    'household_members_household',
    'CREATE INDEX household_members_household ON household_members (household_id)',
  );
  late final Index householdPlansHousehold = Index(
    'household_plans_household',
    'CREATE INDEX household_plans_household ON household_plans (household_id)',
  );
  late final Index possessionsHousehold = Index(
    'possessions_household',
    'CREATE INDEX possessions_household ON possessions (household_id)',
  );
  late final Index neighbourOffersHousehold = Index(
    'neighbour_offers_household',
    'CREATE INDEX neighbour_offers_household ON neighbour_offers (household_id)',
  );
  late final Index reviewConfirmationsHousehold = Index(
    'review_confirmations_household',
    'CREATE INDEX review_confirmations_household ON review_confirmations (household_id)',
  );
  late final Index warningsExpires = Index(
    'warnings_expires',
    'CREATE INDEX warnings_expires ON warnings (expires)',
  );
  late final Index warningsSent = Index(
    'warnings_sent',
    'CREATE INDEX warnings_sent ON warnings (sent)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    inventoryItems,
    checklistTemplates,
    checklistItems,
    budgetEntries,
    householdMembers,
    householdPlans,
    possessions,
    neighbourOffers,
    reviewConfirmations,
    warnings,
    syncState,
    inventoryItemsHousehold,
    checklistTemplatesHousehold,
    checklistItemsHousehold,
    checklistItemsTemplate,
    budgetEntriesHousehold,
    householdMembersHousehold,
    householdPlansHousehold,
    possessionsHousehold,
    neighbourOffersHousehold,
    reviewConfirmationsHousehold,
    warningsExpires,
    warningsSent,
  ];
}
