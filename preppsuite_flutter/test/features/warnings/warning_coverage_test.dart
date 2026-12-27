import 'dart:io';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/household/application/warning_feed_countries.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_coverage.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';

/// Outside Germany only the weather is asked for, and "there is none" has
/// to say so wherever it stands (#524).
void main() {
  List<String> quietTexts(WarningCoverage coverage, AppLocalizations l10n) => [
    coverage.quiet(l10n),
    coverage.emptyList(l10n),
    coverage.quietBriefing(l10n),
    coverage.quietCard(l10n),
    coverage.quietEmergency(l10n),
    coverage.emptyMap(l10n),
    coverage.dataTitle(l10n),
    coverage.tourBody(l10n, map: 'M', household: 'H'),
  ];

  const weather = {
    'de': 'Wetterwarnung',
    'en': 'weather warning',
    'es': 'meteorológico',
  };

  for (final MapEntry(key: language, value: word) in weather.entries) {
    final l10n = lookupAppLocalizations(Locale(language));

    test('without the BBK every quiet text names the weather ($language)', () {
      for (final country in warningFeedCountries) {
        if (country.code == 'DE') continue;
        for (final text in quietTexts(warningCoverage(country.code), l10n)) {
          expect(
            text.toLowerCase(),
            contains(word.toLowerCase()),
            reason: country.code,
          );
        }
      }
    });
  }

  test('in Sweden every quiet text names the VMA too, and nowhere else '
      '(#531)', () {
    for (final language in weather.keys) {
      final l10n = lookupAppLocalizations(Locale(language));
      for (final country in warningFeedCountries) {
        final coverage = warningCoverage(country.code);
        for (final text in [
          ...quietTexts(coverage, l10n),
          coverage.quietHint(l10n),
        ]) {
          expect(
            text.contains('VMA'),
            country.code == 'SE',
            reason: '${country.code}: $text',
          );
        }
      }
    }
  });

  test('nothing changes for a household in Germany', () {
    final l10n = lookupAppLocalizations(const Locale('de'));
    final coverage = warningCoverage('DE');

    expect(coverage, WarningCoverage.official);
    expect(quietTexts(coverage, l10n).take(7), [
      'Keine amtliche Warnung',
      'Aktuell keine Warnungen für deine Region.',
      'Keine amtliche Warnung für deine Orte',
      'Zurzeit keine Warnung für deine Regionen.',
      'Keine relevanten aktiven Warnungen',
      'Für diese Auswahl liegen keine aktiven Warnungen vor.',
      'Amtliche Warnungsdaten',
    ]);
    expect(coverage.quietHint(l10n), startsWith('Behörden veröffentlichen'));
    expect(
      coverage.tourBody(l10n, map: 'M', household: 'H'),
      startsWith('Amtliche Warnungen für die Orte deines Haushalts'),
    );
  });

  test('no screen says it past the coverage', () {
    const texts = [
      'statusSituationQuiet',
      'warningsEmpty',
      'operationsQuiet',
      'overviewNoWarnings',
      'emergencyNoWarnings',
      'warningSituationMapEmpty',
      'readinessWarningData',
      'tourWarningsBody',
    ];
    final direct = RegExp('l10n\\s*\\.(?:${texts.join('|')})\\b');
    final offenders = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.contains('/l10n/generated/') &&
            !file.path.endsWith('/warning_coverage.dart') &&
            direct.hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(offenders, isEmpty);
  });

  group('the official service', () {
    test('is linked over https, and only for countries the app offers', () {
      final offered = {
        for (final country in warningFeedCountries) country.code,
      };
      for (final code in [for (final c in warningFeedCountries) c.code, 'XX']) {
        final service = nationalWarningService(code);
        if (service == null) continue;
        expect(offered, contains(code));
        expect(service.name, isNotEmpty);
        final address = Uri.parse(service.address);
        expect(address.scheme, 'https', reason: code);
        expect(address.host, contains('.'), reason: code);
      }
    });

    test('has no link where none could be verified', () {
      for (final code in ['PL', 'CZ', 'IE']) {
        expect(nationalWarningService(code), isNull, reason: code);
      }
    });

    test('is not named for Germany, whose warnings the app has itself', () {
      expect(nationalWarningService('DE'), isNull);
    });
  });
}
