/// Which rows are personal health information on their way through a
/// shared folder (#428).
///
/// Such rows go into a sealed folder only. A folder in the clear lies
/// wherever the household put it -- on an iPhone, iCloud Drive as often as
/// not -- and whoever hosts it can read it; Apple's review guideline
/// 5.1.3(ii) allows no personal health information in iCloud at all.
/// Everything else still travels through such a folder, and the handover,
/// the QR chain and the backup carry everything as before: the first and
/// the last are encrypted, and the chain goes from one screen to one
/// camera without being stored anywhere.
///
/// Two kinds of row, told apart by what the household filled in, never by
/// a name or a note:
///
///  * every emergency card ([HouseholdMembers]): blood type, allergies,
///    medication, conditions, care needs, the doctors and the people to
///    call about that person. A card with nothing but a name goes the same
///    way, and so does an animal's: the folder does not ask which it is;
///  * a stock row of category `medical` that says somebody takes it
///    ([medicineIsTaken]). A pack of painkillers or a box of plasters kept
///    for whenever is household stock, and travels.
library;

import '../../../local_db/database.dart';
import '../../../model/categories.dart';

/// Whether a stock row says that somebody takes this medicine: a daily
/// amount (the form asks for it only "wenn es täglich genommen wird"), the
/// card of the person or animal it belongs to, or a reminder of a new
/// prescription. Any one of the three is enough.
///
/// Plain values rather than a row, so that a row in the database and a
/// row in a device file are judged by the same words.
bool medicineIsTaken({
  required Object? category,
  required Object? dailyDose,
  required Object? memberId,
  required Object? refillLeadDays,
}) =>
    category == InventoryItemCategory.medical.name &&
    (_given(dailyDose) || _given(memberId) || refillLeadDays != null);

/// Whether [row], as this device holds it, is health data.
bool inventoryItemIsHealthData(InventoryItem row) => medicineIsTaken(
  category: row.category,
  dailyDose: row.dailyDose,
  memberId: row.memberId,
  refillLeadDays: row.refillLeadDays,
);

/// Whether [json], a stock row as a device file carries it, is health
/// data. The category is read the way the decoder reads it: the exact one
/// first (#151).
bool inventoryJsonIsHealthData(Map<String, Object?> json) {
  final exact = json['exactCategory'];
  return medicineIsTaken(
    category: exact is String && exact.isNotEmpty ? exact : json['category'],
    dailyDose: json['dailyDose'],
    memberId: json['memberId'],
    refillLeadDays: json['refillLeadDays'],
  );
}

/// Filled in: not null, not nought and not empty. A dose of nought is how
/// "not taken" can also be written, and an empty member is nobody's.
bool _given(Object? value) => value != null && value != 0 && value != '';
