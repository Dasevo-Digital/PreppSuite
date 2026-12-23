import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/photo_hashes.dart';
import '../../../local_db/database.dart';
import '../../inventory/application/inventory_numbers.dart';
import '../../inventory/application/package_nutrition.dart';
import 'folder_crypto.dart' show folderGzip;
import 'health_data.dart';
import 'settings_sync.dart';

/// Everything one device knows, as one file.
///
/// A full snapshot rather than a log of changes. That costs a few hundred
/// kilobytes per device and buys two things worth far more: a device that
/// was offline for a month needs no catch-up, and a household whose
/// original device is gone still has every row, because every other device
/// has been republishing them all along.
///
/// Rows travel with their `updatedAt` logical version. Local edits advance
/// beyond the stored second; merges compare that version, then canonical
/// shared contents on ties. A fast device clock can still outrank unseen
/// edits. Deletions remain tombstones so a later edit can overrule them.
class DeviceSnapshot {
  const DeviceSnapshot({
    required this.deviceId,
    required this.householdId,
    required this.writtenAt,
    this.inventoryItems = const [],
    this.checklistTemplates = const [],
    this.checklistItems = const [],
    this.budgetEntries = const [],
    this.householdPlans = const [],
    this.householdMembers = const [],
    this.possessions = const [],
    this.neighbourOffers = const [],
    this.reviewConfirmations = const [],
    this.settings = const {},
    this.reads = const {},
  });

  /// See [HouseholdFile.currentVersion] for how a mismatch is handled: a
  /// file claiming a newer version is skipped, not guessed at.
  static const currentVersion = 1;

  /// How many rows this snapshot carries.
  ///
  /// Every collection, `possessions` included — the counter this replaced
  /// lived in `local_handover.dart` and had never been told about that
  /// table, so a handover under-reported what it sent. Counting here is
  /// what stops the next added table from being forgotten twice.
  int get rowCount =>
      inventoryItems.length +
      checklistTemplates.length +
      checklistItems.length +
      budgetEntries.length +
      householdPlans.length +
      householdMembers.length +
      possessions.length +
      neighbourOffers.length +
      reviewConfirmations.length;

  final String deviceId;
  final String householdId;
  final DateTime writtenAt;

  final List<Map<String, Object?>> inventoryItems;
  final List<Map<String, Object?>> checklistTemplates;
  final List<Map<String, Object?>> checklistItems;
  final List<Map<String, Object?>> budgetEntries;

  /// At most one, and its clientId is the household id — see
  /// [HouseholdPlans]. A list all the same, so the shape of the file
  /// stays the same as every other collection in it.
  final List<Map<String, Object?>> householdPlans;

  /// The people, and what an ambulance would want to know about
  /// them. Health data — see [HouseholdMembers] and the note on
  /// encryption in `folder_crypto.dart` — which a folder in the clear
  /// never holds ([withoutHealthData]).
  final List<Map<String, Object?>> householdMembers;

  /// What the household owns, for an insurer rather than for the supply
  /// calculator. Added after the fact, which a reader has to tolerate:
  /// a file written by an older version simply has no such key, and
  /// [_rows] answers an empty list for it.
  final List<Map<String, Object?>> possessions;

  /// What the household offers its neighbours and what it has scanned
  /// from them (#152). Added after the fact, like [possessions].
  final List<Map<String, Object?>> neighbourOffers;

  /// When which part of the household's details was last found right
  /// (#486). Added after the fact, like [possessions], and in a sealed
  /// folder only ([withoutHealthData]).
  final List<Map<String, Object?>> reviewConfirmations;

  /// The household's settings, each with the moment this device last saw
  /// it change — which river gauge it reads, what the energy plan is,
  /// how far ahead it wants to be warned.
  ///
  /// Here rather than only in a handover, because this is the file that
  /// keeps travelling: the folder republishes it every couple of
  /// minutes, and that is what turns "the settings came over once at
  /// setup" into "the settings stay in step". Not counted in [rowCount]
  /// — these are not rows and a household that changed one setting has
  /// not synced forty items.
  ///
  /// Added after the fact, like [possessions]: a file from an older
  /// version simply has no such key.
  final Map<String, StampedSetting> settings;

