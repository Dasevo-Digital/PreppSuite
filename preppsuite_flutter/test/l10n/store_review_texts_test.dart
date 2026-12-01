import 'package:flutter_test/flutter_test.dart';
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
}
