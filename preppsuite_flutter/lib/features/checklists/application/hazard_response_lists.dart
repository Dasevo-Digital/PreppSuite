import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../../local_db/database.dart';
import '../../search/application/app_search.dart' show foldForSearch;
import '../../warnings/application/drinking_water_warning.dart';
import '../../warnings/application/warning_translations.dart';
import 'built_in_templates.dart';

/// The steps the app has for a warning: one of its lists, or the screen
/// about a substance in the air.
enum WarningSteps {
  /// Hochwasser: wenn es soweit ist
  flood('00000000-0000-4000-8000-000000000020'),

  /// Sturm und Unwetter: wenn es soweit ist
  storm('00000000-0000-4000-8000-000000000021'),

  /// Hitze und Dürre
  heat('00000000-0000-4000-8000-000000000012'),

  /// Wenn der Strom ausfällt
  powerCut('00000000-0000-4000-8000-000000000019'),

  /// Abkochgebot
  boilWater(boilWaterTemplateId),

  /// Explosion oder Luftangriff: der sicherste Raum
  explosion(explosionTemplateId),

  /// Notruf geht nicht
  noEmergencyCall(noEmergencyCallTemplateId),

  /// The screen "Gefahrstoff in der Luft", `HazardReleaseScreen`: windows
  /// shut, ventilation off. Smoke from a fire next door is one, too.
  release(null);

  const WarningSteps(this.templateId);

  /// The built-in list with the steps, null where they are a screen.
  final String? templateId;
}

/// Which steps answer which of the BBK's official event codes (#526).
///
/// The number of `BBK-EVC-…`, from the BBK's own list
/// (`appdata/gsb/labels/de_labels.json`, read on 2026-12-27). Every code of
/// that list is here or in [_withoutSteps], which
/// `hazard_response_lists_test` checks: a code nobody decided about is not
/// the same as one that has no steps.
const _byCode = <WarningSteps, Set<String>>{
  WarningSteps.flood: {
    '015', // Dammbruch
    '016', // Deichbruch
    '021', // Extrem heftiger Starkregen
    '038', // Hochwasser
    '062', // Starkregen
    '065', // Sturmflut
    '066', // Sturzflut
    '071', // Überschwemmung
    '082', // Schweres Gewitter mit extrem heftigem Starkregen
    '083', // Extrem ergiebiger Dauerregen
  },
  WarningSteps.storm: {
    '023', // Extreme Orkanböen
    '031', // Gewitter
    '036', // Hagel
    '064', // Sturm
    '068', // Tornado
    '085', // Schweres Gewitter mit extrem großem Hagel
    '086', // Schweres Gewitter mit extremen Orkanböen
  },
  WarningSteps.heat: {
    '037', // Hitze
  },
  WarningSteps.powerCut: {
    '063', // Stromausfall
  },
  WarningSteps.noEmergencyCall: {
    '005', // Ausfall Notruf
    '006', // Ausfall Telefonleitung
  },
  // Not "Es brennt": that list is for a fire in one's own house and says to
  // leave it, while the official advice on somebody else's fire is to stay
  // inside with the windows shut.
  WarningSteps.release: {
    '007', // Biologische Gefahr
    '010', // Brandgase
    '012', // Chemieunfall
    '014', // Chemische Gefahr
    '029', // Gefahrgutunfall
    '034', // Großbrand
    '051', // Radiologische Gefahr
    '072', // Unfall in einem Kernkraftwerk
  },
  WarningSteps.explosion: {
    '002', // Angriff mit Kernwaffen
    '020', // Explosionsgefahr
    '046', // Luftangriff
    '052', // Raketenangriff
    '093', // Angriff mit Kernwaffen, Vorwarnung
    '097', // Luftangriff, Vorwarnung
    '098', // Raketenangriff, Vorwarnung
  },
};

/// The codes that offer nothing, whatever the title says.
///
/// Three of them with a reason worth writing down. A forest fire (077, and
/// the danger of one, 011) can mean "leave" as well as "shut the windows",
/// and only the warning knows which. Gas escaping (027) asks for the
/// opposite inside a house and outside it. A bomb found (009, 079) is an
/// evacuation, and a list that says to stay in the innermost room would
/// work against it.
const _withoutSteps = {
  '001', // Angriff auf IT-Systeme
  '003', // Ausfall Gasversorgung
  '004', // Ausfall IT-Systeme
  '009', // Bomben-/Munitionsfund
  '011', // Brandgefahr
  '017', // Demonstration
  '018', // Erdbeben
  '019', // Erdrutsch
  '022', // Extrem starke Schneeverwehungen
  '024', // Extremes Glatteis
  '025', // Flugzeugabsturz
  '026', // Frost
  '027', // Gasaustritt
  '028', // Gefahr durch Waffen
  '030', // Geruchsbelästigung
  '032', // Glatteis
  '033', // Gletscherabbruch
  '035', // Großveranstaltung
  '039', // Hohe UV-Strahlung
  '040', // Infektionsgefahr
  '041', // Insektenplage
  '042', // Lärmbelästigung
  '043', // Lawinengefahr
  '045', // Lebensmittelwarnung
  '047', // Luftverschmutzung
  '048', // Meteoriteneinschlag
  '049', // Nebel
  '050', // Probewarnung
  '053', // Satellitenabsturz
  '054', // Schädlingsbefall
  '055', // Schiffshavarie
  '056', // Schlammlawine
  '057', // Schneefall
  '058', // Schneeverwehungen
  '060', // Sirenentest
  '061', // Sonnensturm
  '067', // Tierseuche
  '069', // Trinkwasserverschmutzung: only a boil water notice has steps
  '070', // Tsunami
  '073', // Ungeklärtes Abwasser
  '074', // Verkehrsunfall
  '075', // Verkehrswarnung
  '076', // Vulkanausbruch
  '077', // Waldbrand
  '079', // Weltkriegsbombe
  '080', // Zugunfall
  '081', // Gesundheitsgefährdung
  '084', // Extrem starker Schneefall
  '088', // Polizei: Lebensgefahr
  '089', // Polizei: Bedrohung
  '090', // Polizei: Warnung
  '091', // Gefahr aus dem Weltraum
  '092', // Gefahr durch Drohnen
  '094', // Gefahr aus dem Weltraum, Vorwarnung
  '095', // Gefahr durch Drohnen, Vorwarnung
  '096', // Gefahr durch Waffen, Vorwarnung
  '099', // Flugzeugabsturz, Vorwarnung
};