  /// What the app that wrote this can read beyond what every version can:
  /// [folderGzip] for a packed device file (#500). The other devices only
  /// pack theirs once every file in the folder says so.
  ///
  /// Added after the fact, like [possessions], and only in a sealed folder:
  /// a version up to 3.1.0 neither writes it nor minds it.
  final Set<String> reads;

  /// Without indentation, which was a third of the file (#500).
  String encode() => jsonEncode(toJson());

  /// This snapshot without the lists of pictures; see [withoutPhotoList].
  DeviceSnapshot withoutPhotoLists() => DeviceSnapshot(
    deviceId: deviceId,
    householdId: householdId,
    writtenAt: writtenAt,
    inventoryItems: [for (final row in inventoryItems) withoutPhotoList(row)],
    checklistTemplates: checklistTemplates,
    checklistItems: checklistItems,
    budgetEntries: budgetEntries,
    householdPlans: householdPlans,
    householdMembers: householdMembers,
    possessions: [for (final row in possessions) withoutPhotoList(row)],
    neighbourOffers: neighbourOffers,
    reviewConfirmations: reviewConfirmations,
    settings: settings,
    reads: reads,
  );

  /// This snapshot as a folder in the clear may hold it (#428): without
  /// the emergency cards and without a medicine somebody takes, live or
  /// deleted. See `health_data.dart`.
  ///
  /// A row left out is not a row deleted. The merge only ever takes rows
  /// that are there and newer, so a device reading this keeps whatever it
  /// holds of them; a deletion travels as a tombstone, and the tombstone
  /// of such a row stays out with it.
  ///
  /// The confirmations of a review stay out as well (#486), all of them:
  /// they name the cards by their ids and say when somebody last went
  /// through them, which such a folder never told anybody.
  DeviceSnapshot withoutHealthData() => DeviceSnapshot(
    deviceId: deviceId,
    householdId: householdId,
    writtenAt: writtenAt,
    inventoryItems: [
      for (final row in inventoryItems)
        if (!inventoryJsonIsHealthData(row)) row,
    ],
    checklistTemplates: checklistTemplates,
    checklistItems: checklistItems,
    budgetEntries: budgetEntries,
    householdPlans: householdPlans,
    possessions: possessions,
    neighbourOffers: neighbourOffers,
    settings: settings,
    reads: reads,
  );

  /// The same content as [encode], still as a map.
  ///
  /// A local handover sends a *superset* of this — the settings and the
  /// photographs travel beside the rows — and it builds that by adding
  /// keys to this map. Keys rather than a wrapper, so that an older app
  /// on the other end reads the whole thing with [decode], ignores what
  /// it does not know, and the handover still works.
  Map<String, Object?> toJson() => {
    'version': currentVersion,
    'deviceId': deviceId,
    'householdId': householdId,
    'writtenAt': writtenAt.toUtc().toIso8601String(),
    'inventoryItems': inventoryItems,
    'checklistTemplates': checklistTemplates,
    'checklistItems': checklistItems,
    'budgetEntries': budgetEntries,
    'householdPlans': householdPlans,
    'householdMembers': householdMembers,
    'possessions': possessions,
    'neighbourOffers': neighbourOffers,
    'reviewConfirmations': reviewConfirmations,
    if (settings.isNotEmpty) 'settings': encodeStampedSettings(settings),
    if (reads.isNotEmpty) 'reads': reads.toList()..sort(),
  };

  static DeviceSnapshot? decode(String raw) {
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, Object?>) return null;

      final version = json['version'];
      if (version is! int || version > currentVersion) return null;

      final deviceId = json['deviceId'];
      final householdId = json['householdId'];
      if (deviceId is! String || deviceId.isEmpty) return null;
      if (householdId is! String || householdId.isEmpty) return null;

