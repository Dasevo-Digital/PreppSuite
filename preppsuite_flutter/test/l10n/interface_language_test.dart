import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/preparedness/application/preparedness_hub_store.dart';
import 'package:preppsuite_flutter/features/warnings/presentation/warning_list_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';

/// Places where the interface spoke German, or miscounted, whatever the
/// language (#344).
void main() {
  final de = lookupAppLocalizations(const Locale('de'));
  final en = lookupAppLocalizations(const Locale('en'));
  final es = lookupAppLocalizations(const Locale('es'));

  test('one emergency card is one person, not "1 Personen"', () {
    expect(de.emergencyCardsCount(1), '1 Person');
    expect(de.emergencyCardsCount(3), '3 Personen');
    expect(en.emergencyCardsCount(1), '1 person');
    expect(es.emergencyCardsCount(1), '1 persona');
  });

  test('the radiation value is read out in the reader\'s language', () {
    expect(de.radiationValueSpoken('0,1'), '0,1 Mikrosievert pro Stunde');
    expect(en.radiationValueSpoken('0.1'), '0.1 microsieverts per hour');
    expect(es.radiationValueSpoken('0,1'), '0,1 microsieverts por hora');
    final source = File(
      'lib/features/warnings/presentation/radiation_screen.dart',
    ).readAsStringSync();
    expect(source, isNot(contains("'Mikrosievert")));
  });

  test('FM stays "UKW" when stored and is shown as each language calls it', () {
    expect(radioBandFm, 'UKW');
    expect(radioBandLabel('UKW', fm: de.hubRadioBandFm), 'UKW');
    expect(radioBandLabel('UKW', fm: en.hubRadioBandFm), 'FM');
    expect(radioBandLabel('UKW', fm: es.hubRadioBandFm), 'FM');
    expect(radioBandLabel('DAB+', fm: en.hubRadioBandFm), 'DAB+');
  });

  test('MeteoAlarm opens in the app\'s language', () {
    expect(meteoalarmLanguage('de'), 'de');
    expect(meteoalarmLanguage('en'), 'en');
    expect(meteoalarmLanguage('es'), 'es');
    expect(meteoalarmLanguage('es_ES'), 'es');
  });

  test('in Spanish, 45 is on one side of the iodine line only', () {
    // "hasta los 45" includes 45, so the other side may not start "a
    // partir de los 45".
    expect(es.iodineWhoUnder45, contains('hasta los 45'));
    expect(es.iodineWhoOver45, startsWith('Por encima de los 45'));
  });

  test('exported files are named in the reader\'s language', () {
    for (final l10n in [de, en, es]) {
      for (final name in [
        l10n.calendarExportFileName,
        l10n.csvExportFileName,
        l10n.mapPlacesFileName,
      ]) {
        // Plain enough for every file system and every share target.
        expect(name, matches(RegExp(r'^preppsuite-[a-z-]+$')), reason: name);
      }
    }
    expect(en.csvExportFileName, isNot(de.csvExportFileName));
    expect(es.mapPlacesFileName, isNot(de.mapPlacesFileName));
    for (final path in [
      'lib/features/inventory/presentation/inventory_list_screen.dart',
      'lib/features/maps/presentation/personal_places_screen.dart',
    ]) {
      final source = File(path).readAsStringSync();
      for (final german in [
        'preppsuite-ablaufdaten',
        'preppsuite-vorraete',
        'preppsuite-orte',
      ]) {
        expect(source, isNot(contains(german)), reason: path);
      }
    }
  });
}
