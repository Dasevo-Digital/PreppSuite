import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/warnings/application/river_flood.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations_de.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations_en.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations_es.dart';

/// Texts App Review reads with the guidelines in hand (#426), in every
/// language the app speaks: a reviewer may well read the English one.
void main() {
  final languages = <AppLocalizations>[
    AppLocalizationsDe(),
    AppLocalizationsEn(),
    AppLocalizationsEs(),
  ];

  /// Guideline 1.4.1: an app with medical content reminds people to ask a
  /// doctor, besides the course and the emergency call it already named.
  test('the first aid note sends people to a doctor too', () {
    const doctor = {
      'de': ['ärztlichen Rat', 'Arzt'],
      'en': ["doctor's advice", 'ask a doctor'],
      'es': ['consejo de un médico', 'consulta a un médico'],
    };
    for (final l10n in languages) {
      final text = l10n.firstAidDisclaimer;
      for (final words in doctor[l10n.localeName]!) {
        expect(text, contains(words), reason: l10n.localeName);
      }
      expect(text, contains('112'), reason: l10n.localeName);
    }
  });

  /// Guideline 5.1.2: the heavy rain check says where the exact point goes
  /// before it goes there. The river flood half of it asks the Länder the
  /// code knows a service for, and the BfG for the others and when a Land
  /// does not answer, so the note names them, as the privacy notes do.
  test('the heavy rain note names every service the point goes to', () {
    const names = {
      'de': {
        'BfG': 'Bundesanstalt für Gewässerkunde',
        'NI': 'Niedersachsen',
        'BY': 'Bayern',
        'NW': 'Nordrhein-Westfalen',
      },
      'en': {
        'BfG': 'Federal Institute of Hydrology',
        'NI': 'Lower Saxony',
        'BY': 'Bavaria',
        'NW': 'North Rhine-Westphalia',
      },
      'es': {
        'BfG': 'Instituto Federal de Hidrología',
        'NI': 'Baja Sajonia',
        'BY': 'Baviera',
        'NW': 'Renania del Norte-Westfalia',
      },
    };
    final ownService = [
      for (final state in RiverFloodClient.coveredStates)
        if (!RiverFloodClient.isNational(state)) state,
    ];
    expect(ownService, isNotEmpty);
    for (final l10n in languages) {
      final language = l10n.localeName;
      final text = l10n.heavyRainPrivacy;
      final notes = File('assets/privacy/$language.md').readAsStringSync();
      expect(text, contains('BKG'), reason: language);
      expect(text, contains('OpenStreetMap'), reason: language);
      for (final asked in ['BfG', ...ownService]) {
        final name = names[language]![asked];
        expect(name, isNotNull, reason: 'heavyRainPrivacy names no $asked');
        expect(text, contains(name), reason: '$language: $asked');
        expect(notes, contains(name), reason: '$language.md: $asked');
      }
    }
  });

  /// Guideline 2.3.10: nothing an iPhone shows talks about another
  /// platform. This message comes up on every platform whose shared folder
  /// cannot be written to, so it names none.
  test('the unwritable folder message names no platform', () {
    final platform = RegExp(
      'Android|iOS|iPhone|iPad|macOS|Windows|Linux|Google',
      caseSensitive: false,
    );
    for (final l10n in languages) {
      final text = l10n.sharingErrorUnwritable;
      expect(text, isNot(matches(platform)), reason: l10n.localeName);
      // What to do stays: pick the folder again, or check it.
      expect(text, contains('PreppSuite'), reason: l10n.localeName);
    }
  });
}