      return DeviceSnapshot(
        deviceId: deviceId,
        householdId: householdId,
        writtenAt: asUtcDate(json['writtenAt']) ?? DateTime.now().toUtc(),
        inventoryItems: _rows(json['inventoryItems']),
        checklistTemplates: _rows(json['checklistTemplates']),
        checklistItems: _rows(json['checklistItems']),
        budgetEntries: _rows(json['budgetEntries']),
        householdPlans: _rows(json['householdPlans']),
        householdMembers: _rows(json['householdMembers']),
        possessions: _rows(json['possessions']),
        neighbourOffers: _rows(json['neighbourOffers']),
        reviewConfirmations: _rows(json['reviewConfirmations']),
        settings: decodeStampedSettings(json['settings']),
        reads: {
          if (json['reads'] case final List<Object?> reads)
            for (final entry in reads)
              if (entry is String) entry,
        },
      );
    } on FormatException {
      return null;
    }
  }

  static List<Map<String, Object?>> _rows(Object? value) => [
    if (value is List)
      for (final entry in value)
        if (entry is Map<String, Object?>) entry,
  ];
}

// --- Row codecs --------------------------------------------------------
//
// Written by hand rather than using drift's generated `toJson`. The
// generated one follows the column list, which would make every future
// migration a silent change to a file format that other installs — and
// older app versions — have to keep reading. These name their fields
// explicitly and skip anything they don't recognize.

/// A category an older app knows, written as `category`, with the exact
/// one beside it as `exactCategory` where they differ (#151).
///
/// Apps before 2.5.0 read a category they do not know with `byName`, which
/// throws -- in the overview, the supply calculator and the inventory list
/// alike. A pet food row arriving as `petFood` would have broken every
/// one of those screens on a device that had not been updated yet. Written
/// as `other`, it shows there as "Sonstiges" and nothing breaks; a newer
/// app reads the exact category back. An older device that edits the row
/// writes `other` without the exact one, and the row stays "Sonstiges"
/// from then on -- a label lost, never a screen.
const _olderAppCategory = {'petFood': 'other'};

Map<String, Object?> encodeInventoryItem(InventoryItem row) => {
  'clientId': row.clientId,
  'householdId': row.householdId,
  'name': row.name,
  'category': _olderAppCategory[row.category] ?? row.category,
  if (_olderAppCategory.containsKey(row.category))
    'exactCategory': row.category,
  'barcode': row.barcode,
  'offProductId': row.offProductId,
  'quantity': row.quantity,
  'unit': row.unit,
  'storageLocation': row.storageLocation,
  'expirationDate': _date(row.expirationDate),
  'minQuantity': row.minQuantity,
  'calories': row.calories,
  'proteinGrams': row.proteinGrams,
  'carbohydrateGrams': row.carbohydrateGrams,
  'fatGrams': row.fatGrams,
  'fiberGrams': row.fiberGrams,
  'dailyDose': row.dailyDose,
  'expiryLeadDays': row.expiryLeadDays,
  'foodGroup': row.foodGroup,
  'packageName': row.packageName,
  'packageSize': row.packageSize,
  'memberId': row.memberId,
  'refillLeadDays': row.refillLeadDays,
  'stockCountedAt': _date(row.stockCountedAt),
  'chargeEveryDays': row.chargeEveryDays,
  'chargeCheckedAt': _date(row.chargeCheckedAt),
  'notes': row.notes,
  'updatedAt': _date(row.updatedAt),
  'deletedAt': _date(row.deletedAt),
  // photoPath is deliberately absent: it points into this device's
  // documents directory, and a path that resolves to nothing on the other
  // device is worse than no path at all. Which pictures the row has goes
  // instead, by their contents (#376); an unknown list goes as null.
  ..._photoListJson(row.photoHashes, places: inventoryPhotoPlaces),
};

/// A row's list of pictures as it travels: a set list as `photoHashes`, a
/// seen one as `photoHashesSeen`, an unknown one as `photoHashes: null`.
/// Two keys rather than a flag inside one, so that nothing reading only
/// `photoHashes` can take what one device happens to hold for an edit.
Map<String, Object?> _photoListJson(String? stored, {required int places}) {
  final list = decodePhotoList(stored, places: places);
  if (list == null) return {'photoHashes': null};
  return list.seen
      ? {'photoHashesSeen': list.places}
      : {'photoHashes': list.places};
}