/// The codes that do not say what has happened, so that the title does.
const _nameless = {
  '044', // Lebensbedrohliche Lage
  '059', // Sicherheitswarnung
  '078', // Warnung
  '087', // Extreme Wettersituationen
  '999', // Ohne Benennung
};

/// The words that answer a warning without a code: everything from the
/// DWD, the flood centres and MeteoAlarm, and what an older version stored.
///
/// Matching is by keyword against the folded event text rather than by an
/// exact table, because the wording is the issuing service's and changes
/// with it: the DWD alone says "Sturmböen", "Schwere Sturmböen",
/// "Orkanartige Böen" and "Orkanböen" for one family of weather.
///
/// The keywords are written the way [foldForSearch] leaves them: it turns
/// an umlaut into its bare vowel, so "Böen" arrives as `boen` and not as
/// `boeen`. A keyword spelled the German way would match nothing at all,
/// silently.
const _byWord = <WarningSteps, List<String>>{
  WarningSteps.flood: [
    'hochwasser',
    'uberschwemmung',
    'starkregen',
    'sturzflut',
    'dauerregen',
    // Before the storm list, and on purpose: "Sturmflut" begins with
    // "Sturm" and would otherwise be answered with "Fenster schliessen,
    // innen liegender Raum". What comes in a storm surge is water.
    'sturmflut',
  ],
  WarningSteps.storm: [
    'sturm',
    'orkan',
    'boen',
    'gewitter',
    'hagel',
    'unwetter',
    'tornado',
  ],
  WarningSteps.heat: ['hitze', 'durre'],
};

/// An all-clear that is one by its title alone. "Keine Entwarnung" and
/// "bis zur Entwarnung" are not.
final _allClear = RegExp(r'(?<!\b(?:keine|bis zur|vor der) )\bentwarnung');

/// The steps that answer [eventType] by its words, or null.
///
/// Null is the ordinary answer for most warnings and not a gap to be
/// filled with the nearest list. A warning about black ice or fog is
/// better served by no suggestion than by "Sturm und Unwetter" — an offer
/// that does not fit is worse than none on a screen somebody is reading in
/// a hurry.
WarningSteps? stepsForEvent(String eventType) {
  final folded = foldForSearch(eventType);
  if (folded.isEmpty) return null;
  for (final entry in _byWord.entries) {
    for (final keyword in entry.value) {
      if (folded.contains(keyword)) return entry.key;
    }
  }
  return null;
}

/// The steps that answer [warning], or null.
///
/// The official code of the event decides where there is one (#526): the
/// title is the sender's own, and "Feuerwehreinsatz" does not say that
/// smoke is in the air, while "Sonnensturm" is no storm. The words are for
/// the warnings without a code, or with one that names nothing.
///
/// Only the boil water list needs the whole message (#485): code and title
/// say "Trinkwasser" whether the water is to be boiled or not to be used at
/// all, and the second must never lead to a list about boiling. See
/// [isBoilWaterNotice]. A flood warning may ask for boiling in its last
/// sentence and is about the flood all the same, so there the weather goes
/// first. Where the title names the drinking water, the water does, even in
/// a title that says "nach Hochwasser".
///
/// Never for an all-clear: there is nothing left to do.
WarningSteps? stepsForWarning(Warning warning) {
  if (warning.isAllClear ||
      _allClear.hasMatch(foldForSearch(warning.headline))) {
    return null;
  }
  final boil = isBoilWaterNotice(warning);
  if (boil && isDrinkingWaterWarning(warning)) return WarningSteps.boilWater;
  return _stepsForEventOf(warning) ?? (boil ? WarningSteps.boilWater : null);
}

WarningSteps? _stepsForEventOf(Warning warning) {
  final code = warning.eventCode?.split('-').last;
  if (code != null) {
    for (final entry in _byCode.entries) {
      if (entry.value.contains(code)) return entry.key;
    }
    if (_withoutSteps.contains(code)) return null;
    // Nameless, or a code newer than this list.
  }
  return stepsForEvent(warning.eventType);
}

/// Every official code decided about above, one entry for each time it is
/// named: a code in two groups is there twice.
@visibleForTesting
List<String> get decidedEventCodes => [
  for (final codes in _byCode.values) ...codes,
  ..._withoutSteps,
  ..._nameless,
];
