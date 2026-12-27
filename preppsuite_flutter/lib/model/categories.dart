/// The app's own vocabulary for categories and warning metadata.
///
/// These used to come from the generated Serverpod client, which meant the
/// words the UI speaks were defined by a backend the app no longer has.
/// They are stored in the local database as plain enum names, so the names
/// here are load-bearing: renaming a value orphans every row that used it.
library;

/// Broad storage category for a supply item. Also used for budget entries,
/// which are categorised the same way.
enum InventoryItemCategory {
  water,
  food,
  medical,
  tools,
  documents,
  energy,
  hygiene,
  other,

  /// Food for the household's animals (#151). Its own kind rather than
  /// `food`, which the supply calculator counts as human calories: a
  /// sack of dry food is not ten days of dinners for anyone at the table.
  /// Last, so the names before it keep their meaning; an older app reads
  /// the name it does not know as [other].
  petFood;

  /// Drift stores these as their plain name.
  static InventoryItemCategory fromName(String name) =>
      values.asNameMap()[name] ?? InventoryItemCategory.other;
}

/// What a checklist is for: having things ready, or acting.
///
/// The second axis of the checklist screen, next to [ChecklistCategory].
/// The two answer different questions and neither can be read off the
/// other: "Strom- und Heizungsausfall" and "Wenn der Strom ausfällt" are
/// both `energy`, and one is a list of what to buy while the other is a
/// list of what to do at the moment the lights go out.
///
/// Stored as a plain enum name like the rest. An older app reading a
/// newer row falls back to [preparation], which is the harmless way
/// round: a response list filed under preparation is in the wrong
/// section, a preparation list filed under response is advice at the
/// worst possible moment.
enum ChecklistKind {
  /// What has to be there before anything happens.
  preparation,

  /// What to do while it is happening.
  response;

  static ChecklistKind fromName(String name) =>
      values.asNameMap()[name] ?? ChecklistKind.preparation;
}

/// Broad grouping for a checklist template.
///
/// Declaration order is display order — the list groups by it, roughly
/// from "keeps you alive indoors" to "you are leaving". Adding a value is
/// safe; an older app reading a newer row falls back to [custom] rather
/// than throwing. Renaming or removing one orphans every row that used
/// it.
enum ChecklistCategory {
  water,
  food,
  firstAid,
  hygiene,
  energy,
  information,
  documents,
  evacuation,
  safety,
  hazards,
  wellbeing,
  pets,
  custom;

  static ChecklistCategory fromName(String name) =>
      values.asNameMap()[name] ?? ChecklistCategory.custom;
}

/// Normalized severity — both feeds already use the CAP standard's
/// Minor/Moderate/Severe/Extreme scale.
enum WarningSeverity {
  minor,
  moderate,
  severe,
  extreme,

  /// CAP's `Unknown`: the source gave no level (#308). Live on 2026-11-07
  /// a flood pre-warning on the Weiße Elster came so, and read as minor it
  /// was shown as "minor", never announced and hidden by "only severe".
  /// Wherever a level decides something it counts as [moderate], the safe
  /// reading; it is shown as "level not given". Last, so that the index of
  /// the other four is what it was; order by `warningSeverityRank`.
  unknown;

  static WarningSeverity fromName(String name) =>
      values.asNameMap()[name.toLowerCase()] ?? WarningSeverity.minor;
}

/// Which upstream feed a warning came from.
enum WarningSource {
  /// German BBK (warnung.bund.de) — MoWaS, DWD, Katwarn and the rest.
  bbk,

  /// EUMETNET's MeteoAlarm weather warnings.
  meteoalarm,

  /// Krisinformation.se: Sweden's messages to the public, the VMA (#531).
  krisinformation;

  static WarningSource fromName(String name) =>
      values.asNameMap()[name] ?? WarningSource.bbk;
}