/// The list of pictures a row brings, or nothing when it brings none.
///
/// Null, a missing key and a list this app would not write all read the
/// same: as no statement at all, which leaves the stored list alone. A
/// device that does not know a row's pictures -- an older app, or one that
/// never held them -- must not empty them on every other device.
Value<String?> _photoListValue(
  Map<String, Object?> json, {
  required int places,
}) {
  final set = photoHashesFromJson(json['photoHashes'], places: places);
  if (set != null) return Value(encodePhotoList(PhotoList(set)));
  final seen = photoHashesFromJson(json['photoHashesSeen'], places: places);
  if (seen != null) return Value(encodePhotoList(PhotoList(seen, seen: true)));
  return const Value.absent();
}

/// [row] without its list of pictures, for a plain folder: the pictures do
/// not go there, so neither do their hashes, which would let anybody with a
/// copy of a picture confirm it is in this household.
Map<String, Object?> withoutPhotoList(Map<String, Object?> row) => {...row}
  ..remove('photoHashes')
  ..remove('photoHashesSeen');

/// Returns null when the row is unusable, so one bad entry costs one row
/// rather than the whole sync.
InventoryItemsCompanion? decodeInventoryItem(Map<String, Object?> json) {
  final clientId = _string(json['clientId']);
  final householdId = _string(json['householdId']);
  final name = _string(json['name']);
  final category = _string(json['exactCategory']) ?? _string(json['category']);
  final quantity = _double(json['quantity']);
  final updatedAt = rowVersion(json['updatedAt']);
  if (clientId == null ||
      householdId == null ||
      name == null ||
      category == null ||
      quantity == null ||
      quantity < 0 ||
      updatedAt == null) {
    return null;
  }

  for (final field in [
    'minQuantity',
    'calories',
    'proteinGrams',
    'carbohydrateGrams',
    'fatGrams',
    'fiberGrams',
    'dailyDose',
    'packageSize',
  ]) {
    if (json[field] != null) {
      final number = _double(json[field]);
      if (number == null || number < 0) return null;
    }
  }
  if (!validInventoryNumbers(
    quantity: quantity,
    minQuantity: _double(json['minQuantity']),
    dailyDose: _double(json['dailyDose']),
    packageSize: _double(json['packageSize']),
    nutrition: PackageNutrition(
      kcal: _double(json['calories']),
      proteinGrams: _double(json['proteinGrams']),
      carbohydrateGrams: _double(json['carbohydrateGrams']),
      fatGrams: _double(json['fatGrams']),
      fiberGrams: _double(json['fiberGrams']),
    ),
  )) {
    return null;
  }
  return InventoryItemsCompanion.insert(
    clientId: clientId,
    householdId: householdId,
    name: name,
    category: category,
    barcode: Value(_string(json['barcode'])),
    offProductId: Value(_string(json['offProductId'])),
    quantity: quantity,
    unit: _string(json['unit']) ?? '',
    storageLocation: _string(json['storageLocation']) ?? '',
    expirationDate: Value(asUtcDate(json['expirationDate'])),
    minQuantity: Value(_double(json['minQuantity'])),
    calories: Value(_double(json['calories'])),
    // Absent in files written before these columns existed, which is why
    // every one of them is nullable and read through a tolerant helper:
    // an older device's snapshot has to stay readable.
    proteinGrams: Value(_double(json['proteinGrams'])),
    carbohydrateGrams: Value(_double(json['carbohydrateGrams'])),
    fatGrams: Value(_double(json['fatGrams'])),
    fiberGrams: Value(_double(json['fiberGrams'])),
    dailyDose: Value(_double(json['dailyDose'])),
    // Through `_text`, never a cast: a number where a string belongs
    // threw a TypeError here, which nothing on the way up expected — one
    // damaged device file stopped the whole sync, on every run.
    expiryLeadDays: Value(_text(json['expiryLeadDays'])),
    foodGroup: Value(_text(json['foodGroup'])),
    // Absent in everything an app before schema 21 writes -- including a
    // row such a device edited and wrote back. Read as null, that edit
    // would quietly strip the jar size somebody typed on a newer device,
    // so a missing key leaves the column as it is. A newer device that
    // clears the package writes the key with null, and that does clear it.
    packageName: json.containsKey('packageName')
        ? Value(_text(json['packageName']))
        : const Value.absent(),
    packageSize: json.containsKey('packageSize')
        ? Value(_double(json['packageSize']))
        : const Value.absent(),
    // The same rule for schema 23 (#150): an older device writes none of
    // these, and its edit must not switch off a reminder or forget whose
    // medicine it is.
    memberId: json.containsKey('memberId')
        ? Value(_text(json['memberId']))
        : const Value.absent(),
    refillLeadDays: json.containsKey('refillLeadDays')
        ? Value(_int(json['refillLeadDays']))
        : const Value.absent(),
    stockCountedAt: json.containsKey('stockCountedAt')
        ? Value(asUtcDate(json['stockCountedAt']))
        : const Value.absent(),
    // And for schema 26 (#179): an older device's edit must not switch a
    // device's battery check off or forget when it was last done.
    chargeEveryDays: json.containsKey('chargeEveryDays')
        ? Value(_int(json['chargeEveryDays']))
        : const Value.absent(),
    chargeCheckedAt: json.containsKey('chargeCheckedAt')
        ? Value(asUtcDate(json['chargeCheckedAt']))
        : const Value.absent(),
    notes: Value(_string(json['notes'])),
    photoHashes: _photoListValue(json, places: inventoryPhotoPlaces),
    updatedAt: updatedAt,
    deletedAt: Value(asUtcDate(json['deletedAt'])),
    // Arrived from elsewhere, so there is nothing of ours to publish.
    dirty: const Value(false),
  );
}

