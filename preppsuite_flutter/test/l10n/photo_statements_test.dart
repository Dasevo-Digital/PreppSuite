import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations_de.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations_en.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations_es.dart';

/// Where the app says a photo goes (#499).
///
/// Since #376 the pictures of the stock and of the household inventory go
/// through an encrypted shared folder and arrive on the other devices.
/// Three texts still said otherwise: that a picture stays on its device,
/// that only the device that took it has it, and that nothing but a backup
/// brings it back after a loss.
void main() {
  const encrypted = {'de': 'verschlüsselt', 'en': 'encrypted', 'es': 'cifrada'};
  const onlyHere = {
    'de': ['auf diesem Gerät und', 'nur auf dem Gerät'],
    'en': ['stays on this device', 'only on the device'],
    'es': ['Se queda en este dispositivo', 'solo están en el dispositivo'],
  };

  for (final l10n in <AppLocalizations>[
    AppLocalizationsDe(),
    AppLocalizationsEn(),
    AppLocalizationsEs(),
  ]) {
    final language = l10n.localeName;
    test('$language: a photo travels through an encrypted folder', () {
      for (final text in [
        l10n.possessionPhotoWhy,
        l10n.backupReminderBody('1.12.2026'),
        l10n.backupReminderBodyNever,
      ]) {
        expect(text, contains(encrypted[language]), reason: text);
      }
      for (final text in [
        l10n.possessionPhotoWhy,
        l10n.possessionsKeepElsewhere,
      ]) {
        for (final claim in onlyHere[language]!) {
          expect(text, isNot(contains(claim)), reason: text);
        }
      }
    });
  }
}
