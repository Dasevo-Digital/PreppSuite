import 'package:drift/drift.dart';

/// "Still right" -- when somebody last looked at one part of the
/// household's own details and found it as it should be (#486).
///
/// A table of its own and never the `updatedAt` of the row it is about.
/// That one is a version: a card confirmed on this device at noon would
/// have replaced the new telephone number another device had typed into it
/// at eleven, for having looked at it later.
///
/// [state] says what was looked at: the version of an emergency card, a
/// digest of the fields for a part of the plan (`review_items.dart`).
/// A confirmation of anything but what stands there now is not a
/// confirmation of it, however late it was given.
///
/// Rows travel through a sealed shared folder only, all of them (#428,
/// `DeviceSnapshot.withoutHealthData`): which cards there are and when
/// somebody last went through them is nothing a folder in the clear held
/// before.
@TableIndex(name: 'review_confirmations_household', columns: {#householdId})
class ReviewConfirmations extends Table {
  /// `<householdId>/<subject>`, see `reviewConfirmationId`. Made up from
  /// what it is about rather than generated, so that two devices confirming
  /// the same thing write one row. Moving into another household gives the
  /// rows new ids for that reason, see `adoptHouseholdId`.
  TextColumn get clientId => text()();
  TextColumn get householdId => text()();

  /// What was confirmed: `member:<id>`, `contact`, `kit` and so on.
  TextColumn get subject => text()();

  TextColumn get state => text()();

  /// The day somebody said so. Shown, and counted from for the next time;
  /// which of two rows wins is [updatedAt]'s to decide, as everywhere.
  DateTimeColumn get confirmedAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {clientId};
}

/// The id of [subject]'s confirmation in [householdId].
String reviewConfirmationId(String householdId, String subject) =>
    '$householdId/$subject';