Map<String, Object?> encodeChecklistTemplate(ChecklistTemplate row) => {
  'clientId': row.clientId,
  'householdId': row.householdId,
  'title': row.title,
  'category': row.category,
  'kind': row.kind,
  'isBuiltIn': row.isBuiltIn,
  'updatedAt': _date(row.updatedAt),
  'deletedAt': _date(row.deletedAt),
};

ChecklistTemplatesCompanion? decodeChecklistTemplate(
  Map<String, Object?> json,
) {
  final clientId = _string(json['clientId']);
  final title = _string(json['title']);
  final category = _string(json['category']);
  final updatedAt = rowVersion(json['updatedAt']);
  if (clientId == null ||
      title == null ||
      category == null ||
      updatedAt == null) {
    return null;
  }

  return ChecklistTemplatesCompanion.insert(
    clientId: clientId,
    householdId: Value(_string(json['householdId'])),
    title: title,
    category: category,
    // Absent from anything written before 1.9.8, and from any device
    // still on it. The column's own default then applies, and the
    // seeder puts the built-in ones right on the next launch.
    kind: Value(_string(json['kind']) ?? 'preparation'),
    isBuiltIn: Value(json['isBuiltIn'] == true),
    updatedAt: updatedAt,
    deletedAt: Value(asUtcDate(json['deletedAt'])),
    dirty: const Value(false),
  );
}

Map<String, Object?> encodeChecklistItem(ChecklistItem row) => {
  'clientId': row.clientId,
  'householdId': row.householdId,
  'templateClientId': row.templateClientId,
  'title': row.title,
  'targetQuantity': row.targetQuantity,
  'isChecked': row.isChecked,
  'linkedInventoryItemId': row.linkedInventoryItemId,
  'sortOrder': row.sortOrder,
  'updatedAt': _date(row.updatedAt),
  'deletedAt': _date(row.deletedAt),
};

ChecklistItemsCompanion? decodeChecklistItem(Map<String, Object?> json) {
  final clientId = _string(json['clientId']);
  final templateClientId = _string(json['templateClientId']);
  final title = _string(json['title']);
  final updatedAt = rowVersion(json['updatedAt']);
  if (clientId == null ||
      templateClientId == null ||
      title == null ||
      updatedAt == null) {
    return null;
  }

  return ChecklistItemsCompanion.insert(
    clientId: clientId,
    householdId: Value(_string(json['householdId'])),
    templateClientId: templateClientId,
    title: title,
    targetQuantity: Value(_double(json['targetQuantity'])),
    isChecked: Value(json['isChecked'] == true),
    linkedInventoryItemId: Value(_string(json['linkedInventoryItemId'])),
    sortOrder: Value(_int(json['sortOrder']) ?? 0),
    updatedAt: updatedAt,
    deletedAt: Value(asUtcDate(json['deletedAt'])),
    dirty: const Value(false),
  );
}

