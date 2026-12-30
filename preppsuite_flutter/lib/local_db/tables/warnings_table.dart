import 'package:drift/drift.dart';

/// Warnings fetched straight from the public BBK and MeteoAlarm feeds by
/// `WarningPollService`. A cache, not owned data: nothing here is ever
/// pushed anywhere, and losing it costs nothing but the next poll.
///
/// Identity is `(source, externalId)` — what the feeds themselves use to
/// mean "the same warning". It used to be a server-assigned id, which only
/// made sense while a server was doing the fetching.
// When a warning ends and when it was sent are what every reader of this
// table asks: the banner and the poll by the end, the list by the time
// (#301). Kept in step with `_warningIndexes` in `database.dart`.
@TableIndex(name: 'warnings_expires', columns: {#expires})
@TableIndex(name: 'warnings_sent', columns: {#sent})
class Warnings extends Table {
  /// A `WarningSource` enum name as plain text.
  TextColumn get source => text()();

  /// The feed's own id for this warning.
  TextColumn get externalId => text()();

  TextColumn get countryCode => text()();
  TextColumn get regionKey => text().nullable()();

  /// Stores a `WarningSeverity` enum name as plain text.
  TextColumn get severity => text()();
  TextColumn get eventType => text()();
  TextColumn get headline => text()();
  TextColumn get description => text().nullable()();
  TextColumn get instruction => text().nullable()();
  TextColumn get areaDescription => text().nullable()();
  TextColumn get senderContact => text().nullable()();
  TextColumn get polygonsJson => text().nullable()();

  /// The official translations the BBK sends with a warning, as JSON from
  /// language to text (#357): `{"en": {"headline": …}, "de-ls": …}`. Null
  /// until the detail has been read, `{}` when it came without any. The
  /// German columns above stay what the app reasons with.
  TextColumn get translationsJson => text().nullable()();

  /// CAP's `msgType` as the BBK sends it: `Alert`, `Update` or `Cancel`
  /// (schema 29). The German headline says "Entwarnung" itself; a
  /// translated title has to be told (#357). Null for MeteoAlarm and for
  /// rows stored before.
  TextColumn get messageType => text().nullable()();

  /// The BBK's official code for the kind of event (schema 34, #526), as
  /// `BBK-EVC-010`. What decides which steps the app offers: the title is
  /// the sender's own, and "Feuerwehreinsatz" does not say that smoke is
  /// in the air. Null where the message names none — every warning of the
  /// DWD and the flood centres, and MeteoAlarm — and for rows stored
  /// before.
  TextColumn get eventCode => text().nullable()();

  /// The ids of the messages a BBK warning updates or ends, as its detail
  /// names them, separated by blanks (schema 35, #555). An all-clear rings
  /// for whoever was told of what it ends, and only this says what that
  /// was. With its own id among them the warning is ended under the id it
  /// was announced with. Null where the detail names none or has not been
  /// read, and for rows stored before.
  TextColumn get predecessors => text().nullable()();

  DateTimeColumn get effective => dateTime()();
  DateTimeColumn get expires => dateTime().nullable()();
  DateTimeColumn get sent => dateTime()();

  /// When this row was last written locally. Drives "what is new since I
  /// last looked", which is what decides whether to notify.
  DateTimeColumn get updatedAt => dateTime()();

  /// True once a notification has gone out for this warning, so a repeated
  /// poll does not announce the same thing again. Separate from
  /// [updatedAt] because a warning can be rewritten by its source without
  /// becoming newsworthy again.
  BoolColumn get notified => boolean().withDefault(const Constant(false))();

  /// When a poll last set out to announce this warning (schema 32, #479).
  ///
  /// A claim, not a record: it keeps a second poll from showing the same
  /// warning at the same moment, for `AppDatabase.warningClaimHoldsFor`,
  /// and [notified] is only set once the notification is up. A poll that
  /// ends in between leaves the warning unannounced, and the next one
  /// announces it. This device's own business, like everything here.
  DateTimeColumn get claimedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {source, externalId};
}