Map<String, Object?> encodeHouseholdMember(HouseholdMember row) => {
  'clientId': row.clientId,
  'householdId': row.householdId,
  'name': row.name,
  'birthYear': row.birthYear,
  'bloodType': row.bloodType,
  'allergies': row.allergies,
  'medication': row.medication,
  'conditions': row.conditions,
  'insurance': row.insurance,
  'doctor': row.doctor,
  'emergencyContact': row.emergencyContact,
  'careNeeds': row.careNeeds,
  'notes': row.notes,
  'species': row.species,
  'chipNumber': row.chipNumber,
  'sortOrder': row.sortOrder,
  'updatedAt': _date(row.updatedAt),
  'deletedAt': _date(row.deletedAt),
};

HouseholdMembersCompanion? decodeHouseholdMember(Map<String, Object?> json) {
  final clientId = _string(json['clientId']);
  final householdId = _string(json['householdId']);
  final name = _string(json['name']);
  final updatedAt = rowVersion(json['updatedAt']);
  // A card without a name is not a card. Everything medical is optional:
  // one that says only "Lena, allergic to penicillin" is worth keeping.
  if (clientId == null ||
      householdId == null ||
      name == null ||
      updatedAt == null) {
    return null;
  }

  return HouseholdMembersCompanion.insert(
    clientId: clientId,
    householdId: householdId,
    name: name,
    birthYear: Value(_int(json['birthYear'])),
    bloodType: Value(_string(json['bloodType'])),
    allergies: Value(_string(json['allergies'])),
    medication: Value(_string(json['medication'])),
    conditions: Value(_string(json['conditions'])),
    insurance: Value(_string(json['insurance'])),
    doctor: Value(_string(json['doctor'])),
    emergencyContact: Value(_string(json['emergencyContact'])),
    careNeeds: Value(_string(json['careNeeds'])),
    notes: Value(_string(json['notes'])),
    // Schema 24 (#151). Absent from what an older device writes, also for
    // a card it edited: read as null, that edit would turn a dog's card
    // into a person's.
    species: json.containsKey('species')
        ? Value(_text(json['species']))
        : const Value.absent(),
    chipNumber: json.containsKey('chipNumber')
        ? Value(_text(json['chipNumber']))
        : const Value.absent(),
    sortOrder: Value(_int(json['sortOrder']) ?? 0),
    updatedAt: updatedAt,
    deletedAt: Value(asUtcDate(json['deletedAt'])),
    dirty: const Value(false),
  );
}

Map<String, Object?> encodePossession(Possession row) => {
  'clientId': row.clientId,
  'householdId': row.householdId,
  'name': row.name,
  'room': row.room,
  'serialNumber': row.serialNumber,
  'acquiredOn': _date(row.acquiredOn),
  'purchasePriceCents': row.purchasePriceCents,
  'currency': row.currency,
  'notes': row.notes,
  'updatedAt': _date(row.updatedAt),
  'deletedAt': _date(row.deletedAt),
  // photoPath stays behind for the same reason it does on an inventory
  // item: it names a file in this device's documents directory. Which
  // picture it is travels, as there.
  ..._photoListJson(row.photoHashes, places: possessionPhotoPlaces),
};

PossessionsCompanion? decodePossession(Map<String, Object?> json) {
  final clientId = _string(json['clientId']);
  final householdId = _string(json['householdId']);
  final name = _string(json['name']);
  final updatedAt = rowVersion(json['updatedAt']);
  // A name and nothing else is a usable entry: "Waschmaschine" in a list
  // of forty is still worth more after a fire than a perfect record of
  // thirty-nine.
  if (clientId == null ||
      householdId == null ||
      name == null ||
      updatedAt == null) {
    return null;
  }

  return PossessionsCompanion.insert(
    clientId: clientId,
    householdId: householdId,
    name: name,
    room: Value(_string(json['room'])),
    serialNumber: Value(_string(json['serialNumber'])),
    acquiredOn: Value(asUtcDate(json['acquiredOn'])),
    purchasePriceCents: Value(_int(json['purchasePriceCents'])),
    currency: Value(_string(json['currency'])),
    notes: Value(_string(json['notes'])),
    photoHashes: _photoListValue(json, places: possessionPhotoPlaces),
    updatedAt: updatedAt,
    deletedAt: Value(asUtcDate(json['deletedAt'])),
    dirty: const Value(false),
  );
}

Map<String, Object?> encodeHouseholdPlan(HouseholdPlan row) => {
  'clientId': row.clientId,
  'householdId': row.householdId,
  'meetingPointNear': row.meetingPointNear,
  'meetingPointFar': row.meetingPointFar,
  'contactName': row.contactName,
  'contactPhone': row.contactPhone,
  'kitLocation': row.kitLocation,
  'shutoffLocation': row.shutoffLocation,
  'localContactPoint': row.localContactPoint,
  'notes': row.notes,
  'updatedAt': _date(row.updatedAt),
  'deletedAt': _date(row.deletedAt),
};

HouseholdPlansCompanion? decodeHouseholdPlan(Map<String, Object?> json) {
  final clientId = _string(json['clientId']);
  final householdId = _string(json['householdId']);
  final updatedAt = rowVersion(json['updatedAt']);
  // Every field of the plan itself is optional — a household that only
  // agreed a meeting point and nothing else has a perfectly good plan.
  // The three above are what makes the row addressable at all.
  if (clientId == null || householdId == null || updatedAt == null) {
    return null;
  }

  return HouseholdPlansCompanion.insert(
    clientId: clientId,
    householdId: householdId,
    meetingPointNear: Value(_string(json['meetingPointNear'])),
    meetingPointFar: Value(_string(json['meetingPointFar'])),
    contactName: Value(_string(json['contactName'])),
    contactPhone: Value(_string(json['contactPhone'])),
    kitLocation: Value(_string(json['kitLocation'])),
    shutoffLocation: Value(_string(json['shutoffLocation'])),
    localContactPoint: Value(_string(json['localContactPoint'])),
    notes: Value(_string(json['notes'])),
    updatedAt: updatedAt,
    deletedAt: Value(asUtcDate(json['deletedAt'])),
    dirty: const Value(false),
  );
}

Map<String, Object?> encodeBudgetEntry(BudgetEntry row) => {
  'clientId': row.clientId,
  'householdId': row.householdId,
  'label': row.label,
  'amountCents': row.amountCents,
  'currency': row.currency,
  'category': row.category,
  'purchaseDate': _date(row.purchaseDate),
  'linkedInventoryItemId': row.linkedInventoryItemId,
  'updatedAt': _date(row.updatedAt),
  'deletedAt': _date(row.deletedAt),
};

BudgetEntriesCompanion? decodeBudgetEntry(Map<String, Object?> json) {
  final clientId = _string(json['clientId']);
  final householdId = _string(json['householdId']);
  final label = _string(json['label']);
  final amountCents = _int(json['amountCents']);
  final currency = _string(json['currency']);
  final category = _string(json['category']);
  final updatedAt = rowVersion(json['updatedAt']);
  if (clientId == null ||
      householdId == null ||
      label == null ||
      amountCents == null ||
      currency == null ||
      category == null ||
      updatedAt == null) {
    return null;
  }

  return BudgetEntriesCompanion.insert(
    clientId: clientId,
    householdId: householdId,
    label: label,
    amountCents: amountCents,
    currency: currency,
    category: category,
    purchaseDate: Value(asUtcDate(json['purchaseDate'])),
    linkedInventoryItemId: Value(_string(json['linkedInventoryItemId'])),
    updatedAt: updatedAt,
    deletedAt: Value(asUtcDate(json['deletedAt'])),
    dirty: const Value(false),
  );
}

Map<String, Object?> encodeNeighbourOffer(NeighbourOffer row) => {
  'clientId': row.clientId,
  'householdId': row.householdId,
  'received': row.received,
  'kind': row.kind,
  'body': row.body,
  'contact': row.contact,
  'offeredOn': _date(row.offeredOn),
  'updatedAt': _date(row.updatedAt),
  'deletedAt': _date(row.deletedAt),
};

NeighbourOffersCompanion? decodeNeighbourOffer(Map<String, Object?> json) {
  final clientId = _string(json['clientId']);
  final householdId = _string(json['householdId']);
  final body = _string(json['body']);
  final updatedAt = rowVersion(json['updatedAt']);
  if (clientId == null ||
      householdId == null ||
      body == null ||
      updatedAt == null) {
    return null;
  }

  return NeighbourOffersCompanion.insert(
    clientId: clientId,
    householdId: householdId,
    received: Value(json['received'] == true),
    // Unknown to this version, or missing: read as "other" by the screen,
    // and kept as written so a newer device gets its own kind back.
    kind: _string(json['kind']) ?? 'other',
    body: body,
    contact: Value(_string(json['contact'])),
    offeredOn: asUtcDate(json['offeredOn']) ?? updatedAt,
    updatedAt: updatedAt,
    deletedAt: Value(asUtcDate(json['deletedAt'])),
    dirty: const Value(false),
  );
}

Map<String, Object?> encodeReviewConfirmation(ReviewConfirmation row) => {
  'clientId': row.clientId,
  'householdId': row.householdId,
  'subject': row.subject,
  'state': row.state,
  'confirmedAt': _date(row.confirmedAt),
  'updatedAt': _date(row.updatedAt),
};

ReviewConfirmationsCompanion? decodeReviewConfirmation(
  Map<String, Object?> json,
) {
  final clientId = _string(json['clientId']);
  final householdId = _string(json['householdId']);
  final subject = _string(json['subject']);
  final state = _string(json['state']);
  final confirmedAt = rowVersion(json['confirmedAt']);
  final updatedAt = rowVersion(json['updatedAt']);
  if (clientId == null ||
      householdId == null ||
      subject == null ||
      state == null ||
      confirmedAt == null ||
      updatedAt == null) {
    return null;
  }

  return ReviewConfirmationsCompanion.insert(
    clientId: clientId,
    householdId: householdId,
    subject: subject,
    state: state,
    confirmedAt: confirmedAt,
    updatedAt: updatedAt,
    dirty: const Value(false),
  );
}

/// ISO-8601 in UTC throughout, so a file stays readable and comparable
/// regardless of which timezone the device that wrote it was in.
String? _date(DateTime? value) => value?.toUtc().toIso8601String();

DateTime? asUtcDate(Object? value) {
  if (value is! String) return null;
  return DateTime.tryParse(value)?.toUtc();
}

/// A row's `updatedAt` as it arrives, or null -- which costs the row --
/// outside the years a version can carry (#399).
///
/// `DateTime` reaches to the year 275760, and a file that said so made a
/// row nobody could edit again: the next local write stamps the stored
/// second plus one, and that is past what `DateTime` holds. The bound is
/// fixed rather than measured against the clock, so that every device
/// takes or leaves the same row, and wide, so that a device whose clock
/// was wrong does not lose genuine edits on the others; a fast clock
/// winning is the merge rule's known limit, not something this cures.
DateTime? rowVersion(Object? value) {
  final version = asUtcDate(value);
  if (version == null ||
      version.isBefore(_earliestRowVersion) ||
      !version.isBefore(_latestRowVersion)) {
    return null;
  }
  return version;
}

final _earliestRowVersion = DateTime.utc(1970);
final _latestRowVersion = DateTime.utc(10000);

String? _string(Object? value) =>
    value is String && value.isNotEmpty ? value : null;

/// A string as it is, empty included — for fields where empty is a value
/// rather than an absence.
String? _text(Object? value) => value is String ? value : null;

/// Finite numbers only (#399): `jsonDecode` reads `1e400` as infinity, and
/// `toInt()` throws on it -- out of the merge, which failed the whole run
/// on every device for one damaged row.
int? _int(Object? value) =>
    value is num && value.isFinite ? value.toInt() : null;

double? _double(Object? value) =>
    value is num && value.toDouble().isFinite ? value.toDouble() : null;
